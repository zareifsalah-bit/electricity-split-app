# Toktok operations dashboard

The dashboard is a static RTL page backed by Supabase Auth and the protected RPCs in the SQL migrations.

## Open locally

Serve this directory with any static HTTP server (do not open the HTML through a file URL if the browser blocks ES module imports). The page loads the Supabase JavaScript client from esm.sh.

## First administrator

1. Create the first administrator identity through the Supabase Auth dashboard using a controlled company email.
2. Verify the identity and note its Auth user UUID.
3. In the Supabase SQL Editor, run the following once after checking the UUID:

```sql
update public.profiles
   set role = 'admin', status = 'active'
 where id = 'REPLACE-WITH-VERIFIED-AUTH-USER-UUID';
```

Do not expose an admin self-registration path. Keep the project owner account protected with MFA.

## Sign in

Enter the Supabase project URL, publishable/anon key, and administrator email/password in the dashboard. The page checks that the signed-in profile has both `role = admin` and `status = active`.

The dashboard can:
- Review and approve/reject driver applications.
- Create service areas.
- Create/update directional fare routes.
- View recent rides and the administrator audit trail.
- View driver, pending-approval, and online-driver counts.

All writes use server-side SECURITY DEFINER RPCs with an active-admin check and audit logging. The dashboard must never receive a service-role/secret key.

## Current limitations

- This is a browser-based static admin interface; it is not yet deployed to a production HTTPS host.
- Driver identity/vehicle document upload and preview are not yet implemented.
- Live refresh is manual; realtime admin notifications are pending.
- The dashboard requires the migrations to be applied and the first administrator to be provisioned securely.
