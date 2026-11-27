-- Chaloo by Finitix — community backend (Airpool, Buddies, Train Friends, Cash Exchange)
-- Run this entire file once in the Supabase dashboard: SQL Editor → New query.
--
-- What it creates
--   1. Tables for airport pools, travel buddies, train journeys, cash exchange,
--      groups, conversations and messages.
--   2. SECURITY DEFINER RPCs used by the app. The tables are never readable
--      directly with the publishable key.
--   3. Realtime: the app only broadcasts "something changed" on the public
--      channel "chaloo-community". Message bodies are fetched through RPCs,
--      which check conversation membership.
--
-- Security model / honest limitations
--   * The app has no Supabase Auth session, so identity is a SHA-256 hash of
--     the verified mobile number computed on the device ("user_ref"). Raw phone
--     numbers are never stored in these tables and never returned by any RPC.
--   * Because there is no signed user JWT, a caller could pass another known
--     user_ref. Production hardening requires issuing a short-lived JWT after
--     the phone.email verification and switching RPCs to auth.uid().
--   * Exact train seats are stored but never returned by chaloo_train_list.
--   * No money is processed: Cash Exchange is a community listing only.
--   * Realtime broadcast is a hint channel. Clients also refresh every 25 s.
--
-- Requires migration 001 first.

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------------
-- Shared helpers
-- ---------------------------------------------------------------------------
create or replace function public.chaloo_new_id(p_prefix text)
returns text
language sql
volatile
as $$
  select p_prefix || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 8));
$$;

-- ---------------------------------------------------------------------------
-- Conversations and messages
-- ---------------------------------------------------------------------------
create table if not exists public.chaloo_conversations (
  id              text primary key,
  title           text not null default '',
  avatar_seed     integer not null default 0,
  is_group        boolean not null default false,
  created_by      text not null,
  created_at      timestamptz not null default now(),
  last_message_at timestamptz not null default now()
);

create table if not exists public.chaloo_conversation_members (
  conversation_id text not null references public.chaloo_conversations(id) on delete cascade,
  user_ref        text not null,
  display_name    text not null,
  avatar_seed     integer not null default 0,
  last_read_at    timestamptz,
  blocked         boolean not null default false,
  joined_at       timestamptz not null default now(),
  primary key (conversation_id, user_ref)
);

create table if not exists public.chaloo_messages (
  id              text primary key,
  conversation_id text not null references public.chaloo_conversations(id) on delete cascade,
  sender_ref      text not null,
  sender_name     text not null,
  body            text not null,
  created_at      timestamptz not null default now(),
  constraint chaloo_messages_body_check check (char_length(body) between 1 and 2000)
);

create index if not exists chaloo_messages_conversation_idx
  on public.chaloo_messages (conversation_id, created_at);
create index if not exists chaloo_members_user_idx
  on public.chaloo_conversation_members (user_ref);

-- ---------------------------------------------------------------------------
-- Airpool
-- ---------------------------------------------------------------------------
create table if not exists public.chaloo_airpool (
  id                 text primary key,
  user_ref           text not null,
  display_name       text not null,
  avatar_seed        integer not null default 0,
  airport            text not null,
  flight_number      text not null,
  travel_date        date not null,
  arrival_time       text not null,
  departure_city     text not null,
  final_destination  text not null,
  nearby_area        text not null,
  passengers         integer not null default 1,
  luggage            text not null default '',
  preferred_time     text not null default '',
  budget             numeric(10, 2) not null default 0,
  intro              text not null default '',
  airport_lat        double precision not null,
  airport_lng        double precision not null,
  destination_lat    double precision not null,
  destination_lng    double precision not null,
  status             text not null default 'open',
  created_at         timestamptz not null default now(),
  constraint chaloo_airpool_status_check check (status in ('open', 'closed'))
);

create index if not exists chaloo_airpool_date_idx
  on public.chaloo_airpool (travel_date);

create table if not exists public.chaloo_airpool_interests (
  airpool_id      text not null references public.chaloo_airpool(id) on delete cascade,
  user_ref        text not null,
  display_name    text not null,
  avatar_seed     integer not null default 0,
  conversation_id text references public.chaloo_conversations(id) on delete set null,
  created_at      timestamptz not null default now(),
  primary key (airpool_id, user_ref)
);

-- ---------------------------------------------------------------------------
-- Travel buddies
-- ---------------------------------------------------------------------------
create table if not exists public.chaloo_buddy_posts (
  id           text primary key,
  user_ref     text not null unique,
  display_name text not null,
  avatar_seed  integer not null default 0,
  age          integer not null default 0,
  from_name    text not null,
  to_name      text not null,
  travel_date  date not null,
  time_label   text not null,
  budget       numeric(10, 2) not null default 0,
  passengers   integer not null default 1,
  interests    text[] not null default '{}',
  intro        text not null default '',
  from_lat     double precision not null,
  from_lng     double precision not null,
  to_lat       double precision not null,
  to_lng       double precision not null,
  created_at   timestamptz not null default now()
);

create table if not exists public.chaloo_buddy_connections (
  post_id         text not null references public.chaloo_buddy_posts(id) on delete cascade,
  user_ref        text not null,
  display_name    text not null,
  avatar_seed     integer not null default 0,
  conversation_id text references public.chaloo_conversations(id) on delete set null,
  created_at      timestamptz not null default now(),
  primary key (post_id, user_ref)
);

-- ---------------------------------------------------------------------------
-- Train friends
-- ---------------------------------------------------------------------------
create table if not exists public.chaloo_train_profiles (
  user_ref     text primary key,
  display_name text not null,
  avatar_seed  integer not null default 0,
  age          integer not null default 0,
  train_number text not null,
  train_name   text not null,
  journey_date date not null,
  boarding     text not null,
  destination  text not null,
  coach_type   text not null,
  seat_private text not null default '',
  language     text not null default '',
  interests    text[] not null default '{}',
  intro        text not null default '',
  updated_at   timestamptz not null default now()
);

create table if not exists public.chaloo_train_connections (
  friend_ref      text not null,
  user_ref        text not null,
  display_name    text not null,
  avatar_seed     integer not null default 0,
  conversation_id text references public.chaloo_conversations(id) on delete set null,
  created_at      timestamptz not null default now(),
  primary key (friend_ref, user_ref)
);

