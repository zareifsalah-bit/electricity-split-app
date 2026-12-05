-- Require a fresh foreground GPS heartbeat before dispatch/acceptance.
-- A location update is allowed for an approved offline driver so the app can
-- obtain a fresh fix immediately before switching online.

create or replace function public.update_driver_location(
  p_lat double precision,
  p_lng double precision
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
begin
  if v_user_id is null then raise exception 'Authentication required'; end if;
  if p_lat is null or p_lng is null
     or p_lat < -90 or p_lat > 90 or p_lng < -180 or p_lng > 180 then
    raise exception 'Invalid coordinates';
  end if;

  update public.drivers d
     set last_lat = p_lat, last_lng = p_lng, last_location_at = now()
   where d.profile_id = v_user_id
     and d.approval_status = 'approved'
     and exists (
       select 1 from public.profiles p
        where p.id = v_user_id and p.role = 'driver' and p.status = 'active'
     );

  if not found then raise exception 'Active approved driver required'; end if;
end;
$$;

create or replace function public.set_driver_availability(p_online boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
begin
  if v_user_id is null then raise exception 'Authentication required'; end if;

  update public.drivers d
     set availability = case when p_online then 'online'::public.driver_status
                             else 'offline'::public.driver_status end
   where d.profile_id = v_user_id
     and d.approval_status = 'approved'
     and d.availability <> 'on_trip'
     and (not p_online or d.last_location_at >= now() - interval '90 seconds')
     and exists (
       select 1 from public.profiles p
        where p.id = v_user_id and p.role = 'driver' and p.status = 'active'
     );

  if not found then
    raise exception 'Approved driver required and a fresh GPS fix must be available before going online';
  end if;
end;
$$;

-- Re-create acceptance so an app that stopped reporting location cannot accept.
create or replace function public.accept_ride(p_ride_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_ride public.rides%rowtype;
begin
  if v_user_id is null then raise exception 'Authentication required'; end if;

  perform 1
    from public.drivers d
    join public.profiles p on p.id = d.profile_id
   where d.profile_id = v_user_id
     and d.approval_status = 'approved'
     and d.availability = 'online'
     and d.last_location_at >= now() - interval '90 seconds'
     and p.role = 'driver' and p.status = 'active'
   for update of d;

  if not found then raise exception 'Approved online driver with fresh GPS required'; end if;

  select r.* into v_ride
    from public.rides r
   where r.id = p_ride_id
   for update;

  if not found or v_ride.status not in ('requested', 'searching') then
    raise exception 'Ride is no longer available';
  end if;

  update public.rides
     set driver_id = v_user_id, status = 'accepted', accepted_at = now()
   where id = p_ride_id;

  update public.drivers set availability = 'on_trip'
   where profile_id = v_user_id;

  insert into public.ride_events (ride_id, actor_id, event_name)
  values (p_ride_id, v_user_id, 'ride_accepted');
end;
$$;

create or replace function public.list_available_rides()
returns table (
  ride_id uuid,
  pickup_label text,
  pickup_lat double precision,
  pickup_lng double precision,
  destination_label text,
  destination_lat double precision,
  destination_lng double precision,
  fare_egp numeric,
  requested_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
begin
  if v_user_id is null or not exists (
    select 1
      from public.drivers d
      join public.profiles p on p.id = d.profile_id
     where d.profile_id = v_user_id
       and d.approval_status = 'approved'
       and d.availability = 'online'
       and d.last_location_at >= now() - interval '90 seconds'
       and p.role = 'driver' and p.status = 'active'
  ) then
    raise exception 'Approved online driver with fresh GPS required';
  end if;

  return query
    select r.id, r.pickup_label, r.pickup_lat, r.pickup_lng,
           r.destination_label, r.destination_lat, r.destination_lng,
           r.fare_egp, r.requested_at
      from public.rides r
     where r.driver_id is null
       and r.status in ('requested','searching')
     order by r.requested_at asc
     limit 30;
end;
$$;

revoke execute on function public.update_driver_location(double precision, double precision) from public, anon;
revoke execute on function public.set_driver_availability(boolean) from public, anon;
revoke execute on function public.accept_ride(uuid) from public, anon;
revoke execute on function public.list_available_rides() from public, anon;
grant execute on function public.update_driver_location(double precision, double precision) to authenticated;
grant execute on function public.set_driver_availability(boolean) to authenticated;
grant execute on function public.accept_ride(uuid) to authenticated;
grant execute on function public.list_available_rides() to authenticated;
