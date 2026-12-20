// E-Caller recordings-sync Edge Function.
//
// Call recording is Telnyx native trunking recording, switched on in
// the portal (inbound: My Numbers -> number -> Voice -> Call
// Recording; outbound: Outbound Voice Profile -> Advanced -> Record
// Outbound Calls). Trunking recordings do not arrive by webhook, so
// the app calls this function to sync: it lists recent recordings via
// the Telnyx API, keeps only calls to/from the signed-in user's own
// numbers, copies the audio into the private Supabase Storage bucket
// "recordings" (Telnyx download URLs expire), and transcribes with
// Telnyx Speech-to-Text using the same TELNYX_API_KEY - no extra
// provider account or key needed.
//
// App contract (supabase.functions.invoke('recordings-sync', body: ...)):
//   {action: 'sync', transcribe: true}
//     -> {ok: true, imported: n, transcribed: n}
//   {action: 'transcribe', recording_id: '<recordings row id>'}
//     -> {ok: true, transcript_status: 'done' | 'failed'}
//     Re-runs transcription for one saved recording (e.g. after a
//     failure). Each transcription bills the Telnyx balance per audio
//     minute (about $0.0015-$0.005/min depending on model).
//
// Secrets: TELNYX_API_KEY (already set for SMS). Optional
// TRANSCRIPTION_MODEL overrides the STT model (default
// 'openai/whisper-large-v3-turbo', multilingual incl. Tagalog).
// SUPABASE_URL / SUPABASE_ANON_KEY / SUPABASE_SERVICE_ROLE_KEY are
// provided automatically. Verify JWT stays ON for this function.

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const TELNYX = "https://api.telnyx.com/v2";
const MAX_IMPORT_PER_SYNC = 10;

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function sbHeaders(serviceKey: string) {
  return {
    apikey: serviceKey,
    Authorization: `Bearer ${serviceKey}`,
    "Content-Type": "application/json",
  };
}

async function sbGet(
  supabaseUrl: string,
  serviceKey: string,
  path: string,
): Promise<any[]> {
  const res = await fetch(`${supabaseUrl}/rest/v1/${path}`, {
    headers: sbHeaders(serviceKey),
  });
  if (!res.ok) return [];
  const rows = await res.json().catch(() => []);
  return Array.isArray(rows) ? rows : [];
}

async function sbPatch(
  supabaseUrl: string,
  serviceKey: string,
  path: string,
  patch: Record<string, unknown>,
): Promise<void> {
  await fetch(`${supabaseUrl}/rest/v1/${path}`, {
    method: "PATCH",
    headers: { ...sbHeaders(serviceKey), Prefer: "return=minimal" },
    body: JSON.stringify(patch),
  }).catch(() => {});
}

