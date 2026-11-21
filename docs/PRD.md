# Product Requirements Document (PRD)

## 1. Executive Summary

StayNest is a mobile-first apartment and house rental booking platform focused on the Kenyan market. It bridges the gap between property owners/staff and renters by providing a digital catalog, booking management, real-time messaging, and administrative tools. The platform supports hierarchical property browsing (County → Category → House), map-based discovery, favorites, and in-app notifications.

## 2. Problem Statement

- Renters struggle to find verified, available housing with transparent pricing across Kenyan counties.
- Property managers lack efficient digital tools to manage listings, approve bookings, and communicate with tenants.
- Current solutions are fragmented (e.g., classifieds, social media) with no unified booking lifecycle or real-time communication.

## 3. Target Audience

| Persona | Description |
|---------|-------------|
| **Renter** | Individuals looking for apartments/houses; browse, search, save favorites, request bookings, message admins, manage profile. |
| **Property Admin / Staff** | Manages listings, approves/rejects bookings, responds to messages, views dashboard stats, uploads images. |
| **Super Admin** *(implicit)* | Full platform access; can manage all data, see all users, bookings, and activities. |

## 4. User Needs

- Browse catalog through hierarchy (County → Category → Houses).
- Search by location/name.
- View property details with multiple images.
- Save favorites for later.
- Submit booking requests and track status.
- Chat with property admin in real-time.
- Receive in-app and local push notifications.
- Reset password and delete account.
- View properties on a map.

## 5. Business Goals

- Launch an MVP with core browsing, booking, and messaging flows.
- Achieve reliable local deployment with巡检 (PostgreSQL + Redis + Nginx).
- Establish scalable architecture (DRF + Channels + Flutter) ready for future features (payments, reviews, AI recommendations).

## 6. Scope (MVP)

### In Scope
- User registration, login, JWT auth, password reset, account deletion.
- Hierarchical catalog browsing and search.
- Property detail with image carousel.
- Favorites.
- Booking request, confirmation, and cancellation by admin.
- Admin dashboard with stats and booking management.
- In-app messaging (user ↔ admin).
- WebSocket real-time updates for houses, messages, and presence.
- Push notifications (local) for booking status changes and messages.
- Map view with property markers.
- County-based geodata (Kenya).

### Out of Scope (Post-MVP)
- Online payments / M-Pesa integration
- Property reviews / ratings
- Advanced search filters (price range, amenities)
- Multi-language support (English/Swahili i18n)
- Guest checkout
- Social login

## 7. Success Metrics

- Core flows reachable via mobile app (browse → book → approve).
- API response times under acceptable thresholds (DRF).
- WebSocket messages delivered reliably.
- 90%+ of critical backend paths covered by tests.

## 8. Assumptions & Constraints

- Kenyan counties are used as the primary geographic filter.
- Pricing is in Kenyan Shillings (KES).
- Initial deployment targets local network and VPS with Docker Compose.
- SQLite is acceptable for local development; PostgreSQL required for production.
