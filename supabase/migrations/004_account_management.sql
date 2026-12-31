-- Junior Gym: account management (delete / edit accounts safely).
-- Run in Supabase Dashboard > SQL Editor. One transaction; safe to re-run.
-- Run this BEFORE using "Delete account permanently" in the app.

begin;

-- 1. Deleting an account must not fail just because that account once added
--    members or subscriptions - and must not delete them either. The rows are
--    kept; only the "created by" pointer is cleared. (Before this, the foreign
--    keys had no ON DELETE action, so Postgres refused to delete any login that
--    had ever created a member.)
alter table public.members alter column created_by drop not null;
alter table public.members drop constraint if exists members_created_by_fkey;
alter table public.members
  add constraint members_created_by_fkey
  foreign key (created_by) references auth.users (id) on delete set null;

alter table public.subscriptions alter column created_by drop not null;
alter table public.subscriptions drop constraint if exists subscriptions_created_by_fkey;
alter table public.subscriptions
  add constraint subscriptions_created_by_fkey
  foreign key (created_by) references auth.users (id) on delete set null;

-- 2. members_guard_update keeps created_by immutable for app users. The
--    "set null" above is performed by Postgres itself, as a nested trigger
--    action (trigger depth > 1), so it must be let through; a direct update
--    from the API has depth 1 and is still refused.
create or replace function public.members_guard_update()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if auth.uid() is null or pg_trigger_depth() > 1 then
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

-- 3. Never delete the last active super_junior (the profile row is removed
--    when its login is deleted, from the app, the dashboard, or anywhere).
create or replace function public.profiles_guard_delete()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if old.role = 'super_junior'::app_role
     and old.disabled = false
     and not exists (
       select 1 from public.profiles p
       where p.id <> old.id
         and p.role = 'super_junior'::app_role
         and p.disabled = false
     ) then
    raise exception 'last_super_junior: at least one active super_junior must remain';
  end if;
  return old;
end;
$$;

drop trigger if exists profiles_guard_delete on public.profiles;
create trigger profiles_guard_delete
  before delete on public.profiles
  for each row execute function public.profiles_guard_delete();

commit;

-- Verification: expect both created_by columns nullable = YES, delete_rule = SET NULL,
-- and profiles_guard_delete listed.
select 'members.created_by nullable' as check_name, is_nullable as result
from information_schema.columns
where table_schema = 'public' and table_name = 'members' and column_name = 'created_by'
union all
select 'subscriptions.created_by nullable', is_nullable
from information_schema.columns
where table_schema = 'public' and table_name = 'subscriptions' and column_name = 'created_by'
union all
select 'fk ' || conname, confdeltype::text  -- 'n' = SET NULL
from pg_constraint
where conname in ('members_created_by_fkey', 'subscriptions_created_by_fkey')
union all
select 'delete guard', coalesce(string_agg(tgname, ', '), 'MISSING')
from pg_trigger
where tgname = 'profiles_guard_delete' and not tgisinternal;
