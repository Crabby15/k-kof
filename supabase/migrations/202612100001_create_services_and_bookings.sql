-- Initial catalog and booking tables for the current one-service-per-booking flow.
-- Booking writes are restricted to authenticated users; customer_id must match auth.uid().

create table if not exists public.services (
  id text primary key,
  category text not null,
  title text not null,
  price_label text not null,
  rating numeric(2, 1) not null default 0
    check (rating >= 0 and rating <= 5),
  distance_label text not null default '',
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.bookings (
  id text primary key default gen_random_uuid()::text,
  service_id text not null references public.services(id) on delete restrict,
  customer_id uuid not null references auth.users(id) on delete cascade,
  customer_name text not null,
  scheduled_at timestamptz not null,
  note text not null default '',
  status text not null default 'pending'
    check (status in ('pending', 'confirmed', 'in_progress', 'completed', 'cancelled')),
  created_at timestamptz not null default now()
);

insert into public.services (id, category, title, price_label, rating, distance_label)
values
  ('service-laptop', 'Teknologi', 'Servis laptop', 'Mulai Rp50.000', 4.9, '2.1 km'),
  ('service-tutor', 'Pendidikan', 'Guru les privat', 'Mulai Rp75.000', 4.8, '1.4 km'),
  ('service-design', 'Desain', 'Desain grafis', 'Mulai Rp100.000', 5.0, '3.0 km')
on conflict (id) do nothing;

create index if not exists bookings_service_id_idx on public.bookings(service_id);
create index if not exists bookings_customer_id_idx on public.bookings(customer_id);
create index if not exists bookings_scheduled_at_idx on public.bookings(scheduled_at);

alter table public.services enable row level security;
alter table public.bookings enable row level security;

drop policy if exists "Active services are readable by everyone" on public.services;
create policy "Active services are readable by everyone"
  on public.services for select
  using (is_active);

drop policy if exists "Customers can read their bookings" on public.bookings;
create policy "Customers can read their bookings"
  on public.bookings for select to authenticated
  using (customer_id = (select auth.uid()));

drop policy if exists "Customers can create their bookings" on public.bookings;
create policy "Customers can create their bookings"
  on public.bookings for insert to authenticated
  with check (customer_id = (select auth.uid()));

drop policy if exists "Customers can update their bookings" on public.bookings;
create policy "Customers can update their bookings"
  on public.bookings for update to authenticated
  using (customer_id = (select auth.uid()))
  with check (customer_id = (select auth.uid()));

drop policy if exists "Customers can delete their bookings" on public.bookings;
create policy "Customers can delete their bookings"
  on public.bookings for delete to authenticated
  using (customer_id = (select auth.uid()));

grant select on public.services to anon, authenticated;
grant select, insert, update, delete on public.bookings to authenticated;
