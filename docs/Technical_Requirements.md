# Technical Requirements Document

## 1. System Overview

A hybrid mobile + backend platform comprising:

- **Backend**: Django 6.0.5 REST API served via ASGI (Daphne), with Django REST Framework and Django Channels for WebSocket support.
- **Frontend**: Flutter app targeting Android/iOS, using Bloc for state management.
- **Infrastructure**: Docker Compose (prod) with Postgres 15, Redis 7, Nginx; optional S3 for media.

## 2. Functional Requirements

| ID | Requirement | Owner |
|----|-------------|-------|
| F-01 | User registration / login with JWT | Backend |
| F-02 | Password reset flow | Backend |
| F-03 | Account deletion | Backend |
| F-04 | Hierarchical catalog: County → Category → House | Backend + Frontend |
| F-05 | Property details with image gallery | Backend + Frontend |
| F-06 | Search by name/county | Backend |
| F-07 | Favorites (save / unsave) | Backend + Frontend |
| F-08 | Booking request creation and status tracking | Backend + Frontend |
| F-09 | Admin booking approval / cancellation | Backend + Frontend |
| F-10 | Admin dashboard stats (total houses, bookings, users, recent activities, favorites) | Backend + Frontend |
| F-11 | Real-time messaging between users and admins | Backend + Frontend |
| F-12 | In-app notifications | Backend + Frontend |
| F-13 | Local push notifications for bookings and messages | Frontend |
| F-14 | Map view of properties | Frontend |
| F-15 | WebSocket real-time updates (houses, messages, presence) | Backend + Frontend |
| F-16 | Admin CRUD for listings (create/edit/delete) with multipart images | Backend + Frontend |

## 3. Non-Functional Requirements

| ID | Requirement |
|----|-------------|
| NF-01 | API must be versioned (`/api/v1/`). |
| NF-02 | JWT access tokens expire in 30 minutes; refresh tokens in 7 days. |
| NF-03 | WebSocket layer supports per-user channeling and presence. |
| NF-04 | CORS must be restricted to configured origins in production. |
| NF-05 | Static/media assets served via Nginx in production. |
| NF-06 | Logging and error tracking (e.g., Sentry) available. |
| NF-07 | Backend test coverage for apartments and accounts apps. |
| NF-08 | Flutter build must support build-time API base URL override. |

## 4. Backend Technical Requirements

- **Language**: Python 3.11
- **Framework**: Django 6.0.5, DRF 3.17.1
- **API**: Versioned REST endpoints via DRF routers.
- **Auth**: SimpleJWT + DRF TokenAuthentication; custom middleware for WebSocket token auth.
- **Real-time**: Django Channels 4.3.2 over Daphne; in-memory channel layer locally, Redis in production.
- **Database**: SQLite3 (local), PostgreSQL 15 (prod) via `dj_database_url`.
- **Media**: Local file storage (local); S3 (prod via env).
- **Filtering**: django-filter.
- **CORS**: django-cors-headers.
- **Testing**: pytest / Django test runner.
- **Deployment**: Dockerfile builds Python 3.11 image; docker-compose.prod.yml.

## 5. Frontend Technical Requirements

- **Framework**: Flutter (Dart ^3.11.4).
- **State Management**: flutter_bloc (AuthBloc, HouseBloc, CatalogBloc).
- **Networking**: HTTP client with Bearer JWT auth; WebSocket via `web_socket_channel`.
- **Local Storage**: flutter_secure_storage for tokens.
- **Notifications**: flutter_local_notifications.
- **Map/Geo**: google_maps_flutter + geocoding.
- **Images**: cached_network_image, image_picker, carousel_slider.
- **Build**: API base URL passed via `--dart-define API_BASE_URL`.

## 6. Security Requirements

- JWT tokens transmitted over HTTPS only in production.
- Sensitive credentials stored in env variables or Docker secrets.
- File uploads validated for size and content type.
- Admin endpoints protected by DRF permissions (`IsAdminUser`).
- User data exposure limited via serializers (serializerMethodFields, nested relationships).
- Account deletion performs soft/hard cleanup of user data.

## 7. Data Requirements

- Kenyan counties as a seeded reference dataset.
- Properties tied to counties and categories.
- Availability tracked per house (`available_units`) with booking overlap validation.
- Activity audit trail for admin actions (`BookingAudit`).

## 8. Third-party Dependencies

| Component | Dependency |
|-----------|-----------|
| Auth | djangorestframework-simplejwt |
| Async | channels, daphne |
| DB | dj_database_url |
| Filters | django-filter |
| CORS | django-cors-headers |
| Storage (opt) | django-storages + boto3 |
| Monitoring (opt) | sentry-sdk |
| Flutter HTTP | http |
| Flutter State | flutter_bloc |
| Flutter WS | web_socket_channel |
| Flutter Maps | google_maps_flutter, geocoding |
| Flutter Notifications | flutter_local_notifications |
| Flutter Security | flutter_secure_storage |
| Flutter Images | cached_network_image, carousel_slider, image_picker |

## 9. Constraints

- Mobile-first experience; no web app required for MVP.
- Offline support is out of scope for MVP.
- Payments integration deferred to post-MVP.
