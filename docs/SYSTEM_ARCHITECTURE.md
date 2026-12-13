# StayNest system architecture

## Overview

StayNest is a responsive React PWA backed by a Django REST/Channels service. The same browser application runs on desktop and mobile; installing the PWA is the mobile experience. Native Android/iOS builds are not part of this project’s release or CI path.

```text
Desktop/mobile browser or installed PWA
        │ HTTPS, /api/v1 and WSS /ws
        ▼
Nginx SPA + static/media + API/WebSocket proxy
        │
        ├── React / TypeScript / Vite PWA
        └── Django / DRF / Channels (Daphne)
                    ├── PostgreSQL or local SQLite
                    ├── Redis (optional production cache, tasks, channels)
                    ├── configured media storage (local or S3)
                    └── Google Places proxy / email provider
```

## Implemented capabilities

| Area | Behavior |
|---|---|
| Authentication | Registration, login, JWT refresh/blacklist, password-reset request and account deletion. |
| Profile and roles | Authenticated profile GET/PATCH; renter, landlord, and admin roles. Backend authorization is authoritative. |
| Rental listings | Verified/publication metadata, landlord ownership, amenities, location, contact privacy, and file/URL images. |
| Listing permissions | Landlords manage their own listings; admins manage all and can publish only after confirming listing permission. |
| Search and discovery | County/category catalog, filters, free-text search, ordering, and indexed geo search. |
| Bookings | Booking requests and renter cancellation; admin confirmation/cancellation through the shared inventory transition service. |
| Favorites and notifications | Authenticated, user-scoped API access. |
| Admin dashboard | Listing totals, pending bookings, confirmed revenue, and booking management. |
| Messaging | Renter/landlord-to-admin messaging, scoped inbox/thread API, read state, real-time message updates, and per-conversation presence. |
| Installable PWA | App manifest/icons, service-worker update, offline app shell, responsive desktop/mobile layouts. Authenticated API responses are never cached. |
| Maps | OpenStreetMap/Leaflet property markers; no browser Google API key required. |
| Email | Email dispatch sends synchronously by default or queues through Celery when enabled. |

Payments, reviews, public search engine indexing, and Firebase/APNs push services remain out of scope. Browser notifications require an explicit user permission and an open app session for booking/message activity; they are not background push notifications.

## Identity, access, and privacy

The Django user table has a one-to-one profile with renter, landlord, or admin role. Registration defaults to renter. Admin access checks are enforced on the API. Querysets scope landlord listings and user-owned bookings, favorites, notifications, and messages. Message WebSockets validate JWTs from the `staynest` subprotocol and only permit a renter/landlord-to-admin conversation. Use HTTPS/WSS in production.

Listing contacts are hidden from anonymous responses by default. Real rental contact details/images require advertising permission and consent. The `seed_demo_data` command creates fake listings only when `DJANGO_DEBUG=True`.

## Runtime configuration

Use `.env.example` for Compose database credentials, `backend/.env.example` for backend environment variables, and `webapp/.env.example` for web build settings. Set separate strong production-only database passwords and Django keys; never use the examples as deployment credentials. Key web settings:

| Variable | Purpose |
|---|---|
| `VITE_API_BASE_URL` | API prefix, same-origin `/api/v1` by default. |
| `VITE_WS_BASE_URL` | Optional WebSocket origin; same-origin is the default. |

Backend secrets stay in environment variables or a secret manager. Never commit `.env`, databases, generated demo credentials, or deployment keys. Production configuration requires valid Django secrets, PostgreSQL, HTTPS, allowed hosts, backups, and appropriate storage/monitoring settings.

## Local quality checks

```powershell
python backend\manage.py test --no-input
python backend\manage.py makemigrations --check --dry-run
Set-Location webapp
npm ci
npm audit --audit-level=moderate
npm test
npm run build
```

## Deployment

Production Compose runs Postgres, Redis, the ASGI backend, Celery worker, and an Nginx container that serves the SPA and proxies REST, admin, media, and WebSocket traffic. Terminate TLS at a trusted reverse proxy/load balancer; forward secure headers and set production Django host/security/CORS settings. The Docker and CI release path builds a web container, not a mobile APK.
