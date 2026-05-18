"use client";

import { createBrowserClient } from "@supabase/ssr";

/**
 * Browser-side Supabase client. RLS-gated using the user's session cookie.
 * Safe to use from client components.
 */
export function getBrowserSupabase() {
  return createBrowserClient(
    process.env.NEXT_PUBLIC_SUPABASE_URL!,
    process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!,
  );
}
