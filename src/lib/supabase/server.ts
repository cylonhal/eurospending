import { createServerClient, type CookieOptions } from "@supabase/ssr";
import { cookies } from "next/headers";

/**
 * Server-side Supabase client gated by Row Level Security.
 *
 * Reads the auth cookie set on the user's request, so RLS policies see the
 * real `auth.uid()`. Use this from server components and route handlers when
 * you want the database to enforce the user's permissions.
 *
 * NEVER use this for admin/cron work that needs to bypass RLS — use the
 * `admin.ts` client instead.
 */
export async function getServerSupabase() {
  const cookieStore = await cookies();

  return createServerClient(
    process.env.NEXT_PUBLIC_SUPABASE_URL!,
    process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!,
    {
      cookies: {
        getAll() {
          return cookieStore.getAll();
        },
        setAll(
          cookiesToSet: { name: string; value: string; options: CookieOptions }[],
        ) {
          try {
            cookiesToSet.forEach(({ name, value, options }) =>
              cookieStore.set(name, value, options),
            );
          } catch {
            // setAll throws from Server Components — safe to ignore when a
            // middleware is refreshing the session.
          }
        },
      },
    },
  );
}
