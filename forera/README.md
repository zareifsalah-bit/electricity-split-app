# FORERA | فوريرا

Request-based errands and delivery: the customer writes what they need in free text; an available courier accepts, purchases or collects it, and delivers it. This is not a product-catalog marketplace.

## MVP roles
- Customer: submit a lawful request, set destination and spending cap, follow progress, review receipt and final breakdown.
- Courier: view nearby open requests, accept one, buy/collect, upload receipt, deliver and confirm.
- Admin/support: approve couriers, moderate prohibited requests, set service fees/zones, resolve disputes and audit activity.

## Suggested stack
- Flutter Android-first, Arabic RTL
- Supabase Auth, PostgreSQL, private Storage, Realtime
- Edge Functions/RPC for request creation, assignment, price/fee calculation and state transitions

## Cost clarity
Show merchandise spend separately from the service/delivery fee. Use a customer-authorized purchase cap, receipt evidence, and a clear approval flow if the basket exceeds the cap. Never let the client app authoritatively set final totals.

## Safety
Reject illegal, restricted, age-controlled, dangerous, or otherwise prohibited goods. Keep courier identity documents private; require admin review. Never commit service-role keys or credentials.

## Status
Foundation branch only; no Supabase project, payment rails, maps, OTP, or production deployment connected. Prototype screens are not yet live ordering.