create or replace function public.admin_review_driver_documents(
 p_driver_id uuid, p_review_status text, p_note text default null
) returns void language plpgsql security definer set search_path=''
as $$
declare v_admin uuid:=auth.uid();
begin
 if v_admin is null or not public.is_active_admin() then raise exception 'Active administrator required'; end if;
 if p_review_status not in ('approved','rejected','pending') then raise exception 'Invalid document status'; end if;
 update public.driver_verification_documents
 set review_status=p_review_status,review_note=p_note,reviewed_by=v_admin,reviewed_at=now()
 where driver_id=p_driver_id;
 if not found then raise exception 'Driver documents not found'; end if;
 insert into public.admin_audit_logs(admin_id,action,entity_type,entity_id,after_data)
 values(v_admin,'driver_documents_review:'||p_review_status,'driver_documents',p_driver_id::text,
 jsonb_build_object('review_status',p_review_status,'note',p_note));
end; $$;
revoke execute on function public.admin_review_driver_documents(uuid,text,text) from public,anon;
grant execute on function public.admin_review_driver_documents(uuid,text,text) to authenticated;
