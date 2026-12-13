# User Journey Flow

## 1. Overview

These journeys describe the end-to-end paths for the primary personas in StayNest.

## 2. Personas

- **Renter**: Tenants searching for apartments/houses.
- **Property Admin**: Manages listings and responds to booking requests.

## 3. Key Journeys

### 3.1 Renter — Browse & Book a Property

| Step | Action | Screen | Notes |
|------|--------|--------|-------|
| 1 | Open app → Splash | Splash | Brief loading. |
| 2 | Sign in / Register | Login / Register | JWT obtained; tokens saved to secure storage. |
| 3 | Dashboard Home | Dashboard (Home tab) | Shows featured/available houses horizontal scroll. |
| 4 | Browse by category | Catalog (by County → Category) | Hierarchical navigation. |
| 5 | Tap a house | Property Details | Image carousel, price (KES), description, availability. |
| 6 | Save to favorites | Property Details | Heart icon toggles `FavoriteHouse`. |
| 7 | Request booking | Booking Request form | Select dates; backend validates overlap and capacity. |
| 8 | Notification | Notifications list / push | Receives confirmation of booking request sent. |
| 9 | Track status | My Bookings | Status shown: Pending → Confirmed / Cancelled. |
| 10 | Chat with admin | Messages | Real-time WebSocket if connected; HTTP fallback otherwise. |

### 3.2 Renter — Search & Map Discovery

| Step | Action | Screen | Notes |
|------|--------|--------|-------|
| 1 | Navigate to Search | Search | Focuses on search bar. |
| 2 | Enter query | Search | Filters by name or county. |
| 3 | Switch to Map tab | Map | Google Maps shows property pins. |
| 4 | Tap a pin | Property Details | Quick preview or direct details. |

### 3.3 Renter — Manage Profile

| Step | Action | Screen | Notes |
|------|--------|--------|-------|
| 1 | Open Profile | Profile | Displays user info and settings. |
| 2 | Request password reset | Forgot Password | Email-based reset flow. |
| 3 | Delete account | Profile → Account Deletion | Confirmation dialog; account removed. |

### 3.4 Property Admin — Manage Listings

| Step | Action | Screen | Notes |
|------|--------|--------|-------|
| 1 | Sign in | Login | Same auth flow. |
| 2 | Navigate to Admin Dashboard | Admin Dashboard | Shows stats cards (houses, bookings, users, favorites). |
| 3 | Create house | Admin Add Listing | Multipart form with images. |
| 4 | View recent activities | Admin Recent Activities | List of latest actions. |
| 5 | Manage bookings | Admin Bookings list | Approve or cancel with filters. |
| 6 | View user messages | Messages | Real-time chat. |

### 3.5 Property Admin — Confirm Booking

| Step | Action | Screen | Notes |
|------|--------|--------|-------|
| 1 | Receive booking request | Notifications / Admin Bookings | Status: Pending. |
| 2 | Review details | Booking Detail | House, renter, dates, status. |
| 3 | Confirm or cancel | Booking Detail | Updates status; triggers notifications. |
| 4 | Renter receives push / in-app notification | Notifications list / push | Status change. |

## 4. Error & Edge Flows

- **Network offline**: API requests fail with a visible error; the PWA can still load its cached app shell and previously cached property images.
- **Invalid credentials**: Login form returns 401; error message shown.
- **Booking overlap**: Backend returns validation error; frontend shows toast.
- **Image upload failure**: Multipart upload returns 4xx/5xx; retry or fallback.
- **WebSocket disconnect**: Reconnect logic; fallback to HTTP polling or manual refresh where needed.

## 5. Notification Flows

| Trigger | Channel |
|---------|---------|
| Booking status change | In-app + local push |
| New message | In-app + local push |
| Booking request created | In-app admin notification |
