# FORERA MVP — request-based errands

## Product definition
Customer describes a lawful item or errand in their own words. A courier accepts, purchases or collects it, and delivers it. There is no merchant catalog/storefront in MVP.

## Customer flow
1. Sign in and provide required name/phone.
2. Describe request freely; optional photo and preferred shop/source.
3. Set destination and an optional maximum authorized spend.
4. Review service/delivery fee separately from estimated goods cost.
5. Submit; see courier acceptance and status timeline.
6. Review receipt, actual purchase cost, fee and total; confirm delivery/report issue.

## Courier flow
1. Identity/phone verification and admin approval before going online.
2. See nearby open requests with enough detail to decide, while protecting customer address until accepted.
3. Accept atomically (one courier per request).
4. Update state: accepted → purchasing/collecting → picked_up → on_the_way → delivered.
5. Upload receipt to private storage and enter actual spend; no finalization above authorized cap without customer approval.

## Admin/support
Review courier applications; define service zones and fee rules; moderate prohibited requests; monitor assignment/state transitions; handle cancellations, receipts, disputes and audit logs.

## Money model (recommended)
Display goods estimate/cap and service fee distinctly. Customer authorizes a maximum goods spend. Courier uploads receipt; actual goods amount is reconciled. If actual spend exceeds cap, require explicit customer approval before purchase. Define cash/card custody and courier reimbursement before pilot; do not imply payment settlement is implemented yet.

## Trust & safety
- Prohibit illegal, dangerous, restricted, age-controlled, prescription-only and other locally prohibited items; provide report/review flow.
- Keep identity docs and receipts in private buckets with narrow access.
- Never expose full drop-off address to unassigned couriers.
- Server-side validate assignment, role, status transitions, fee, spend cap and totals.
- Use idempotent request creation and event audit trail.
- Client cannot elevate role, approve courier, set fee, or mutate trusted status.

## Out of MVP
Merchant portal/catalog, product stock integrations, automated card settlement, multi-stop batching, subscriptions.
