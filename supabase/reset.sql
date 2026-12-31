-- Run this FIRST, only if you already tried running the old (broken)
-- schema.sql and it partially created objects before failing. This drops
-- everything so you can re-run the fixed schema.sql on a clean slate.
-- Safe to skip if this is a brand-new project that never ran anything.

drop table if exists public.subscriptions cascade;
drop table if exists public.members cascade;
drop table if exists public.profiles cascade;
drop function if exists public.current_role() cascade;
drop function if exists public.create_subscription(uuid, date, int) cascade;
drop function if exists public.soft_delete_member(uuid) cascade;
drop type if exists public.app_role cascade;
drop type if exists public.member_gender cascade;