-- ---------------------------------------------------------------------------
-- Cash exchange (listing only — no money is processed)
-- ---------------------------------------------------------------------------
create table if not exists public.chaloo_exchange (
  id              text primary key,
  user_ref        text not null,
  display_name    text not null,
  avatar_seed     integer not null default 0,
  direction       text not null,
  amount          numeric(10, 2) not null,
  location        text not null,
  lat             double precision not null,
  lng             double precision not null,
  method          text not null default '',
  availability    text not null default '',
  description     text not null default '',
  status          text not null default 'open',
  conversation_id text references public.chaloo_conversations(id) on delete set null,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  constraint chaloo_exchange_direction_check
    check (direction in ('cashToOnline', 'onlineToCash')),
  constraint chaloo_exchange_status_check
    check (status in ('open', 'matched', 'completed', 'cancelled')),
  constraint chaloo_exchange_amount_check check (amount between 100 and 5000)
);

create index if not exists chaloo_exchange_status_idx
  on public.chaloo_exchange (status, created_at desc);

create table if not exists public.chaloo_exchange_interests (
  request_id      text not null references public.chaloo_exchange(id) on delete cascade,
  user_ref        text not null,
  display_name    text not null,
  avatar_seed     integer not null default 0,
  conversation_id text references public.chaloo_conversations(id) on delete set null,
  created_at      timestamptz not null default now(),
  primary key (request_id, user_ref)
);

-- ---------------------------------------------------------------------------
-- Travel groups (created from an Airpool match or connected buddies)
-- ---------------------------------------------------------------------------
create table if not exists public.chaloo_groups (
  id              text primary key,
  name            text not null,
  kind            text not null,
  source          text not null,
  destination     text not null,
  source_lat      double precision not null,
  source_lng      double precision not null,
  destination_lat double precision not null,
  destination_lng double precision not null,
  travel_date     date not null,
  time_label      text not null,
  conversation_id text not null references public.chaloo_conversations(id) on delete cascade,
  created_by      text not null,
  created_at      timestamptz not null default now(),
  constraint chaloo_groups_kind_check check (kind in ('airpool', 'buddies'))
);

create table if not exists public.chaloo_group_members (
  group_id     text not null references public.chaloo_groups(id) on delete cascade,
  user_ref     text not null,
  display_name text not null,
  avatar_seed  integer not null default 0,
  primary key (group_id, user_ref)
);

alter table public.chaloo_conversations enable row level security;
alter table public.chaloo_conversation_members enable row level security;
alter table public.chaloo_messages enable row level security;
alter table public.chaloo_airpool enable row level security;
alter table public.chaloo_airpool_interests enable row level security;
alter table public.chaloo_buddy_posts enable row level security;
alter table public.chaloo_buddy_connections enable row level security;
alter table public.chaloo_train_profiles enable row level security;
alter table public.chaloo_train_connections enable row level security;
alter table public.chaloo_exchange enable row level security;
alter table public.chaloo_exchange_interests enable row level security;
alter table public.chaloo_groups enable row level security;
alter table public.chaloo_group_members enable row level security;

revoke all on table public.chaloo_conversations from anon, authenticated;
revoke all on table public.chaloo_conversation_members from anon, authenticated;
revoke all on table public.chaloo_messages from anon, authenticated;
revoke all on table public.chaloo_airpool from anon, authenticated;
revoke all on table public.chaloo_airpool_interests from anon, authenticated;
revoke all on table public.chaloo_buddy_posts from anon, authenticated;
revoke all on table public.chaloo_buddy_connections from anon, authenticated;
revoke all on table public.chaloo_train_profiles from anon, authenticated;
revoke all on table public.chaloo_train_connections from anon, authenticated;
revoke all on table public.chaloo_exchange from anon, authenticated;
revoke all on table public.chaloo_exchange_interests from anon, authenticated;
revoke all on table public.chaloo_groups from anon, authenticated;
revoke all on table public.chaloo_group_members from anon, authenticated;

-- ---------------------------------------------------------------------------
-- Internal helpers (not granted to anon)
-- ---------------------------------------------------------------------------
create or replace function public.chaloo_direct_conversation(
  p_a_ref   text,
  p_a_name  text,
  p_a_seed  integer,
  p_b_ref   text,
  p_b_name  text,
  p_b_seed  integer
)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v_id text;
begin
  if coalesce(trim(p_a_ref), '') = '' or coalesce(trim(p_b_ref), '') = '' then
    raise exception 'missing_user' using errcode = '22023';
  end if;
  if p_a_ref = p_b_ref then
    raise exception 'cannot_message_self' using errcode = '22023';
  end if;

  select c.id into v_id
  from public.chaloo_conversations c
  where c.is_group = false
    and exists (
      select 1 from public.chaloo_conversation_members m
      where m.conversation_id = c.id and m.user_ref = p_a_ref
    )
    and exists (
      select 1 from public.chaloo_conversation_members m
      where m.conversation_id = c.id and m.user_ref = p_b_ref
    )
  order by c.created_at
  limit 1;

  if v_id is null then
    v_id := public.chaloo_new_id('CV-');
    insert into public.chaloo_conversations (id, title, avatar_seed, is_group, created_by)
    values (v_id, '', 0, false, p_a_ref);
    insert into public.chaloo_conversation_members
      (conversation_id, user_ref, display_name, avatar_seed)
    values
      (v_id, p_a_ref, btrim(p_a_name), coalesce(p_a_seed, 0)),
      (v_id, p_b_ref, btrim(p_b_name), coalesce(p_b_seed, 0));
  else
    update public.chaloo_conversation_members
    set display_name = btrim(p_a_name), avatar_seed = coalesce(p_a_seed, 0)
    where conversation_id = v_id and user_ref = p_a_ref;
    update public.chaloo_conversation_members
    set display_name = btrim(p_b_name), avatar_seed = coalesce(p_b_seed, 0)
    where conversation_id = v_id and user_ref = p_b_ref;
  end if;

  return v_id;
end;
$$;

