import { getServerSupabase } from "@/lib/supabase/server";

export const dynamic = "force-dynamic";

export default async function AdminDashboardPage() {
  const supabase = await getServerSupabase();
  const {
    data: { user },
  } = await supabase.auth.getUser();

  // Middleware already enforces auth + is_admin; this is purely for display.
  const { data: profile } = user
    ? await supabase
        .from("users")
        .select("email, is_admin, is_superadmin")
        .eq("id", user.id)
        .maybeSingle()
    : { data: null };

  return (
    <main className="mx-auto max-w-4xl px-6 py-12">
      <h1 className="text-2xl font-semibold">Admin dashboard</h1>
      <p className="mt-1 text-sm text-gray-500">
        Logged in as <span className="font-mono">{profile?.email ?? user?.email}</span>
        {profile?.is_superadmin ? " (superadmin)" : profile?.is_admin ? " (admin)" : ""}
      </p>

      <section className="mt-8 grid gap-4 sm:grid-cols-2">
        <div className="rounded border border-gray-200 p-4">
          <h2 className="font-medium">Data sources</h2>
          <p className="mt-1 text-sm text-gray-500">
            Wired up in Session 2 (Eurostat) and Session 3 (ECB).
          </p>
        </div>
        <div className="rounded border border-gray-200 p-4">
          <h2 className="font-medium">Ingest log</h2>
          <p className="mt-1 text-sm text-gray-500">
            Available once ingestion runners are in place.
          </p>
        </div>
      </section>
    </main>
  );
}
