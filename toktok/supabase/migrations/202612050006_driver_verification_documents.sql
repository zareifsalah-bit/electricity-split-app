-- Driver verification documents: private bucket, owner upload, admin-only review.
alter table public.profiles add column if not exists email text;
alter table public.profiles drop constraint if exists profiles_email_format;
alter table public.profiles add constraint profiles_email_format
  check (email is null or email ~* '^[A-Z0-9._%+-]+@[A-Z0-9.-]+\\.[A-Z]{2,}$');

drop function if exists public.complete_profile(text);
create or replace function public.complete_profile(p_full_name text, p_email text default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare v_user_id uuid := auth.uid();
begin
  if v_user_id is null then raise exception 'Authentication required'; end if;
  if nullif(trim(p_full_name), '') is null or length(trim(p_full_name)) > 120 then
    raise exception 'A valid full name is required';
  end if;
  if p_email is not null and (length(trim(p_email)) > 254 or trim(p_email) !~* '^[A-Z0-9._%+-]+@[A-Z0-9.-]+\\.[A-Z]{2,}$') then
    raise exception 'A valid email address is required';
  end if;
  update public.profiles set full_name=trim(p_full_name), email=nullif(trim(p_email),'')
   where id=v_user_id and status='active';
  if not found then raise exception 'Active profile not found'; end if;
end;
$$;
revoke execute on function public.complete_profile(text,text) from public, anon;
grant execute on function public.complete_profile(text,text) to authenticated;

create table if not exists public.driver_verification_documents (
  driver_id uuid primary key references public.profiles(id) on delete cascade,
  national_id_front_path text not null,
  national_id_back_path text not null,
  criminal_record_path text not null,
  phone_ownership_path text not null,
  review_status text not null default 'pending'
    check (review_status in ('pending','approved','rejected')),
  review_note text,
  reviewed_by uuid references public.profiles(id),
  reviewed_at timestamptz,
  submitted_at timestamptz not null default now()
);
alter table public.driver_verification_documents enable row level security;
revoke all on public.driver_verification_documents from anon, authenticated;
grant select, insert, update on public.driver_verification_documents to authenticated;
create policy driver_docs_owner_or_admin_read on public.driver_verification_documents
 for select to authenticated using (driver_id=auth.uid() or public.is_active_admin());
create policy driver_docs_owner_insert on public.driver_verification_documents
 for insert to authenticated with check (
   driver_id=auth.uid()
   and review_status='pending'
   and reviewed_by is null and reviewed_at is null
   and public.is_active_admin() is false
 );
create policy driver_docs_owner_update_pending on public.driver_verification_documents
 for update to authenticated using (driver_id=auth.uid() and review_status='pending')
 with check (driver_id=auth.uid() and review_status='pending' and reviewed_by is null and reviewed_at is null);

insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('driver-verification-documents','driver-verification-documents',false,10485760,
  array['image/jpeg','image/png','application/pdf'])
on conflict (id) do update set public=false,file_size_limit=10485760,
  allowed_mime_types=excluded.allowed_mime_types;

create policy driver_docs_storage_insert_owner on storage.objects
 for insert to authenticated with check (
   bucket_id='driver-verification-documents'
   and (storage.foldername(name))[1]=auth.uid()::text
 );
create policy driver_docs_storage_read_owner_admin on storage.objects
 for select to authenticated using (
   bucket_id='driver-verification-documents'
   and ((storage.foldername(name))[1]=auth.uid()::text or public.is_active_admin())
 );
create policy driver_docs_storage_update_owner on storage.objects
 for update to authenticated using (
   bucket_id='driver-verification-documents'
   and (storage.foldername(name))[1]=auth.uid()::text
 ) with check (
   bucket_id='driver-verification-documents'
   and (storage.foldername(name))[1]=auth.uid()::text
 );

create or replace function public.admin_review_driver(
 p_driver_id uuid,p_approval_status text,p_note text default null
) returns void language plpgsql security definer set search_path=''
as $$
declare v_admin uuid:=auth.uid(); v_before jsonb; v_after jsonb;
begin
 if v_admin is null or not public.is_active_admin() then raise exception 'Active administrator required'; end if;
 if p_approval_status not in ('approved','rejected','pending') then raise exception 'Invalid driver approval status'; end if;
 if p_approval_status='approved' and not exists (
  select 1 from public.driver_verification_documents d
  where d.driver_id=p_driver_id and d.review_status='approved'
    and d.national_id_front_path<>'' and d.national_id_back_path<>''
    and d.criminal_record_path<>'' and d.phone_ownership_path<>''
 ) then raise exception 'All driver documents must be reviewed and approved first'; end if;
 select jsonb_build_object('approval_status',d.approval_status,'availability',d.availability)
 into v_before from public.drivers d where d.profile_id=p_driver_id for update;
 if not found then raise exception 'Driver application not found'; end if;
 update public.drivers set approval_status=p_approval_status,availability='offline'
 where profile_id=p_driver_id;
 insert into public.admin_audit_logs(admin_id,action,entity_type,entity_id,before_data,after_data)
 values(v_admin,'driver_review:'||p_approval_status,'driver',p_driver_id::text,v_before,
  jsonb_build_object('approval_status',p_approval_status,'note',p_note));
end; $$;
