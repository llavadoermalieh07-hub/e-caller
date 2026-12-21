// E-Caller summarize-recording Edge Function.
//
// Turns a saved call transcript into a short AI summary with Google
// Gemini (free tier from Google AI Studio is enough to start).
// The app calls this when the user taps "Summarize with AI" on a
// recording that already has a transcript.
//
// App contract (supabase.functions.invoke('summarize-recording',
// body: {recording_id: '<recordings row id>'})):
//   -> {ok: true, summary_status: 'done', ai_summary: '<text>'}
//   -> {ok: true, summary_status: 'failed', error: '<reason>'}
//   -> {ok: false, error: '<reason>'} with 4xx/5xx for setup
//      problems (not signed in, recording not found, no transcript,
//      GEMINI_API_KEY secret missing).
//
// Secrets: GEMINI_API_KEY (create free at aistudio.google.com ->
// Get API key, then add in Supabase -> Edge Functions -> Secrets).
// Optional GEMINI_MODEL overrides the model (default
// 'gemini-3.8-flash'). SUPABASE_URL / SUPABASE_ANON_KEY /
// SUPABASE_SERVICE_ROLE_KEY are provided automatically.
// Verify JWT stays ON for this function.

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

// Summarizes the transcript with Gemini. Only facts from the
// transcript - the prompt forbids inventing names, prices, dates,
// or promises that were not said on the call.
async function summarizeTranscript(
  apiKey: string,
  transcript: string,
): Promise<string> {
  const model = Deno.env.get("GEMINI_MODEL") ?? "gemini-3.8-flash";
  const prompt = [
    "You summarize phone call transcripts for a small business.",
    "Write in English, even if the transcript is in another language.",
    "Use ONLY what is in the transcript below. Do not invent names,",
    "prices, dates, or promises that were not said. If something is",
    "unclear, leave it out.",
    "",
    "Reply in exactly this format:",
    "Summary",
    "<2-3 sentences: who called whom and what the call was about>",
    "",
    "Key points",
    "- <important detail actually said on the call>",
    "- <another, only if there is one>",
    "",
    "Next steps",
    "- <action someone agreed to on the call, or \"None mentioned.\">",
    "",
    "Transcript:",
    transcript,
  ].join("\n");
  const res = await fetch(
    `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`,
    {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "x-goog-api-key": apiKey,
      },
      body: JSON.stringify({
        contents: [{ parts: [{ text: prompt }] }],
        generationConfig: { temperature: 0.2, maxOutputTokens: 1024 },
      }),
    },
  );
  const data = await res.json().catch(() => ({}));
  if (!res.ok) {
    throw new Error(
      data?.error?.message ?? `Gemini returned ${res.status}`,
    );
  }
  const parts = data?.candidates?.[0]?.content?.parts ?? [];
  const text = parts
    .map((p: any) => String(p?.text ?? ""))
    .join("")
    .trim();
  if (!text) throw new Error("Gemini returned an empty summary");
  return text;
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

  const geminiKey = Deno.env.get("GEMINI_API_KEY") ?? "";
  if (!geminiKey) {
    return json(
      {
        ok: false,
        error:
          "AI summary is not set up yet: add the GEMINI_API_KEY " +
          "secret in Supabase (Edge Functions -> Secrets).",
      },
      500,
    );
  }
  if (!serviceKey) {
    return json({ ok: false, error: "AI summary is not set up yet" }, 500);
  }

  let payload: { recording_id?: unknown };
  try {
    payload = await req.json();
  } catch {
    return json({ ok: false, error: "Body must be JSON" }, 400);
  }
  const recordingId = typeof payload.recording_id === "string"
    ? payload.recording_id
    : "";
  if (!recordingId) {
    return json({ ok: false, error: "recording_id is required" }, 400);
  }

  // Only the owner's own recording can be summarized.
  const rows = await sbGet(
    supabaseUrl,
    serviceKey,
    `recordings?id=eq.${recordingId}&user_id=eq.${userId}` +
      `&select=id,transcript&limit=1`,
  );
  const row = rows[0];
  if (!row) {
    return json({ ok: false, error: "Recording not found" }, 404);
  }
  const transcript = String(row.transcript ?? "").trim();
  if (!transcript) {
    return json(
      {
        ok: false,
        error: "This recording has no transcript yet. Transcribe it first.",
      },
      400,
    );
  }

  await sbPatch(supabaseUrl, serviceKey, `recordings?id=eq.${recordingId}`, {
    summary_status: "pending",
  });
  try {
    const summary = await summarizeTranscript(geminiKey, transcript);
    await sbPatch(supabaseUrl, serviceKey, `recordings?id=eq.${recordingId}`, {
      ai_summary: summary,
      summary_status: "done",
    });
    return json({ ok: true, summary_status: "done", ai_summary: summary });
  } catch (e) {
    console.error(`summarize-recording: failed ${String(e)}`);
    await sbPatch(supabaseUrl, serviceKey, `recordings?id=eq.${recordingId}`, {
      summary_status: "failed",
    });
    return json({
      ok: true,
      summary_status: "failed",
      error: e instanceof Error ? e.message : String(e),
    });
  }
});
