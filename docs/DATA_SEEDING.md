# Rental data collection and import

Only add listings after an in-person visit, a call with the landlord/caretaker/agent, or a permitted public rental advertisement. Confirm consent to publish the contact and property photos, and record where and when each fact was verified. Never scrape Google Maps or social-media pages. The optional discovery script uses the server-side Google Places API proxy only to produce candidates; it never changes the database.

## 1. Configure the campus center

Set `GOOGLE_MAPS_API_KEY` on the Django server and obtain coordinates via the official Places API. Set `CAMPUS_LATITUDE` and `CAMPUS_LONGITUDE` to those verified coordinates, and set `RENTAL_DISCOVERY_RADIUS_KM=7` (or another intended radius). Do not put a server API key in the web app or a CSV.

## 2. Discover candidates (optional)

Start the backend, then run from the repository root:

```powershell
python backend\scripts\discover_embu_rentals.py --api-base http://127.0.0.1:8000/api/v1 --radius-km 7 --output backend\apartments\data\embu_candidates.csv
```

The output contains only candidate names, coordinates, a visible place address, and a map reference. It intentionally has no contact, image, price, category, unit count, verification date, or consent. `consent_confirmed` is `no`. A person must verify every candidate and complete the staging fields before import.

## 3. Verify and prepare the staging CSV

Copy the columns from `backend\apartments\data\embu_rentals_template.csv` exactly. For every row, verify the public property name, exact property coordinates on a map and during contact/visit, address or landmark, monthly KES price, category, total and available units, and a working phone/WhatsApp number. Add one or more property image URLs that you may lawfully use. Set `source`, optional `source_url`, `verified_on` as `YYYY-MM-DD`, and `consent_confirmed` to `yes` only after consent is confirmed. Use `|` between image URLs and amenities. Do not invent missing values; leave them blank for the needs-review report.

## 4. Validate before importing

Apply schema migrations first, then validate from the repository root:

```powershell
python backend\manage.py migrate
python backend\manage.py import_rentals --file backend\apartments\data\embu_rentals.csv --max-km 7 --dry-run
```

Dry-run is the default. The command checks required data, consent, coordinates/radius, phone format, dates, and image URL availability/type/size. It prints row errors and writes `needs_review.csv` beside the input (or use `--report`). It does not write listing rows in dry-run mode. Candidate-only rows are not importable until all required information is verified.

## 5. Import for real

After reviewing the report and confirming that its contacts/photos have permission to publish:

```powershell
python backend\manage.py import_rentals --file backend\apartments\data\embu_rentals.csv --max-km 7 --no-dry-run --download-images
```

`--download-images` stores checked image bytes through Django's configured default storage (local or S3). Without it, checked HTTPS image URLs are retained. The importer caps listings at eight images (5 MB each), matches repeat imports by normalized name and coordinates rounded to five decimal places, and writes an audit row per created/updated listing. It never writes booking records. Back up the database and storage before importing production data.

Contact values are private to authenticated API users by default (`CONTACT_DETAILS_AUTHENTICATED_ONLY=True`). Handle source files and generated reports as personal data under the Kenya Data Protection Act, 2019; restrict access and retain only as long as needed.

## Repository hygiene

`backend/db.sqlite3` and `backend/.env` are ignored by Git; do not force-add either. `DJANGO_SECRET_KEY` must be supplied through the environment and has no code fallback. If any credential was ever committed, rotate/revoke it first, then coordinate a history rewrite (for example with `git filter-repo`) and force-push with collaborators; removing a file in a later commit does not erase it from history.
