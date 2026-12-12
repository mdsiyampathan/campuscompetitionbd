-- Campus Competition Website: Supabase setup
-- Run this in Supabase Dashboard > SQL Editor.
-- NEVER share your service_role secret key. Website uses anon key only.

create table if not exists public.competitions (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  organiser text,
  institution text,
  category text,
  sub_type text,
  level text,
  event_date date,
  registration_deadline date,
  venue text,
  entry_fee text,
  prize_pool text,
  team_size text,
  eligibility text,
  rules_summary text,
  official_link text,
  poster_url text,
  is_featured boolean not null default false,
  featured_until date,
  status text not null default 'pending'
    check (status in ('pending','approved','rejected','completed')),
  submitter_name text,
  submitter_contact text,
  created_at timestamptz not null default now()
);

create table if not exists public.site_settings (
  id int primary key default 1,
  maintenance_mode boolean not null default false
);
insert into public.site_settings (id) values (1)
on conflict (id) do nothing;

alter table public.competitions enable row level security;
alter table public.site_settings enable row level security;

-- Public visitors: read APPROVED competitions only
create policy "public read approved"
  on public.competitions for select
  using (status = 'approved');

-- Public visitors: submit as pending only, cannot approve themselves
create policy "public submit pending"
  on public.competitions for insert
  with check (status = 'pending');

-- Public visitors: read maintenance flag
create policy "public read settings"
  on public.site_settings for select
  using (true);

-- Admin (logged-in owner): full control.
-- Create your admin user in Supabase Authentication, only for yourself.
create policy "admin full control competitions"
  on public.competitions for all
  to authenticated
  using (true) with check (true);

create policy "admin full control settings"
  on public.site_settings for all
  to authenticated
  using (true) with check (true);

-- Sponsors / advertisements: hidden on website when no active row.
create table if not exists public.sponsors (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  image_url text not null,
  link_url text,
  placement text not null default 'home_top'
    check (placement in ('home_top','list','detail')),
  starts_at date,
  ends_at date,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);
alter table public.sponsors enable row level security;
create policy "public read active sponsors"
  on public.sponsors for select
  using (is_active = true
    and (starts_at is null or starts_at <= current_date)
    and (ends_at is null or ends_at >= current_date));
create policy "admin full control sponsors"
  on public.sponsors for all
  to authenticated
  using (true) with check (true);

-- Storage: create a bucket named posters-pending in Supabase Dashboard
-- > Storage. Keep it private. Owner downloads pending posters,
-- posts approved poster to Blogger, saves poster_url above,
-- then deletes the pending file to free space.
