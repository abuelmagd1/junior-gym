-- ============================================================================
-- JUNIOR GYM — Supabase schema + Row-Level Security
-- ============================================================================
-- This file is the actual authorization boundary. Everything the Flutter
-- app hides in the UI is enforced again here, at the query level, so a
-- Junior account can never retrieve male data no matter what the client
-- sends — manipulated routes, IDs, or request bodies included.
--
-- Run this in the Supabase SQL editor (or via `supabase db push` if you use
-- the CLI with migrations). Run top to bottom, once.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. ROLES
-- ----------------------------------------------------------------------------
create type public.app_role as enum ('super_junior', 'junior');
create type public.member_gender as enum ('male', 'female');

-- One row per authenticated user, linking auth.users -> role.
-- A user's role is NEVER read from anything the client sends — only from
-- this table, looked up by auth.uid().
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  full_name text not null,
  role public.app_role not null default 'junior',
  disabled boolean not null default false,
  created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

-- ----------------------------------------------------------------------------
-- 2. HELPER: current_role()
-- ----------------------------------------------------------------------------
-- SECURITY DEFINER so it can read `profiles` regardless of the caller's own
-- row-level policy, without opening profiles up more broadly. This is the
-- single function every other policy calls — one source of truth for "who
-- is asking", matching the brief's "no scattered `if role == ...`" rule.
--
-- Defined BEFORE any policy that references it — Postgres resolves
-- `public.current_role()` at policy-creation time, so the function must
-- already exist. (This ordering was the bug in the previous version of
-- this file: the profiles policies below called it before it was defined.)
create or replace function public.current_role()
returns public.app_role
language sql
security definer
set search_path = public
stable
as $$
  select role from public.profiles where id = auth.uid() and disabled = false;
$$;

