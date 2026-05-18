# Session 1 handoff — project setup, infrastructure, base schema

## What was built

A deployable Next.js 16 (App Router) project on Cloudflare Workers via
`@opennextjs/cloudflare`, Supabase auth wired in via the SSR helpers, the
two-client pattern in place, middleware enforcing admin gating, an admin
login page + placeholder dashboard, and the first eight numbered SQL
migrations covering users, countries, metrics, the fact table, audit log,
ingest log, AI-usage log, and admin settings.

`npx next build` passes (one warning about the middleware → proxy rename
in Next 16; intentionally kept as `src/middleware.ts` for now since the
build plan names it explicitly).

## Stack confirmed installed

- `next` `^16.2.6` (bumped from the plan's "16" because `@opennextjs/cloudflare`
  peer-rejects 16.0.x — supported ranges are `>=15.5.18 <16 || >=16.2.6`)
- `react` / `react-dom` `19.0.0`
- `@supabase/supabase-js` `^2.49`, `@supabase/ssr` `^0.6`
- `@anthropic-ai/sdk` `^0.40`
- `resend` `^4.4`
- `@opennextjs/cloudflare` `^1.0` (resolves to 1.19.x)
- `wrangler` `^4.0`
- Tailwind CSS 3.4, autoprefixer, postcss

## Folder layout

```
/
├── cf-worker.js                  ← custom worker entry, wraps OpenNext, adds scheduled()
├── open-next.config.ts
├── wrangler.toml                 ← placeholder cron, observability on, nodejs_compat
├── next.config.ts
├── tailwind.config.ts
├── postcss.config.js
├── tsconfig.json                 ← strict, paths: @/* → src/*
├── .env.example                  ← all env var names listed below
├── public/maps/                  ← TopoJSON lands here in Session 6
├── src/
│   ├── middleware.ts             ← auth gate, admin allow-list bypass
│   ├── app/
│   │   ├── layout.tsx
│   │   ├── globals.css
│   │   ├── page.tsx              ← placeholder homepage
│   │   ├── api/                  ← stub (Session 2+)
│   │   ├── admin/
│   │   │   ├── page.tsx          ← "logged in as X" dashboard
│   │   │   └── login/page.tsx    ← Supabase email+password
│   │   ├── country/[slug]/       ← stub
│   │   ├── compare/              ← stub
│   │   ├── euro/                 ← stub
│   │   └── blog/                 ← stub
│   ├── components/{admin,ui,layout,charts,map}/   ← stubs
│   └── lib/
│       ├── supabase/{server.ts, client.ts, admin.ts}
│       ├── email.ts              ← Resend transport + {{var}} templating helper
│       ├── ai-usage.ts           ← writes to ai_usage_log
│       ├── extractors/           ← Session 2/3
│       ├── runners/              ← Session 2+
│       └── seo/                  ← Session 12
└── supabase/migrations/
    ├── 001_users_and_admin.sql
    ├── 002_countries.sql
    ├── 003_metrics.sql
    ├── 004_economic_data_points.sql
    ├── 005_data_revisions.sql
    ├── 006_ingest_run_log.sql
    ├── 007_ai_usage_log.sql
    ├── 008_admin_settings.sql
    └── README.md                 ← bootstrap instructions
```

## Environment variables (exact names)

Set these as Cloudflare secrets (`wrangler secret put NAME`) for the deployed
worker, and in `.env.local` for `npm run dev`:

| Name | Where it's read | Notes |
|---|---|---|
| `NEXT_PUBLIC_SUPABASE_URL` | All three clients, middleware | `https://<project>.supabase.co` |
| `NEXT_PUBLIC_SUPABASE_ANON_KEY` | `server.ts`, `client.ts`, middleware | RLS-gated key |
| `SUPABASE_SERVICE_ROLE_KEY` | `admin.ts` only | bypasses RLS — never ship to client |
| `ANTHROPIC_API_KEY` | Session 2+ (AI features) | Haiku for cheap work, Sonnet for content |
| `RESEND_API_KEY` | `email.ts` | |
| `INGEST_API_KEY` | `cf-worker.js` scheduled handler & `/api/cron/*` | shared secret between cron handler and route |
| `NEXT_PUBLIC_SITE_URL` | `layout.tsx` metadataBase | also set as a non-secret `vars` in wrangler.toml |

## Two-client Supabase pattern

Pick the right one per route, always:

- `src/lib/supabase/server.ts` → `getServerSupabase()` — server components &
  route handlers serving end users. RLS-gated. Reads cookies via
  `next/headers`.
- `src/lib/supabase/client.ts` → `getBrowserSupabase()` — client components.
  RLS-gated. Used by the admin login form.
