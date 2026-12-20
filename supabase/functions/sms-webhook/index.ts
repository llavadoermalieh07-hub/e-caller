// E-Caller sms-webhook Edge Function.
//
// Telnyx POSTs inbound SMS events here (set this function's URL as the
// webhook URL on the Telnyx messaging profile). Inbound messages are
// inserted into public.messages so they appear in the app's Callbox.
//
// IMPORTANT: deploy this function with "Verify JWT" OFF in the Supabase
// dashboard, because Telnyx does not send a Supabase JWT.
//
// Secrets:
//   TELNYX_PUBLIC_KEY - Telnyx account public key (base64) for Ed25519
//                       webhook signature verification. Strongly
//                       recommended; without it (and without
//                       SMS_WEBHOOK_SECRET) events are accepted
//                       unverified so the first test still works.
//   SMS_WEBHOOK_SECRET - optional fallback: append ?secret=... to the
//                       webhook URL in Telnyx instead of signature checks.
//   SMS_OWNER_USER_ID  - optional fallback owner if the receiving number
//                       is not found in telnyx_settings / virtual_numbers.
// SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY are provided automatically.

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

function base64ToBytes(b64: string): Uint8Array {
  const bin = atob(b64);
  const bytes = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
  return bytes;
}

// Telnyx signs `${timestamp}|${rawBody}` with Ed25519 and sends the
// signature in telnyx-signature-ed25519 (base64) and the timestamp in
// telnyx-timestamp.
async function verifyTelnyxSignature(
  req: Request,
  rawBody: string,
  publicKeyB64: string,
): Promise<boolean> {
  const signature = req.headers.get("telnyx-signature-ed25519") ?? "";
  const timestamp = req.headers.get("telnyx-timestamp") ?? "";
  if (!signature || !timestamp) return false;
  try {
    const key = await crypto.subtle.importKey(
      "raw",
      base64ToBytes(publicKeyB64),
      { name: "Ed25519" },
      false,
      ["verify"],
    );
    return await crypto.subtle.verify(
      { name: "Ed25519" },
      key,
      base64ToBytes(signature),
      new TextEncoder().encode(`${timestamp}|${rawBody}`),
    );
  } catch {
    return false;
  }
}

Deno.serve(async (req: Request) => {
  if (req.method !== "POST") {
    return json({ ok: false, error: "Method not allowed" }, 405);
  }

  const rawBody = await req.text();

  const publicKey = Deno.env.get("TELNYX_PUBLIC_KEY") ?? "";
  const sharedSecret = Deno.env.get("SMS_WEBHOOK_SECRET") ?? "";
  if (publicKey) {
    const valid = await verifyTelnyxSignature(req, rawBody, publicKey);
    if (!valid) return json({ ok: false, error: "Bad signature" }, 401);
  } else if (sharedSecret) {
    const given = new URL(req.url).searchParams.get("secret") ?? "";
    if (given !== sharedSecret) {
      return json({ ok: false, error: "Bad secret" }, 401);
    }
  } else {
    console.warn(
      "sms-webhook: no TELNYX_PUBLIC_KEY or SMS_WEBHOOK_SECRET set; " +
        "accepting unverified event. Set one before real customers.",
    );
  }

  let event: {
    data?: {
      event_type?: string;
      payload?: {
        from?: { phone_number?: string };
        to?: Array<{ phone_number?: string }>;
        text?: string;
      };
    };
  };
  try {
    event = JSON.parse(rawBody);
  } catch {
    return json({ ok: false, error: "Body must be JSON" }, 400);
  }

  const eventType = event.data?.event_type ?? "";
  if (eventType !== "message.received") {
    // Delivery receipts etc.: acknowledge so Telnyx does not retry.
    return json({ ok: true, ignored: eventType || "unknown" });
  }

  const payload = event.data?.payload ?? {};
  const fromNumber = payload.from?.phone_number ?? "";
  const toNumber = payload.to?.[0]?.phone_number ?? "";
  const text = payload.text ?? "";
  if (!fromNumber || !toNumber) {
    return json({ ok: true, ignored: "missing from/to" });
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  if (!supabaseUrl || !serviceKey) {
    return json({ ok: false, error: "Supabase env not available" }, 500);
  }
  const restHeaders = {
    apikey: serviceKey,
    Authorization: `Bearer ${serviceKey}`,
    "Content-Type": "application/json",
  };

  // Find which E-Caller user owns the receiving number.
  let ownerId = "";
  const lookups = [
    `telnyx_settings?caller_number=eq.${encodeURIComponent(toNumber)}&select=user_id&limit=1`,
    `virtual_numbers?phone_number=eq.${encodeURIComponent(toNumber)}&select=user_id&limit=1`,
  ];
  for (const path of lookups) {
    if (ownerId) break;
    const res = await fetch(`${supabaseUrl}/rest/v1/${path}`, {
      headers: restHeaders,
    });
    if (res.ok) {
      const rows = await res.json().catch(() => []);
      if (Array.isArray(rows) && rows[0]?.user_id) ownerId = rows[0].user_id;
    }
  }
  if (!ownerId) ownerId = Deno.env.get("SMS_OWNER_USER_ID") ?? "";
  if (!ownerId) {
    // Acknowledge anyway so Telnyx stops retrying; the log explains why
    // the message did not land in Callbox.
    console.error(
      `sms-webhook: no owner found for ${toNumber}. Add the number to ` +
        "telnyx_settings.caller_number or set SMS_OWNER_USER_ID.",
    );
    return json({ ok: false, error: "No owner for number" });
  }

  const insertRes = await fetch(`${supabaseUrl}/rest/v1/messages`, {
    method: "POST",
    headers: { ...restHeaders, Prefer: "return=minimal" },
    body: JSON.stringify({
      user_id: ownerId,
      direction: "incoming",
      from_number: fromNumber,
      to_number: toNumber,
      body: text,
      status: "received",
    }),
  });
  if (!insertRes.ok) {
    const detail = await insertRes.text().catch(() => "");
    console.error(`sms-webhook: insert failed ${insertRes.status} ${detail}`);
    return json({ ok: false, error: "Insert failed" }, 500);
  }

  return json({ ok: true });
});
