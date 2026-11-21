# StayNest system architecture

Status labels: **IMPLEMENTED** is present in the current code; **PLANNED** is not yet a shipped feature. This document describes the current repository, not a future target state.

## Overview

StayNest is a Flutter client backed by a Django 6 / Django REST Framework monolith. Django apps `accounts` and `apartments` share one relational database. SQLite is the local default; PostgreSQL is selected with `DATABASE_URL`. Django Channels exposes house-update events over ASGI. Redis-backed cache, channel layer, S3 media, Celery email dispatch, and Sentry are environment-configurable.

```text
Flutter ── HTTPS /api/v1 ──> Django + DRF ──> SQLite or PostgreSQL
                                  ├──> Redis (optional cache / Channels / Celery)
                                  ├──> configured media storage (local or S3)
                                  └──> Google Places proxy / email provider
```

## Implemented capabilities

| Area | Status and behavior |
|---|---|
| Authentication | **IMPLEMENTED** — registration, login, JWT refresh/blacklist, password reset and account deletion. Password policy is configured centrally; the minimum is eight characters. |
| User profile and roles | **IMPLEMENTED** — `/api/v1/users/me/` supports authenticated GET/PATCH. `Profile.role` is `renter`, `landlord`, or `admin`; legacy `is_staff` is retained for Django administration and compatibility. |
| Rental listings | **IMPLEMENTED** — listing contact/provenance, verification, publication status, owner, amenities, landmark, and optional stored images. Existing records migrate to draft/unverified. Public catalog returns published and verified listings only. |
| Listing permissions | **IMPLEMENTED** — landlords can manage only their own listings; admins retain administrative access. Contact fields are hidden from anonymous responses by default (`CONTACT_DETAILS_AUTHENTICATED_ONLY`). |
| Discovery/import | **IMPLEMENTED** — a human-reviewed Google Places candidate generator never writes to the database; `import_rentals` validates consent and required listing data, defaults to dry-run, reports incomplete rows, imports atomically per row, and is idempotent. No real listings are bundled. |
| Geo search | **IMPLEMENTED** — `?lat=&lng=&radius_km=` applies an indexed bounding box and portable Haversine distance sorting, compatible with SQLite and PostgreSQL. |
| Bookings | **IMPLEMENTED** — booking state/inventory changes use the shared service in `apartments/services/bookings.py`; audit and notification records accompany transitions. |
| Favorites and notifications | **IMPLEMENTED** — authenticated, user-scoped API access. |
| Catalog and search | **IMPLEMENTED** — counties, categories, locations, house listing filters and catalog cache invalidation. |
| API schema | **IMPLEMENTED** — drf-spectacular schema and Swagger UI are available from the API URL configuration. |
| Realtime | **PARTIALLY IMPLEMENTED** — Channels house-update server endpoint exists. Flutter no longer declares the unused WebSocket client dependency; the app currently relies on REST. |
| Email | **IMPLEMENTED** — email dispatch is non-blocking after transaction commit. It sends synchronously by default or queues through Celery when `BACKGROUND_TASKS_ENABLED=True`. |
| Chat, payments, reviews, server push | **PLANNED** — no active Message model/API/UI, payment integration, review system, or server FCM/APNs pipeline. |

## Identity, access, and privacy

The user table remains Django's configured user model. A one-to-one `accounts.Profile` stores the application role. Registration defaults to renter; administrative role changes belong to trusted staff. API querysets and object-level checks scope landlord listings and user-owned bookings, favorites, and notifications. Do not treat client-side role state as authorization.

Listing contacts are returned only to authenticated users by default. Change `CONTACT_DETAILS_AUTHENTICATED_ONLY` only after deciding the intended privacy policy. Rental contact details and images must have advertising permission/consent; imported rows require `consent_confirmed=yes`. See `docs/DATA_SEEDING.md` and the Kenya Data Protection Act, 2019.

## Listing data flow

