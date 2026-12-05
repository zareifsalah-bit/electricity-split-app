# Registration and authentication flow

## Product rule
Toktok is one Android application with two role-specific experiences: customer and driver. A person selects a role at onboarding; the backend remains the authority for the account role and driver approval status.

## Shared phone authentication
1. Choose customer or driver.
2. Enter an Egyptian mobile number in international format (+20).
3. Request a one-time password from the configured authentication provider.
4. Verify the OTP server-side. Never accept a client-side-only or hard-coded OTP.
5. Create or load the authenticated profile.
6. Route the user according to the verified role stored in the backend.

## Customer onboarding
- Required: phone number and display name.
- Optional profile details can be completed later.
- Customer can request a ride only after authentication and after pickup/destination are inside an enabled service area.

## Driver onboarding
- Required: phone number, full name, and vehicle information.
- Driver submits required identity and vehicle documents for review.
- New drivers remain pending until an administrator approves them.
- Only approved drivers can switch to online and receive ride requests.
- Rejected or suspended drivers cannot receive requests; the app must show the review status and next action.

## Security requirements
- OTP verification, session issuance, role authorization, and driver approval are enforced by the backend.
- Do not store OTP values in the app or database in plaintext.
- Apply resend cooldowns and attempt limits.
- Admin actions and driver approval decisions are audit logged.
- A user cannot change their role by editing local app state or API payloads.
- Never expose service-role keys or admin credentials in the mobile app.

## External configuration required before live registration
- A deployed authentication/backend project.
- An SMS/phone-auth provider configured for Egyptian numbers (+20), including sender/template approval where required.
- Production environment secrets stored in GitHub Actions/repository environment or backend secret manager, never committed to source control.
- Privacy policy and user consent text appropriate to the production service.

## Current implementation status
The Flutter client now contains the Supabase OTP request/verification flow, profile completion RPC, and driver application RPC. The flow becomes operational only when a real Supabase project is supplied at build time, Phone Auth and an Egyptian SMS provider are configured, and all migrations are applied. Driver document capture/upload and the connected admin review UI are still pending. No live OTP or production session has been verified yet.
