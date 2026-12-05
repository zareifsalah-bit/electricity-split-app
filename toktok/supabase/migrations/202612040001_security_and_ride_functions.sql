-- Supabase hardening migration for Toktok.
-- Apply only after reviewing the deployment project and configuring Supabase Auth.

-- Tie application profiles to verified Supabase Auth identities.
alter table public.profiles
  alter column id drop default;

alter table public.profiles
  add constraint profiles_auth_user_fk
  foreign key (id) references auth.users(id) on delete cascade;

-- New verified phone identities start as customers. Role changes to driver
-- happen through the explicit driver application flow; admin is operator-only.
alter table public.profiles
  alter column role set default 'customer';

create or replace function public.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, phone, full_name, role, status)
  values (
    new.id,
    coalesce(new.phone, new.email),
    nullif(new.raw_user_meta_data ->> 'full_name', ''),
    'customer',
    'active'
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created_toktok on auth.users;
create trigger on_auth_user_created_toktok
  after insert on auth.users
  for each row execute procedure public.handle_new_auth_user();

-- A driver may apply for driver status, but cannot self-approve.
create or replace function public.apply_as_driver(
  p_vehicle_plate text default null,
  p_vehicle_color text default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
begin
  if v_user_id is null then
    raise exception 'Authentication required';
  end if;

  update public.profiles
     set role = 'driver'
   where id = v_user_id
     and role = 'customer'
     and status = 'active';

  if not found and not exists (
    select 1 from public.profiles
     where id = v_user_id and role = 'driver' and status = 'active'
  ) then
    raise exception 'Profile is not eligible for driver application';
  end if;

  insert into public.drivers (profile_id, approval_status, availability, vehicle_plate, vehicle_color)
  values (v_user_id, 'pending', 'offline', nullif(trim(p_vehicle_plate), ''), nullif(trim(p_vehicle_color), ''))
  on conflict (profile_id) do update
    set vehicle_plate = excluded.vehicle_plate,
        vehicle_color = excluded.vehicle_color;
end;
$$;

-- Quote only active routes; fare is always read from the admin-controlled table.
create or replace function public.quote_ride(
  p_pickup_area_id uuid,
  p_destination_area_id uuid
)
returns table (fare_route_id uuid, fare_egp numeric)
language sql
stable
security invoker
set search_path = ''
as $$
  select fr.id, fr.fare_egp
    from public.fare_routes fr
    join public.service_areas pa on pa.id = fr.pickup_area_id and pa.is_active
    join public.service_areas da on da.id = fr.destination_area_id and da.is_active
   where fr.pickup_area_id = p_pickup_area_id
     and fr.destination_area_id = p_destination_area_id
     and fr.is_active
   limit 1;
$$;

-- Create a ride atomically using the server-side fare; clients cannot submit a fare.
create or replace function public.request_ride(
  p_pickup_area_id uuid,
  p_destination_area_id uuid,
  p_pickup_label text,
  p_destination_label text,
  p_pickup_lat double precision default null,
  p_pickup_lng double precision default null,
  p_destination_lat double precision default null,
  p_destination_lng double precision default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_route public.fare_routes%rowtype;
  v_ride_id uuid;
begin
  if v_user_id is null then
    raise exception 'Authentication required';
  end if;

  if not exists (
    select 1 from public.profiles
     where id = v_user_id and role = 'customer' and status = 'active'
  ) then
    raise exception 'An active customer account is required';
  end if;

  if nullif(trim(p_pickup_label), '') is null
     or nullif(trim(p_destination_label), '') is null then
    raise exception 'Pickup and destination are required';
  end if;

  select fr.* into v_route
    from public.fare_routes fr
    join public.service_areas pa on pa.id = fr.pickup_area_id and pa.is_active
    join public.service_areas da on da.id = fr.destination_area_id and da.is_active
   where fr.pickup_area_id = p_pickup_area_id
     and fr.destination_area_id = p_destination_area_id
     and fr.is_active
   for share;

  if not found then
    raise exception 'No active fare is configured for this route';
  end if;

  insert into public.rides (
    customer_id, pickup_label, pickup_lat, pickup_lng,
    destination_label, destination_lat, destination_lng,
    fare_route_id, fare_egp, status
  )
  values (
    v_user_id, trim(p_pickup_label), p_pickup_lat, p_pickup_lng,
    trim(p_destination_label), p_destination_lat, p_destination_lng,
    v_route.id, v_route.fare_egp, 'requested'
  )
  returning id into v_ride_id;

  insert into public.ride_events (ride_id, actor_id, event_name)
  values (v_ride_id, v_user_id, 'ride_requested');

  return v_ride_id;
end;
$$;


-- SECURITY DEFINER helper avoids recursive RLS evaluation on profiles.
create or replace function public.is_active_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profiles
     where id = auth.uid() and role = 'admin' and status = 'active'
  );
$$;
revoke execute on function public.is_active_admin() from public, anon;
grant execute on function public.is_active_admin() to authenticated;

-- Enable RLS on every table exposed through the Supabase API.
alter table public.profiles enable row level security;
alter table public.drivers enable row level security;
alter table public.service_areas enable row level security;
alter table public.fare_routes enable row level security;
alter table public.rides enable row level security;
alter table public.ride_events enable row level security;
alter table public.ratings enable row level security;
alter table public.admin_audit_logs enable row level security;

-- Remove broad defaults if this migration is applied to a project with grants.
revoke all on public.profiles, public.drivers, public.service_areas,
  public.fare_routes, public.rides, public.ride_events, public.ratings,
  public.admin_audit_logs from anon;

grant select on public.service_areas, public.fare_routes to authenticated;
grant select on public.profiles, public.drivers, public.rides,
  public.ride_events, public.ratings to authenticated;

create policy profiles_read_self_or_admin on public.profiles
for select to authenticated
using (id = auth.uid() or public.is_active_admin());

create policy drivers_read_self_or_admin on public.drivers
for select to authenticated
using (profile_id = auth.uid() or public.is_active_admin());

create policy service_areas_read_active on public.service_areas
for select to authenticated
using (is_active or public.is_active_admin());

create policy fare_routes_read_active on public.fare_routes
for select to authenticated
using (is_active or public.is_active_admin());

create policy rides_read_participant_or_admin on public.rides
for select to authenticated
using (
  customer_id = auth.uid()
  or driver_id = auth.uid()
  or exists (
    select 1 from public.profiles me where me.id = auth.uid() and me.role = 'admin' and me.status = 'active'
  )
);

create policy ride_events_read_participant_or_admin on public.ride_events
for select to authenticated
using (
  exists (
    select 1 from public.rides r
     where r.id = ride_id
       and (r.customer_id = auth.uid() or r.driver_id = auth.uid())
  )
  or exists (
    select 1 from public.profiles me where me.id = auth.uid() and me.role = 'admin' and me.status = 'active'
  )
);

create policy ratings_read_participant_or_admin on public.ratings
for select to authenticated
using (
  customer_id = auth.uid()
  or driver_id = auth.uid()
  or exists (
    select 1 from public.profiles me where me.id = auth.uid() and me.role = 'admin' and me.status = 'active'
  )
);

-- No client-side INSERT/UPDATE/DELETE policies are intentionally created.
-- All writes must go through trusted functions or a protected admin service.
-- PostgreSQL grants EXECUTE to PUBLIC by default; explicitly narrow these RPCs.
revoke execute on function public.handle_new_auth_user() from public, anon, authenticated;
revoke execute on function public.apply_as_driver(text, text) from public, anon;
revoke execute on function public.quote_ride(uuid, uuid) from public, anon;
revoke execute on function public.request_ride(uuid, uuid, text, text, double precision, double precision, double precision, double precision) from public, anon;
grant execute on function public.apply_as_driver(text, text) to authenticated;
grant execute on function public.quote_ride(uuid, uuid) to authenticated;
grant execute on function public.request_ride(uuid, uuid, text, text, double precision, double precision, double precision, double precision) to authenticated;
