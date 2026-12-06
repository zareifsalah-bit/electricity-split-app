-- FORERA initial Supabase schema. Apply only to a dedicated FORERA Supabase project.
create extension if not exists pgcrypto;

create type public.account_role as enum ('customer','merchant','courier','admin');
create type public.review_state as enum ('pending','approved','rejected','suspended');
create type public.order_state as enum ('placed','accepted','preparing','ready_for_pickup','assigned','picked_up','delivered','cancelled');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  phone text unique,
  email text,
  role public.account_role not null default 'customer',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.delivery_zones (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  delivery_fee numeric(10,2) not null check (delivery_fee >= 0),
  minimum_order numeric(10,2) not null default 0 check (minimum_order >= 0),
  active boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.customer_addresses (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.profiles(id) on delete cascade,
  zone_id uuid not null references public.delivery_zones(id),
  label text not null default 'المنزل',
  address_text text not null,
  latitude double precision,
  longitude double precision,
  delivery_notes text,
  created_at timestamptz not null default now()
);

create table public.merchants (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id),
  name text not null,
  description text,
  phone text not null,
  zone_id uuid not null references public.delivery_zones(id),
  status public.review_state not null default 'pending',
  is_open boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.categories (
  id uuid primary key default gen_random_uuid(),
  name_ar text not null,
  icon_key text,
  sort_order int not null default 0,
  active boolean not null default true
);

create table public.products (
  id uuid primary key default gen_random_uuid(),
  merchant_id uuid not null references public.merchants(id) on delete cascade,
  category_id uuid references public.categories(id),
  name_ar text not null,
  description text,
  price numeric(10,2) not null check (price >= 0),
  image_path text,
  available boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.courier_profiles (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references public.profiles(id),
  zone_id uuid not null references public.delivery_zones(id),
  status public.review_state not null default 'pending',
  online boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.orders (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.profiles(id),
  merchant_id uuid not null references public.merchants(id),
  address_id uuid not null references public.customer_addresses(id),
  courier_id uuid references public.courier_profiles(id),
  state public.order_state not null default 'placed',
  subtotal numeric(10,2) not null check (subtotal >= 0),
  delivery_fee numeric(10,2) not null check (delivery_fee >= 0),
  total numeric(10,2) not null check (total = subtotal + delivery_fee),
  payment_method text not null default 'cash' check (payment_method in ('cash')),
  customer_note text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  product_id uuid references public.products(id) on delete set null,
  product_name_snapshot text not null,
  unit_price_snapshot numeric(10,2) not null check (unit_price_snapshot >= 0),
  quantity int not null check (quantity between 1 and 99),
  line_total numeric(10,2) generated always as (unit_price_snapshot * quantity) stored
);

create table public.order_events (
  id bigint generated always as identity primary key,
  order_id uuid not null references public.orders(id) on delete cascade,
  actor_id uuid references public.profiles(id),
  from_state public.order_state,
  to_state public.order_state not null,
  note text,
  created_at timestamptz not null default now()
);

create index orders_customer_created_idx on public.orders(customer_id, created_at desc);
create index orders_merchant_state_idx on public.orders(merchant_id, state, created_at desc);
create index products_merchant_available_idx on public.products(merchant_id, available);

alter table public.profiles enable row level security;
alter table public.delivery_zones enable row level security;
alter table public.customer_addresses enable row level security;
alter table public.merchants enable row level security;
alter table public.categories enable row level security;
alter table public.products enable row level security;
alter table public.courier_profiles enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.order_events enable row level security;

-- Profiles: users can read/update only their own profile. Role is intentionally not client-updatable.
create policy profile_read_self on public.profiles for select to authenticated using (id = auth.uid());
create policy profile_update_self on public.profiles for update to authenticated using (id = auth.uid()) with check (id = auth.uid());
create policy zones_read_active on public.delivery_zones for select to anon, authenticated using (active);
create policy address_owner_all on public.customer_addresses for all to authenticated using (customer_id = auth.uid()) with check (customer_id = auth.uid());
create policy merchant_public_approved on public.merchants for select to anon, authenticated using (status = 'approved');
create policy categories_read_active on public.categories for select to anon, authenticated using (active);
create policy products_read_available_approved on public.products for select to anon, authenticated using (available and exists (select 1 from public.merchants m where m.id = merchant_id and m.status = 'approved' and m.is_open));
create policy courier_read_own on public.courier_profiles for select to authenticated using (user_id = auth.uid());
create policy orders_read_participant on public.orders for select to authenticated using (
 customer_id = auth.uid()
 or exists (select 1 from public.merchants m where m.id = merchant_id and m.owner_id = auth.uid())
 or exists (select 1 from public.courier_profiles c where c.id = courier_id and c.user_id = auth.uid())
);
create policy order_items_read_participant on public.order_items for select to authenticated using (
 exists (select 1 from public.orders o where o.id = order_id and (
  o.customer_id = auth.uid()
  or exists (select 1 from public.merchants m where m.id = o.merchant_id and m.owner_id = auth.uid())
  or exists (select 1 from public.courier_profiles c where c.id = o.courier_id and c.user_id = auth.uid())
 ))
);
create policy order_events_read_participant on public.order_events for select to authenticated using (
 exists (select 1 from public.orders o where o.id = order_id and (
  o.customer_id = auth.uid()
  or exists (select 1 from public.merchants m where m.id = o.merchant_id and m.owner_id = auth.uid())
  or exists (select 1 from public.courier_profiles c where c.id = o.courier_id and c.user_id = auth.uid())
 ))
);

-- Intentionally no direct client INSERT/UPDATE policies for orders, items, events, merchant approval,
-- courier approval, role, or prices. Implement trusted checkout and transition RPCs before live ordering.
