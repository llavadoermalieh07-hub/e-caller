// E-Caller voicemail-webhook Edge Function.
//
// Telnyx native voicemail: when a call to a SIP-connection number is
// missed or rejected, Telnyx takes a voicemail and POSTs a
// "calls.voicemail.completed" event to the webhook URL set on the SIP
// Connection (E-Caller2). Point that webhook URL at this function:
//   https://<project-ref>.supabase.co/functions/v1/voicemail-webhook
// Other call events on the same connection (initiated/answered/hangup)
// are acknowledged and ignored.
//
// The recording is downloaded immediately and copied into the private
// Supabase Storage bucket "voicemails" at <user_id>/<voicemail_id>.<ext>,
// because Telnyx recording URLs expire. One row per voicemail lands in
// public.voicemails so it shows in the app's Callbox with playback.
//
// IMPORTANT: deploy this function with "Verify JWT" OFF in the Supabase
// dashboard, because Telnyx does not send a Supabase JWT.
//
// Secrets:
//   TELNYX_PUBLIC_KEY - Telnyx account public key (base64) for Ed25519
//                       webhook signature verification. Strongly
//                       recommended; without it (and without
//                       VOICEMAIL_WEBHOOK_SECRET) events are accepted
//                       unverified so the first test still works.
//   VOICEMAIL_WEBHOOK_SECRET - optional fallback: append ?secret=<value>
//                       to the webhook URL in Telnyx instead of
//                       signature checks.
//   TELNYX_API_KEY    - optional; only used to retry the recording
//                       download with auth if the bare URL is rejected.
//   SMS_OWNER_USER_ID - optional fallback owner if the receiving number
//                       is not found in telnyx_settings / virtual_numbers
//                       (same fallback the sms-webhook uses).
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

function extensionFor(contentType: string, url: string): string {
  if (contentType.includes("mpeg") || contentType.includes("mp3")) return "mp3";
  if (contentType.includes("wav")) return "wav";
  if (contentType.includes("ogg")) return "ogg";
  if (contentType.includes("mp4") || contentType.includes("m4a")) return "m4a";
  const match = url.split("?")[0].match(/\.([a-z0-9]{2,4})$/i);
  return match ? match[1].toLowerCase() : "mp3";
}

Deno.serve(async (req: Request) => {
  if (req.method !== "POST") {
    return json({ ok: false, error: "Method not allowed" }, 405);
  }

  const rawBody = await req.text();

  const publicKey = Deno.env.get("TELNYX_PUBLIC_KEY") ?? "";
  const sharedSecret = Deno.env.get("VOICEMAIL_WEBHOOK_SECRET") ?? "";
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
      "voicemail-webhook: no TELNYX_PUBLIC_KEY or " +
        "VOICEMAIL_WEBHOOK_SECRET set; accepting unverified event. " +
        "Set one before real customers.",
    );
  }

  let event: {
    data?: {
      event_type?: string;
      occurred_at?: string;
      payload?: {
        call_session_id?: string;
        from?: string;
        to?: string;
        recording_url?: string;
        duration_seconds?: number;
        recording_duration?: number;
      };
    };
  };
  try {
    event = JSON.parse(rawBody);
  } catch {
    return json({ ok: false, error: "Body must be JSON" }, 400);
  }

  const eventType = event.data?.event_type ?? "";
  if (eventType !== "calls.voicemail.completed") {
    // Call initiated/answered/hangup etc. on the same SIP connection:
    // acknowledge so Telnyx does not retry.
    return json({ ok: true, ignored: eventType || "unknown" });
  }

  const payload = event.data?.payload ?? {};
  const fromNumber = payload.from ?? "";
  const toNumber = payload.to ?? "";
  const recordingUrl = payload.recording_url ?? "";
  const callSessionId = payload.call_session_id ?? null;
  const duration = payload.duration_seconds ?? payload.recording_duration ??
    null;
  if (!toNumber) {
    return json({ ok: true, ignored: "missing to" });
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
    console.error(
      `voicemail-webhook: no owner found for ${toNumber}. Add the number ` +
        "to telnyx_settings.caller_number or set SMS_OWNER_USER_ID.",
    );
    return json({ ok: false, error: "No owner for number" });
  }

  // Insert the row first (id is needed for the storage path). The unique
  // index on call_session_id makes webhook retries harmless.
  const insertRes = await fetch(`${supabaseUrl}/rest/v1/voicemails`, {
    method: "POST",
    headers: { ...restHeaders, Prefer: "return=representation" },
    body: JSON.stringify({
      user_id: ownerId,
      from_number: fromNumber,
      to_number: toNumber,
      recording_url: recordingUrl || null,
      duration_seconds: duration,
      heard: false,
      status: recordingUrl ? "downloading" : "no_recording",
      call_session_id: callSessionId,
    }),
  });
  if (!insertRes.ok) {
    const detail = await insertRes.text().catch(() => "");
    if (insertRes.status === 409) {
      // Duplicate delivery of the same voicemail; already stored.
      return json({ ok: true, duplicate: true });
    }
    console.error(
      `voicemail-webhook: insert failed ${insertRes.status} ${detail}`,
    );
    return json({ ok: false, error: "Insert failed" }, 500);
  }
  const inserted = await insertRes.json().catch(() => []);
  const voicemailId = Array.isArray(inserted) ? inserted[0]?.id : null;
  if (!voicemailId || !recordingUrl) {
    return json({ ok: true, stored: false });
  }

  // Copy the audio into Supabase Storage before the Telnyx URL expires.
  let audio: Response | null = null;
  try {
    audio = await fetch(recordingUrl);
    if (!audio.ok) {
      const apiKey = Deno.env.get("TELNYX_API_KEY") ?? "";
      if (apiKey) {
        audio = await fetch(recordingUrl, {
          headers: { Authorization: `Bearer ${apiKey}` },
        });
      }
    }
  } catch (e) {
    console.error(`voicemail-webhook: download failed ${String(e)}`);
  }

  let status = "url_only";
  let recordingPath: string | null = null;
  if (audio?.ok) {
    const contentType = audio.headers.get("content-type") ?? "audio/mpeg";
    const ext = extensionFor(contentType, recordingUrl);
    recordingPath = `${ownerId}/${voicemailId}.${ext}`;
    const uploadRes = await fetch(
      `${supabaseUrl}/storage/v1/object/voicemails/${recordingPath}`,
      {
        method: "POST",
        headers: {
          apikey: serviceKey,
          Authorization: `Bearer ${serviceKey}`,
          "Content-Type": contentType,
          "x-upsert": "true",
        },
        body: await audio.arrayBuffer(),
      },
    );
    if (uploadRes.ok) {
      status = "ready";
    } else {
      const detail = await uploadRes.text().catch(() => "");
      console.error(
        `voicemail-webhook: upload failed ${uploadRes.status} ${detail}`,
      );
      recordingPath = null;
    }
  } else {
    console.error(
      `voicemail-webhook: recording download status ${audio?.status}`,
    );
  }

  // Honest state: "ready" = audio safely in Supabase; "url_only" = only
  // the Telnyx link, which may expire.
  await fetch(
    `${supabaseUrl}/rest/v1/voicemails?id=eq.${voicemailId}`,
    {
      method: "PATCH",
      headers: { ...restHeaders, Prefer: "return=minimal" },
      body: JSON.stringify({ recording_path: recordingPath, status }),
    },
  );

  return json({ ok: true, stored: status === "ready", status });
});
