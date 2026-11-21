# Implementation Plan

## 1. Guiding Principles

- Ship end-to-end vertical slices first (one feature complete from backend to frontend).
- Keep the API versioned (`/api/v1/`).
- Maintain test coverage on backend business logic.
- Use environment variables for secrets and build-time defines for frontend.

## 2. Phase Map

### Phase 0 — Foundation (Completed / In Progress)
- [x] Django + DRF project setup
- [x] Docker / docker-compose basics
- [x] Auth (register, login, JWT, password reset)
- [x] Accounts app models and tests

### Phase 1 — Core Catalog
- [ ] Counties, categories, locations seed data
- [ ] FactHouse model and migrations
- [ ] House CRUD endpoints
- [ ] Search/filter endpoints
- [ ] Admin dashboard with stats
- [ ] Flutter catalog screens (hierarchical browse)
- [ ] Search screen
- [ ] Property details screen

### Phase 2 — Media & Favorites
- [ ] HouseImage model and multipart upload
- [ ] FavoriteHouse endpoint
- [ ] Flutter favorites screen and toggling logic

### Phase 3 — Bookings
- [ ] Booking model and migrations
- [ ] Booking creation endpoint with validation
- [ ] Admin booking manage endpoint (confirm/cancel)
- [ ] BookingAudit model and endpoint
- [ ] Flutter booking request flow
- [ ] My Bookings screen
- [ ] Push notification triggers

### Phase 4 — Real-time & Messaging
- [ ] Channels WebSocket consumers (houses, messages)
- [ ] Token auth middleware for WS scope
- [ ] Message model
- [ ] In-app messaging screens
- [ ] Flutter Notification service setup

### Phase 5 — Map & Polish
- [ ] Location fields and mapping
- [ ] Map screen with pins
- [ ] Loading states, shimmer, empty states
- [ ] Error handling and retry UX

### Phase 6 — Production Hardening
- [ ] PostgreSQL-only data migration
- [ ] Redis channel layer
- [ ] Nginx static/media
- [ ] S3 media storage opt-in
- [ ] Sentry integration
- [ ] End-to-end test review

## 3. Task Breakdown (Example: Property Details)

| Step | Description | Type |
|------|-------------|------|
| 3.1 | Add `HouseImage` serializer and endpoint | Backend |
| 3.2 | Update `FactHouse` serializer to include images | Backend |
| 3.3 | Add `FavoriteHouse` create/destroy endpoint | Backend |
| 3.4 | Add tests for house detail, images, favorites | Backend |
| 3.5 | Build `PropertyDetailsScreen` in Flutter | Frontend |
| 3.6 | Integrate favorites toggle with `HouseBloc` | Frontend |
| 3.7 | Verify search links to detail screens | Frontend |

## 4. Milestones

| Milestone | Deliverable |
|-----------|-------------|
| M1 | Alpha build: browse catalog, view details, register/login. |
| M2 | Beta build: bookings + admin approval flow + notifications. |
| M3 | Gamma build: messaging + map + favorites polish. |
| M4 | Release candidate: production config, Redis, S3, monitoring. |

## 5. Risk & Mitigation

| Risk | Impact | Mitigation |
|------|--------|------------|
| WebSocket token auth complexity | Medium | Reuse DRF auth logic in middleware; keep consumers small. |
| Geo data accuracy | Medium | Use Kenyan county boundaries from reliable sources; geocoding fallback. |
| Image hosting costs | Low | Local storage for dev; S3 with lifecycle rules for prod. |
| Sliding token expiry UX | Low | Refresh on app foreground using Flutter lifecycle. |
