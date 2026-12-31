-- Junior Gym: Super Junior full control over subscriptions and deleted members.
-- Run in Supabase Dashboard > SQL Editor. One transaction; safe to re-run.
-- Run it BEFORE using "Edit / Delete subscription" or "Deleted members" in the app.
--
-- Design: every action is a SECURITY DEFINER function that checks, itself,
-- that the CALLER is an active super_junior. The tables' RLS policies are NOT
-- loosened (subscriptions stay append-only for everyone else, and the normal
-- member list keeps hiding deleted rows), and every change is written to
-- audit_log so edits to financial records leave a trace.

begin;

-- ---------------------------------------------------------------
-- 1. Audit log (written only by the functions below)
-- ---------------------------------------------------------------
create table if not exists public.audit_log (
  id        bigint generated always as identity primary key,
  at        timestamptz not null default now(),
  actor     uuid references auth.users (id) on delete set null,
  action    text not null,
  entity    text not null,
  entity_id uuid,
  details   jsonb not null default '{}'::jsonb
);

alter table public.audit_log enable row level security;

drop policy if exists audit_log_select_super_junior on public.audit_log;
create policy audit_log_select_super_junior on public.audit_log
  for select to authenticated
  using (public."current_role"() = 'super_junior'::app_role);

revoke all on public.audit_log from anon, authenticated;
grant select on public.audit_log to authenticated;

create index if not exists audit_log_at_idx on public.audit_log (at desc);

-- ---------------------------------------------------------------
-- 2. Deleted members: list, restore, delete permanently
-- ---------------------------------------------------------------
create or replace function public.list_deleted_members()
returns table (
  id uuid,
  full_name text,
  whatsapp_number text,
  gender public.member_gender,
  created_at timestamptz,
  deleted_at timestamptz
)
language sql
stable
security definer
set search_path = public
as $$
  select m.id, m.full_name, m.whatsapp_number, m.gender, m.created_at, m.deleted_at
  from public.members m
  where m.deleted_at is not null
    and public."current_role"() = 'super_junior'::app_role
  order by m.deleted_at desc;
$$;

