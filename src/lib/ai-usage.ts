import { getAdminSupabase } from "@/lib/supabase/admin";

/**
 * Record a single AI call into `ai_usage_log`.
 *
 * Every Anthropic SDK call in the codebase must go through (or alongside)
 * this helper so we can see spend per feature from day one.
 */
export async function logAiUsage(params: {
  feature: string;
  model: string;
  inputTokens: number;
  outputTokens: number;
  costUsd: number;
}) {
  const supabase = getAdminSupabase();
  const { error } = await supabase.from("ai_usage_log").insert({
    feature: params.feature,
    model: params.model,
    input_tokens: params.inputTokens,
    output_tokens: params.outputTokens,
    cost_usd: params.costUsd,
  });
  if (error) {
    // Don't throw — accounting failures shouldn't break user flows. Just log.
    console.error("[ai-usage] failed to log:", error.message);
  }
}