- `src/lib/supabase/admin.ts` → `getAdminSupabase()` — server-only,
  bypasses RLS. Use exclusively inside admin routes (after middleware has
  authorised the caller) or in cron runners. Throws if env vars missing.

## Middleware

`src/middleware.ts`:

- Matcher: `'/((?!_next/static|_next/image|favicon.ico|.*\\..*).*)'` exactly
  as specified.
- Public allow-list: `/admin/login`, `/admin/logout`.
- All other `/admin/*` requests:
  1. require a Supabase session,
  2. look up `public.users.is_admin` (and verify `deleted_at` is null),
  3. redirect to `/admin/login?error=not_admin` on failure.
- All non-admin paths pass through (later sessions add public pages).
- Note: Next 16 warns about the `middleware` filename being renamed to
  `proxy`. Kept as `middleware.ts` to match the build plan; rename when we
  upgrade convention site-wide.

## Cron / scheduled handler — internal dispatch pattern

`cf-worker.js` is the entrypoint registered in `wrangler.toml`. Two
handlers:

- `fetch`: forwards every request to OpenNext's worker.
- `scheduled`: builds a `Request` for `https://internal.invalid/api/cron/ingest?cron=<pattern>`
  with `x-ingest-api-key: $INGEST_API_KEY` and calls `openNextHandler.fetch(req, env, ctx)`
  **directly** — no outbound `fetch()`. The pattern string from
  `wrangler.toml`'s `[triggers].crons` is propagated so the cron route can
  route to the correct runner in Session 4.

Wrangler currently has one placeholder cron (`0 6 * * *`) so the wiring is
real; Session 4 replaces it with the full schedule and creates the matching
`/api/cron/ingest` route handler.

## Migrations

All eight numbered SQL files live in `supabase/migrations/`. Run manually in
the Supabase SQL editor in order. See `supabase/migrations/README.md` for
the bootstrap step (creating the first admin user).

Notable choices:

- `countries.iso_code` is the PK (text, ISO 3166-1 alpha-2). Aggregates use
  Eurostat-style codes: `EA19`, `EA20`, `EU27_2020`. Seeded with EU27 + 3
  aggregates + GB/US/CH/NO as comparison countries.
- `metrics` is fully seeded with the 15 Session 2 + 12 Session 3 metric
  keys so Session 2 can start ingesting without a pre-step.
- `economic_data_points` PK is `(country_iso, metric_key, period_start)`
  — guarantees ingest idempotency. Two indexes per the plan, plus an
  `ingested_at desc` index for "recent changes" admin views.
- `data_revisions`, `ingest_run_log`, `ai_usage_log` are admin-only via RLS.
  `economic_data_points`, `countries`, `metrics` are publicly readable.
- `public.users` has a trigger on `auth.users` insert that auto-creates the
  profile row; admin promotion is manual.

## Build / verify

- `npx tsc --noEmit` → clean.
- `npx next build` → succeeds (one expected proxy-rename warning).
- Routes: `/` (static), `/admin/login` (static), `/admin` (dynamic).
- Deployment: `npm run deploy` runs `opennextjs-cloudflare build && opennextjs-cloudflare deploy`.
  Has not been executed in this session — requires Cloudflare credentials.

## Deviations from the plan

1. `next` bumped from `16.0.0` → `^16.2.6` to satisfy the
   `@opennextjs/cloudflare` peer constraint.
2. Next 16 renamed `middleware` to `proxy`. Kept `middleware.ts` filename
   since the plan explicitly specifies it; a deprecation warning is
   emitted on build. Easy to migrate later by renaming the file to
   `proxy.ts` — exported API is identical.
3. `next.config.ts` dropped the `experimental.typedRoutes` flag — Next 16
   promoted it out of experimental and complained.
4. Added an `EA20` aggregate row to `countries` alongside `EA19` since
   Croatia joining in 2023 means recent eurozone-wide data series come
   tagged as EA20 from Eurostat/ECB.

## Deferred / not yet done

- Actual Cloudflare deploy run (needs account ID + API token).
- Real Supabase project creation + running the migrations against it.
- Creating the first admin user (manual one-time step, documented in
  `supabase/migrations/README.md`).
- Rename `middleware.ts` → `proxy.ts` to clear the Next 16 deprecation
  warning — defer until later sessions where we touch middleware again.

## Gotchas hit

- `@supabase/ssr`'s `setAll` callback isn't typed in our TS strict config;
  the cookie-set arrays needed an explicit type annotation
  (`{ name: string; value: string; options: CookieOptions }[]`).
- `useSearchParams()` in the login page must be inside a `<Suspense>`
  boundary in Next 16, otherwise the page fails to prerender.
- npm install fails without `--legacy-peer-deps` if you pin `next` below
  16.2.6 — see deviation #1.