create or replace function public.restore_member(p_member_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if public."current_role"() is distinct from 'super_junior'::app_role then
    raise exception 'Only a super_junior can restore members';
  end if;

  update public.members set deleted_at = null
   where id = p_member_id and deleted_at is not null;
  if not found then
    raise exception 'member_not_found';
  end if;

  insert into public.audit_log (actor, action, entity, entity_id)
  values (auth.uid(), 'restore_member', 'member', p_member_id);
end;
$$;

-- Permanent deletion is only allowed for a member that was ALREADY deleted
-- (moved to the trash) first. Subscriptions go with the member (cascade).
create or replace function public.purge_member(p_member_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_member public.members;
begin
  if public."current_role"() is distinct from 'super_junior'::app_role then
    raise exception 'Only a super_junior can delete members permanently';
  end if;

  select * into v_member from public.members
   where id = p_member_id and deleted_at is not null;
  if not found then
    raise exception 'member_not_found_or_not_deleted';
  end if;

  delete from public.members where id = p_member_id;

  insert into public.audit_log (actor, action, entity, entity_id, details)
  values (auth.uid(), 'purge_member', 'member', p_member_id,
          jsonb_build_object('full_name', v_member.full_name,
                             'whatsapp_number', v_member.whatsapp_number,
                             'gender', v_member.gender));
end;
$$;

-- ---------------------------------------------------------------
-- 3. Subscriptions: edit and delete (same end-date rule as create_subscription)
-- ---------------------------------------------------------------
create or replace function public.update_subscription(
  p_subscription_id uuid,
  p_start_date date,
  p_duration_months integer
)
returns public.subscriptions
language plpgsql
security definer
set search_path = public
as $$
declare
  v_old public.subscriptions;
  v_row public.subscriptions;
begin
  if public."current_role"() is distinct from 'super_junior'::app_role then
    raise exception 'Only a super_junior can edit subscriptions';
  end if;
  if p_start_date is null then
    raise exception 'start date is required';
  end if;
  if p_duration_months not in (1, 3, 6, 12) then
    raise exception 'Invalid duration_months: %', p_duration_months;
  end if;

  select * into v_old from public.subscriptions where id = p_subscription_id;
  if not found then
    raise exception 'subscription_not_found';
  end if;

  -- same per-member lock create_subscription takes
  perform pg_advisory_xact_lock(hashtextextended(v_old.member_id::text, 0));

  update public.subscriptions
     set start_date = p_start_date,
         duration_months = p_duration_months,
         end_date = (p_start_date + make_interval(months => p_duration_months) - interval '1 day')::date
   where id = p_subscription_id
  returning * into v_row;

  insert into public.audit_log (actor, action, entity, entity_id, details)
  values (auth.uid(), 'update_subscription', 'subscription', p_subscription_id,
          jsonb_build_object(
            'member_id', v_old.member_id,
            'before', jsonb_build_object('start_date', v_old.start_date,
                                         'duration_months', v_old.duration_months,
                                         'end_date', v_old.end_date),
            'after', jsonb_build_object('start_date', v_row.start_date,
                                        'duration_months', v_row.duration_months,
                                        'end_date', v_row.end_date)));

  return v_row;
end;
$$;

create or replace function public.delete_subscription(p_subscription_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_old public.subscriptions;
begin
  if public."current_role"() is distinct from 'super_junior'::app_role then
    raise exception 'Only a super_junior can delete subscriptions';
  end if;

  select * into v_old from public.subscriptions where id = p_subscription_id;
  if not found then
    raise exception 'subscription_not_found';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(v_old.member_id::text, 0));

  delete from public.subscriptions where id = p_subscription_id;

  insert into public.audit_log (actor, action, entity, entity_id, details)
  values (auth.uid(), 'delete_subscription', 'subscription', p_subscription_id,
          jsonb_build_object('member_id', v_old.member_id,
                             'start_date', v_old.start_date,
                             'duration_months', v_old.duration_months,
                             'end_date', v_old.end_date));
end;
$$;

-- ---------------------------------------------------------------
-- 4. Who may call them: signed-in users only (the functions then check the role)
-- ---------------------------------------------------------------
revoke execute on function public.list_deleted_members() from public, anon;
revoke execute on function public.restore_member(uuid) from public, anon;
revoke execute on function public.purge_member(uuid) from public, anon;
revoke execute on function public.update_subscription(uuid, date, integer) from public, anon;
revoke execute on function public.delete_subscription(uuid) from public, anon;

grant execute on function public.list_deleted_members() to authenticated;
grant execute on function public.restore_member(uuid) to authenticated;
grant execute on function public.purge_member(uuid) to authenticated;
grant execute on function public.update_subscription(uuid, date, integer) to authenticated;
grant execute on function public.delete_subscription(uuid) to authenticated;

notify pgrst, 'reload schema';

commit;

-- Verification: expect 5 functions, all NOT callable by anon, audit_log with RLS on.
select 'functions' as check_name,
       string_agg(p.proname, ', ' order by p.proname) as result
from pg_proc p
where p.pronamespace = 'public'::regnamespace
  and p.proname in ('list_deleted_members','restore_member','purge_member','update_subscription','delete_subscription')
union all
select 'anon can execute',
       coalesce(string_agg(p.proname, ', '), 'none')
from pg_proc p
where p.pronamespace = 'public'::regnamespace
  and p.proname in ('list_deleted_members','restore_member','purge_member','update_subscription','delete_subscription')
  and has_function_privilege('anon', p.oid, 'execute')
union all
select 'audit_log rls', relrowsecurity::text from pg_class where oid = 'public.audit_log'::regclass;
