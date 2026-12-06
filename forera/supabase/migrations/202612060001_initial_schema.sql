-- FORERA request-based errands schema. Apply only to a dedicated FORERA Supabase project.
create extension if not exists pgcrypto;

create type public.account_role as enum ('customer','courier','admin');
create type public.request_state as enum ('open','accepted','shopping','picked_up','on_the_way','delivered','cancelled');
create type public.courier_review_state as enum ('pending','approved','rejected','suspended');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  phone text not null unique,
  email text,
  role public.account_role not null default 'customer',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Prevent clients from changing their own role, even if they can update profile fields.
create function public.prevent_profile_role_change() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.role <> old.role and coalesce(auth.role(),'') <> 'service_role' then
    raise exception 'Changing account role is not allowed';
  end if;
  return new;
end; $$;
create trigger profiles_role_guard before update on public.profiles
for each row execute function public.prevent_profile_role_change();

create table public.courier_profiles (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  review_state public.courier_review_state not null default 'pending',
  is_online boolean not null default false,
  national_id_last4 text,
  created_at timestamptz not null default now()
);

create table public.delivery_zones (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  service_fee numeric(10,2) not null check (service_fee >= 0),
  active boolean not null default false
);

create table public.delivery_requests (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.profiles(id),
  courier_id uuid references public.profiles(id),
  description text not null check (char_length(trim(description)) between 5 and 2000),
  preferred_source text,
  dropoff_address text not null,
  dropoff_lat double precision,
  dropoff_lng double precision,
  zone_id uuid references public.delivery_zones(id),
  authorized_spend_cap numeric(10,2) check (authorized_spend_cap is null or authorized_spend_cap >= 0),
  goods_actual numeric(10,2) check (goods_actual is null or goods_actual >= 0),
  service_fee numeric(10,2) not null default 0 check (service_fee >= 0),
  state public.request_state not null default 'open',
  created_at timestamptz not null default now(),
  accepted_at timestamptz,
  delivered_at timestamptz,
  updated_at timestamptz not null default now()
);

create table public.request_events (
  id bigint generated always as identity primary key,
  request_id uuid not null references public.delivery_requests(id) on delete cascade,
  actor_id uuid references public.profiles(id),
  from_state public.request_state,
  to_state public.request_state not null,
  note text,
  created_at timestamptz not null default now()
);

create table public.request_receipts (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.delivery_requests(id) on delete cascade,
  uploaded_by uuid not null references public.profiles(id),
  storage_path text not null unique,
  amount numeric(10,2) not null check (amount >= 0),
  created_at timestamptz not null default now()
);

create index requests_open_created_idx on public.delivery_requests(state, created_at desc) where state = 'open';
create index requests_customer_created_idx on public.delivery_requests(customer_id, created_at desc);
create index requests_courier_state_idx on public.delivery_requests(courier_id, state, created_at desc);

alter table public.profiles enable row level security;
alter table public.courier_profiles enable row level security;
alter table public.delivery_zones enable row level security;
alter table public.delivery_requests enable row level security;
alter table public.request_events enable row level security;
alter table public.request_receipts enable row level security;

create policy profile_read_self on public.profiles for select to authenticated using (id = auth.uid());
create policy profile_update_self on public.profiles for update to authenticated using (id = auth.uid()) with check (id = auth.uid());
create policy courier_profile_read_self on public.courier_profiles for select to authenticated using (user_id = auth.uid());
create policy zones_read_active on public.delivery_zones for select to authenticated using (active);

-- Customers can create requests only for themselves. No direct client update/delete is granted.
create policy customer_create_request on public.delivery_requests for insert to authenticated
with check (customer_id = auth.uid() and courier_id is null and state = 'open' and goods_actual is null and service_fee = 0);
-- Customers see their requests; approved couriers see open requests and their assigned jobs.
create policy request_read_participants on public.delivery_requests for select to authenticated using (
  customer_id = auth.uid()
  or courier_id = auth.uid()
  or false
);
create policy request_events_read_participants on public.request_events for select to authenticated using (
  exists (select 1 from public.delivery_requests r where r.id = request_id
    and (r.customer_id = auth.uid() or r.courier_id = auth.uid()))
);
create policy receipts_read_participants on public.request_receipts for select to authenticated using (
  exists (select 1 from public.delivery_requests r where r.id = request_id
    and (r.customer_id = auth.uid() or r.courier_id = auth.uid()))
);

-- Atomic claim: only one approved, online courier can win a given open request.
create function public.accept_delivery_request(p_request_id uuid)
returns boolean language plpgsql security definer set search_path = public as $$
declare v_courier uuid := auth.uid(); v_count integer;
begin
  if v_courier is null then raise exception 'Authentication required'; end if;
  if not exists (select 1 from public.courier_profiles
    where user_id = v_courier and review_state = 'approved' and is_online) then
    raise exception 'Courier is not approved and online';
  end if;
  update public.delivery_requests
    set courier_id = v_courier, state = 'accepted',
        accepted_at = now(), updated_at = now()
    where id = p_request_id and state = 'open' and courier_id is null;
  get diagnostics v_count = row_count;
  if v_count = 1 then
    insert into public.request_events(request_id,actor_id,from_state,to_state)
    values(p_request_id,v_courier,'open','accepted');
    return true;
  end if;
  return false;
end; $$;

