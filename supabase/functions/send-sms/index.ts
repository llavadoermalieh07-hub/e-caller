// E-Caller send-sms Edge Function.
//
// The Flutter app calls this with supabase.functions.invoke('send-sms',
// body: {'to': ..., 'from': ..., 'text': ...}). Any non-2xx response makes
// the app save the message as not_sent, so success must return 200.
//
// Secrets (Supabase Dashboard -> Edge Functions -> Secrets):
//   TELNYX_API_KEY              - Telnyx API key (never in the app or git)
//   TELNYX_MESSAGING_PROFILE_ID - messaging profile that owns the number
// SUPABASE_URL and SUPABASE_ANON_KEY are provided automatically.

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return json({ ok: false, error: "Method not allowed" }, 405);
  }

  // Verify the caller is a signed-in E-Caller user. The app sends the
  // user's Supabase JWT in the Authorization header automatically.
  const authHeader = req.headers.get("Authorization") ?? "";
  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
  if (!authHeader.startsWith("Bearer ") || !supabaseUrl || !anonKey) {
    return json({ ok: false, error: "Not signed in" }, 401);
  }
  const userRes = await fetch(`${supabaseUrl}/auth/v1/user`, {
    headers: { Authorization: authHeader, apikey: anonKey },
  });
  if (!userRes.ok) {
    return json({ ok: false, error: "Invalid or expired login" }, 401);
  }
  const user = await userRes.json();
  if (!user?.id) {
    return json({ ok: false, error: "Invalid or expired login" }, 401);
  }

  let payload: { to?: unknown; from?: unknown; text?: unknown };
  try {
    payload = await req.json();
  } catch {
    return json({ ok: false, error: "Body must be JSON" }, 400);
  }
  const to = typeof payload.to === "string" ? payload.to.trim() : "";
  const from = typeof payload.from === "string" ? payload.from.trim() : "";
  const text = typeof payload.text === "string" ? payload.text.trim() : "";
  const e164 = /^\+[1-9]\d{6,14}$/;
  if (!e164.test(to)) {
    return json(
      { ok: false, error: "to must be E.164, e.g. +12148074898" },
      400,
    );
  }
  if (!e164.test(from)) {
    return json(
      { ok: false, error: "from must be your E.164 Telnyx number" },
      400,
    );
  }
  if (!text) {
    return json({ ok: false, error: "text is empty" }, 400);
  }

  const apiKey = Deno.env.get("TELNYX_API_KEY") ?? "";
  if (!apiKey) {
    return json(
      { ok: false, error: "TELNYX_API_KEY secret is not set" },
      500,
    );
  }
  const profileId = Deno.env.get("TELNYX_MESSAGING_PROFILE_ID") ?? "";

  const telnyxBody: Record<string, string> = { from, to, text };
  if (profileId) telnyxBody.messaging_profile_id = profileId;

  let telnyxRes: Response;
  try {
    telnyxRes = await fetch("https://api.telnyx.com/v2/messages", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${apiKey}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify(telnyxBody),
    });
  } catch (e) {
    return json(
      { ok: false, error: `Could not reach Telnyx: ${String(e)}` },
      502,
    );
  }

  const telnyxData = await telnyxRes.json().catch(() => ({}));
  if (!telnyxRes.ok) {
    // Pass Telnyx's own error detail through so the real reason is visible
    // in the function logs / response instead of a generic failure.
    const detail =
      telnyxData?.errors?.[0]?.detail ??
      telnyxData?.errors?.[0]?.title ??
      `Telnyx returned ${telnyxRes.status}`;
    return json(
      { ok: false, error: detail, telnyx: telnyxData },
      telnyxRes.status >= 400 && telnyxRes.status < 500 ? 400 : 502,
    );
  }

  return json({
    ok: true,
    id: telnyxData?.data?.id ?? null,
    status: telnyxData?.data?.to?.[0]?.status ?? "queued",
  });
});