create or replace function public.chaloo_conversation_json(
  p_conversation_id text,
  p_user_ref        text
)
returns jsonb
language sql
security definer
set search_path = public
as $$
  with c as (
    select * from public.chaloo_conversations where id = p_conversation_id
  ),
  me as (
    select * from public.chaloo_conversation_members
    where conversation_id = p_conversation_id and user_ref = p_user_ref
  ),
  peer as (
    select * from public.chaloo_conversation_members
    where conversation_id = p_conversation_id and user_ref <> p_user_ref
    order by joined_at
    limit 1
  )
  select jsonb_build_object(
    'id', c.id,
    'title', case
      when c.is_group then c.title
      else coalesce((select display_name from peer), 'Chat')
    end,
    'avatar_seed', case
      when c.is_group then c.avatar_seed
      else coalesce((select avatar_seed from peer), 0)
    end,
    'is_group', c.is_group,
    'peer_ref', case when c.is_group then null else (select user_ref from peer) end,
    'blocked', coalesce((select blocked from me), false),
    'unread_count', (
      select count(*)
      from public.chaloo_messages m
      where m.conversation_id = c.id
        and m.sender_ref <> p_user_ref
        and m.created_at > coalesce(
          (select last_read_at from me),
          'epoch'::timestamptz
        )
    ),
    'members', coalesce((
      select jsonb_agg(
        jsonb_build_object(
          'id', cm.user_ref,
          'name', cm.display_name,
          'avatar_seed', cm.avatar_seed
        ) order by cm.joined_at
      )
      from public.chaloo_conversation_members cm
      where cm.conversation_id = c.id
    ), '[]'::jsonb),
    'last_message', (
      select to_jsonb(lm) - 'conversation_id'
      from public.chaloo_messages lm
      where lm.conversation_id = c.id
      order by lm.created_at desc
      limit 1
    ),
    'updated_at', c.last_message_at
  )
  from c;
$$;

create or replace function public.chaloo_message_json(p_id text)
returns jsonb
language sql
security definer
set search_path = public
as $$
  select to_jsonb(m) - 'conversation_id'
  from public.chaloo_messages m
  where m.id = p_id;
$$;

create or replace function public.chaloo_group_json(p_group_id text)
returns jsonb
language sql
security definer
set search_path = public
as $$
  select jsonb_build_object(
    'id', g.id,
    'name', g.name,
    'kind', g.kind,
    'source', g.source,
    'destination', g.destination,
    'source_lat', g.source_lat,
    'source_lng', g.source_lng,
    'destination_lat', g.destination_lat,
    'destination_lng', g.destination_lng,
    'travel_date', g.travel_date::text,
    'time_label', g.time_label,
    'conversation_id', g.conversation_id,
    'created_at', g.created_at,
    'members', coalesce((
      select jsonb_agg(
        jsonb_build_object(
          'id', gm.user_ref,
          'name', gm.display_name,
          'avatar_seed', gm.avatar_seed
        ) order by gm.display_name
      )
      from public.chaloo_group_members gm
      where gm.group_id = g.id
    ), '[]'::jsonb)
  )
  from public.chaloo_groups g
  where g.id = p_group_id;
$$;

create or replace function public.chaloo_is_member(p_conversation_id text, p_user_ref text)
returns boolean
language sql
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.chaloo_conversation_members
    where conversation_id = p_conversation_id and user_ref = p_user_ref
  );
$$;

-- ---------------------------------------------------------------------------
-- Airpool RPCs
-- ---------------------------------------------------------------------------
create or replace function public.chaloo_airpool_list(p_user_ref text)
returns jsonb
language sql
security definer
set search_path = public
as $$
  select coalesce(jsonb_agg(
    jsonb_build_object(
      'id', a.id,
      'user_ref', a.user_ref,
      'display_name', a.display_name,
      'avatar_seed', a.avatar_seed,
      'airport', a.airport,
      'flight_number', a.flight_number,
      'travel_date', a.travel_date::text,
      'arrival_time', a.arrival_time,
      'departure_city', a.departure_city,
      'final_destination', a.final_destination,
      'nearby_area', a.nearby_area,
      'passengers', a.passengers,
      'luggage', a.luggage,
      'preferred_time', a.preferred_time,
      'budget', a.budget,
      'intro', a.intro,
      'airport_lat', a.airport_lat,
      'airport_lng', a.airport_lng,
      'destination_lat', a.destination_lat,
      'destination_lng', a.destination_lng,
      'created_at', a.created_at,
      'interest_status', case when i.user_ref is null then null else 'connected' end,
      'interest_conversation_id', i.conversation_id
    ) order by a.travel_date, a.created_at
  ), '[]'::jsonb)
  from public.chaloo_airpool a
  left join public.chaloo_airpool_interests i
    on i.airpool_id = a.id and i.user_ref = p_user_ref
  where a.status = 'open';
$$;

