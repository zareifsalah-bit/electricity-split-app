# FORERA | فوريرا

A fresh order-delivery platform foundation. This project is isolated under `forera/` and does not alter the Electricity Split or TokTok projects.

## Product surfaces
- Customer mobile app (Flutter)
- Courier mobile app (Flutter)
- Merchant portal
- Operations/admin dashboard
- Backend API + PostgreSQL

## MVP sequence
1. Brand and customer home / category browsing
2. Cart, address and checkout
3. Merchant order acceptance and preparation
4. Courier assignment, pickup and delivery
5. Admin operations, service zones and pricing
6. Payments, refunds, reporting and audit

## Proposed stack
- Flutter (Android first; iOS-ready)
- Supabase Auth + PostgreSQL + private Storage + Realtime
- Edge Functions for trusted server-side workflows
- Maps provider abstraction (key configured privately)

## Safety and privacy
Never commit service-role keys, SMS credentials, payment secrets, or customer personal documents. Configure secrets through GitHub Actions/Supabase secure settings. Use least-privilege RLS and private buckets.

## Brand direction
FORERA / فوريرا — warm orange accent, deep ink, off-white surfaces; modern, clean, Arabic RTL first.

## Status
Foundation branch only. No live Supabase project, payment provider, SMS provider, or production deployment is connected yet.
