# StayNest UI/UX brief

## Product direction

StayNest is a responsive rental web application and installable PWA. Desktop and mobile browsers use the same React application. Mobile experience must not depend on Android/iOS APK distribution.

## Users and primary journeys

- **Renter:** browse/search → inspect photos/details/map → save a favorite → request a viewing → track/cancel a booking → message the property team.
- **Landlord:** sign in → create/edit/delete own listing and upload images → follow inquiries.
- **Admin:** review listings → verify permission and publish → monitor bookings → approve/cancel requests → respond to messages.

## Interaction requirements

- Keep navigation and main actions available with keyboard, touch, and accessible focus states.
- Reflow property cards, forms, account screens, tables, messages, and map to small screens without horizontal page overflow.
- Show loading, empty, validation, and server-error feedback near affected content.
- Preserve useful location, price, availability, and booking status on small screens.
- Ask for browser notification permission only after a user action; notifications are optional.
- Offer a saved-home action and booking dates prominently on property detail.
- Indicate draft/published/hidden and pending/confirmed/cancelled states with text as well as color.
- Confirm destructive account/listing actions and display API errors.

## Visual system

- Forest green conveys trust and is reserved for primary actions and navigation.
- Warm neutrals, cream, and restrained gold make the catalog feel welcoming.
- Use clear typography hierarchy, generous spacing, readable contrast, and content-first responsive grids.
- Respect `prefers-reduced-motion`; do not rely on animation or color alone.

## Acceptance

Validate flows on mobile-sized and desktop viewports in browser; install the PWA on supported browsers. Authentication, API permissions, and listing ownership are always enforced server-side.
