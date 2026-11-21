# UI/UX Brief

## 1. Brand & Positioning

StayNest is a modern, trustworthy rental platform for Kenyan renters. The experience should feel **simple, local, and reliable**. Visual style leans toward clean property photography, ample whitespace, and bold accents for CTAs.

## 2. Design Principles

- **Clarity over density**: Show essential info first (price, location, image).
- **Consistency**: Use shared components for cards, buttons, and forms.
- **Accessibility**: Adequate contrast ratios, tap targets ≥ 48dp, legible type sizes.
- **Offline resilience**: Clearly surface connectivity states; enable retry actions.

## 3. Color Palette (Proposed)

| Role | Color | Usage |
|------|-------|-------|
| Primary | `#1B6B5A` (deep green) | CTAs, active states, headers. |
| Secondary | `#E8F5E9` (light green tint) | Cards, backgrounds. |
| Accent | `#FF7043` | Notifications, badges, alerts. |
| Neutral | `#FFFFFF`, `#F5F5F5`, `#212121` | Surfaces and text. |

## 4. Typography

- **Headings**: Bold, tight line-height (e.g., 1.2).
- **Body**: Regular, comfortable line-height (e.g., 1.5).
- **Prices**: Tabular numerals for alignment.

## 5. Core Screens

| Screen | Purpose | Key Components |
|--------|---------|----------------|
| **Splash** | Loading / initial check | Logo, status indicator. |
| **Login / Register** | Auth entry | Form fields, validation, toggle link. |
| **Dashboard Home** | Discover properties | Horizontal house cards, promo banners. |
| **Catalog** | Browse hierarchy | County list, category grid, house cards. |
| **Property Details** | Detailed view | Image carousel, price, description, contact/favorite/book buttons. |
| **Search** | Find properties | Search bar, recent searches, suggestions. |
| **Favorites** | Saved listings | Grid/list of favorite houses. |
| **My Bookings** | Track reservations | Status badges (Pending/Confirmed/Cancelled), timeline. |
| **Messages** | Chat with admin | Message bubbles, timestamp, read receipts. |
| **Admin Dashboard** | Management overview | Stats cards, quick actions, recent activities. |
| **Admin Bookings** | Manage requests | List with approve/cancel actions. |
| **Profile** | Account management | Avatar, settings cards (password reset, delete). |
| **Map** | Geo discovery | Markers, info windows, bottom sheet. |

## 6. Navigation Pattern

- **Bottom Navigation Bar**: Home, Map, Messages, Profile.
- **Stack Navigation**: Catalog → Details, Search → Details.
- **Admin Tabs**: Dashboard, Houses, Bookings, Messages.

## 7. Component Patterns

| Pattern | Description |
|---------|-------------|
| **House Card** | Image, title, county, price, availability badge. |
| **Status Pill** | Rounded pill with text: Pending (amber), Confirmed (green), Cancelled (red). |
| **Loading Shimmer** | Used during image/content fetches. |
| **Empty State** | Illustration + primary CTA when list is empty. |
| **Toast / Snackbar** | Success, error, and validation feedback. |

## 8. Flutter Architecture Alignment

- `Bloc` maps to user intents; `Repository` handles data sources.
- Screens consume state via `BlocBuilder`.
- Shared widgets in `core/widgets/` for house cards, status pills, etc.
- Theme data centralized in `core/theme/`.

## 9. Accessibility & Localization Notes

- Support dynamic type scaling where feasible.
- Use Semantics widgets for screen readers.
- Date/time formatting uses `intl` package with Kenyan locale defaults.
- Currency formatted with KES symbol and locale rules.

## 10. Future Enhancements (Post-MVP)

- Property photo upload and edit flows for admins.
- Rating and review components.
- Push-rich notification center with actions.
- Dark mode support.
- Swipe actions in lists (e.g., swipe to cancel/delete).
