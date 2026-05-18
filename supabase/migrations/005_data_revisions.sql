-- 005_data_revisions.sql
-- Append-only audit log of every value that changed on re-ingestion.
-- A row is written before the corresponding economic_data_points row is
-- updated, so the full history is recoverable.

create table if not exists public.data_revisions (
  id bigserial primary key,
  country_iso text not null,
  metric_key text not null,
  period_start date not null,
  old_value numeric,
  new_value numeric not null,
  old_source text,
  new_source text not null,
  revision_detected_at timestamptz not null default now(),
  ingest_run_id bigint
);

create index if not exists data_revisions_country_metric_period_idx
  on public.data_revisions (country_iso, metric_key, period_start);

create index if not exists data_revisions_run_idx
  on public.data_revisions (ingest_run_id);

alter table public.data_revisions enable row level security;

-- Admins only; not exposed publicly.
drop policy if exists data_revisions_admin_read on public.data_revisions;
create policy data_revisions_admin_read on public.data_revisions
  for select using (
    exists (
      select 1 from public.users u
      where u.id = auth.uid() and u.is_admin = true and u.deleted_at is null
    )
  );