create or replace function public.chaloo_airpool_create(
  p_user_ref          text,
  p_display_name      text,
  p_avatar_seed       integer,
  p_airport           text,
  p_flight_number     text,
  p_travel_date       date,
  p_arrival_time      text,
  p_departure_city    text,
  p_final_destination text,
  p_nearby_area       text,
  p_passengers        integer,
  p_luggage           text,
  p_preferred_time    text,
  p_budget            numeric,
  p_intro             text,
  p_airport_lat       double precision,
  p_airport_lng       double precision,
  p_destination_lat   double precision,
  p_destination_lng   double precision
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_id text := public.chaloo_new_id('AP-');
begin
  if coalesce(trim(p_user_ref), '') = '' then
    raise exception 'missing_user' using errcode = '22023';
  end if;
  if coalesce(trim(p_flight_number), '') = '' or coalesce(trim(p_airport), '') = '' then
    raise exception 'missing_flight' using errcode = '22023';
  end if;

  delete from public.chaloo_airpool
  where user_ref = p_user_ref and status = 'open';

  insert into public.chaloo_airpool (
    id, user_ref, display_name, avatar_seed, airport, flight_number,
    travel_date, arrival_time, departure_city, final_destination,
    nearby_area, passengers, luggage, preferred_time, budget, intro,
    airport_lat, airport_lng, destination_lat, destination_lng
  ) values (
    v_id, p_user_ref, btrim(p_display_name), coalesce(p_avatar_seed, 0),
    btrim(p_airport), upper(btrim(p_flight_number)), p_travel_date,
    btrim(p_arrival_time), btrim(p_departure_city), btrim(p_final_destination),
    btrim(p_nearby_area), greatest(coalesce(p_passengers, 1), 1),
    coalesce(p_luggage, ''), coalesce(p_preferred_time, ''),
    greatest(coalesce(p_budget, 0), 0), coalesce(p_intro, ''),
    p_airport_lat, p_airport_lng, p_destination_lat, p_destination_lng
  );

  return jsonb_build_object(
    'id', v_id,
    'user_ref', p_user_ref,
    'display_name', btrim(p_display_name),
    'avatar_seed', coalesce(p_avatar_seed, 0),
    'airport', btrim(p_airport),
    'flight_number', upper(btrim(p_flight_number)),
    'travel_date', p_travel_date::text,
    'arrival_time', btrim(p_arrival_time),
    'departure_city', btrim(p_departure_city),
    'final_destination', btrim(p_final_destination),
    'nearby_area', btrim(p_nearby_area),
    'passengers', greatest(coalesce(p_passengers, 1), 1),
    'luggage', coalesce(p_luggage, ''),
    'preferred_time', coalesce(p_preferred_time, ''),
    'budget', greatest(coalesce(p_budget, 0), 0),
    'intro', coalesce(p_intro, ''),
    'airport_lat', p_airport_lat,
    'airport_lng', p_airport_lng,
    'destination_lat', p_destination_lat,
    'destination_lng', p_destination_lng,
    'created_at', now(),
    'interest_status', null,
    'interest_conversation_id', null
  );
end;
$$;

create or replace function public.chaloo_airpool_connect(
  p_id           text,
  p_user_ref     text,
  p_display_name text,
  p_avatar_seed  integer
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_owner_ref  text;
  v_owner_name text;
  v_owner_seed integer;
  v_status     text;
  v_conv       text;
begin
  select user_ref, display_name, avatar_seed, status
    into v_owner_ref, v_owner_name, v_owner_seed, v_status
  from public.chaloo_airpool
  where id = p_id;

  if v_owner_ref is null then
    raise exception 'request_not_found' using errcode = 'P0002';
  end if;
  if v_owner_ref = p_user_ref then
    raise exception 'own_request' using errcode = '22023';
  end if;
  if v_status <> 'open' then
    raise exception 'request_closed' using errcode = '22023';
  end if;

  v_conv := public.chaloo_direct_conversation(
    p_user_ref, p_display_name, p_avatar_seed,
    v_owner_ref, v_owner_name, v_owner_seed
  );

  insert into public.chaloo_airpool_interests
    (airpool_id, user_ref, display_name, avatar_seed, conversation_id)
  values (p_id, p_user_ref, btrim(p_display_name), coalesce(p_avatar_seed, 0), v_conv)
  on conflict (airpool_id, user_ref) do update
    set conversation_id = coalesce(public.chaloo_airpool_interests.conversation_id, excluded.conversation_id);

  return jsonb_build_object(
    'conversation_id', v_conv,
    'interest_status', 'connected'
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- Travel buddy RPCs
-- ---------------------------------------------------------------------------
create or replace function public.chaloo_buddies_list(p_user_ref text)
returns jsonb
language sql
security definer
set search_path = public
as $$
  select jsonb_build_object(
    'me', (
      select jsonb_build_object(
        'id', b.id,
        'user_ref', b.user_ref,
        'display_name', b.display_name,
        'avatar_seed', b.avatar_seed,
        'age', b.age,
        'from_name', b.from_name,
        'to_name', b.to_name,
        'travel_date', b.travel_date::text,
        'time_label', b.time_label,
        'budget', b.budget,
        'passengers', b.passengers,
        'interests', to_jsonb(b.interests),
        'intro', b.intro,
        'from_lat', b.from_lat,
        'from_lng', b.from_lng,
        'to_lat', b.to_lat,
        'to_lng', b.to_lng,
        'created_at', b.created_at
      )
      from public.chaloo_buddy_posts b
      where b.user_ref = p_user_ref
    ),
    'buddies', coalesce((
      select jsonb_agg(
        jsonb_build_object(
          'id', b.id,
          'user_ref', b.user_ref,
          'display_name', b.display_name,
          'avatar_seed', b.avatar_seed,
          'age', b.age,
          'from_name', b.from_name,
          'to_name', b.to_name,
          'travel_date', b.travel_date::text,
          'time_label', b.time_label,
          'budget', b.budget,
          'passengers', b.passengers,
          'interests', to_jsonb(b.interests),
          'intro', b.intro,
          'from_lat', b.from_lat,
          'from_lng', b.from_lng,
          'to_lat', b.to_lat,
          'to_lng', b.to_lng,
          'created_at', b.created_at,
          'connection_status', case when bc.user_ref is null then null else 'connected' end,
          'conversation_id', bc.conversation_id
        ) order by b.travel_date, b.created_at
      )
      from public.chaloo_buddy_posts b
      left join public.chaloo_buddy_connections bc
        on bc.post_id = b.id and bc.user_ref = p_user_ref
      where b.user_ref <> p_user_ref
    ), '[]'::jsonb)
  );
$$;

create or replace function public.chaloo_buddy_create(
  p_user_ref     text,
  p_display_name text,
  p_avatar_seed  integer,
  p_age          integer,
  p_from_name    text,
  p_to_name      text,
  p_travel_date  date,
  p_time_label   text,
  p_budget       numeric,
  p_passengers   integer,
  p_interests    text[],
  p_intro        text,
  p_from_lat     double precision,
  p_from_lng     double precision,
  p_to_lat       double precision,
  p_to_lng       double precision
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_id text;
begin
  if coalesce(trim(p_user_ref), '') = '' then
    raise exception 'missing_user' using errcode = '22023';
  end if;
  if coalesce(trim(p_from_name), '') = '' or coalesce(trim(p_to_name), '') = '' then
    raise exception 'missing_route' using errcode = '22023';
  end if;

  insert into public.chaloo_buddy_posts (
    id, user_ref, display_name, avatar_seed, age, from_name, to_name,
    travel_date, time_label, budget, passengers, interests, intro,
    from_lat, from_lng, to_lat, to_lng
  ) values (
    public.chaloo_new_id('BD-'), p_user_ref, btrim(p_display_name),
    coalesce(p_avatar_seed, 0), greatest(coalesce(p_age, 0), 0),
    btrim(p_from_name), btrim(p_to_name), p_travel_date, btrim(p_time_label),
    greatest(coalesce(p_budget, 0), 0), greatest(coalesce(p_passengers, 1), 1),
    coalesce(p_interests, '{}'), coalesce(p_intro, ''),
    p_from_lat, p_from_lng, p_to_lat, p_to_lng
  )
  on conflict (user_ref) do update set
    display_name = excluded.display_name,
    avatar_seed  = excluded.avatar_seed,
    age          = excluded.age,
    from_name    = excluded.from_name,
    to_name      = excluded.to_name,
    travel_date  = excluded.travel_date,
    time_label   = excluded.time_label,
    budget       = excluded.budget,
    passengers   = excluded.passengers,
    interests    = excluded.interests,
    intro        = excluded.intro,
    from_lat     = excluded.from_lat,
    from_lng     = excluded.from_lng,
    to_lat       = excluded.to_lat,
    to_lng       = excluded.to_lng
  returning id into v_id;

  return jsonb_build_object('id', v_id);
end;
$$;

create or replace function public.chaloo_buddy_connect(
  p_id           text,
  p_user_ref     text,
  p_display_name text,
  p_avatar_seed  integer
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_owner_ref  text;
  v_owner_name text;
  v_owner_seed integer;
  v_conv       text;
begin
  select user_ref, display_name, avatar_seed
    into v_owner_ref, v_owner_name, v_owner_seed
  from public.chaloo_buddy_posts
  where id = p_id;

  if v_owner_ref is null then
    raise exception 'buddy_not_found' using errcode = 'P0002';
  end if;
  if v_owner_ref = p_user_ref then
    raise exception 'own_profile' using errcode = '22023';
  end if;

  v_conv := public.chaloo_direct_conversation(
    p_user_ref, p_display_name, p_avatar_seed,
    v_owner_ref, v_owner_name, v_owner_seed
  );

  insert into public.chaloo_buddy_connections
    (post_id, user_ref, display_name, avatar_seed, conversation_id)
  values (p_id, p_user_ref, btrim(p_display_name), coalesce(p_avatar_seed, 0), v_conv)
  on conflict (post_id, user_ref) do update
    set conversation_id = coalesce(public.chaloo_buddy_connections.conversation_id, excluded.conversation_id);

  return jsonb_build_object('conversation_id', v_conv);
end;
$$;

-- ---------------------------------------------------------------------------
-- Train friend RPCs
-- ---------------------------------------------------------------------------
create or replace function public.chaloo_train_save(
  p_user_ref     text,
  p_display_name text,
  p_avatar_seed  integer,
  p_age          integer,
  p_train_number text,
  p_train_name   text,
  p_journey_date date,
  p_boarding     text,
  p_destination  text,
  p_coach_type   text,
  p_seat         text,
  p_language     text,
  p_interests    text[],
  p_intro        text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
begin
  if coalesce(trim(p_user_ref), '') = '' then
    raise exception 'missing_user' using errcode = '22023';
  end if;
  if coalesce(trim(p_train_number), '') = '' or coalesce(trim(p_train_name), '') = '' then
    raise exception 'missing_train' using errcode = '22023';
  end if;

  insert into public.chaloo_train_profiles (
    user_ref, display_name, avatar_seed, age, train_number, train_name,
    journey_date, boarding, destination, coach_type, seat_private,
    language, interests, intro, updated_at
  ) values (
    p_user_ref, btrim(p_display_name), coalesce(p_avatar_seed, 0),
    greatest(coalesce(p_age, 0), 0), btrim(p_train_number), btrim(p_train_name),
    p_journey_date, btrim(p_boarding), btrim(p_destination), btrim(p_coach_type),
    coalesce(p_seat, ''), coalesce(p_language, ''), coalesce(p_interests, '{}'),
    coalesce(p_intro, ''), now()
  )
  on conflict (user_ref) do update set
    display_name = excluded.display_name,
    avatar_seed  = excluded.avatar_seed,
    age          = excluded.age,
    train_number = excluded.train_number,
    train_name   = excluded.train_name,
    journey_date = excluded.journey_date,
    boarding     = excluded.boarding,
    destination  = excluded.destination,
    coach_type   = excluded.coach_type,
    seat_private = excluded.seat_private,
    language     = excluded.language,
    interests    = excluded.interests,
    intro        = excluded.intro,
    updated_at   = now();

  return jsonb_build_object('ok', true);
end;
$$;

create or replace function public.chaloo_train_list(p_user_ref text)
returns jsonb
language sql
security definer
set search_path = public
as $$
  select jsonb_build_object(
    'me', (
      select jsonb_build_object(
        'train_number', tp.train_number,
        'train_name', tp.train_name,
        'journey_date', tp.journey_date::text,
        'boarding', tp.boarding,
        'destination', tp.destination,
        'coach_type', tp.coach_type,
        'seat', tp.seat_private,
        'language', tp.language,
        'interests', to_jsonb(tp.interests),
        'intro', tp.intro
      )
      from public.chaloo_train_profiles tp
      where tp.user_ref = p_user_ref
    ),
    'friends', coalesce((
      select jsonb_agg(
        jsonb_build_object(
          'id', tp.user_ref,
          'user_ref', tp.user_ref,
          'display_name', tp.display_name,
          'avatar_seed', tp.avatar_seed,
          'age', tp.age,
          'train_number', tp.train_number,
          'train_name', tp.train_name,
          'journey_date', tp.journey_date::text,
          'boarding', tp.boarding,
          'destination', tp.destination,
          'coach_type', tp.coach_type,
          'language', tp.language,
          'interests', to_jsonb(tp.interests),
          'intro', tp.intro,
          'connection_status', case when tc.user_ref is null then null else 'connected' end,
          'conversation_id', tc.conversation_id
        ) order by tp.journey_date, tp.display_name
      )
      from public.chaloo_train_profiles tp
      left join public.chaloo_train_connections tc
        on tc.friend_ref = tp.user_ref and tc.user_ref = p_user_ref
      where tp.user_ref <> p_user_ref
    ), '[]'::jsonb)
  );
$$;

create or replace function public.chaloo_train_connect(
  p_friend_ref   text,
  p_user_ref     text,
  p_display_name text,
  p_avatar_seed  integer
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_friend_name text;
  v_friend_seed integer;
  v_conv        text;
begin
  select display_name, avatar_seed
    into v_friend_name, v_friend_seed
  from public.chaloo_train_profiles
  where user_ref = p_friend_ref;

  if v_friend_name is null then
    raise exception 'traveller_not_found' using errcode = 'P0002';
  end if;
  if p_friend_ref = p_user_ref then
    raise exception 'own_profile' using errcode = '22023';
  end if;

  v_conv := public.chaloo_direct_conversation(
    p_user_ref, p_display_name, p_avatar_seed,
    p_friend_ref, v_friend_name, v_friend_seed
  );

  insert into public.chaloo_train_connections
    (friend_ref, user_ref, display_name, avatar_seed, conversation_id)
  values (p_friend_ref, p_user_ref, btrim(p_display_name), coalesce(p_avatar_seed, 0), v_conv)
  on conflict (friend_ref, user_ref) do update
    set conversation_id = coalesce(public.chaloo_train_connections.conversation_id, excluded.conversation_id);

  insert into public.chaloo_train_connections
    (friend_ref, user_ref, display_name, avatar_seed, conversation_id)
  values (p_user_ref, p_friend_ref, v_friend_name, coalesce(v_friend_seed, 0), v_conv)
  on conflict (friend_ref, user_ref) do update
    set conversation_id = coalesce(public.chaloo_train_connections.conversation_id, excluded.conversation_id);

  return jsonb_build_object('conversation_id', v_conv);
end;
$$;

-- ---------------------------------------------------------------------------
-- Cash exchange RPCs
-- ---------------------------------------------------------------------------
create or replace function public.chaloo_exchange_list(p_user_ref text)
returns jsonb
language sql
security definer
set search_path = public
as $$
  select coalesce(jsonb_agg(
    jsonb_build_object(
      'id', e.id,
      'user_ref', e.user_ref,
      'display_name', e.display_name,
      'avatar_seed', e.avatar_seed,
      'direction', e.direction,
      'amount', e.amount,
      'location', e.location,
      'lat', e.lat,
      'lng', e.lng,
      'method', e.method,
      'availability', e.availability,
      'description', e.description,
      'status', e.status,
      'conversation_id', e.conversation_id,
      'created_at', e.created_at
    ) order by e.created_at desc
  ), '[]'::jsonb)
  from public.chaloo_exchange e
  where e.user_ref = p_user_ref
     or e.status in ('open', 'matched');
$$;

create or replace function public.chaloo_exchange_create(
  p_user_ref     text,
  p_display_name text,
  p_avatar_seed  integer,
  p_direction    text,
  p_amount       numeric,
  p_location     text,
  p_lat          double precision,
  p_lng          double precision,
  p_method       text,
  p_availability text,
  p_description  text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_id text := public.chaloo_new_id('EX-');
begin
  if coalesce(trim(p_user_ref), '') = '' then
    raise exception 'missing_user' using errcode = '22023';
  end if;
  if p_direction not in ('cashToOnline', 'onlineToCash') then
    raise exception 'invalid_direction' using errcode = '22023';
  end if;
  if p_amount is null or p_amount < 100 or p_amount > 5000 then
    raise exception 'invalid_amount' using errcode = '22023';
  end if;

  insert into public.chaloo_exchange (
    id, user_ref, display_name, avatar_seed, direction, amount, location,
    lat, lng, method, availability, description, status
  ) values (
    v_id, p_user_ref, btrim(p_display_name), coalesce(p_avatar_seed, 0),
    p_direction, p_amount, btrim(p_location), p_lat, p_lng,
    coalesce(p_method, ''), coalesce(p_availability, ''),
    coalesce(p_description, ''), 'open'
  );

  return jsonb_build_object(
    'id', v_id,
    'user_ref', p_user_ref,
    'display_name', btrim(p_display_name),
    'avatar_seed', coalesce(p_avatar_seed, 0),
    'direction', p_direction,
    'amount', p_amount,
    'location', btrim(p_location),
    'lat', p_lat,
    'lng', p_lng,
    'method', coalesce(p_method, ''),
    'availability', coalesce(p_availability, ''),
    'description', coalesce(p_description, ''),
    'status', 'open',
    'conversation_id', null,
    'created_at', now()
  );
end;
$$;

create or replace function public.chaloo_exchange_connect(
  p_id           text,
  p_user_ref     text,
  p_display_name text,
  p_avatar_seed  integer
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_owner_ref  text;
  v_owner_name text;
  v_owner_seed integer;
  v_status     text;
  v_conv       text;
begin
  select user_ref, display_name, avatar_seed, status
    into v_owner_ref, v_owner_name, v_owner_seed, v_status
  from public.chaloo_exchange
  where id = p_id
  for update;

  if v_owner_ref is null then
    raise exception 'request_not_found' using errcode = 'P0002';
  end if;
  if v_owner_ref = p_user_ref then
    raise exception 'own_request' using errcode = '22023';
  end if;
  if v_status <> 'open' then
    raise exception 'request_closed' using errcode = '22023';
  end if;

  v_conv := public.chaloo_direct_conversation(
    p_user_ref, p_display_name, p_avatar_seed,
    v_owner_ref, v_owner_name, v_owner_seed
  );

  insert into public.chaloo_exchange_interests
    (request_id, user_ref, display_name, avatar_seed, conversation_id)
  values (p_id, p_user_ref, btrim(p_display_name), coalesce(p_avatar_seed, 0), v_conv)
  on conflict (request_id, user_ref) do update
    set conversation_id = coalesce(public.chaloo_exchange_interests.conversation_id, excluded.conversation_id);

  update public.chaloo_exchange
  set status = 'matched', conversation_id = v_conv, updated_at = now()
  where id = p_id;

  return jsonb_build_object('conversation_id', v_conv);
end;
$$;

create or replace function public.chaloo_exchange_set_status(
  p_id       text,
  p_user_ref text,
  p_status   text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_owner text;
begin
  if p_status not in ('completed', 'cancelled') then
    raise exception 'invalid_status' using errcode = '22023';
  end if;
  select user_ref into v_owner from public.chaloo_exchange where id = p_id;
  if v_owner is null then
    raise exception 'request_not_found' using errcode = 'P0002';
  end if;
  if v_owner <> p_user_ref then
    raise exception 'not_owner' using errcode = '42501';
  end if;
  update public.chaloo_exchange
  set status = p_status, updated_at = now()
  where id = p_id;
  return jsonb_build_object('ok', true, 'status', p_status);
end;
$$;

-- ---------------------------------------------------------------------------
-- Group RPCs
-- ---------------------------------------------------------------------------
create or replace function public.chaloo_group_create(
  p_user_ref     text,
  p_display_name text,
  p_avatar_seed  integer,
  p_name         text,
  p_kind         text,
  p_source       text,
  p_destination  text,
  p_source_lat   double precision,
  p_source_lng   double precision,
  p_dest_lat     double precision,
  p_dest_lng     double precision,
  p_travel_date  date,
  p_time_label   text,
  p_member_refs  text[],
  p_member_names text[],
  p_member_seeds integer[]
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_group_id text := public.chaloo_new_id('GR-');
  v_conv_id  text := public.chaloo_new_id('CV-');
  v_name     text := btrim(coalesce(nullif(p_name, ''), 'Travel group'));
  i          integer;
  v_ref      text;
  v_member   text;
  v_seed     integer;
begin
  if coalesce(trim(p_user_ref), '') = '' then
    raise exception 'missing_user' using errcode = '22023';
  end if;
  if p_kind not in ('airpool', 'buddies') then
    raise exception 'invalid_kind' using errcode = '22023';
  end if;
  if coalesce(array_length(p_member_refs, 1), 0)
     <> coalesce(array_length(p_member_names, 1), 0) then
    raise exception 'invalid_members' using errcode = '22023';
  end if;

  insert into public.chaloo_conversations
    (id, title, avatar_seed, is_group, created_by)
  values (v_conv_id, v_name, coalesce(p_avatar_seed, 0), true, p_user_ref);

  insert into public.chaloo_groups (
    id, name, kind, source, destination, source_lat, source_lng,
    destination_lat, destination_lng, travel_date, time_label,
    conversation_id, created_by
  ) values (
    v_group_id, v_name, p_kind, btrim(p_source), btrim(p_destination),
    p_source_lat, p_source_lng, p_dest_lat, p_dest_lng,
    p_travel_date, btrim(p_time_label), v_conv_id, p_user_ref
  );

  insert into public.chaloo_conversation_members
    (conversation_id, user_ref, display_name, avatar_seed)
  values (v_conv_id, p_user_ref, btrim(p_display_name), coalesce(p_avatar_seed, 0))
  on conflict (conversation_id, user_ref) do nothing;

  insert into public.chaloo_group_members
    (group_id, user_ref, display_name, avatar_seed)
  values (v_group_id, p_user_ref, btrim(p_display_name), coalesce(p_avatar_seed, 0))
  on conflict (group_id, user_ref) do nothing;

  for i in 1 .. coalesce(array_length(p_member_refs, 1), 0) loop
    v_ref    := p_member_refs[i];
    v_member := p_member_names[i];
    v_seed   := coalesce(p_member_seeds[i], 0);
    if v_ref is null or v_ref = '' or v_ref = p_user_ref then
      continue;
    end if;

    insert into public.chaloo_conversation_members
      (conversation_id, user_ref, display_name, avatar_seed)
    values (v_conv_id, v_ref, btrim(v_member), v_seed)
    on conflict (conversation_id, user_ref) do update
      set display_name = excluded.display_name,
          avatar_seed  = excluded.avatar_seed;

    insert into public.chaloo_group_members
      (group_id, user_ref, display_name, avatar_seed)
    values (v_group_id, v_ref, btrim(v_member), v_seed)
    on conflict (group_id, user_ref) do update
      set display_name = excluded.display_name,
          avatar_seed  = excluded.avatar_seed;
  end loop;

  return public.chaloo_group_json(v_group_id);
end;
$$;

create or replace function public.chaloo_groups_list(p_user_ref text)
returns jsonb
language sql
security definer
set search_path = public
as $$
  select coalesce(jsonb_agg(
    public.chaloo_group_json(g.id) order by g.travel_date, g.created_at
  ), '[]'::jsonb)
  from public.chaloo_groups g
  where exists (
    select 1 from public.chaloo_group_members gm
    where gm.group_id = g.id and gm.user_ref = p_user_ref
  );
$$;

-- ---------------------------------------------------------------------------
-- Chat RPCs
-- ---------------------------------------------------------------------------
create or replace function public.chaloo_conversation_open(
  p_user_ref     text,
  p_display_name text,
  p_avatar_seed  integer,
  p_peer_ref     text,
  p_peer_name    text,
  p_peer_seed    integer
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_conv text;
begin
  v_conv := public.chaloo_direct_conversation(
    p_user_ref, p_display_name, p_avatar_seed,
    p_peer_ref, p_peer_name, p_peer_seed
  );
  return jsonb_build_object('conversation_id', v_conv);
end;
$$;

create or replace function public.chaloo_conversations_list(p_user_ref text)
returns jsonb
language sql
security definer
set search_path = public
as $$
  select coalesce(jsonb_agg(
    public.chaloo_conversation_json(c.id, p_user_ref)
    order by c.last_message_at desc
  ), '[]'::jsonb)
  from public.chaloo_conversations c
  join public.chaloo_conversation_members m
    on m.conversation_id = c.id and m.user_ref = p_user_ref;
$$;

create or replace function public.chaloo_conversation_get(
  p_id       text,
  p_user_ref text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_json jsonb;
begin
  if not public.chaloo_is_member(p_id, p_user_ref) then
    raise exception 'not_a_member' using errcode = '42501';
  end if;

  v_json := public.chaloo_conversation_json(p_id, p_user_ref);
  if v_json is null then
    raise exception 'conversation_not_found' using errcode = 'P0002';
  end if;

  return jsonb_set(
    v_json,
    '{messages}',
    coalesce((
      select jsonb_agg(to_jsonb(m) - 'conversation_id' order by m.created_at)
      from public.chaloo_messages m
      where m.conversation_id = p_id
    ), '[]'::jsonb)
  );
end;
$$;

create or replace function public.chaloo_message_send(
  p_id        text,
  p_user_ref  text,
  p_sender    text,
  p_body      text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_member public.chaloo_conversation_members;
  v_msg_id text := public.chaloo_new_id('MG-');
begin
  select * into v_member
  from public.chaloo_conversation_members
  where conversation_id = p_id and user_ref = p_user_ref;

  if v_member.user_ref is null then
    raise exception 'not_a_member' using errcode = '42501';
  end if;
  if v_member.blocked then
    raise exception 'conversation_blocked' using errcode = '42501';
  end if;
  if char_length(btrim(coalesce(p_body, ''))) < 1 then
    raise exception 'empty_message' using errcode = '22023';
  end if;

  insert into public.chaloo_messages
    (id, conversation_id, sender_ref, sender_name, body)
  values (v_msg_id, p_id, p_user_ref, btrim(p_sender), btrim(p_body));

  update public.chaloo_conversations
  set last_message_at = now()
  where id = p_id;

  update public.chaloo_conversation_members
  set last_read_at = now()
  where conversation_id = p_id and user_ref = p_user_ref;

  return public.chaloo_message_json(v_msg_id);
end;
$$;

create or replace function public.chaloo_conversation_read(
  p_id       text,
  p_user_ref text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.chaloo_is_member(p_id, p_user_ref) then
    raise exception 'not_a_member' using errcode = '42501';
  end if;
  update public.chaloo_conversation_members
  set last_read_at = now()
  where conversation_id = p_id and user_ref = p_user_ref;
  return jsonb_build_object('ok', true);
end;
$$;

create or replace function public.chaloo_conversation_block(
  p_id       text,
  p_user_ref text,
  p_blocked  boolean
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.chaloo_is_member(p_id, p_user_ref) then
    raise exception 'not_a_member' using errcode = '42501';
  end if;
  update public.chaloo_conversation_members
  set blocked = coalesce(p_blocked, false)
  where conversation_id = p_id and user_ref = p_user_ref;
  return jsonb_build_object('ok', true, 'blocked', coalesce(p_blocked, false));
end;
$$;

-- ---------------------------------------------------------------------------
-- Permissions: only the RPCs listed here are callable with the publishable key
-- ---------------------------------------------------------------------------
revoke all on function public.chaloo_new_id(text) from public;
revoke all on function public.chaloo_new_id(text) from anon, authenticated;
revoke all on function public.chaloo_direct_conversation(text, text, integer, text, text, integer) from public;
revoke all on function public.chaloo_direct_conversation(text, text, integer, text, text, integer) from anon, authenticated;
revoke all on function public.chaloo_conversation_json(text, text) from public;
revoke all on function public.chaloo_conversation_json(text, text) from anon, authenticated;
revoke all on function public.chaloo_message_json(text) from public;
revoke all on function public.chaloo_message_json(text) from anon, authenticated;
revoke all on function public.chaloo_group_json(text) from public;
revoke all on function public.chaloo_group_json(text) from anon, authenticated;
revoke all on function public.chaloo_is_member(text, text) from public;
revoke all on function public.chaloo_is_member(text, text) from anon, authenticated;

revoke all on function public.chaloo_airpool_list(text) from public;
revoke all on function public.chaloo_airpool_create(text, text, integer, text, text, date, text, text, text, text, integer, text, text, numeric, text, double precision, double precision, double precision, double precision) from public;
revoke all on function public.chaloo_airpool_connect(text, text, text, integer) from public;
revoke all on function public.chaloo_buddies_list(text) from public;
revoke all on function public.chaloo_buddy_create(text, text, integer, integer, text, text, date, text, numeric, integer, text[], text, double precision, double precision, double precision, double precision) from public;
revoke all on function public.chaloo_buddy_connect(text, text, text, integer) from public;
revoke all on function public.chaloo_train_save(text, text, integer, integer, text, text, date, text, text, text, text, text, text[], text) from public;
revoke all on function public.chaloo_train_list(text) from public;
revoke all on function public.chaloo_train_connect(text, text, text, integer) from public;
revoke all on function public.chaloo_exchange_list(text) from public;
revoke all on function public.chaloo_exchange_create(text, text, integer, text, numeric, text, double precision, double precision, text, text, text) from public;
revoke all on function public.chaloo_exchange_connect(text, text, text, integer) from public;
revoke all on function public.chaloo_exchange_set_status(text, text, text) from public;
revoke all on function public.chaloo_group_create(text, text, integer, text, text, text, text, double precision, double precision, double precision, double precision, date, text, text[], text[], integer[]) from public;
revoke all on function public.chaloo_groups_list(text) from public;
revoke all on function public.chaloo_conversation_open(text, text, integer, text, text, integer) from public;
revoke all on function public.chaloo_conversations_list(text) from public;
revoke all on function public.chaloo_conversation_get(text, text) from public;
revoke all on function public.chaloo_message_send(text, text, text, text) from public;
revoke all on function public.chaloo_conversation_read(text, text) from public;
revoke all on function public.chaloo_conversation_block(text, text, boolean) from public;

grant execute on function public.chaloo_airpool_list(text) to anon, authenticated;
grant execute on function public.chaloo_airpool_create(text, text, integer, text, text, date, text, text, text, text, integer, text, text, numeric, text, double precision, double precision, double precision, double precision) to anon, authenticated;
grant execute on function public.chaloo_airpool_connect(text, text, text, integer) to anon, authenticated;
grant execute on function public.chaloo_buddies_list(text) to anon, authenticated;
grant execute on function public.chaloo_buddy_create(text, text, integer, integer, text, text, date, text, numeric, integer, text[], text, double precision, double precision, double precision, double precision) to anon, authenticated;
grant execute on function public.chaloo_buddy_connect(text, text, text, integer) to anon, authenticated;
grant execute on function public.chaloo_train_save(text, text, integer, integer, text, text, date, text, text, text, text, text, text[], text) to anon, authenticated;
grant execute on function public.chaloo_train_list(text) to anon, authenticated;
grant execute on function public.chaloo_train_connect(text, text, text, integer) to anon, authenticated;
grant execute on function public.chaloo_exchange_list(text) to anon, authenticated;
grant execute on function public.chaloo_exchange_create(text, text, integer, text, numeric, text, double precision, double precision, text, text, text) to anon, authenticated;
grant execute on function public.chaloo_exchange_connect(text, text, text, integer) to anon, authenticated;
grant execute on function public.chaloo_exchange_set_status(text, text, text) to anon, authenticated;
grant execute on function public.chaloo_group_create(text, text, integer, text, text, text, text, double precision, double precision, double precision, double precision, date, text, text[], text[], integer[]) to anon, authenticated;
grant execute on function public.chaloo_groups_list(text) to anon, authenticated;
grant execute on function public.chaloo_conversation_open(text, text, integer, text, text, integer) to anon, authenticated;
grant execute on function public.chaloo_conversations_list(text) to anon, authenticated;
grant execute on function public.chaloo_conversation_get(text, text) to anon, authenticated;
grant execute on function public.chaloo_message_send(text, text, text, text) to anon, authenticated;
grant execute on function public.chaloo_conversation_read(text, text) to anon, authenticated;
grant execute on function public.chaloo_conversation_block(text, text, boolean) to anon, authenticated;

-- ---------------------------------------------------------------------------
-- Moderation reports (write-only queue reviewed from the Supabase dashboard)
-- ---------------------------------------------------------------------------
create table if not exists public.chaloo_reports (
  id          text primary key,
  user_ref    text not null,
  target_type text not null,
  target_ref  text not null,
  reason      text not null,
  created_at  timestamptz not null default now()
);

alter table public.chaloo_reports enable row level security;
revoke all on table public.chaloo_reports from anon, authenticated;

create or replace function public.chaloo_report_create(
  p_user_ref    text,
  p_target_type text,
  p_target_ref  text,
  p_reason      text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_id text := public.chaloo_new_id('RP-');
begin
  if coalesce(trim(p_user_ref), '') = '' then
    raise exception 'missing_user' using errcode = '22023';
  end if;
  if p_target_type not in ('conversation', 'group', 'airpool', 'buddy', 'train', 'exchange') then
    raise exception 'invalid_target' using errcode = '22023';
  end if;
  if coalesce(trim(p_target_ref), '') = '' then
    raise exception 'missing_target' using errcode = '22023';
  end if;
  if char_length(btrim(coalesce(p_reason, ''))) < 3 then
    raise exception 'missing_reason' using errcode = '22023';
  end if;

  insert into public.chaloo_reports
    (id, user_ref, target_type, target_ref, reason)
  values
    (v_id, p_user_ref, p_target_type, btrim(p_target_ref),
     left(btrim(p_reason), 1000));

  return jsonb_build_object('ok', true, 'id', v_id);
end;
$$;

revoke all on function public.chaloo_report_create(text, text, text, text) from public;
revoke all on function public.chaloo_report_create(text, text, text, text) from anon, authenticated;
grant execute on function public.chaloo_report_create(text, text, text, text) to anon, authenticated;

-- Done. The app uses Realtime broadcast channel "chaloo-community" for change
-- hints; no additional Realtime publication settings are required.
