import { Resend } from "resend";

/**
 * Resend email client. Email *templates* live in the `email_templates` table
 * (migrated in Session 8). This file only handles transport.
 */
let resendClient: Resend | null = null;

export function getResend() {
  if (!resendClient) {
    const key = process.env.RESEND_API_KEY;
    if (!key) {
      throw new Error("RESEND_API_KEY is not set.");
    }
    resendClient = new Resend(key);
  }
  return resendClient;
}

/**
 * Replace `{{var}}` placeholders in a template string with values from `vars`.
 * Missing keys are left as the original placeholder so they're easy to spot
 * during testing.
 */
export function fillTemplate(template: string, vars: Record<string, string>): string {
  return template.replace(/\{\{\s*([\w.]+)\s*\}\}/g, (match, key) =>
    key in vars ? vars[key] : match,
  );
}
