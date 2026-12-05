# Flutter backend integration

The app now contains a Supabase client bootstrap and a repository for the server-authoritative ride lifecycle.

## Build configuration

Pass only the Supabase project URL and publishable/anon client key at build time:

```bash
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_OR_ANON_KEY
```

These are client configuration values, not service-role secrets. Never embed a Supabase service-role/secret key in the Android app or commit it to Git.

## Implemented repository calls

- Phone OTP request and verification using Supabase Auth.
- Server-calculated route quote through `quote_ride`.
- Ride creation through `request_ride`; the client never submits a fare.
- Driver availability and location updates.
- Approved online driver request feed.
- Atomic ride acceptance and validated trip state transitions.
- Customer rating of a completed ride.
- Realtime ride row stream (requires Realtime enabled for `public.rides` and participant RLS).

## Deployment sequence

1. Create a Supabase project owned by the product operator.
2. Apply `backend/schema.sql` in the SQL editor.
3. Apply migrations in filename order under `supabase/migrations/`.
4. Enable Phone Auth and configure an SMS provider with its credentials in Supabase Auth settings.
5. Configure Data API exposure and Realtime for the required tables, keeping RLS enabled.
6. Seed service areas and admin-managed fare routes before accepting customer requests.
7. Configure the app build with the project URL and publishable/anon key.
8. Test OTP, customer ride request, driver approval, dispatch, cancellation, completion, rating, and cross-account data isolation on real devices.

The app deliberately does not fall back to fake authentication, sample fares, or fabricated GPS when backend configuration is missing.