// Transcribes audio bytes with Telnyx STT and returns plain text with
// [mm:ss] segment timestamps when the model provides segments.
async function transcribeAudio(
  apiKey: string,
  audio: ArrayBuffer,
  ext: string,
): Promise<string> {
  const model = Deno.env.get("TRANSCRIPTION_MODEL") ??
    "openai/whisper-large-v3-turbo";
  const form = new FormData();
  form.append("model", model);
  form.append("response_format", "verbose_json");
  form.append(
    "file",
    new Blob([audio], {
      type: ext === "wav" ? "audio/wav" : "audio/mpeg",
    }),
    `recording.${ext}`,
  );
  const res = await fetch(`${TELNYX}/ai/audio/transcriptions`, {
    method: "POST",
    headers: { Authorization: `Bearer ${apiKey}` },
    body: form,
  });
  const data = await res.json().catch(() => ({}));
  if (!res.ok) {
    throw new Error(
      data?.errors?.[0]?.detail ?? `Telnyx STT returned ${res.status}`,
    );
  }
  const segments = Array.isArray(data?.segments) ? data.segments : [];
  if (segments.length > 1) {
    return segments
      .map((s: any) => {
        const start = Math.max(0, Math.floor(Number(s?.start) || 0));
        const mm = String(Math.floor(start / 60)).padStart(2, "0");
        const ss = String(start % 60).padStart(2, "0");
        return `[${mm}:${ss}] ${String(s?.text ?? "").trim()}`;
      })
      .join("\n")
      .trim();
  }
  return String(data?.text ?? "").trim();
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return json({ ok: false, error: "Method not allowed" }, 405);
  }

  const authHeader = req.headers.get("Authorization") ?? "";
  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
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
  const userId = user.id as string;

  const apiKey = Deno.env.get("TELNYX_API_KEY") ?? "";
  if (!apiKey || !serviceKey) {
    return json({ ok: false, error: "Recording sync is not set up yet" }, 500);
  }

  let payload: { action?: unknown; transcribe?: unknown; recording_id?: unknown };
  try {
    payload = await req.json();
  } catch {
    return json({ ok: false, error: "Body must be JSON" }, 400);
  }
  const action = typeof payload.action === "string" ? payload.action : "sync";

  // --- Re-transcribe one saved recording. ---
  if (action === "transcribe") {
    const recordingId = typeof payload.recording_id === "string"
      ? payload.recording_id
      : "";
    if (!recordingId) {
      return json({ ok: false, error: "recording_id is required" }, 400);
    }
    const rows = await sbGet(
      supabaseUrl,
      serviceKey,
      `recordings?id=eq.${recordingId}&user_id=eq.${userId}&select=*&limit=1`,
    );
    const row = rows[0];
    if (!row?.recording_path) {
      return json({ ok: false, error: "Recording audio not found" }, 404);
    }
    const audioRes = await fetch(
      `${supabaseUrl}/storage/v1/object/recordings/${row.recording_path}`,
      { headers: sbHeaders(serviceKey) },
    );
    if (!audioRes.ok) {
      return json({ ok: false, error: "Could not load recording audio" }, 500);
    }
    const ext = String(row.recording_path).split(".").pop() ?? "mp3";
    try {
      const transcript = await transcribeAudio(
        apiKey,
        await audioRes.arrayBuffer(),
        ext,
      );
      await sbPatch(supabaseUrl, serviceKey, `recordings?id=eq.${recordingId}`, {
        transcript: transcript || null,
        transcript_status: transcript ? "done" : "failed",
      });
      return json({
        ok: true,
        transcript_status: transcript ? "done" : "failed",
      });
    } catch (e) {
      console.error(`recordings-sync: transcribe failed ${String(e)}`);
      await sbPatch(supabaseUrl, serviceKey, `recordings?id=eq.${recordingId}`, {
        transcript_status: "failed",
      });
      return json({ ok: true, transcript_status: "failed" });
    }
  }

  if (action !== "sync") {
    return json({ ok: false, error: `Unknown action: ${action}` }, 400);
  }
  const wantTranscribe = payload.transcribe !== false;

  // The user's own numbers: only their calls are imported.
  const ownNumbers = new Set<string>();
  const settings = await sbGet(
    supabaseUrl,
    serviceKey,
    `telnyx_settings?user_id=eq.${userId}&select=caller_number&limit=1`,
  );
  if (settings[0]?.caller_number) ownNumbers.add(settings[0].caller_number);
  const numbers = await sbGet(
    supabaseUrl,
    serviceKey,
    `virtual_numbers?user_id=eq.${userId}&select=phone_number`,
  );
  for (const n of numbers) {
    if (n?.phone_number) ownNumbers.add(n.phone_number);
  }
  if (ownNumbers.size === 0) {
    return json({ ok: true, imported: 0, transcribed: 0, note: "no numbers" });
  }

  // Recent Telnyx recordings (newest first). Voicemail deposits are
  // skipped by call_session_id so they never duplicate Callbox voicemail.
  const listRes = await fetch(
    `${TELNYX}/recordings?page[size]=50&page[number]=1`,
    { headers: { Authorization: `Bearer ${apiKey}` } },
  );
  const listData = await listRes.json().catch(() => ({}));
  if (!listRes.ok) {
    return json(
      {
        ok: false,
        error: listData?.errors?.[0]?.detail ??
          `Telnyx returned ${listRes.status}`,
      },
      502,
    );
  }
  const telnyxRecordings = Array.isArray(listData?.data) ? listData.data : [];

  const existing = await sbGet(
    supabaseUrl,
    serviceKey,
    `recordings?user_id=eq.${userId}&select=telnyx_recording_id`,
  );
  const knownIds = new Set(
    existing.map((r: any) => r.telnyx_recording_id).filter(Boolean),
  );
  const voicemails = await sbGet(
    supabaseUrl,
    serviceKey,
    `voicemails?user_id=eq.${userId}&select=call_session_id`,
  );
  const voicemailSessions = new Set(
    voicemails.map((v: any) => v.call_session_id).filter(Boolean),
  );

  let imported = 0;
  let transcribed = 0;
  for (const rec of telnyxRecordings) {
    if (imported >= MAX_IMPORT_PER_SYNC) break;
    const telnyxId = String(rec?.id ?? "");
    if (!telnyxId || knownIds.has(telnyxId)) continue;
    const from = String(rec?.from ?? "");
    const to = String(rec?.to ?? "");
    const direction = ownNumbers.has(to)
      ? "incoming"
      : ownNumbers.has(from)
      ? "outgoing"
      : null;
    if (!direction) continue;
    if (rec?.call_session_id && voicemailSessions.has(rec.call_session_id)) {
      continue;
    }
    const downloadUrl = rec?.download_urls?.mp3 ?? rec?.download_urls?.wav ?? "";
    if (!downloadUrl) continue;
    const ext = rec?.download_urls?.mp3 ? "mp3" : "wav";

    const insertRes = await fetch(`${supabaseUrl}/rest/v1/recordings`, {
      method: "POST",
      headers: { ...sbHeaders(serviceKey), Prefer: "return=representation" },
      body: JSON.stringify({
        user_id: userId,
        telnyx_recording_id: telnyxId,
        call_session_id: rec?.call_session_id ?? null,
        direction,
        from_number: from,
        to_number: to,
        duration_seconds: rec?.duration_millis
          ? Math.round(Number(rec.duration_millis) / 1000)
          : null,
        transcript_status: wantTranscribe ? "pending" : "off",
        status: "downloading",
        recorded_at: rec?.recording_started_at ?? rec?.created_at ?? null,
      }),
    });
    if (!insertRes.ok) {
      if (insertRes.status !== 409) {
        console.error(
          `recordings-sync: insert failed ${insertRes.status} ${await insertRes.text().catch(() => "")}`,
        );
      }
      continue;
    }
    const inserted = await insertRes.json().catch(() => []);
    const rowId = Array.isArray(inserted) ? inserted[0]?.id : null;
    if (!rowId) continue;
    imported++;

    // Copy audio into Supabase Storage before the Telnyx URL expires.
    let audioBytes: ArrayBuffer | null = null;
    try {
      const audioRes = await fetch(downloadUrl, {
        headers: { Authorization: `Bearer ${apiKey}` },
      });
      if (audioRes.ok) audioBytes = await audioRes.arrayBuffer();
    } catch (e) {
      console.error(`recordings-sync: download failed ${String(e)}`);
    }
    if (!audioBytes) {
      await sbPatch(supabaseUrl, serviceKey, `recordings?id=eq.${rowId}`, {
        status: "download_failed",
        transcript_status: "failed",
      });
      continue;
    }
    const path = `${userId}/${rowId}.${ext}`;
    const uploadRes = await fetch(
      `${supabaseUrl}/storage/v1/object/recordings/${path}`,
      {
        method: "POST",
        headers: {
          ...sbHeaders(serviceKey),
          "Content-Type": ext === "wav" ? "audio/wav" : "audio/mpeg",
          "x-upsert": "true",
        },
        body: audioBytes,
      },
    );
    if (!uploadRes.ok) {
      console.error(
        `recordings-sync: upload failed ${uploadRes.status} ${await uploadRes.text().catch(() => "")}`,
      );
      await sbPatch(supabaseUrl, serviceKey, `recordings?id=eq.${rowId}`, {
        status: "download_failed",
        transcript_status: "failed",
      });
      continue;
    }
    await sbPatch(supabaseUrl, serviceKey, `recordings?id=eq.${rowId}`, {
      recording_path: path,
      status: "ready",
    });

    if (wantTranscribe) {
      try {
        const transcript = await transcribeAudio(apiKey, audioBytes, ext);
        await sbPatch(supabaseUrl, serviceKey, `recordings?id=eq.${rowId}`, {
          transcript: transcript || null,
          transcript_status: transcript ? "done" : "failed",
        });
        if (transcript) transcribed++;
      } catch (e) {
        console.error(`recordings-sync: transcribe failed ${String(e)}`);
        await sbPatch(supabaseUrl, serviceKey, `recordings?id=eq.${rowId}`, {
          transcript_status: "failed",
        });
      }
    }
  }

  return json({ ok: true, imported, transcribed });
});
