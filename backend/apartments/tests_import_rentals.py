import csv
import tempfile
from datetime import date
from decimal import Decimal
from pathlib import Path
from unittest.mock import patch

from django.core.management import call_command
from django.test import TestCase, override_settings

from apartments.models import BookingAudit, FactHouse


@override_settings(CAMPUS_LATITUDE='-0.5', CAMPUS_LONGITUDE='37.45', RENTAL_DISCOVERY_RADIUS_KM=7)
class ImportRentalsCommandTests(TestCase):
    def setUp(self):
        self.temp_dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp_dir.cleanup)
        self.csv_path = Path(self.temp_dir.name) / 'rentals.csv'
        self.row = {
            'name': 'Test Rental',
            'category': 'Bedsitter',
            'county': 'Embu',
            'address': 'Test Road, Embu',
            'landmark': 'Near test landmark',
            'latitude': '-0.5',
            'longitude': '37.45',
            'price_kes': '8500',
            'total_units': '4',
            'available_units': '2',
            'phone': '+254712345678',
            'whatsapp': '',
            'image_urls': 'https://images.example.test/rental.jpg',
            'amenities': 'Water|Electricity',
            'source': 'Owner visit',
            'source_url': 'https://example.test/listing',
            'verified_on': date.today().isoformat(),
            'consent_confirmed': 'yes',
        }

    def write_csv(self, row=None):
        with self.csv_path.open('w', encoding='utf-8', newline='') as csv_file:
            writer = csv.DictWriter(csv_file, fieldnames=self.row.keys())
            writer.writeheader()
            writer.writerow(row or self.row)
        return str(self.csv_path)

    @patch('apartments.management.commands.import_rentals.fetch_image', return_value=(b'image-bytes', 'image/jpeg'))
    def test_imports_valid_row(self, fetch_image):
        self.write_csv()

        call_command('import_rentals', '--file', str(self.csv_path), '--no-dry-run')

        house = FactHouse.objects.get(name='Test Rental')
        self.assertEqual(house.price, Decimal('8500.00'))
        self.assertTrue(house.is_verified)
        self.assertTrue(house.consent_confirmed)
        self.assertEqual(house.status, FactHouse.STATUS_PUBLISHED)
        self.assertEqual(house.images.count(), 1)
        self.assertEqual(BookingAudit.objects.filter(action='house_created').count(), 1)
        fetch_image.assert_called_once()

    @patch('apartments.management.commands.import_rentals.fetch_image')
    def test_missing_image_goes_to_needs_review(self, fetch_image):
        row = {**self.row, 'image_urls': ''}
        self.write_csv(row)

        call_command('import_rentals', '--file', str(self.csv_path))

        self.assertFalse(FactHouse.objects.exists())
        report = Path(self.temp_dir.name) / 'needs_review.csv'
        self.assertIn('image URL', report.read_text(encoding='utf-8'))
        fetch_image.assert_not_called()

    @patch('apartments.management.commands.import_rentals.fetch_image')
    def test_missing_contact_goes_to_needs_review(self, fetch_image):
        row = {**self.row, 'phone': '', 'whatsapp': ''}
        self.write_csv(row)

        call_command('import_rentals', '--file', str(self.csv_path))

        self.assertFalse(FactHouse.objects.exists())
        report = Path(self.temp_dir.name) / 'needs_review.csv'
        self.assertIn('contact is required', report.read_text(encoding='utf-8'))
        fetch_image.assert_not_called()

    @patch('apartments.management.commands.import_rentals.fetch_image', return_value=(b'image-bytes', 'image/jpeg'))
    def test_rerun_updates_matching_listing_without_duplicate(self, fetch_image):
        self.write_csv()
        call_command('import_rentals', '--file', str(self.csv_path), '--no-dry-run')
        updated_row = {**self.row, 'name': '  TEST   RENTAL ', 'price_kes': '9000'}
        self.write_csv(updated_row)

        call_command('import_rentals', '--file', str(self.csv_path), '--no-dry-run')

        self.assertEqual(FactHouse.objects.count(), 1)
        house = FactHouse.objects.get()
        self.assertEqual(house.price, Decimal('9000.00'))
        self.assertEqual(house.images.count(), 1)
        self.assertEqual(BookingAudit.objects.filter(action='house_updated').count(), 1)

    @patch('apartments.management.commands.import_rentals.fetch_image')
    def test_out_of_radius_row_is_skipped(self, fetch_image):
        row = {**self.row, 'latitude': '0', 'longitude': '0'}
        self.write_csv(row)

        call_command('import_rentals', '--file', str(self.csv_path), '--max-km', '1')

        self.assertFalse(FactHouse.objects.exists())
        fetch_image.assert_not_called()

    @patch('apartments.management.commands.import_rentals.fetch_image')
    def test_bad_coordinates_go_to_needs_review(self, fetch_image):
        row = {**self.row, 'latitude': '91'}
        self.write_csv(row)

        call_command('import_rentals', '--file', str(self.csv_path))

        self.assertFalse(FactHouse.objects.exists())
        self.assertIn('outside valid', (Path(self.temp_dir.name) / 'needs_review.csv').read_text(encoding='utf-8'))
        fetch_image.assert_not_called()

    @patch('apartments.management.commands.import_rentals.fetch_image', return_value=(b'image-bytes', 'image/jpeg'))
    def test_dry_run_does_not_write(self, fetch_image):
        self.write_csv()

        call_command('import_rentals', '--file', str(self.csv_path), '--dry-run')

        self.assertFalse(FactHouse.objects.exists())
        self.assertFalse(BookingAudit.objects.exists())
        fetch_image.assert_called_once()
