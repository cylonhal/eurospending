#!/usr/bin/env bash
# One-shot Cloudflare setup for the eurospending Worker.
#
# Reads secrets from .env.local, pushes them to the Worker via
# `wrangler secret put --stdin`, then deploys.
#
# Usage:
#   chmod +x scripts/setup-cloudflare.sh
#   ./scripts/setup-cloudflare.sh

set -euo pipefail

cd "$(dirname "$0")/.."

if [[ ! -f .env.local ]]; then
  echo "❌ .env.local missing. Create it from .env.example first." >&2
  exit 1
fi

# Load .env.local into the environment.
set -a
# shellcheck disable=SC1091
. ./.env.local
set +a

required_vars=(
  NEXT_PUBLIC_SUPABASE_URL
  NEXT_PUBLIC_SUPABASE_ANON_KEY
  SUPABASE_SERVICE_ROLE_KEY
  INGEST_API_KEY
  CLOUDFLARE_API_TOKEN
  CLOUDFLARE_ACCOUNT_ID
)
for v in "${required_vars[@]}"; do
  if [[ -z "${!v:-}" ]]; then
    echo "❌ $v not set in .env.local" >&2
    exit 1
  fi
done

echo "→ Verifying Cloudflare auth…"
npx wrangler whoami

echo
echo "→ Pushing 4 secrets to the Worker…"
for secret_name in \
  NEXT_PUBLIC_SUPABASE_URL \
  NEXT_PUBLIC_SUPABASE_ANON_KEY \
  SUPABASE_SERVICE_ROLE_KEY \
  INGEST_API_KEY
do
  echo "   - $secret_name"
  printf '%s' "${!secret_name}" | npx wrangler secret put "$secret_name"
done

echo
echo "→ Deploying Worker…"
npm run cf:deploy

echo
echo "✓ Done. The Worker URL printed above is your deployed site."
