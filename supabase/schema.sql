-- E-Caller Phase 2 schema
-- Run this once in Supabase Dashboard -> SQL Editor -> New query -> Run.
-- Safe to run again: tables use "if not exists" and policies are dropped
-- and recreated.

-- Profiles: one row per signed-up user, created during onboarding.
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  email text,
  display_name text,
  account_type text check (account_type in ('Personal', 'Business')),
  company_name text,
  company_number text,
  country text,
  balance numeric not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.contacts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  name text not null,
  phone text not null,
  note text,
  created_at timestamptz not null default now()
);

create table if not exists public.virtual_numbers (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  phone_number text,
  country text,
  assigned_to text,
  status text not null default 'pending',
  created_at timestamptz not null default now()
);

create table if not exists public.calls (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  direction text check (direction in ('incoming', 'outgoing', 'missed')),
  from_number text,
  to_number text,
  duration_seconds integer not null default 0,
  recording_url text,
  transcript text,
  ai_summary text,
  created_at timestamptz not null default now()
);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  direction text check (direction in ('incoming', 'outgoing')),
  from_number text,
  to_number text,
  body text,
  created_at timestamptz not null default now()
);

create table if not exists public.billing (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  description text,
  amount numeric not null default 0,
  method text,
  reference text,
  created_at timestamptz not null default now()
);

create table if not exists public.team_members (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  name text not null,
  email text,
  role text,
  status text not null default 'invited',
  created_at timestamptz not null default now()
);

-- Row Level Security: each user can only see and change their own rows.
alter table public.profiles enable row level security;
alter table public.contacts enable row level security;
alter table public.virtual_numbers enable row level security;
alter table public.calls enable row level security;
alter table public.messages enable row level security;
alter table public.billing enable row level security;
alter table public.team_members enable row level security;

drop policy if exists "profiles owner all" on public.profiles;
create policy "profiles owner all" on public.profiles
  for all using (auth.uid() = id) with check (auth.uid() = id);

drop policy if exists "contacts owner all" on public.contacts;
create policy "contacts owner all" on public.contacts
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "virtual_numbers owner all" on public.virtual_numbers;
create policy "virtual_numbers owner all" on public.virtual_numbers
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "calls owner all" on public.calls;
create policy "calls owner all" on public.calls
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "messages owner all" on public.messages;
create policy "messages owner all" on public.messages
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "billing owner all" on public.billing;
create policy "billing owner all" on public.billing
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "team_members owner all" on public.team_members;
create policy "team_members owner all" on public.team_members
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
