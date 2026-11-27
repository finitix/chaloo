-- Chaloo by Finitix — Supabase setup
-- Run this entire file once in the Supabase dashboard: SQL Editor → New query.
--
-- What it creates
--   1. public.profiles          — one row per verified mobile number
--   2. RPCs used by the app      — profiles stay hidden from direct anon access
--   3. storage bucket "kyc"      — private bucket for ID images and selfies
--
-- Security model
--   * The mobile app only receives the publishable (anon) key.
--   * The profiles table has RLS enabled with NO direct anon policies. The app
--     calls SECURITY DEFINER functions that only return one row for a known
--     phone number, never the whole table.
--   * The "kyc" bucket is private. Anonymous users may upload, but there is no
--     SELECT policy, so documents cannot be downloaded with the app key.
--   * Production hardening: issue a signed JWT after phone.email verification
--     and switch RLS to auth.uid() = user_id. Never put the secret key in the app.
--
-- After running this file, no further SQL is required for the app to work.

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------------
-- Profiles
-- ---------------------------------------------------------------------------
create table if not exists public.profiles (
  phone                   text primary key,
  full_name               text not null,
  username                text not null,
  gender                  text not null default 'preferNotToSay',
  date_of_birth           date not null,
  id_type                 text not null default 'aadhaar',
  id_submitted            boolean not null default false,
  selfie_submitted        boolean not null default false,
  id_document_path        text,
  selfie_path             text,
  bio                     text not null default '',
  avatar_seed             integer not null default 0,
  emergency_contact_name  text not null default '',
  emergency_contact_phone text not null default '',
  created_at              timestamptz not null default now(),
  updated_at              timestamptz not null default now(),
  constraint profiles_phone_format check (phone ~ '^[0-9]{10,15}$'),
  constraint profiles_gender_check check (
    gender in ('male', 'female', 'nonBinary', 'preferNotToSay')
  ),
  constraint profiles_id_type_check check (
    id_type in ('aadhaar', 'drivingLicence', 'passport', 'voterId')
  ),
  constraint profiles_username_format check (username ~ '^[a-z0-9_]{3,20}$')
);

create unique index if not exists profiles_username_lower_key
  on public.profiles (lower(username));

alter table public.profiles enable row level security;

-- No direct table policies for anon/authenticated: all access goes through RPCs.
revoke all on table public.profiles from anon, authenticated;

-- ---------------------------------------------------------------------------
-- RPC: read one profile by verified phone number
-- ---------------------------------------------------------------------------
create or replace function public.chaloo_get_profile(p_phone text)
returns jsonb
language sql
security definer
set search_path = public
as $$
  select to_jsonb(p) - 'phone' - 'id_document_path' - 'selfie_path'
  from public.profiles p
  where p.phone = regexp_replace(coalesce(p_phone, ''), '[^0-9]', '', 'g')
  limit 1;
$$;

-- ---------------------------------------------------------------------------
-- RPC: username availability
-- ---------------------------------------------------------------------------
create or replace function public.chaloo_username_available(p_username text)
returns boolean
language sql
security definer
set search_path = public
as $$
  select not exists (
    select 1
    from public.profiles
    where lower(username) = lower(btrim(coalesce(p_username, '')))
  );
$$;

-- ---------------------------------------------------------------------------
-- RPC: create or update a profile
-- ---------------------------------------------------------------------------
create or replace function public.chaloo_upsert_profile(
  p_phone                   text,
  p_full_name               text,
  p_username                text,
  p_gender                  text,
  p_date_of_birth           date,
  p_id_type                 text,
  p_id_submitted            boolean,
  p_selfie_submitted        boolean,
  p_bio                     text,
  p_avatar_seed             integer,
  p_emergency_contact_name  text,
  p_emergency_contact_phone text,
  p_id_document_path        text default null,
  p_selfie_path             text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_phone text := regexp_replace(coalesce(p_phone, ''), '[^0-9]', '', 'g');
  v_row   public.profiles;
begin
  if v_phone !~ '^[0-9]{10,15}$' then
    raise exception 'invalid_phone' using errcode = '22023';
  end if;
  if coalesce(p_username, '') !~ '^[a-z0-9_]{3,20}$' then
    raise exception 'invalid_username' using errcode = '22023';
  end if;

  insert into public.profiles as p (
    phone, full_name, username, gender, date_of_birth, id_type,
    id_submitted, selfie_submitted, id_document_path, selfie_path,
    bio, avatar_seed, emergency_contact_name, emergency_contact_phone,
    created_at, updated_at
  ) values (
    v_phone,
    btrim(p_full_name),
    lower(btrim(p_username)),
    p_gender,
    p_date_of_birth,
    p_id_type,
    coalesce(p_id_submitted, false),
    coalesce(p_selfie_submitted, false),
    p_id_document_path,
    p_selfie_path,
    coalesce(p_bio, ''),
    coalesce(p_avatar_seed, 0),
    coalesce(p_emergency_contact_name, ''),
    coalesce(p_emergency_contact_phone, ''),
    now(),
    now()
  )
  on conflict (phone) do update set
    full_name               = excluded.full_name,
    username                = excluded.username,
    gender                  = excluded.gender,
    date_of_birth           = excluded.date_of_birth,
    id_type                 = excluded.id_type,
    id_submitted            = p.id_submitted or excluded.id_submitted,
    selfie_submitted        = p.selfie_submitted or excluded.selfie_submitted,
    id_document_path        = coalesce(excluded.id_document_path, p.id_document_path),
    selfie_path             = coalesce(excluded.selfie_path, p.selfie_path),
    bio                     = excluded.bio,
    avatar_seed             = excluded.avatar_seed,
    emergency_contact_name  = excluded.emergency_contact_name,
    emergency_contact_phone = excluded.emergency_contact_phone,
    updated_at              = now()
  returning * into v_row;

  return to_jsonb(v_row) - 'phone' - 'id_document_path' - 'selfie_path';
exception
  when unique_violation then
    raise exception 'username_taken' using errcode = '23505';
end;
$$;

-- ---------------------------------------------------------------------------
-- Permissions
-- ---------------------------------------------------------------------------
revoke all on function public.chaloo_get_profile(text) from public;
revoke all on function public.chaloo_username_available(text) from public;
revoke all on function public.chaloo_upsert_profile(
  text, text, text, text, date, text, boolean, boolean, text, integer, text, text, text, text
) from public;

grant execute on function public.chaloo_get_profile(text) to anon, authenticated;
grant execute on function public.chaloo_username_available(text) to anon, authenticated;
grant execute on function public.chaloo_upsert_profile(
  text, text, text, text, date, text, boolean, boolean, text, integer, text, text, text, text
) to anon, authenticated;

-- ---------------------------------------------------------------------------
-- Private storage for ID documents and selfies
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'kyc',
  'kyc',
  false,
  5242880,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
  set public = false,
      file_size_limit = 5242880,
      allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp'];

drop policy if exists "chaloo_kyc_upload" on storage.objects;
create policy "chaloo_kyc_upload"
  on storage.objects
  for insert
  to anon, authenticated
  with check (bucket_id = 'kyc');

drop policy if exists "chaloo_kyc_update" on storage.objects;
create policy "chaloo_kyc_update"
  on storage.objects
  for update
  to anon, authenticated
  using (bucket_id = 'kyc')
  with check (bucket_id = 'kyc');

-- Deliberately no SELECT policy: documents are reviewable only from the
-- Supabase dashboard (or by a service-role backend), never by the app.