1. Use the optional discovery script to resolve the university location through the configured official Places API proxy and write candidate names/coordinates for human review.
2. Independently verify the address, exact coordinates, category, price, unit counts, active landlord/caretaker contact, image rights, source, verification date, and consent.
3. Populate `backend/apartments/data/embu_rentals_template.csv` or a copy. Unknown or unverified required data belongs in the needs-review report, not a fabricated value.
4. Run `import_rentals` in its default dry-run mode. Review every row/report and resolve campus coordinates in environment settings.
5. Only then run with `--no-dry-run`. Images are downloaded only when requested, content-type and size checked, and saved using Django's configured storage backend.

Discovery only supplies candidates; Places data is not proof of rental availability, permission, contacts, prices, or images. Import never changes bookings.

## API and implementation boundaries

REST endpoints are versioned under `/api/v1/`; existing catalog and booking contracts remain. Important additions:

- `GET/PATCH /api/v1/users/me/`
- House geo search via `lat`, `lng`, and `radius_km` query parameters
- Google Places proxy endpoints for autocomplete, details, and nearby candidate discovery
- OpenAPI schema and Swagger UI endpoints in `config/urls.py`

The booking service centralizes inventory transitions invoked by the viewsets, admin, and model-signal reconciliation. Database migrations are Django-managed and intended for SQLite/PostgreSQL. Coordinate indexes accelerate radius prefiltering; exact Haversine distance and ordering remain application-side.

## Runtime configuration

Required secrets and service settings are environment-backed; use `backend/.env.example` as the key inventory. Important options:

| Setting | Purpose |
|---|---|
| `DJANGO_SECRET_KEY`, `DJANGO_DEBUG`, `DJANGO_ALLOWED_HOSTS` | Django security/runtime |
| `DATABASE_URL` | Optional PostgreSQL; SQLite is the development fallback |
| `CAMPUS_LATITUDE`, `CAMPUS_LONGITUDE`, `RENTAL_DISCOVERY_RADIUS_KM` | Import radius center and default (7 km) |
| `GOOGLE_MAPS_API_KEY` | Server-side Places proxy/discovery |
| `CONTACT_DETAILS_AUTHENTICATED_ONLY` | Contact-field visibility policy |
| `BACKGROUND_TASKS_ENABLED`, `CELERY_BROKER_URL` | Optional Celery email queue |
| `USE_S3` and `AWS_*` | Optional S3 media storage |
| `DRF_PAGE_SIZE`, `ADMINS`, `EMAIL_*` | API pagination, error recipients, email |

`backend/requirements.txt` pins Django/API dependencies. `requirements-prod.txt` pins production-only dependencies. Celery is BSD-3-Clause licensed and provides the optional queued email worker; drf-spectacular is BSD-3-Clause licensed and provides OpenAPI generation/UI. Production Compose config includes a Redis-backed worker. Do not commit `.env`, database files, or credentials.

The Flutter web map loader uses a placeholder in `frontend/web/index.html`; deployment must supply a separate browser-restricted Google Maps JavaScript API key. Never reuse the server-side Places key in browser code.

## Data model

Current entities, field constraints, relationships, and migration behavior are documented in [`Database_Schema.md`](Database_Schema.md). The unused `Message` table is removed by migration; chat is not currently implemented.

## Quality and operations

CI is configured for backend tests and migration checks, dependency auditing, Flutter analysis/tests/web build, and the container build. Suggested local checks:

```powershell
python backend\manage.py test --no-input
python backend\manage.py makemigrations --check --dry-run
Set-Location frontend
flutter analyze --no-pub
flutter test --no-pub
flutter build web
```

Database backups are operator-managed; validate restore procedures before production. Configure HTTPS, allowed hosts, CORS, secure cookies/headers, database backups, media access, email, and Redis availability in each deployment.

## Planned, not implemented

- Flutter WebSocket client or removal of the server endpoint after product decision.
- Chat, server push notifications, payments, reviews, PostGIS, rental-unit inventory, and data-retention automation.
- Operational dashboards/metrics and automated backup/restore drills.
