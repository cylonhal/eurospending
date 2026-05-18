-- 006_ingest_run_log.sql
-- One row per ingest run. data_revisions.ingest_run_id references this.

create table if not exists public.ingest_run_log (
  id bigserial primary key,
  source_name text not null,
  started_at timestamptz not null default now(),
  finished_at timestamptz,
  rows_added int not null default 0,
  rows_updated int not null default 0,
  rows_unchanged int not null default 0,
  errors_jsonb jsonb not null default '[]'::jsonb,
  triggered_by text not null check (triggered_by in ('cron', 'admin', 'manual')),
  cron_pattern text,
  notes text
);

create index if not exists ingest_run_log_started_idx on public.ingest_run_log (started_at desc);
create index if not exists ingest_run_log_source_idx on public.ingest_run_log (source_name, started_at desc);

alter table public.ingest_run_log enable row level security;

drop policy if exists ingest_run_log_admin_read on public.ingest_run_log;
create policy ingest_run_log_admin_read on public.ingest_run_log
  for select using (
    exists (
      select 1 from public.users u
      where u.id = auth.uid() and u.is_admin = true and u.deleted_at is null
    )
  );
