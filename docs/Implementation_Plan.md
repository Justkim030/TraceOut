# Implementation Plan — Web PWA migration

## Goal

Replace the Flutter mobile-client release path with one responsive React web app that can be used in a browser or installed as a PWA. Keep Django as the API and preserve the existing mobile-browser experience. Do not build or publish APKs.

## Delivery phases

### Phase 0 — Baseline and safety
- [x] Preserve existing local work outside the migration branch.
- [x] Keep the Django API versioned at `/api/v1/`.
- [x] Use environment variables for secrets and build-time web configuration.
- [x] Require a deployment-provided PostgreSQL password; do not ship a default Compose credential.
- [x] Add test-only local credentials through a command that generates a random password.

### Phase 1 — Responsive web foundation
- [x] React/TypeScript/Vite application and route guards.
- [x] Responsive navigation, listing search, categories, details, and map.
- [x] Installable PWA manifest, icons, app-shell caching, and update registration.
- [x] API client with JWT refresh and surfaced validation errors.

### Phase 2 — User and property flows
- [x] Registration, login, password reset request, profile update, and account deletion.
- [x] Favorite create/read/delete.
- [x] Booking request, renter status view, and cancellation.
- [x] Landlord listing create/read/update/delete, including image uploads.
- [x] Admin listing verification/publishing and booking approval/cancellation.

### Phase 3 — Notifications and realtime
- [x] User-scoped notifications and read state.
- [x] Message API and responsive inbox.
- [x] JWT-authenticated conversation WebSockets and presence.
- [x] Browser notification permission and event handling.

### Phase 4 — Production web delivery
- [x] Nginx serves the SPA and proxies REST, WebSocket, admin, and media traffic.
- [x] Docker Compose serves the PWA without exposing the backend port publicly.
- [x] CI tests and builds the web app; remove Flutter/APK build steps.
- [x] Document local setup, secrets handling, deployment, and smoke-test accounts.

### Phase 5 — Verification
- [x] Backend tests, migration checks, TypeScript build, frontend tests, and dependency audit.
- [x] Confirm no local env files, databases, or generated test credentials are tracked.
- [ ] Complete GitHub pull request and review before merge.

## Acceptance criteria

- Users can register/sign in, browse/filter properties, view details/map, save favorites, request/cancel bookings, update profile, and delete their account.
- Landlords can manage their own listings; admins can manage listings, verify/publish only after confirming permission, and approve/cancel bookings.
- Messages and notifications remain scoped to the signed-in user; WebSocket requests are authenticated and conversation-scoped.
- The PWA builds, installs on supported browsers, and caches only its static app shell and property images (never authenticated API responses).
- CI runs backend tests and migration checks, PWA tests/build, dependency audits, and container builds; it does not produce mobile packages.
- No development or production secrets are committed.

## Local test accounts

Run `python manage.py create_demo_users` with `DJANGO_DEBUG=True`. It creates a renter and an admin with newly generated, one-time passwords and prints the credentials. The command refuses to run with debug disabled; do not reuse these credentials outside local testing.