-- Courier-only state transitions; amount is accepted only with the purchasing receipt step.
create function public.courier_update_request(p_request_id uuid, p_next_state public.request_state, p_note text default null)
returns boolean language plpgsql security definer set search_path = public as $$
declare v_old public.request_state; v_courier uuid := auth.uid();
begin
  select state into v_old from public.delivery_requests
    where id = p_request_id and courier_id = v_courier for update;
  if not found then raise exception 'Assigned request not found'; end if;
  if not (
    (v_old = 'accepted' and p_next_state = 'shopping') or
    (v_old = 'shopping' and p_next_state = 'picked_up') or
    (v_old = 'picked_up' and p_next_state = 'on_the_way') or
    (v_old = 'on_the_way' and p_next_state = 'delivered')
  ) then raise exception 'Invalid request state transition'; end if;
  update public.delivery_requests set state = p_next_state,
    delivered_at = case when p_next_state = 'delivered' then now() else delivered_at end,
    updated_at = now() where id = p_request_id;
  insert into public.request_events(request_id,actor_id,from_state,to_state,note)
    values(p_request_id,v_courier,v_old,p_next_state,p_note);
  return true;
end; $$;

revoke all on function public.accept_delivery_request(uuid) from public;
revoke all on function public.courier_update_request(uuid,public.request_state,text) from public;
grant execute on function public.accept_delivery_request(uuid) to authenticated;
grant execute on function public.courier_update_request(uuid,public.request_state,text) to authenticated;

-- Intentionally no client policies to approve couriers, set fees/totals, assign jobs manually,
-- modify trusted statuses, or write receipt records. Complete these through trusted server functions.
-- Create private Storage buckets for courier documents and receipts separately before production.

-- Create a customer or pending courier profile after Supabase Auth signup.
-- The signup metadata can request courier status, but cannot grant approval or admin privileges.
create function public.handle_new_auth_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare v_role public.account_role;
begin
  v_role := case when new.raw_user_meta_data ->> 'account_type' = 'courier'
    then 'courier'::public.account_role else 'customer'::public.account_role end;
  insert into public.profiles(id,full_name,phone,email,role)
  values(new.id,
    coalesce(nullif(trim(new.raw_user_meta_data ->> 'full_name'),''),'New user'),
    coalesce(nullif(trim(new.phone),''), 'pending-' || new.id::text),
    coalesce(new.email, nullif(new.raw_user_meta_data ->> 'email','')), v_role)
  on conflict (id) do nothing;
  if v_role = 'courier' then
    insert into public.courier_profiles(user_id,review_state,is_online)
    values(new.id,'pending',false,nullif(new.raw_user_meta_data ->> 'national_id_last4',''))
    on conflict (user_id) do nothing;
  end if;
  return new;
end; $$;
create trigger on_auth_user_created after insert on auth.users
for each row execute function public.handle_new_auth_user();

-- Couriers discover open jobs through a restricted RPC, not direct table reads.
-- This keeps the customer's exact drop-off address hidden until a job is accepted.
create function public.list_open_requests()
returns table(id uuid, description text, preferred_source text, zone_name text)
language plpgsql security definer set search_path = public as $$
begin
  if not exists (select 1 from public.courier_profiles
    where user_id = auth.uid() and review_state = 'approved' and is_online) then
    raise exception 'Courier is not approved and online';
  end if;
  return query
    select r.id,r.description,r.preferred_source,z.name
    from public.delivery_requests r
    left join public.delivery_zones z on z.id=r.zone_id
    where r.state='open' and r.courier_id is null
    order by r.created_at asc;
end; $$;

create function public.set_courier_online(p_online boolean)
returns boolean language plpgsql security definer set search_path = public as $$
begin
  update public.courier_profiles
    set is_online=p_online
    where user_id=auth.uid() and review_state='approved';
  if not found then raise exception 'Courier account is not approved'; end if;
  return true;
end; $$;

revoke all on function public.list_open_requests() from public;
revoke all on function public.set_courier_online(boolean) from public;
grant execute on function public.list_open_requests() to authenticated;
grant execute on function public.set_courier_online(boolean) to authenticated;

-- Private courier verification documents. Only the owning courier can upload/read them;
-- review access is reserved for trusted server-side admin tooling.
create table public.courier_documents (
  id uuid primary key default gen_random_uuid(),
  courier_id uuid not null references public.profiles(id) on delete cascade,
  document_type text not null check (document_type in ('national_id_front','national_id_back','criminal_record')),
  storage_path text not null unique,
  created_at timestamptz not null default now(),
  unique(courier_id, document_type)
);
alter table public.courier_documents enable row level security;
create policy courier_documents_read_self on public.courier_documents
  for select to authenticated using (courier_id=auth.uid());
create policy courier_documents_insert_self on public.courier_documents
  for insert to authenticated with check (courier_id=auth.uid());

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('courier-verification','courier-verification',false,10485760,
  array['image/jpeg','image/png','application/pdf'])
on conflict(id) do nothing;

create policy courier_docs_upload_own on storage.objects
  for insert to authenticated with check (
    bucket_id='courier-verification' and (storage.foldername(name))[1]=auth.uid()::text
  );
create policy courier_docs_read_own on storage.objects
  for select to authenticated using (
    bucket_id='courier-verification' and (storage.foldername(name))[1]=auth.uid()::text
  );

-- Explicit SQL privileges complement row-level security policies.
grant select, update on public.profiles to authenticated;
grant select on public.courier_profiles to authenticated;
grant select on public.delivery_zones to authenticated;
grant select, insert on public.delivery_requests to authenticated;
grant select on public.request_events to authenticated;
grant select on public.request_receipts to authenticated;
grant select, insert on public.courier_documents to authenticated;
