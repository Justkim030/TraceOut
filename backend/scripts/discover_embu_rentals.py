import argparse
import csv
import json
import sys
from urllib.error import HTTPError, URLError
from urllib.parse import urlencode
from urllib.request import urlopen


FIELDS = (
    'name', 'category', 'county', 'address', 'landmark', 'latitude', 'longitude',
    'price_kes', 'total_units', 'available_units', 'phone', 'whatsapp',
    'image_urls', 'amenities', 'source', 'source_url', 'verified_on',
    'consent_confirmed',
)


def get_json(url):
    try:
        with urlopen(url, timeout=20) as response:
            return json.loads(response.read().decode('utf-8'))
    except (HTTPError, URLError, TimeoutError, OSError, json.JSONDecodeError) as exc:
        raise RuntimeError(f'Places proxy request failed: {exc}') from exc


def discover(api_base, radius_km):
    root = api_base.rstrip('/')
    autocomplete = get_json(
        f'{root}/houses/proxy/places/autocomplete?'
        f'{urlencode({"input": "University of Embu"})}'
    )
    predictions = autocomplete.get('predictions', [])
    if not predictions:
        raise RuntimeError('Places API did not return a University of Embu candidate.')

    details = get_json(
        f'{root}/houses/proxy/places/details?'
        f'{urlencode({"place_id": predictions[0]["place_id"]})}'
    )
    campus = details.get('result', {}).get('geometry', {}).get('location')
    if not campus or 'lat' not in campus or 'lng' not in campus:
        raise RuntimeError('Places API response did not include campus coordinates.')

    campus_location = f'{campus["lat"]},{campus["lng"]}'
    places = get_json(
        f'{root}/houses/proxy/places/nearby?'
        f'{urlencode({"location": campus_location, "radius": int(radius_km * 1000), "type": "lodging"})}'
    )
    if places.get('status') not in ('OK', 'ZERO_RESULTS'):
        raise RuntimeError(f'Places API discovery failed: {places.get("status", "unknown status")}')
    return campus, places.get('results', [])


def main():
    parser = argparse.ArgumentParser(
        description='Export Places API candidates for human verification; this script never writes to the database.'
    )
    parser.add_argument('--api-base', required=True, help='StayNest API base URL, e.g. http://localhost:8000/api/v1')
    parser.add_argument('--output', required=True, help='Candidate CSV output path.')
    parser.add_argument('--radius-km', type=float, default=7)
    args = parser.parse_args()
    if not 0 < args.radius_km <= 50:
        parser.error('--radius-km must be greater than 0 and no more than 50.')

    try:
        campus, candidates = discover(args.api_base, args.radius_km)
        with open(args.output, 'w', encoding='utf-8', newline='') as csv_file:
            writer = csv.DictWriter(csv_file, fieldnames=FIELDS)
            writer.writeheader()
            for candidate in candidates:
                coordinates = candidate.get('geometry', {}).get('location', {})
                place_id = candidate.get('place_id', '')
                writer.writerow({
                    'name': candidate.get('name', ''),
                    'address': candidate.get('vicinity', ''),
                    'latitude': coordinates.get('lat', ''),
                    'longitude': coordinates.get('lng', ''),
                    'source': 'Google Places API',
                    'source_url': (
                        f'https://www.google.com/maps/search/?api=1&query_place_id={place_id}'
                        if place_id else ''
                    ),
                    'consent_confirmed': 'no',
                })
        print(f'University of Embu coordinates: {campus["lat"]},{campus["lng"]}')
        print(f'Wrote {len(candidates)} unverified candidates to {args.output}.')
    except (RuntimeError, OSError, KeyError) as exc:
        print(str(exc), file=sys.stderr)
        return 1
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
