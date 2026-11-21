import csv
import ipaddress
import math
import re
import socket
import unicodedata
from datetime import date, datetime, time
from decimal import Decimal, InvalidOperation
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.parse import urlparse
from urllib.request import HTTPRedirectHandler, Request, build_opener

from django.conf import settings
from django.core.files.base import ContentFile
from django.core.files.storage import default_storage
from django.core.management.base import BaseCommand, CommandError
from django.core.cache import cache
from django.db import transaction
from django.utils import timezone

from apartments.models import (
    BookingAudit,
    County,
    DimensionCategory,
    DimensionLocation,
    FactHouse,
    HouseImage,
)
from apartments.geo import distance_km


REQUIRED_COLUMNS = (
    'name', 'category', 'county', 'address', 'landmark', 'latitude', 'longitude',
    'price_kes', 'total_units', 'available_units', 'phone', 'whatsapp',
    'image_urls', 'amenities', 'source', 'source_url', 'verified_on',
    'consent_confirmed',
)
MAX_IMAGE_BYTES = 5 * 1024 * 1024
MAX_IMAGES_PER_LISTING = 8
ALLOWED_IMAGE_TYPES = {'image/jpeg', 'image/png', 'image/webp', 'image/gif'}
def _normalized_name(value):
    normalized = unicodedata.normalize('NFKC', value)
    return ' '.join(normalized.casefold().split())


def _validate_public_host(url):
    parsed = urlparse(url)
    if parsed.scheme != 'https' or not parsed.hostname or parsed.username or parsed.password:
        raise ValueError('image URL must use HTTPS and must not include credentials')
    try:
        addresses = [ipaddress.ip_address(parsed.hostname)]
    except ValueError:
        try:
            addresses = [
                ipaddress.ip_address(item[4][0])
                for item in socket.getaddrinfo(parsed.hostname, 443, type=socket.SOCK_STREAM)
            ]
        except OSError as exc:
            raise ValueError('image URL host could not be resolved') from exc
    if not addresses or any(not address.is_global for address in addresses):
        raise ValueError('image URL must resolve to a public host')


class _PublicRedirectHandler(HTTPRedirectHandler):
    def redirect_request(self, request, response, code, message, headers, new_url):
        _validate_public_host(new_url)
        return super().redirect_request(request, response, code, message, headers, new_url)


def fetch_image(url):
    _validate_public_host(url)
    request = Request(url, headers={'User-Agent': 'StayNest rental importer/1.0'})
    opener = build_opener(_PublicRedirectHandler())
    try:
        with opener.open(request, timeout=15) as response:
            content_type = response.headers.get_content_type()
            if content_type not in ALLOWED_IMAGE_TYPES:
                raise ValueError('URL must return a JPEG, PNG, WebP, or GIF image.')
            content_length = response.headers.get('Content-Length')
            if content_length and int(content_length) > MAX_IMAGE_BYTES:
                raise ValueError('image exceeds the 5 MB limit')
            content = response.read(MAX_IMAGE_BYTES + 1)
            if not content:
                raise ValueError('image response was empty')
            if len(content) > MAX_IMAGE_BYTES:
                raise ValueError('image exceeds the 5 MB limit')
            return content, content_type
    except (HTTPError, URLError, TimeoutError, OSError) as exc:
        raise ValueError(f'image URL could not be downloaded: {exc}') from exc


