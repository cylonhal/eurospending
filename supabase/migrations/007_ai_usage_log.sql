-- 007_ai_usage_log.sql
-- Per-call ledger of Anthropic API usage. Populated by src/lib/ai-usage.ts.
-- Designed for easy aggregation by feature/day/model.

create table if not exists public.ai_usage_log (
  id bigserial primary key,
  feature text not null,
  model text not null,
  input_tokens int not null default 0,
  output_tokens int not null default 0,
  cost_usd numeric(10,6) not null default 0,
  created_at timestamptz not null default now()
);

create index if not exists ai_usage_log_feature_created_idx
  on public.ai_usage_log (feature, created_at desc);

create index if not exists ai_usage_log_created_idx
  on public.ai_usage_log (created_at desc);

alter table public.ai_usage_log enable row level security;

drop policy if exists ai_usage_log_admin_read on public.ai_usage_log;
create policy ai_usage_log_admin_read on public.ai_usage_log
  for select using (
    exists (
      select 1 from public.users u
      where u.id = auth.uid() and u.is_admin = true and u.deleted_at is null
    )
  );
