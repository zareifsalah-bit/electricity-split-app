# Backend security baseline (before production)

The SQL schema is a data-model starting point, not a production-ready public API. Do not connect the mobile app directly to unrestricted database tables.

## Identity and roles
- Use the authentication provider's immutable user UUID as `profiles.id` (for Supabase, reference `auth.users(id)`).
- Create profiles only from a trusted auth trigger or server endpoint after phone verification.
- Never allow a client to set or change `role`, `status`, or driver approval fields.
- Admin roles are granted only through a trusted operator process, never signup metadata.
- Keep driver approval separate from phone verification.

## Row-level authorization
Enable row-level security on every user-facing table before exposing any API:
- `profiles`: a user may read their own profile; only approved profile fields may be edited.
- `drivers`: a driver may read their own application/status; approval and suspension are admin-only.
- `rides`: customers may read their own rides; drivers may read only rides assigned to them or eligible dispatch offers. Clients must not directly change fare, driver assignment, or ride status.
- `ride_events`: visible only to the ride's customer, assigned driver, and authorized admins; writes are server-side.
- `ratings`: only the customer on a completed ride may submit one rating for that ride.
- `service_areas` and `fare_routes`: public read access only for active records; all writes are admin-only.
- `admin_audit_logs`: no direct client access; writes are server-side and append-only.

## Server-side ride operations
Implement authenticated server functions for:
1. Quote: resolve pickup and destination to active service areas and return the active admin-set fare.
2. Request: revalidate the quote, save a fare snapshot, and create the ride atomically.
3. Dispatch: offer only to approved, active, online drivers within the configured service boundary.
4. Accept: atomically assign one driver; competing accept attempts must fail safely.
5. State transitions: validate each transition on the server and append an immutable ride event.
6. Complete/cancel: enforce allowed transitions and cancellation rules.

Never trust a fare, role, driver status, location ownership, or ride status supplied by a mobile client.

## Secrets and operations
- Keep database service-role keys, SMS provider credentials, and admin secrets out of Flutter assets and source control.
- Store secrets in the backend secret manager and GitHub Actions environment only when a build step truly needs them.
- Rate-limit OTP requests, verification attempts, ride creation, and dispatch actions.
- Log privileged actions without storing OTPs or unnecessary personal data.
- Back up the database and test restore before launch.

## Launch gate
Production launch is blocked until row-level policies, server-side ride functions, OTP delivery in Egypt, admin authentication, privacy/consent text, and end-to-end authorization tests are implemented and verified.
