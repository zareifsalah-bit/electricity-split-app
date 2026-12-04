create extension if not exists pgcrypto;

create type account_role as enum ('customer', 'driver', 'admin');
create type account_status as enum ('pending', 'active', 'suspended');
create type driver_status as enum ('offline', 'online', 'on_trip');
create type ride_status as enum (
  'requested', 'searching', 'accepted', 'driver_arriving',
  'driver_arrived', 'in_progress', 'completed',
  'cancelled_by_customer', 'cancelled_by_driver', 'expired', 'cancelled_by_admin'
);

create table profiles (
  id uuid primary key default gen_random_uuid(),
  phone text not null unique,
  full_name text,
  role account_role not null,
  status account_status not null default 'pending',
  created_at timestamptz not null default now()
);

create table drivers (
  profile_id uuid primary key references profiles(id) on delete cascade,
  approval_status text not null default 'pending'
    check (approval_status in ('pending', 'approved', 'rejected')),
  availability driver_status not null default 'offline',
  vehicle_plate text,
  vehicle_color text,
  last_lat double precision,
  last_lng double precision,
  last_location_at timestamptz
);

create table service_areas (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  city text not null default 'تلا',
  is_active boolean not null default true
);

create table fare_routes (
  id uuid primary key default gen_random_uuid(),
  pickup_area_id uuid not null references service_areas(id),
  destination_area_id uuid not null references service_areas(id),
  fare_egp numeric(10,2) not null check (fare_egp >= 0),
  is_active boolean not null default true,
  updated_at timestamptz not null default now(),
  unique (pickup_area_id, destination_area_id)
);

create table rides (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references profiles(id),
  driver_id uuid references profiles(id),
  pickup_label text not null,
  pickup_lat double precision,
  pickup_lng double precision,
  destination_label text not null,
  destination_lat double precision,
  destination_lng double precision,
  fare_route_id uuid references fare_routes(id),
  fare_egp numeric(10,2) not null check (fare_egp >= 0),
  status ride_status not null default 'requested',
  requested_at timestamptz not null default now(),
  accepted_at timestamptz,
  started_at timestamptz,
  completed_at timestamptz,
  cancelled_at timestamptz
);

create index rides_customer_recent on rides(customer_id, requested_at desc);
create index rides_driver_recent on rides(driver_id, requested_at desc);
create index rides_dispatch on rides(status, requested_at);

create table ride_events (
  id bigint generated always as identity primary key,
  ride_id uuid not null references rides(id) on delete cascade,
  actor_id uuid references profiles(id),
  event_name text not null,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create table ratings (
  id uuid primary key default gen_random_uuid(),
  ride_id uuid not null unique references rides(id),
  customer_id uuid not null references profiles(id),
  driver_id uuid not null references profiles(id),
  score int not null check (score between 1 and 5),
  comment text,
  created_at timestamptz not null default now()
);

create table admin_audit_logs (
  id bigint generated always as identity primary key,
  admin_id uuid not null references profiles(id),
  action text not null,
  entity_type text not null,
  entity_id text not null,
  before_data jsonb,
  after_data jsonb,
  created_at timestamptz not null default now()
);
