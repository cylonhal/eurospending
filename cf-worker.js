// Custom Cloudflare Worker entrypoint.
//
// Wraps the OpenNext-generated worker to add a `scheduled` handler for cron
// triggers. Critically, we do NOT call `fetch()` outbound to ourselves —
// that would go through the public internet, hit DDoS protections, and burn
// CPU time. Instead we construct a Request and dispatch it directly into the
// OpenNext worker's `fetch` handler (internal worker dispatch).
//
// Cron schedules are configured in wrangler.toml. The cron name / pattern is
// passed through as a query string so /api/cron/ingest can route to the
// right runner. Auth is enforced by the INGEST_API_KEY header.

import openNextHandler from "./.open-next/worker.js";

export { DOQueueHandler, DOShardedTagCache } from "./.open-next/worker.js";

export default {
  /**
   * Forward all HTTP traffic straight to the OpenNext worker.
   */
  async fetch(request, env, ctx) {
    return openNextHandler.fetch(request, env, ctx);
  },

  /**
   * Scheduled (cron) handler.
   *
   * TEMPORARY — Task 5 cron verification harness. Dispatches to the test
   * route `/api/cron/test` which writes a row into `ingest_run_log`.
   * REVERT to the production dispatch (`/api/cron/ingest`, header
   * `x-ingest-api-key`) once cron is confirmed working.
   *
   * Internal worker dispatch: we construct a Request and pass it
   * directly to `openNextHandler.fetch(req, env, ctx)`. The request
   * object never leaves the Worker isolate — no outbound network hop,
   * no DDoS layer involvement, no extra CPU billed. The
   * `https://internal.invalid` URL is just a placeholder host; only the
   * path/query/headers/body actually matter to the OpenNext router.
   */
  async scheduled(controller, env, ctx) {
    const cronPattern = controller.cron;
    const url = new URL("https://internal.invalid/api/cron/test");
    url.searchParams.set("cron", cronPattern);

    const apiKey = env.INGEST_API_KEY ?? "";

    const req = new Request(url.toString(), {
      method: "POST",
      headers: {
        "x-api-key": apiKey,
        "content-type": "application/json",
      },
      body: JSON.stringify({ cron: cronPattern, scheduledTime: controller.scheduledTime }),
    });

    // Internal dispatch — never goes over the wire.
    ctx.waitUntil(
      (async () => {
        try {
          const res = await openNextHandler.fetch(req, env, ctx);
          if (!res.ok) {
            console.error(
              `[cron ${cronPattern}] dispatch returned ${res.status}: ${await res.text()}`,
            );
          }
        } catch (err) {
          console.error(`[cron ${cronPattern}] dispatch threw:`, err);
        }
      })(),
    );
  },
};
