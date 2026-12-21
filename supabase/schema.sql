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

-- Phase 3 additions (safe to run again).
-- Call/message status so "not sent / cancelled / missed" is honest.
alter table public.calls add column if not exists status text;
alter table public.messages add column if not exists status text;

-- IVR routing choices, one row per user.
create table if not exists public.ivr_settings (
  user_id uuid primary key references auth.users (id) on delete cascade,
  press_1 text not null default 'Sales Team',
  press_2 text not null default 'Support Team',
  press_3 text not null default 'Billing',
  after_hours text not null default 'Voicemail',
  updated_at timestamptz not null default now()
);

-- Non-secret Telnyx settings only. NEVER store the Telnyx API key or SIP
-- password here: secrets belong in a Supabase Edge Function / vault.
create table if not exists public.telnyx_settings (
  user_id uuid primary key references auth.users (id) on delete cascade,
  caller_number text,
  sip_username text,
  enabled boolean not null default false,
  updated_at timestamptz not null default now()
);

alter table public.ivr_settings enable row level security;
alter table public.telnyx_settings enable row level security;

drop policy if exists "ivr_settings owner all" on public.ivr_settings;
create policy "ivr_settings owner all" on public.ivr_settings
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "telnyx_settings owner all" on public.telnyx_settings;
create policy "telnyx_settings owner all" on public.telnyx_settings
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- Voicemail (Telnyx native voicemail on the SIP number). The
-- voicemail-webhook Edge Function inserts one row per deposited message
-- and copies the recording into the private "voicemails" Storage bucket
-- at <user_id>/<voicemail_id>.<ext>, because Telnyx recording URLs expire.
create table if not exists public.voicemails (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  from_number text,
  to_number text,
  recording_path text,
  recording_url text,
  duration_seconds integer,
  heard boolean not null default false,
  status text not null default 'ready',
  call_session_id text,
  created_at timestamptz not null default now()
);

-- Webhook retries must not duplicate a voicemail.
create unique index if not exists voicemails_call_session_id_key
  on public.voicemails (call_session_id)
  where call_session_id is not null;

alter table public.voicemails enable row level security;

drop policy if exists "voicemails owner all" on public.voicemails;
create policy "voicemails owner all" on public.voicemails
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- Private bucket for voicemail audio. The Edge Function uploads with the
-- service role; the app reads/deletes only its own folder via signed URLs.
insert into storage.buckets (id, name, public)
values ('voicemails', 'voicemails', false)
on conflict (id) do nothing;

drop policy if exists "voicemails audio owner read" on storage.objects;
create policy "voicemails audio owner read" on storage.objects
  for select using (
    bucket_id = 'voicemails'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "voicemails audio owner delete" on storage.objects;
create policy "voicemails audio owner delete" on storage.objects
  for delete using (
    bucket_id = 'voicemails'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- Real Add Number (telnyx-numbers Edge Function buys via Telnyx API).
alter table public.virtual_numbers add column if not exists telnyx_order_id text;
alter table public.virtual_numbers add column if not exists monthly_cost numeric;

-- One row per real number per user (pending requests have no number).
create unique index if not exists virtual_numbers_user_phone_key
  on public.virtual_numbers (user_id, phone_number)
  where phone_number is not null;

-- Call recordings (Telnyx native trunking recording: inbound per number,
-- outbound per outbound voice profile). The recordings-sync Edge
-- Function lists recordings via the Telnyx API, copies audio into the
-- private "recordings" Storage bucket at <user_id>/<recording_id>.<ext>
-- (Telnyx download URLs expire), and transcribes with Telnyx STT using
-- the same TELNYX_API_KEY. One row per Telnyx recording.
create table if not exists public.recordings (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  telnyx_recording_id text,
  call_session_id text,
  direction text check (direction in ('incoming', 'outgoing')),
  from_number text,
  to_number text,
  recording_path text,
  duration_seconds integer,
  transcript text,
  transcript_status text not null default 'pending',
  status text not null default 'ready',
  recorded_at timestamptz,
  created_at timestamptz not null default now()
);

create unique index if not exists recordings_telnyx_id_key
  on public.recordings (telnyx_recording_id)
  where telnyx_recording_id is not null;

-- AI call summary (summarize-recording Edge Function, Gemini).
-- summary_status: 'none' | 'pending' | 'done' | 'failed'.
alter table public.recordings add column if not exists ai_summary text;
alter table public.recordings
  add column if not exists summary_status text not null default 'none';

alter table public.recordings enable row level security;
drop policy if exists "recordings owner all" on public.recordings;
create policy "recordings owner all" on public.recordings
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

insert into storage.buckets (id, name, public)
values ('recordings', 'recordings', false)
on conflict (id) do nothing;

drop policy if exists "recordings audio owner read" on storage.objects;
create policy "recordings audio owner read" on storage.objects
  for select using (
    bucket_id = 'recordings'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "recordings audio owner delete" on storage.objects;
create policy "recordings audio owner delete" on storage.objects
  for delete using (
    bucket_id = 'recordings'
    and (storage.foldername(name))[1] = auth.uid()::text
  );
