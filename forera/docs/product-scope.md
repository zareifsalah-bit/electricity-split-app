# FORERA MVP scope

## Roles
- Customer
- Merchant operator
- Courier
- Support agent
- Admin

## Customer flow
Phone OTP → profile → saved delivery address → browse categories/merchants → product options → cart → checkout/payment method → order status timeline → rating/support.

## Merchant flow
Verified merchant onboarding → branches/hours/catalog/stock → incoming order → accept/reject with reason → preparation state → handoff to courier → settlement reports.

## Courier flow
Identity and vehicle verification → admin approval → online/offline → offer assignment → navigation → pickup confirmation → delivery confirmation (OTP/PIN) → earnings ledger.

## Admin flow
Review merchant/courier applications → service areas and delivery pricing → monitor orders → assign/reassign courier → refunds/cancellations → settlements → audit log.

## MVP non-negotiables
- Server-authoritative price calculation; client cannot set totals.
- Order snapshots preserve item name/price at purchase.
- Role-based RLS and private uploads.
- State transitions validated server-side.
- Idempotency for checkout and payment callbacks.
- Explicit cancellation/refund policy.
- Do not store card data; use licensed payment gateway tokenization.
- Consent, retention, deletion and incident procedures for personal data.

## Launch geography
Pilot area must be selected by owner before enabling live delivery. Do not assume the prior TokTok pilot geography applies to FORERA.
