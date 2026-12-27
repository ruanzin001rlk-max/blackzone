-- Run in the Supabase SQL Editor for this project's database.
-- Replaces existing RLS policies on public.profiles with the portal's required rules.

begin;

alter table public.profiles enable row level security;

create or replace function public.is_blackzone_owner()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles
    where id = (select auth.uid())
      and role = 'owner'
  );
$$;

revoke all on function public.is_blackzone_owner() from public;
grant execute on function public.is_blackzone_owner() to authenticated;

do $$
declare
  existing_policy record;
begin
  for existing_policy in
    select policyname
    from pg_policies
    where schemaname = 'public'
      and tablename = 'profiles'
  loop
    execute format('drop policy if exists %I on public.profiles', existing_policy.policyname);
  end loop;
end
$$;

grant select, insert on table public.profiles to authenticated;
grant update (role) on table public.profiles to authenticated;
revoke all on table public.profiles from anon;

create policy profiles_select_self_or_owner
on public.profiles
for select
to authenticated
using (id = (select auth.uid()) or public.is_blackzone_owner());

create policy profiles_insert_own_member
on public.profiles
for insert
to authenticated
with check (id = (select auth.uid()) and role = 'member');

create policy profiles_update_role_by_owner
on public.profiles
for update
to authenticated
using (public.is_blackzone_owner() and role <> 'owner')
with check (public.is_blackzone_owner() and role in ('member', 'admin'));

commit;
