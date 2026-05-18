// TEMPORARY — cron verification harness for Session 1 external setup.
//
// Inserts one row into ingest_run_log every time the scheduled handler
// dispatches to it. Gated by the INGEST_API_KEY shared secret.
//
// This file is reverted at the end of Task 5 once we've confirmed cron
// triggers actually fire end-to-end through internal worker dispatch.

import { NextResponse } from "next/server";
import { getAdminSupabase } from "@/lib/supabase/admin";

export const runtime = "nodejs";
export const dynamic = "force-dynamic";

export async function POST(request: Request) {
  const provided = request.headers.get("x-api-key") ?? "";
  const expected = process.env.INGEST_API_KEY ?? "";

  if (!expected || provided !== expected) {
    return NextResponse.json({ error: "unauthorised" }, { status: 401 });
  }

  // NOTE: ingest_run_log.triggered_by has a CHECK constraint allowing only
  // ('cron','admin','manual'). We use 'cron' here and put 'cron_test' in
  // source_name so the test rows are trivially filterable without changing
  // the schema for a throwaway harness.
  const supabase = getAdminSupabase();
  const startedAt = new Date().toISOString();
  const body = (await request.json().catch(() => ({}))) as {
    cron?: string;
    scheduledTime?: number;
  };

  const { data, error } = await supabase
    .from("ingest_run_log")
    .insert({
      source_name: "cron_test",
      triggered_by: "cron",
      cron_pattern: body.cron ?? null,
      started_at: startedAt,
      finished_at: startedAt,
      notes: `cron_test ping; scheduledTime=${body.scheduledTime ?? "unknown"}`,
    })
    .select("id, started_at, cron_pattern")
    .single();

  if (error) {
    console.error("[cron_test] insert failed:", error);
    return NextResponse.json({ error: error.message }, { status: 500 });
  }

  return NextResponse.json({ ok: true, inserted: data });
}
