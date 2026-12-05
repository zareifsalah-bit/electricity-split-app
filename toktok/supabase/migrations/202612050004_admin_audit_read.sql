-- Allow administrators to inspect the audit trail; all writes remain server-side.
grant select on public.admin_audit_logs to authenticated;

create policy admin_audit_logs_read_admin
on public.admin_audit_logs
for select
to authenticated
using (public.is_active_admin());
