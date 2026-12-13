# StayNest database schema

Schema status labels: **IMPLEMENTED** means present in models/migrations; **PLANNED** means intentionally not in the current schema.

## Entities — IMPLEMENTED

| Entity | Fields and constraints |
|---|---|
| `County` | `id` BigAutoField; `name` CharField(100), unique. |
| `DimensionCategory` | `id`; `name` CharField(50), unique. |
| `DimensionLocation` | `id`; `address` CharField(255); nullable/blank `county` FK (`SET_NULL`); `landmark` CharField(255), blank; `amenities` JSONField, list default; `latitude` FloatField, [-90,90] validators and index; `longitude` FloatField, [-180,180] validators and index. |
| `FactHouse` | `id`; `name` CharField(255), default `Unnamed Property`; required category/location FKs (`CASCADE`); nullable `owner` user FK (`SET_NULL`); `price` Decimal(10,2), min 0; `available_units` and `total_units` IntegerFields, min 0; description; gas/water/electricity booleans; `contact_phone`, `contact_whatsapp` CharField(32), `contact_name` CharField(255); `source` CharField(255), `source_url` URLField(500); nullable `verified_at`; `is_verified` Boolean default false; `consent_confirmed` Boolean default false; `status` in draft/published/hidden, default draft and indexed; created/updated timestamps. |
| `HouseImage` | `id`; required house FK (`CASCADE`, related name `images`); optional `image` URLField(500); optional storage-backed `image_file` FileField (`house_images/`); uploaded timestamp. API `image` output prefers the storage URL and otherwise preserves the legacy URL. |
| `Booking` | `id`; nullable user FK (`SET_NULL`); house FK (`CASCADE`); indexed start/end dates; `num_occupants` IntegerField, min 1/default 1; optional move-in preference and notes; indexed status PENDING/CONFIRMED/CANCELLED; indexed created timestamp. |
| `FavoriteHouse` | `id`; user and house FKs (`CASCADE`); created timestamp; unique `(user, house)`. |
| `Notification` | `id`; user FK (`CASCADE`); title/message; indexed `is_read`; created timestamp. |
| `Message` | `id`; sender/recipient user FKs (`CASCADE`); content (max 4,000 chars); indexed `is_read` and created timestamp; ordered by creation time; indexes for conversation history and unread recipient messages. |
| `BookingAudit` | `id`; nullable booking FK (`CASCADE`); action; nullable actor FK (`SET_NULL`); details; created timestamp. Listing import events use this audit table with no booking reference. |
| `accounts.Profile` | `id`; one-to-one user FK (`CASCADE`); role renter/landlord/admin, default renter; optional phone. Existing users are backfilled during the profile migration. |

Model validators for price, counts, and coordinates are application-level validators, not SQL check constraints. Use serializers/services for cross-field and transition rules.

## Relationships — IMPLEMENTED

```text
County 1--* DimensionLocation 1--* FactHouse
DimensionCategory 1--* FactHouse
User 1--* FactHouse (nullable owner)
FactHouse 1--* HouseImage
User 1--* Booking *--1 FactHouse
User 1--* FavoriteHouse *--1 FactHouse
User 1--* Notification
User 1--* Message (sender)
User 1--* Message (recipient)
Booking 1--* BookingAudit (nullable booking reference)
User 1--1 Profile
```

Messages are scoped to authenticated renter/landlord-to-admin conversations by the API; WebSocket access is separately checked for each conversation.

## Migrations and data behavior

- Migrations are Django-managed and intended to work on SQLite and PostgreSQL.
- Rental metadata, profiles, and optional stored images are added by `apartments.0011` and `accounts.0001`; coordinate indexes are added by `apartments.0012`; active messages are added by `apartments.0013`.
- Existing listings receive safe defaults (`draft`, unverified, no consent). They are not public until verified and published. Importing verified data sets these fields explicitly.
- Media bytes use Django's configured default storage (local by default, S3 when `USE_S3=True`); existing URL-based images remain supported.
- The importer updates listings by normalized name plus coordinates rounded to five decimal places and never writes booking rows.

## Future schema work — PLANNED

PostGIS, rental-unit entities, reviews/payments, data-retention automation, and server push notifications are not current schema features. Geo filtering currently uses coordinate indexes and portable Haversine distance calculation in application code.
