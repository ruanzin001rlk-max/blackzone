-- Run in the same Supabase SQL Editor as profiles_permissions.sql.
-- Public visitors can read site content; only the owner can change it.

begin;

create table if not exists public.site_content (
  id text primary key,
  content jsonb not null,
  updated_at timestamptz not null default now()
);

alter table public.site_content enable row level security;

revoke all on table public.site_content from anon, authenticated;
grant select on table public.site_content to anon, authenticated;
grant insert, update on table public.site_content to authenticated;

drop policy if exists site_content_public_read on public.site_content;
drop policy if exists site_content_owner_insert on public.site_content;
drop policy if exists site_content_owner_update on public.site_content;

create policy site_content_public_read
on public.site_content
for select
to anon, authenticated
using (true);

create policy site_content_owner_insert
on public.site_content
for insert
to authenticated
with check (id = 'main' and public.is_blackzone_owner());

create policy site_content_owner_update
on public.site_content
for update
to authenticated
using (id = 'main' and public.is_blackzone_owner())
with check (id = 'main' and public.is_blackzone_owner());

commit;
