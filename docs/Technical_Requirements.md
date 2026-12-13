# Technical Requirements

## 1. System overview

StayNest is a responsive, installable web application backed by a Django REST API. The website works in desktop and mobile browsers; the supported mobile experience is the PWA, not an Android/iOS APK.

- **Backend:** Django 6, Django REST Framework, SimpleJWT, Django Channels.
- **Web app:** React, TypeScript, Vite, React Router, Leaflet/OpenStreetMap, and `vite-plugin-pwa`.
- **Infrastructure:** Docker Compose with PostgreSQL, Redis, ASGI, and Nginx.

## 2. Functional requirements

| ID | Requirement | Status |
|---|---|---|
| F-01 | User registration and JWT login | Implemented |
| F-02 | Password reset request and confirmation in the web app | Implemented |
| F-03 | Account deletion | Implemented |
| F-04 | County/category/property browsing | Implemented |
| F-05 | Property details and image gallery | Implemented |
| F-06 | Search and sort by name, location, and price | Implemented |
| F-07 | Authenticated favorite create/read/delete | Implemented |
| F-08 | Booking request and status tracking | Implemented |
| F-09 | Admin booking approval and cancellation | Implemented |
| F-10 | Admin listing and booking dashboard | Implemented |
| F-11 | Authenticated renter/landlord-to-admin messaging | Implemented |
| F-12 | User-scoped in-app notifications | Implemented |
| F-13 | Browser notifications for booking and message events | Supported when notification permission is granted |
| F-14 | Property map with location markers | Implemented with OpenStreetMap |
| F-15 | House and conversation WebSocket updates with presence | Implemented |
| F-16 | Listing create/read/update/delete, multipart images, and admin publishing | Implemented |

## 3. Non-functional requirements

| ID | Requirement | Implementation |
|---|---|---|
| NF-01 | Versioned API | All application APIs use `/api/v1/`. |
| NF-02 | JWT lifetime | 30-minute access tokens and 7-day refresh tokens; refresh is automatic. |
| NF-03 | Per-user real-time updates | Authenticated message sockets are scoped to a renter/admin conversation; presence is limited to that conversation. |
| NF-04 | Restricted production CORS | Same-origin production deployment; configure explicit origins when serving the API separately. |
| NF-05 | Static/media serving | Nginx serves the PWA and collected Django static files; media is proxied to Django storage. |
| NF-06 | Logging and error tracking | Structured application logging and optional Sentry via environment configuration. |
| NF-07 | Backend business test coverage | Django tests cover accounts, listing, booking, uploads, messaging, and user-scoped features. |
| NF-08 | Configurable API endpoint | Set `VITE_API_BASE_URL` when building the web app; same-origin `/api/v1` is the default. |
| NF-09 | Installable web experience | Web manifest, app icons, generated service worker, offline app shell, responsive layouts, and mobile-browser support. |
| NF-10 | No APK release requirement | CI and production deployment build the web PWA; Flutter/mobile artifacts are not built or published. |

## 4. Backend requirements

- Python 3.12; dependencies are pinned in `backend/requirements.txt` and `backend/requirements-prod.txt`.
- SQLite for local development; PostgreSQL for production using `DATABASE_URL`.
- Django REST Framework, SimpleJWT, Channels/Daphne, Redis-backed channels/cache in production.
- Validate uploaded image content and size server-side; never trust browser MIME declarations.
- Keep secrets in environment files or a secret manager; never commit `.env`, private keys, or credentials.
- Use HTTPS at the public edge in production. Configure allowed hosts, secure headers, CORS, backups, and monitoring.

## 5. Web app requirements

- React + TypeScript SPA, built with Vite and served by Nginx.
- Responsive layouts support installable PWA use in modern desktop and mobile browsers; no native app build is required.
- REST requests use Bearer JWT and refresh on expiry. Tokens stay in tab-scoped session storage; production must use HTTPS.
- Browser push permissions are opt-in. API responses and authenticated content are not cached by the service worker.
- Maps use OpenStreetMap tiles and do not require a Google browser API key.
- Configure `VITE_API_BASE_URL` and, when needed, `VITE_WS_BASE_URL` at build time.

## 6. Security requirements

- JWTs and WebSocket authentication are used only over HTTPS/WSS in production.
- WebSocket credentials use the `staynest` subprotocol rather than query strings.
- Admin actions are protected by backend role checks; hiding UI controls is not authorization.
- User-owned bookings, favorites, notifications, and messages are filtered server-side.
- Image uploads are content-checked and capped at 5 MB each.
- Property contact details are withheld from anonymous API responses by default.
