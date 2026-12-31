-- Junior Gym: Supabase hardening (safe to re-run)
-- Run in: Supabase Dashboard > SQL Editor > paste all > Run.
-- Single transaction: if any statement fails, nothing is applied.
-- Backward compatible: the current Flutter app keeps working after this runs.

begin;

-- ---------------------------------------------------------------
-- 1. Least privilege (RLS stays the real boundary; this is defence in depth)
-- ---------------------------------------------------------------
revoke all on public.members, public.profiles, public.subscriptions from anon;
revoke truncate, references, trigger
  on public.members, public.profiles, public.subscriptions from authenticated;
-- profiles are created only by the create-user Edge Function (service_role)
revoke insert, delete on public.profiles from authenticated;
-- subscription history is append-only
revoke update, delete on public.subscriptions from authenticated;

-- ---------------------------------------------------------------
-- 2. created_by can no longer be forged on insert
-- ---------------------------------------------------------------
drop policy if exists members_insert_scoped on public.members;
create policy members_insert_scoped on public.members
  for insert to authenticated
  with check (
    created_by = auth.uid()
    and (
      public."current_role"() = 'super_junior'::app_role
      or (public."current_role"() = 'junior'::app_role and gender = 'female'::member_gender)
    )
  );

drop policy if exists subscriptions_insert_scoped on public.subscriptions;
create policy subscriptions_insert_scoped on public.subscriptions
  for insert to authenticated
  with check (
    created_by = auth.uid()
    and exists (
      select 1
      from public.members m
      where m.id = subscriptions.member_id
        and (
          public."current_role"() = 'super_junior'::app_role
          or (public."current_role"() = 'junior'::app_role and m.gender = 'female'::member_gender)
        )
    )
  );

-- ---------------------------------------------------------------
-- 3. Server-side validation (mirrors the Flutter validators).
--    NOT VALID = applies to new/updated rows only, existing rows untouched.
-- ---------------------------------------------------------------
alter table public.members drop constraint if exists members_full_name_check;
alter table public.members add constraint members_full_name_check
  check (char_length(btrim(full_name)) >= 2) not valid;

alter table public.members drop constraint if exists members_whatsapp_check;
alter table public.members add constraint members_whatsapp_check
  check (
    whatsapp_number like '+%'
    and char_length(regexp_replace(whatsapp_number, '[^0-9]', '', 'g')) between 10 and 15
  ) not valid;

-- end_date must equal start + N months - 1 day (same rule as create_subscription)
alter table public.subscriptions drop constraint if exists subscriptions_end_date_check;
alter table public.subscriptions add constraint subscriptions_end_date_check
  check (end_date = (start_date + make_interval(months => duration_months) - interval '1 day')::date)
  not valid;

-- ---------------------------------------------------------------
-- 4. Guard triggers
--    auth.uid() is null in the SQL editor / service_role, so dashboard fixes still work.
-- ---------------------------------------------------------------

-- 4a. Juniors could soft-delete members (soft_delete_member ran as the caller and the
--     UPDATE policy allows juniors to update female members). Only super_junior may
--     set/clear deleted_at, whether through the RPC or a direct API update.
create or replace function public.members_guard_update()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if auth.uid() is null then
    return new;
  end if;

  if new.id is distinct from old.id
     or new.created_by is distinct from old.created_by
     or new.created_at is distinct from old.created_at then
    raise exception 'Immutable member columns cannot be changed';
  end if;

  if new.deleted_at is distinct from old.deleted_at
     and public."current_role"() is distinct from 'super_junior'::app_role then
    raise exception 'Only a super_junior can delete or restore members';
  end if;

  return new;
end;
$$;

drop trigger if exists members_guard_update on public.members;
create trigger members_guard_update
  before update on public.members
  for each row execute function public.members_guard_update();

-- 4b. Never leave the system without an active super_junior
--     (self-demotion/self-disable is still allowed while another one exists).
create or replace function public.profiles_guard_update()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if auth.uid() is null then
    return new;
  end if;

  if new.id is distinct from old.id then
    raise exception 'Profile id cannot be changed';
  end if;

  if old.role = 'super_junior'::app_role
     and old.disabled = false
     and (new.role <> 'super_junior'::app_role or new.disabled = true)
     and not exists (
       select 1 from public.profiles p
       where p.id <> old.id
         and p.role = 'super_junior'::app_role
         and p.disabled = false
     ) then
    raise exception 'last_super_junior: at least one active super_junior must remain';
  end if;

  return new;
end;
$$;

drop trigger if exists profiles_guard_update on public.profiles;
create trigger profiles_guard_update
  before update on public.profiles
  for each row execute function public.profiles_guard_update();

-- ---------------------------------------------------------------
-- 5. Functions
-- ---------------------------------------------------------------

