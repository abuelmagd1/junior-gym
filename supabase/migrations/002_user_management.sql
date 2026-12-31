-- ============================================================================
-- Migration: user management support
-- Run this in the SQL Editor on your EXISTING project (the one where
-- schema.sql already ran). It only adds to what's there — nothing is
-- dropped, so your current members/subscriptions/profiles data is safe.
-- ============================================================================

-- 1. A super_junior can disable an account without deleting it (§33).
alter table public.profiles add column if not exists disabled boolean not null default false;

-- 2. current_role() now returns null for a disabled account, which makes
-- every RLS policy that checks `public.current_role() = '...'` fail closed
-- — a disabled user loses ALL access (members, subscriptions, everything)
-- the moment this flag flips, with no other code change needed anywhere.
create or replace function public.current_role()
returns public.app_role
language sql
security definer
set search_path = public
stable
as $$
  select role from public.profiles where id = auth.uid() and disabled = false;
$$;

-- 3. A super_junior needs to see the user list (name, role, email, disabled)
-- to manage it. Client code can't read `auth.users` directly (and shouldn't
-- be able to) — this SECURITY DEFINER function is the one narrow, audited
-- door: it only returns rows, and only runs at all, when the CALLER is
-- already a super_junior. A junior calling this gets an empty result, not
-- an error that reveals anything.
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

-- Note: profiles_update_super_junior_only (created in schema.sql) already
-- covers role changes AND the new `disabled` column — no new policy is
-- needed for a super_junior to flip either field from the app. A junior
-- still has no write policy on profiles at all (default deny).