class Command(BaseCommand):
    help = 'Validate and import consented rental listings from a CSV file.'

    def add_arguments(self, parser):
        parser.add_argument('--file', required=True)
        parser.add_argument('--dry-run', action='store_true', default=True)
        parser.add_argument('--no-dry-run', action='store_false', dest='dry_run')
        parser.add_argument('--max-km', type=float, default=None)
        parser.add_argument('--download-images', action='store_true')
        parser.add_argument('--report', help='Path for the needs-review CSV report.')

    def handle(self, *args, **options):
        campus = self._campus_coordinates()
        max_km = options['max_km']
        if max_km is None:
            max_km = settings.RENTAL_DISCOVERY_RADIUS_KM
        if not math.isfinite(max_km) or max_km <= 0:
            raise CommandError('--max-km must be a positive finite number.')

        csv_path = Path(options['file'])
        if not csv_path.is_file():
            raise CommandError(f'CSV file not found: {csv_path}')

        try:
            with csv_path.open('r', encoding='utf-8-sig', newline='') as csv_file:
                reader = csv.DictReader(csv_file)
                missing_columns = [column for column in REQUIRED_COLUMNS if column not in (reader.fieldnames or [])]
                if missing_columns:
                    raise CommandError(f'CSV is missing columns: {", ".join(missing_columns)}')
                rows = list(reader)
        except (OSError, UnicodeError, csv.Error) as exc:
            raise CommandError(f'Could not read CSV: {exc}') from exc

        totals = {'created': 0, 'updated': 0, 'skipped': 0, 'needs_review': 0}
        review_rows = []
        for row_number, row in enumerate(rows, start=2):
            try:
                listing, image_payloads = self._validate_row(
                    row, campus, max_km, options['download_images']
                )
            except _SkippedRow as exc:
                totals['skipped'] += 1
                self.stderr.write(f'Row {row_number}: skipped: {exc}')
                continue
            except ValueError as exc:
                totals['needs_review'] += 1
                self.stderr.write(f'Row {row_number}: needs_review: {exc}')
                review_rows.append({**row, '_errors': str(exc)})
                continue

            existing = self._find_existing(listing)
            result = 'updated' if existing else 'created'
            if options['dry_run']:
                totals[result] += 1
                self.stdout.write(f'Row {row_number}: valid; would be {result}.')
                continue

            try:
                self._save_listing(listing, image_payloads, existing)
                totals[result] += 1
                cache.delete('catalog_v1')
            except Exception as exc:
                totals['needs_review'] += 1
                self.stderr.write(f'Row {row_number}: needs_review: import failed: {exc}')
                review_rows.append({**row, '_errors': f'import failed: {exc}'})

        report_path = Path(options['report']) if options['report'] else csv_path.with_name('needs_review.csv')
        self._write_report(report_path, review_rows)
        mode = 'Dry run' if options['dry_run'] else 'Import'
        self.stdout.write(
            f'{mode} summary: created={totals["created"]}, updated={totals["updated"]}, '
            f'skipped={totals["skipped"]}, needs_review={totals["needs_review"]}. '
            f'Review report: {report_path}'
        )

    def _campus_coordinates(self):
        try:
            latitude = float(settings.CAMPUS_LATITUDE)
            longitude = float(settings.CAMPUS_LONGITUDE)
        except (TypeError, ValueError):
            raise CommandError(
                'Set CAMPUS_LATITUDE and CAMPUS_LONGITUDE from the official Google Places API '
                'before importing rental listings.'
            )
        if not (-90 <= latitude <= 90 and -180 <= longitude <= 180):
            raise CommandError('Campus coordinates are outside valid latitude/longitude ranges.')
        return latitude, longitude

    def _validate_row(self, row, campus, max_km, download_images):
        cleaned = {key: (value or '').strip() for key, value in row.items() if key is not None}
        name = cleaned.get('name', '')
        category = cleaned.get('category', '')
        county_name = cleaned.get('county', '')
        address = cleaned.get('address', '')
        landmark = cleaned.get('landmark', '')
        if not name or not category or not county_name:
            raise ValueError('name, category, and county are required.')
        if len(name) > 255 or len(category) > 50 or len(county_name) > 100:
            raise ValueError('name, category, or county exceeds the supported field length.')
        if not (address or landmark):
            raise ValueError('address or landmark is required.')
        if len(address or landmark) > 255 or len(landmark) > 255:
            raise ValueError('address or landmark exceeds 255 characters.')
        if not cleaned.get('source'):
            raise ValueError('source is required.')
        if len(cleaned['source']) > 255:
            raise ValueError('source exceeds 255 characters.')
        if cleaned.get('consent_confirmed', '').casefold() != 'yes':
            raise ValueError('consent_confirmed must be yes.')

        contact_phone = cleaned.get('phone', '')
        contact_whatsapp = cleaned.get('whatsapp', '')
        if not contact_phone and not contact_whatsapp:
            raise ValueError('a landlord, caretaker, or agent phone/WhatsApp contact is required.')
        for phone in (contact_phone, contact_whatsapp):
            if phone and (not re.fullmatch(r'[+0-9() .-]+', phone) or not 7 <= len(re.sub(r'\D', '', phone)) <= 15):
                raise ValueError('phone and WhatsApp values must contain 7 to 15 digits.')
            if len(phone) > 32:
                raise ValueError('phone and WhatsApp values must not exceed 32 characters.')

        try:
            latitude = float(cleaned['latitude'])
            longitude = float(cleaned['longitude'])
        except (KeyError, ValueError):
            raise ValueError('latitude and longitude must be numeric.')
        if not (math.isfinite(latitude) and math.isfinite(longitude)):
            raise ValueError('latitude and longitude must be finite numbers.')
        if not (-90 <= latitude <= 90 and -180 <= longitude <= 180):
            raise ValueError('coordinates are outside valid latitude/longitude ranges.')
        if distance_km(latitude, longitude, *campus) > max_km:
            raise _SkippedRow(f'listing is farther than {max_km:g} km from the University of Embu.')

        try:
            price = Decimal(cleaned['price_kes'])
            total_units = int(cleaned['total_units'])
            available_units = int(cleaned['available_units'])
        except (KeyError, ValueError, InvalidOperation):
            raise ValueError('price_kes, total_units, and available_units must be valid numbers.')
        if not price.is_finite() or price <= 0:
            raise ValueError('price_kes must be a positive finite amount.')
        if price > Decimal('99999999.99') or price != price.quantize(Decimal('0.01')):
            raise ValueError('price_kes must fit the supported maximum and use at most two decimal places.')
        if total_units < 1 or available_units < 0 or available_units > total_units:
            raise ValueError('total_units must be positive and available_units must be between zero and total_units.')

        try:
            verified_on = date.fromisoformat(cleaned['verified_on'])
        except (KeyError, ValueError):
            raise ValueError('verified_on must be a valid ISO date (YYYY-MM-DD).')
        if verified_on > date.today():
            raise ValueError('verified_on cannot be in the future.')

        image_urls = [url.strip() for url in cleaned.get('image_urls', '').split('|') if url.strip()]
        if not image_urls:
            raise ValueError('at least one real property image URL is required.')
        if len(image_urls) > MAX_IMAGES_PER_LISTING:
            raise ValueError(f'no more than {MAX_IMAGES_PER_LISTING} images are allowed per listing.')
        if any(len(url) > 500 for url in image_urls):
            raise ValueError('image URLs must not exceed 500 characters.')

        image_payloads = []
        for url in image_urls:
            try:
                content, content_type = fetch_image(url)
            except ValueError as exc:
                raise ValueError(f'{url}: {exc}') from exc
            image_payloads.append((url, content, content_type if download_images else None))

        source_url = cleaned.get('source_url', '')
        if source_url:
            parsed_source = urlparse(source_url)
            if (
                parsed_source.scheme not in ('http', 'https')
                or not parsed_source.netloc
                or len(source_url) > 500
            ):
                raise ValueError('source_url must be a valid HTTP(S) URL.')
        amenities = [item.strip() for item in cleaned.get('amenities', '').split('|') if item.strip()]
        return {
            'name': name,
            'category_name': category,
            'county_name': county_name,
            'address': address or landmark,
            'landmark': landmark,
            'latitude': latitude,
            'longitude': longitude,
            'price': price,
            'total_units': total_units,
            'available_units': available_units,
            'contact_phone': contact_phone,
            'contact_whatsapp': contact_whatsapp,
            'amenities': amenities,
            'source': cleaned['source'],
            'source_url': source_url,
            'verified_on': verified_on,
        }, image_payloads

    def _find_existing(self, listing):
        latitude = listing['latitude']
        longitude = listing['longitude']
        candidates = FactHouse.objects.select_related('location').filter(
            location__latitude__gte=latitude - 0.000005,
            location__latitude__lte=latitude + 0.000005,
            location__longitude__gte=longitude - 0.000005,
            location__longitude__lte=longitude + 0.000005,
        )
        target_name = _normalized_name(listing['name'])
        return next(
            (
                house for house in candidates
                if _normalized_name(house.name) == target_name
                and round(house.location.latitude, 5) == round(latitude, 5)
                and round(house.location.longitude, 5) == round(longitude, 5)
            ),
            None,
        )

    def _save_listing(self, listing, image_payloads, existing):
        if existing and existing.bookings.exists() and (
            existing.total_units != listing['total_units']
            or existing.available_units != listing['available_units']
        ):
            raise ValueError('unit counts cannot be changed by import while bookings exist.')
        stored_names = []
        try:
            with transaction.atomic():
                county = County.objects.filter(name__iexact=listing['county_name']).first()
                if county is None:
                    county, _ = County.objects.get_or_create(name=listing['county_name'])

                category = DimensionCategory.objects.filter(name__iexact=listing['category_name']).first()
                if category is None:
                    category, _ = DimensionCategory.objects.get_or_create(name=listing['category_name'])

                location, _ = DimensionLocation.objects.get_or_create(
                    address=listing['address'],
                    latitude=listing['latitude'],
                    longitude=listing['longitude'],
                    defaults={
                        'county': county,
                        'landmark': listing['landmark'],
                        'amenities': listing['amenities'],
                    },
                )
                location.county = county
                location.landmark = listing['landmark']
                location.amenities = listing['amenities']
                location.save()

                verified_at = timezone.make_aware(datetime.combine(listing['verified_on'], time.min))
                values = {
                    'name': listing['name'],
                    'category': category,
                    'location': location,
                    'price': listing['price'],
                    'available_units': listing['available_units'],
                    'total_units': listing['total_units'],
                    'contact_phone': listing['contact_phone'],
                    'contact_whatsapp': listing['contact_whatsapp'],
                    'source': listing['source'],
                    'source_url': listing['source_url'],
                    'verified_at': verified_at,
                    'is_verified': True,
                    'consent_confirmed': True,
                    'status': FactHouse.STATUS_PUBLISHED,
                }
                action = 'house_updated' if existing else 'house_created'
                if existing:
                    for field, value in values.items():
                        setattr(existing, field, value)
                    house = existing
                    house.save()
                else:
                    house = FactHouse.objects.create(**values)

                for index, (url, content, content_type) in enumerate(image_payloads):
                    image = HouseImage.objects.filter(house=house, image=url).first()
                    if image is None:
                        image = HouseImage(house=house, image=url)
                    if content_type and not image.image_file:
                        extension = {
                            'image/jpeg': 'jpg',
                            'image/png': 'png',
                            'image/webp': 'webp',
                            'image/gif': 'gif',
                        }[content_type]
                        filename = f'house_{house.pk}_{index + 1}.{extension}'
                        image.image_file.save(filename, ContentFile(content), save=False)
                        stored_names.append(image.image_file.name)
                    image.save()

                BookingAudit.objects.create(
                    action=action,
                    details=f'Imported rental listing {house.pk}: {house.name}',
                )
        except Exception:
            for name in stored_names:
                default_storage.delete(name)
            raise

    def _write_report(self, report_path, rows):
        report_path.parent.mkdir(parents=True, exist_ok=True)
        with report_path.open('w', encoding='utf-8', newline='') as report_file:
            writer = csv.DictWriter(
                report_file,
                fieldnames=[*REQUIRED_COLUMNS, '_errors'],
                extrasaction='ignore',
            )
            writer.writeheader()
            for row in rows:
                writer.writerow(row)


class _SkippedRow(ValueError):
    pass
