# Supabase migrations

**Run these manually in the Supabase SQL editor in numbered order. Do not
use the Supabase CLI diff-driven migration tool.**

The numbering is the source of truth. New migrations append.

| # | File | Purpose |
|---|---|---|
| 001 | `001_users_and_admin.sql` | Public users table mirroring auth.users with `is_admin`, `is_superadmin`, `deleted_at`. Trigger keeps it in sync on signup. |
| 002 | `002_countries.sql` | Countries table + seed (EU27 + EZ aggregates + GB/US/CH/NO). |
| 003 | `003_metrics.sql` | Metric catalog + seed (the 15 Eurostat + 12 ECB metrics built in Sessions 2 and 3). |
| 004 | `004_economic_data_points.sql` | Fact table with compound PK `(country_iso, metric_key, period_start)`. |
| 005 | `005_data_revisions.sql` | Append-only audit log of value changes. |
| 006 | `006_ingest_run_log.sql` | One row per ingest run. |
| 007 | `007_ai_usage_log.sql` | Per-call Anthropic spend ledger. |
| 008 | `008_admin_settings.sql` | Key-value JSONB config. |

## First-time bootstrap

After running all eight migrations:

1. In Supabase Auth dashboard, create the first user via "Add user" (email +
   password). The `handle_new_user` trigger inserts a matching row in
   `public.users`.
2. Promote that user to admin by running in the SQL editor:

   ```sql
   update public.users
     set is_admin = true, is_superadmin = true
     where email = 'you@example.com';
   ```

3. You can now log in at `/admin/login`.