-- 5a. create_subscription: same end-date math as before, plus
--     - per-member advisory lock (double-tap / two devices can't race)
--     - optional p_expected_end_date: the duplicate-renewal check now happens
--       atomically in the database instead of in the app.
--     The old 3-argument call from the current app still works (4th arg has a default).
drop function if exists public.create_subscription(uuid, date, integer);

create or replace function public.create_subscription(
  p_member_id uuid,
  p_start_date date,
  p_duration_months integer,
  p_expected_end_date date default null
)
returns public.subscriptions
language plpgsql
set search_path = public
as $$
declare
  v_end_date date;
  v_current_end date;
  v_row public.subscriptions;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  if p_start_date is null then
    raise exception 'start date is required';
  end if;
  if p_duration_months not in (1, 3, 6, 12) then
    raise exception 'Invalid duration_months: %', p_duration_months;
  end if;

  perform pg_advisory_xact_lock(hashtextextended(p_member_id::text, 0));

  if p_expected_end_date is not null then
    select s.end_date
      into v_current_end
    from public.subscriptions s
    where s.member_id = p_member_id
    order by s.start_date desc, s.created_at desc
    limit 1;

    if v_current_end is distinct from p_expected_end_date then
      raise exception 'duplicate_renewal';
    end if;
  end if;

  v_end_date := (p_start_date + make_interval(months => p_duration_months) - interval '1 day')::date;

  insert into public.subscriptions (member_id, start_date, duration_months, end_date, created_by)
  values (p_member_id, p_start_date, p_duration_months, v_end_date, auth.uid())
  returning * into v_row;

  return v_row;
end;
$$;

-- 5b. soft_delete_member: explicit role check with a clear error message.
create or replace function public.soft_delete_member(p_member_id uuid)
returns void
language plpgsql
set search_path = public
as $$
begin
  if public."current_role"() is distinct from 'super_junior'::app_role then
    raise exception 'Only a super_junior can delete members';
  end if;

  update public.members
     set deleted_at = now()
   where id = p_member_id
     and deleted_at is null;
end;
$$;

-- 5c. New: create the member and the first subscription in ONE transaction
--     (today the app does two calls, and a failure in the second leaves a member
--     with no subscription). Not used by the app until the Dart side is updated.
create or replace function public.create_member_with_subscription(
  p_full_name text,
  p_whatsapp_number text,
  p_gender public.member_gender,
  p_start_date date,
  p_duration_months integer
)
returns public.members
language plpgsql
set search_path = public
as $$
declare
  v_member public.members;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;

  insert into public.members (full_name, whatsapp_number, gender, created_by)
  values (btrim(p_full_name), btrim(p_whatsapp_number), p_gender, auth.uid())
  returning * into v_member;

  perform public.create_subscription(v_member.id, p_start_date, p_duration_months);

  return v_member;
end;
$$;

-- ---------------------------------------------------------------
-- 6. Function privileges: signed-in users only (no anon / PUBLIC)
-- ---------------------------------------------------------------
revoke execute on function public.create_subscription(uuid, date, integer, date) from public, anon;
revoke execute on function public.soft_delete_member(uuid) from public, anon;
revoke execute on function public.list_profiles() from public, anon;
revoke execute on function public."current_role"() from public, anon;
revoke execute on function public.create_member_with_subscription(text, text, public.member_gender, date, integer) from public, anon;

grant execute on function public.create_subscription(uuid, date, integer, date) to authenticated;
grant execute on function public.soft_delete_member(uuid) to authenticated;
grant execute on function public.list_profiles() to authenticated;
grant execute on function public."current_role"() to authenticated;
grant execute on function public.create_member_with_subscription(text, text, public.member_gender, date, integer) to authenticated;

notify pgrst, 'reload schema';

commit;

-- ---------------------------------------------------------------
-- Verification: send me this result table after running.
-- Expected: anon privileges = 0, both guard triggers listed, create_subscription has
-- p_expected_end_date, functions_anon_can_call = none, 4 check constraints.
-- ---------------------------------------------------------------
select 'anon_table_privileges' as check_name, count(*)::text as result
from information_schema.role_table_grants
where table_schema = 'public' and grantee = 'anon'
union all
select 'triggers', coalesce(string_agg(tgname, ', ' order by tgname), 'none')
from pg_trigger
where not tgisinternal
  and tgrelid in ('public.members'::regclass, 'public.profiles'::regclass)
union all
select 'create_subscription', coalesce(string_agg(pg_get_function_identity_arguments(oid), ' | '), 'missing')
from pg_proc
where proname = 'create_subscription' and pronamespace = 'public'::regnamespace
union all
select 'functions_anon_can_call', coalesce(string_agg(p.proname, ', ' order by p.proname), 'none')
from pg_proc p
where p.pronamespace = 'public'::regnamespace
  and p.prorettype <> 'trigger'::regtype
  and has_function_privilege('anon', p.oid, 'execute')
union all
select 'check_constraints', coalesce(string_agg(conname, ', ' order by conname), 'none')
from pg_constraint
where connamespace = 'public'::regnamespace and contype = 'c';
