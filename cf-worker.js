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
   * Cloudflare passes a `ScheduledController` with `.cron` (the pattern
   * string from wrangler.toml). We dispatch internally to the Next.js
   * cron route which then delegates to the relevant runner.
   */
  async scheduled(controller, env, ctx) {
    const cronPattern = controller.cron;
    const url = new URL("https://internal.invalid/api/cron/ingest");
    url.searchParams.set("cron", cronPattern);

    const apiKey = env.INGEST_API_KEY ?? "";

    const req = new Request(url.toString(), {
      method: "POST",
      headers: {
        "x-ingest-api-key": apiKey,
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