-- A super_junior needs to see the user list (name, role, email, disabled)
-- to manage it from inside the app. Client code can't read `auth.users`
-- directly (and shouldn't be able to) — this SECURITY DEFINER function is
-- the one narrow, audited door: it only returns rows, and only runs at
-- all, when the CALLER is already a super_junior. A junior calling this
-- gets an empty result, not an error that reveals anything.
create or replace function public.list_profiles()
returns table (
  id uuid,
  full_name text,
  role public.app_role,
  disabled boolean,
  email text,
  created_at timestamptz
)
language sql
security definer
set search_path = public
stable
as $$
  select p.id, p.full_name, p.role, p.disabled, u.email, p.created_at
  from public.profiles p
  join auth.users u on u.id = p.id
  where public.current_role() = 'super_junior'
  order by p.created_at desc;
$$;

grant execute on function public.list_profiles() to authenticated;

-- A user may read their own profile only (needed so the app can determine
-- its own role/menu). Nobody can read anyone else's profile row, and only
-- a super_junior can change roles (see policies below).
create policy "profiles_select_own"
  on public.profiles for select
  using (id = auth.uid());

create policy "profiles_select_super_junior_all"
  on public.profiles for select
  using (public.current_role() = 'super_junior');

create policy "profiles_update_super_junior_only"
  on public.profiles for update
  using (public.current_role() = 'super_junior')
  with check (public.current_role() = 'super_junior');

-- Junior must never be able to write to profiles at all (no self role
-- escalation, no editing other users). No insert/delete policy for junior
-- is created — RLS defaults to deny when no policy matches.

-- ----------------------------------------------------------------------------
-- 3. MEMBERS
-- ----------------------------------------------------------------------------
create table public.members (
  id uuid primary key default gen_random_uuid(),
  full_name text not null,
  whatsapp_number text not null,
  gender public.member_gender not null,
  created_by uuid not null references auth.users (id),
  created_at timestamptz not null default now(),
  deleted_at timestamptz -- soft delete, per audit recommendation (§23)
);

alter table public.members enable row level security;

-- SELECT: super_junior sees everyone; junior sees female-only, and never
-- sees soft-deleted rows. This is the query-level scoping that replaces
-- "fetch all, filter in Dart" — a junior's SELECT literally cannot return
-- male rows, regardless of what the client asks for.
create policy "members_select_scoped"
  on public.members for select
  using (
    deleted_at is null
    and (
      public.current_role() = 'super_junior'
      or (public.current_role() = 'junior' and gender = 'female')
    )
  );

-- INSERT: super_junior can create either gender. Junior can only ever
-- insert gender = 'female' — enforced in WITH CHECK, so a manipulated
-- request body with gender: 'male' is rejected server-side even if the
-- Flutter form were bypassed entirely.
create policy "members_insert_scoped"
  on public.members for insert
  with check (
    public.current_role() = 'super_junior'
    or (public.current_role() = 'junior' and gender = 'female')
  );

-- UPDATE: same scope for USING (which rows you may touch) and WITH CHECK
-- (what the row is allowed to look like afterwards) — this is what stops
-- a junior from editing a female member's gender to 'male', or vice versa,
-- and stops any update touching a male row at all.
create policy "members_update_scoped"
  on public.members for update
  using (
    public.current_role() = 'super_junior'
    or (public.current_role() = 'junior' and gender = 'female')
  )
  with check (
    public.current_role() = 'super_junior'
    or (public.current_role() = 'junior' and gender = 'female')
  );

-- DELETE: restricted to super_junior. Junior has no delete policy at all
-- (default deny). In the app, "delete" should call a soft-delete RPC
-- (see below) rather than a hard DELETE, to protect subscription history.
create policy "members_delete_super_junior_only"
  on public.members for delete
  using (public.current_role() = 'super_junior');

create index members_gender_idx on public.members (gender) where deleted_at is null;
create index members_name_search_idx on public.members using gin (to_tsvector('simple', full_name));

-- ----------------------------------------------------------------------------
-- 4. SUBSCRIPTIONS
-- ----------------------------------------------------------------------------
create table public.subscriptions (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references public.members (id) on delete cascade,
  start_date date not null,
  duration_months int not null check (duration_months in (1, 3, 6, 12)),
  end_date date not null, -- computed and stored at insert time (see RPC below); never edited directly
  created_by uuid not null references auth.users (id),
  created_at timestamptz not null default now()
);

alter table public.subscriptions enable row level security;

-- Scope is derived by joining back to the member's gender — a junior can
-- only ever see/create subscription rows attached to a female member. This
-- is what stops "renew a male subscription by guessing the ID": the row
-- simply isn't visible or writable to begin with.
create policy "subscriptions_select_scoped"
  on public.subscriptions for select
  using (
    exists (
      select 1 from public.members m
      where m.id = subscriptions.member_id
        and m.deleted_at is null
        and (
          public.current_role() = 'super_junior'
          or (public.current_role() = 'junior' and m.gender = 'female')
        )
    )
  );

create policy "subscriptions_insert_scoped"
  on public.subscriptions for insert
  with check (
    exists (
      select 1 from public.members m
      where m.id = subscriptions.member_id
        and (
          public.current_role() = 'super_junior'
          or (public.current_role() = 'junior' and m.gender = 'female')
        )
    )
  );

-- No update/delete policy on subscriptions at all: history is append-only,
-- per the audit finding that renewal must never overwrite past records.
-- "Renew" always means INSERT a new row.

create index subscriptions_member_idx on public.subscriptions (member_id, start_date desc);

-- ----------------------------------------------------------------------------
-- 5. RENEW-SUBSCRIPTION RPC — one source of truth for date math
-- ----------------------------------------------------------------------------
-- Calendar-month arithmetic lives here, server-side, so "1 month" always
-- means a calendar month (handles Jan 31 -> Feb 28/29 correctly) and the
-- same function is used whether the call comes from Add Member or Renew.
-- SECURITY INVOKER (default) so the caller's own RLS still applies — this
-- RPC does not bypass authorization, it just centralizes the date math.
create or replace function public.create_subscription(
  p_member_id uuid,
  p_start_date date,
  p_duration_months int
)
returns public.subscriptions
language plpgsql
security invoker
as $$
declare
  v_end_date date;
  v_row public.subscriptions;
begin
  if p_duration_months not in (1, 3, 6, 12) then
    raise exception 'Invalid duration_months: %', p_duration_months;
  end if;

  -- (p_start_date + n months) using Postgres' own calendar-aware interval
  -- arithmetic, then step back a day so a "1 month" period from Jan 1
  -- reads as Jan 1 -> Jan 31, not Jan 1 -> Feb 1.
  v_end_date := (p_start_date + (p_duration_months || ' months')::interval - interval '1 day')::date;

  insert into public.subscriptions (member_id, start_date, duration_months, end_date, created_by)
  values (p_member_id, p_start_date, p_duration_months, v_end_date, auth.uid())
  returning * into v_row;

  return v_row;
end;
$$;

-- ----------------------------------------------------------------------------
-- 6. SOFT-DELETE RPC
-- ----------------------------------------------------------------------------
create or replace function public.soft_delete_member(p_member_id uuid)
returns void
language sql
security invoker
as $$
  update public.members set deleted_at = now() where id = p_member_id;
$$;
-- RLS on the UPDATE policy above still governs who this succeeds for.

-- ============================================================================
-- Manual step after running this file:
-- Create the first super_junior by hand (Supabase Dashboard -> Authentication
-- -> add a user), then:
--   insert into public.profiles (id, full_name, role)
--   values ('<that user's auth uid>', 'Gym Owner', 'super_junior');
-- Every subsequent user should be created by that super_junior from inside
-- the app's (future) user-management screen — never by self-signup with a
-- client-chosen role.
-- ============================================================================
