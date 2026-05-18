-- 008_admin_settings.sql
-- Simple key-value config table. Values are JSONB to allow structured config
-- without per-feature schema churn.

create table if not exists public.admin_settings (
  key text primary key,
  value jsonb not null,
  description text,
  updated_at timestamptz not null default now(),
  updated_by uuid references public.users(id)
);

alter table public.admin_settings enable row level security;

drop policy if exists admin_settings_admin_all on public.admin_settings;
create policy admin_settings_admin_all on public.admin_settings
  for all using (
    exists (
      select 1 from public.users u
      where u.id = auth.uid() and u.is_admin = true and u.deleted_at is null
    )
  ) with check (
    exists (
      select 1 from public.users u
      where u.id = auth.uid() and u.is_admin = true and u.deleted_at is null
    )
  );
