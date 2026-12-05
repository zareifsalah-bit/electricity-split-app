-- Dispatch and trip lifecycle RPCs. Apply after 202612040001_security_and_ride_functions.sql.
-- All state-changing client operations go through these SECURITY DEFINER functions.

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
     and exists (
       select 1 from public.profiles p
        where p.id = v_user_id and p.role = 'driver' and p.status = 'active'
     );

  if not found then
    raise exception 'Driver is not approved, active, or available to change status';
  end if;
end;
$$;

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
     and d.availability in ('online', 'on_trip')
     and exists (
       select 1 from public.profiles p
        where p.id = v_user_id and p.role = 'driver' and p.status = 'active'
     );

  if not found then raise exception 'Active approved driver required'; end if;
end;
$$;

create or replace function public.accept_ride(p_ride_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_driver public.drivers%rowtype;
  v_ride public.rides%rowtype;
begin
  if v_user_id is null then raise exception 'Authentication required'; end if;

  select d.* into v_driver
    from public.drivers d
    join public.profiles p on p.id = d.profile_id
   where d.profile_id = v_user_id
     and d.approval_status = 'approved'
     and d.availability = 'online'
     and p.role = 'driver' and p.status = 'active'
   for update of d;

  if not found then raise exception 'Approved online driver required'; end if;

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

create or replace function public.advance_ride(
  p_ride_id uuid,
  p_next_status public.ride_status
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_ride public.rides%rowtype;
  v_event text;
begin
  if v_user_id is null then raise exception 'Authentication required'; end if;

  select r.* into v_ride from public.rides r
   where r.id = p_ride_id for update;

  if not found then raise exception 'Ride not found'; end if;

  if v_ride.driver_id = v_user_id then
    if not (
      (v_ride.status = 'accepted' and p_next_status = 'driver_arriving') or
      (v_ride.status = 'driver_arriving' and p_next_status = 'driver_arrived') or
      (v_ride.status = 'driver_arrived' and p_next_status = 'in_progress') or
      (v_ride.status = 'in_progress' and p_next_status = 'completed') or
      (v_ride.status in ('accepted','driver_arriving','driver_arrived')
        and p_next_status = 'cancelled_by_driver')
    ) then raise exception 'Invalid driver trip transition'; end if;
  elsif v_ride.customer_id = v_user_id then
    if v_ride.status not in ('requested','searching','accepted','driver_arriving')
       or p_next_status <> 'cancelled_by_customer' then
      raise exception 'Customer cannot perform this trip transition';
    end if;
  else
    raise exception 'Ride participant required';
  end if;

  update public.rides
     set status = p_next_status,
         started_at = case when p_next_status = 'in_progress' then now() else started_at end,
         completed_at = case when p_next_status = 'completed' then now() else completed_at end,
         cancelled_at = case when p_next_status in ('cancelled_by_customer','cancelled_by_driver') then now() else cancelled_at end
   where id = p_ride_id;

  if p_next_status in ('completed','cancelled_by_driver','cancelled_by_customer') then
    update public.drivers set availability = 'offline'
     where profile_id = v_ride.driver_id;
  end if;

  v_event := case p_next_status
    when 'driver_arriving' then 'driver_arriving'
    when 'driver_arrived' then 'driver_arrived'
    when 'in_progress' then 'ride_started'
    when 'completed' then 'ride_completed'
    when 'cancelled_by_driver' then 'ride_cancelled_by_driver'
    when 'cancelled_by_customer' then 'ride_cancelled_by_customer'
    else 'ride_status_changed'
  end;

  insert into public.ride_events (ride_id, actor_id, event_name)
  values (p_ride_id, v_user_id, v_event);
end;
$$;

create or replace function public.submit_ride_rating(
  p_ride_id uuid,
  p_score integer,
  p_comment text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_ride public.rides%rowtype;
  v_rating_id uuid;
begin
  if v_user_id is null then raise exception 'Authentication required'; end if;
  if p_score < 1 or p_score > 5 then raise exception 'Score must be from 1 to 5'; end if;

  select r.* into v_ride from public.rides r
   where r.id = p_ride_id and r.customer_id = v_user_id
     and r.status = 'completed';

  if not found or v_ride.driver_id is null then
    raise exception 'Only the customer of a completed ride can rate its driver';
  end if;

  insert into public.ratings (ride_id, customer_id, driver_id, score, comment)
  values (p_ride_id, v_user_id, v_ride.driver_id, p_score, nullif(trim(p_comment), ''))
  returning id into v_rating_id;

  insert into public.ride_events (ride_id, actor_id, event_name)
  values (p_ride_id, v_user_id, 'ride_rated');

  return v_rating_id;
end;
$$;

revoke execute on function public.set_driver_availability(boolean) from public, anon;
revoke execute on function public.update_driver_location(double precision, double precision) from public, anon;
revoke execute on function public.accept_ride(uuid) from public, anon;
revoke execute on function public.advance_ride(uuid, public.ride_status) from public, anon;
revoke execute on function public.submit_ride_rating(uuid, integer, text) from public, anon;
grant execute on function public.set_driver_availability(boolean) to authenticated;
grant execute on function public.update_driver_location(double precision, double precision) to authenticated;
grant execute on function public.accept_ride(uuid) to authenticated;
grant execute on function public.advance_ride(uuid, public.ride_status) to authenticated;
grant execute on function public.submit_ride_rating(uuid, integer, text) to authenticated;

-- Drivers discover only unassigned requests while approved and online.
-- The client can poll this small RPC until realtime dispatch is configured.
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
       and p.role = 'driver' and p.status = 'active'
  ) then
    raise exception 'Approved online driver required';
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

revoke execute on function public.list_available_rides() from public, anon;
grant execute on function public.list_available_rides() to authenticated;
