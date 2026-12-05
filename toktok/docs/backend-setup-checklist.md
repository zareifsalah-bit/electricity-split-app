# Toktok backend deployment checklist

This document is the hand-off checklist for connecting the Flutter app to a real Supabase project. No project credentials are committed to this repository.

## 1. Create the Supabase project

- Create a dedicated Supabase project for Toktok (do not reuse a personal or unrelated project).
- Select a region appropriate for Egypt and expected users.
- Keep the project owner account protected with MFA.
- Record the Project URL and the publishable/anon client key for the Flutter app.
- Never place the `service_role` key in the Android app, GitHub source, screenshots, or client-side dashboard code.

## 2. Apply the database schema

Apply these files in order using the Supabase SQL Editor or reviewed migrations:

1. `toktok/backend/schema.sql`
2. `toktok/supabase/migrations/202612040001_security_and_ride_functions.sql`
3. `toktok/supabase/migrations/202612050001_dispatch_and_trip_lifecycle.sql`
4. `toktok/supabase/migrations/202612050002_admin_operations.sql`
5. `toktok/supabase/migrations/202612050003_profile_completion.sql`
6. `toktok/supabase/migrations/202612050004_admin_audit_read.sql`
7. `toktok/supabase/migrations/202612050005_driver_location_freshness.sql`

Review the SQL against the target project before applying it. The migration is source code in GitHub; it has not been applied to a live database by this repository workflow.

## 3. Configure phone authentication

- Enable Phone authentication in Supabase Auth.
- Connect an SMS provider that can reliably deliver Egyptian numbers (+20).
- Configure the provider credentials in Supabase's server-side Auth settings only.
- Set OTP expiry, resend cooldown, and attempt limits to production-appropriate values.
- Test delivery with Egyptian mobile networks before opening registration to the public.
- Do not use fixed test OTPs or disable verification in production.

## 4. Configure the Flutter client

The Android client may only receive:
- Supabase project URL.
- Supabase publishable/anon key.

Provide them at build time through the app's supported configuration mechanism. Do not commit credentials. The service-role key belongs only in a trusted server environment.

## 5. Configure operating data

Before accepting rides, an administrator must:
- Create and activate the service areas for Tela and each approved nearby village.
- Add the directional fare for each supported pickup/destination pair.
- Verify each fare in Egyptian pounds.
- Confirm that inactive or missing routes cannot be quoted.
- Create the first administrator through a controlled, audited process; never expose admin self-registration.

No fare has been invented or seeded by this project.

## 6. Validate before pilot launch

- Verify customer phone OTP registration and sign-in.
- Verify driver application, document review, and admin approval.
- Confirm an unapproved driver cannot go online or receive rides.
- Confirm a customer sees the server-calculated fare before confirming.
- Confirm ride assignment and state transitions are enforced server-side.
- Test location permissions, background location behavior, and battery impact on supported Android versions.
- Test SMS delivery, weak network behavior, duplicate taps, cancellation, and app restarts.
- Publish a privacy policy and obtain legal review of local transport, driver, and tuk-tuk operating requirements before commercial operation.

## Current deployment status

- Flutter UI and debug APK build: available.
- Database schema and security migration: committed to GitHub, not deployed.
- Supabase project: not connected.
- SMS provider and real OTP: not configured.
- Live GPS, driver dispatch, and production fares: not active.
- Production signing, Play Store release, and legal launch review: pending.
