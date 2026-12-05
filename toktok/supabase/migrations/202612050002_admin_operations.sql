-- Protected admin operations used by the Toktok operations dashboard.
-- The first admin account must be provisioned manually by a trusted operator.

create or replace function public.admin_review_driver(
  p_driver_id uuid,
  p_approval_status text,
  p_note text default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_before jsonb;
  v_after jsonb;
  v_admin uuid := auth.uid();
begin
  if v_admin is null or not public.is_active_admin() then
    raise exception 'Active administrator required';
  end if;
  if p_approval_status not in ('approved','rejected','pending') then
    raise exception 'Invalid driver approval status';
  end if;

  select jsonb_build_object(
    'approval_status', d.approval_status,
    'availability', d.availability,
    'vehicle_plate', d.vehicle_plate,
    'vehicle_color', d.vehicle_color
  ) into v_before
  from public.drivers d where d.profile_id = p_driver_id for update;

  if not found then raise exception 'Driver application not found'; end if;

  update public.drivers
     set approval_status = p_approval_status,
         availability = case
           when p_approval_status = 'approved' then 'offline'::public.driver_status
           else 'offline'::public.driver_status
         end
   where profile_id = p_driver_id;

  select jsonb_build_object(
    'approval_status', d.approval_status,
    'availability', d.availability,
    'vehicle_plate', d.vehicle_plate,
    'vehicle_color', d.vehicle_color
  ) into v_after
  from public.drivers d where d.profile_id = p_driver_id;

  insert into public.admin_audit_logs
    (admin_id, action, entity_type, entity_id, before_data, after_data)
  values
    (v_admin, 'driver_review:' || p_approval_status, 'driver', p_driver_id::text,
     v_before, coalesce(v_after, '{}'::jsonb) || jsonb_build_object('note', p_note));
end;
$$;

create or replace function public.admin_set_account_status(
  p_profile_id uuid,
  p_status public.account_status,
  p_reason text default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_admin uuid := auth.uid();
  v_before jsonb;
begin
  if v_admin is null or not public.is_active_admin() then
    raise exception 'Active administrator required';
  end if;

  select jsonb_build_object('status', p.status, 'role', p.role)
    into v_before
    from public.profiles p
   where p.id = p_profile_id
   for update;

  if not found then raise exception 'Account not found'; end if;
  if p_profile_id = v_admin then raise exception 'Administrator cannot change own account status'; end if;

  update public.profiles set status = p_status where id = p_profile_id;
  if p_status <> 'active' then
    update public.drivers set availability = 'offline'
     where profile_id = p_profile_id;
  end if;

  insert into public.admin_audit_logs
    (admin_id, action, entity_type, entity_id, before_data, after_data)
  values
    (v_admin, 'account_status:' || p_status::text, 'profile', p_profile_id::text,
     v_before, jsonb_build_object('status', p_status, 'reason', p_reason));
end;
$$;

create or replace function public.admin_upsert_service_area(
  p_area_id uuid,
  p_name text,
  p_city text,
  p_is_active boolean default true
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_admin uuid := auth.uid();
  v_id uuid := coalesce(p_area_id, gen_random_uuid());
  v_before jsonb;
begin
  if v_admin is null or not public.is_active_admin() then
    raise exception 'Active administrator required';
  end if;
  if nullif(trim(p_name), '') is null or nullif(trim(p_city), '') is null then
    raise exception 'Area name and city are required';
  end if;

  select to_jsonb(a) into v_before from public.service_areas a where a.id = v_id for update;
  insert into public.service_areas (id, name, city, is_active)
  values (v_id, trim(p_name), trim(p_city), p_is_active)
  on conflict (id) do update
    set name = excluded.name, city = excluded.city, is_active = excluded.is_active;

  insert into public.admin_audit_logs
    (admin_id, action, entity_type, entity_id, before_data, after_data)
  values
    (v_admin, 'service_area_upsert', 'service_area', v_id::text, v_before,
     jsonb_build_object('name', trim(p_name), 'city', trim(p_city), 'is_active', p_is_active));
  return v_id;
end;
$$;

create or replace function public.admin_upsert_fare_route(
  p_pickup_area_id uuid,
  p_destination_area_id uuid,
  p_fare_egp numeric,
  p_is_active boolean default true
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_admin uuid := auth.uid();
  v_id uuid;
  v_before jsonb;
begin
  if v_admin is null or not public.is_active_admin() then
    raise exception 'Active administrator required';
  end if;
  if p_pickup_area_id = p_destination_area_id then
    raise exception 'Pickup and destination must be different';
  end if;
  if p_fare_egp is null or p_fare_egp <= 0 then
    raise exception 'Fare must be greater than zero';
  end if;
  if not exists (select 1 from public.service_areas where id = p_pickup_area_id and is_active)
     or not exists (select 1 from public.service_areas where id = p_destination_area_id and is_active) then
    raise exception 'Both service areas must be active';
  end if;

  select to_jsonb(fr) into v_before
    from public.fare_routes fr
   where fr.pickup_area_id = p_pickup_area_id
     and fr.destination_area_id = p_destination_area_id
   for update;

  insert into public.fare_routes
    (pickup_area_id, destination_area_id, fare_egp, is_active, updated_at)
  values
    (p_pickup_area_id, p_destination_area_id, p_fare_egp, p_is_active, now())
  on conflict (pickup_area_id, destination_area_id) do update
    set fare_egp = excluded.fare_egp,
        is_active = excluded.is_active,
        updated_at = now()
  returning id into v_id;

  insert into public.admin_audit_logs
    (admin_id, action, entity_type, entity_id, before_data, after_data)
  values
    (v_admin, 'fare_route_upsert', 'fare_route', v_id::text, v_before,
     jsonb_build_object(
       'pickup_area_id', p_pickup_area_id,
       'destination_area_id', p_destination_area_id,
       'fare_egp', p_fare_egp,
       'is_active', p_is_active
     ));
  return v_id;
end;
$$;

revoke execute on function public.admin_review_driver(uuid, text, text) from public, anon;
revoke execute on function public.admin_set_account_status(uuid, public.account_status, text) from public, anon;
revoke execute on function public.admin_upsert_service_area(uuid, text, text, boolean) from public, anon;
revoke execute on function public.admin_upsert_fare_route(uuid, uuid, numeric, boolean) from public, anon;
grant execute on function public.admin_review_driver(uuid, text, text) to authenticated;
grant execute on function public.admin_set_account_status(uuid, public.account_status, text) to authenticated;
grant execute on function public.admin_upsert_service_area(uuid, text, text, boolean) to authenticated;
grant execute on function public.admin_upsert_fare_route(uuid, uuid, numeric, boolean) to authenticated;
