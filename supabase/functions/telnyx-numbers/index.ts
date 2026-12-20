// E-Caller telnyx-numbers Edge Function.
//
// Real Add Number: the app searches Telnyx inventory and buys a number
// through this function so the Telnyx API key never reaches the app.
//
// App contract (supabase.functions.invoke('telnyx-numbers', body: ...)):
//   {action: 'search', country_code: 'US', area_code: '214'}
//     -> {ok: true, numbers: [{phone_number, monthly_cost, upfront_cost,
//          currency, features: [...], region, type}]}
//     Searching is free and buys nothing.
//   {action: 'buy', phone_number: '+1214...', country: 'United States',
//    assigned_to: 'Main line', monthly_cost: '1.00', confirm: true}
//     -> {ok: true, number: {...virtual_numbers row...}, order_status}
//     BUYING CHARGES the Telnyx balance (monthly, e.g. about $1/mo US).
//     The server refuses unless confirm === true, which the app only
//     sends after the user taps Buy in the confirm dialog.
//   {action: 'status', order_id: '...'}
//     -> {ok: true, order_status, number}  (updates the saved row)
//   {action: 'sync'}
//     -> {ok: true, imported: n, numbers: [...]}
//     Imports numbers already owned in Telnyx (e.g. bought in the
//     portal) into virtual_numbers. Buys nothing.
//
// On buy, the number is ordered already assigned to the voice (SIP)
// connection and the messaging profile, so inbound calls ring in the
// app and inbound SMS reaches the sms-webhook with no portal steps.
// Voicemail is per-number in Telnyx and is NOT switched on by an order;
// turn it on in the portal for the new number if wanted.
//
// Secrets (Supabase Dashboard -> Edge Functions -> Secrets):
//   TELNYX_API_KEY              - already set for SMS
//   TELNYX_MESSAGING_PROFILE_ID - already set for SMS
//   TELNYX_CONNECTION_ID        - optional; if unset, the connection is
//                                 found by name (TELNYX_CONNECTION_NAME,
//                                 default 'E-Caller2')
// SUPABASE_URL / SUPABASE_ANON_KEY / SUPABASE_SERVICE_ROLE_KEY are
// provided automatically. Verify JWT stays ON for this function.

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const TELNYX = "https://api.telnyx.com/v2";

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function telnyxError(data: any, status: number): string {
  return data?.errors?.[0]?.detail ??
    data?.errors?.[0]?.title ??
    `Telnyx returned ${status}`;
}

async function telnyx(
  apiKey: string,
  path: string,
  init: RequestInit = {},
): Promise<{ ok: boolean; status: number; data: any }> {
  const res = await fetch(`${TELNYX}${path}`, {
    ...init,
    headers: {
      Authorization: `Bearer ${apiKey}`,
      "Content-Type": "application/json",
      ...(init.headers ?? {}),
    },
  });
  const data = await res.json().catch(() => ({}));
  return { ok: res.ok, status: res.status, data };
}

// --- Supabase REST helpers (service role; RLS owner policies also allow
// the user-JWT path, but the row must save even if the app closes). ---
function sbHeaders(serviceKey: string) {
  return {
    apikey: serviceKey,
    Authorization: `Bearer ${serviceKey}`,
    "Content-Type": "application/json",
  };
}

async function findSavedNumber(
  supabaseUrl: string,
  serviceKey: string,
  userId: string,
  phoneNumber: string,
): Promise<any | null> {
  const q = `virtual_numbers?user_id=eq.${userId}` +
    `&phone_number=eq.${encodeURIComponent(phoneNumber)}&select=*`;
  const res = await fetch(`${supabaseUrl}/rest/v1/${q}`, {
    headers: sbHeaders(serviceKey),
  });
  if (!res.ok) return null;
  const rows = await res.json().catch(() => []);
  return Array.isArray(rows) && rows.length ? rows[0] : null;
}

async function saveNumber(
  supabaseUrl: string,
  serviceKey: string,
  row: Record<string, unknown>,
): Promise<any | null> {
  const res = await fetch(`${supabaseUrl}/rest/v1/virtual_numbers`, {
    method: "POST",
    headers: { ...sbHeaders(serviceKey), Prefer: "return=representation" },
    body: JSON.stringify(row),
  });
  if (!res.ok) {
    console.error("telnyx-numbers: save failed", res.status, await res.text());
    return null;
  }
  const rows = await res.json().catch(() => []);
  return Array.isArray(rows) && rows.length ? rows[0] : row;
}

async function updateNumberByOrder(
  supabaseUrl: string,
  serviceKey: string,
  userId: string,
  orderId: string,
  patch: Record<string, unknown>,
): Promise<any | null> {
  const q = `virtual_numbers?user_id=eq.${userId}` +
    `&telnyx_order_id=eq.${encodeURIComponent(orderId)}`;
  const res = await fetch(`${supabaseUrl}/rest/v1/${q}`, {
    method: "PATCH",
    headers: { ...sbHeaders(serviceKey), Prefer: "return=representation" },
    body: JSON.stringify(patch),
  });
  if (!res.ok) return null;
  const rows = await res.json().catch(() => []);
  return Array.isArray(rows) && rows.length ? rows[0] : null;
}

async function resolveConnectionId(apiKey: string): Promise<string> {
  const fromEnv = Deno.env.get("TELNYX_CONNECTION_ID") ?? "";
  if (fromEnv) return fromEnv;
  const name = Deno.env.get("TELNYX_CONNECTION_NAME") || "E-Caller2";
  const res = await telnyx(
    apiKey,
    `/credential_connections?filter[connection_name]=${encodeURIComponent(name)}`,
  );
  if (!res.ok) return "";
  const rows = Array.isArray(res.data?.data) ? res.data.data : [];
  const match = rows.find((r: any) => r?.connection_name === name) ?? rows[0];
  return match?.id ?? "";
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return json({ ok: false, error: "Method not allowed" }, 405);
  }

  // Verify the caller is a signed-in E-Caller user (same as send-sms).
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

  let payload: Record<string, unknown>;
  try {
    payload = await req.json();
  } catch {
    return json({ ok: false, error: "Body must be JSON" }, 400);
  }
  const action = typeof payload.action === "string" ? payload.action : "";

  const apiKey = Deno.env.get("TELNYX_API_KEY") ?? "";
  if (!apiKey) {
    return json({ ok: false, error: "TELNYX_API_KEY secret is not set" }, 500);
  }

  try {
    // ---------------- Search (free, buys nothing) ----------------
    if (action === "search") {
      const country = typeof payload.country_code === "string"
        ? payload.country_code.trim().toUpperCase()
        : "";
      if (!/^[A-Z]{2}$/.test(country)) {
        return json({ ok: false, error: "country_code must be like US" }, 400);
      }
      const area = typeof payload.area_code === "string"
        ? payload.area_code.replace(/\D/g, "")
        : "";
      const params = new URLSearchParams();
      params.set("filter[country_code]", country);
      params.set("filter[phone_number_type]", "local");
      params.append("filter[features][]", "voice");
      params.append("filter[features][]", "sms");
      params.set("filter[limit]", "10");
      if (area) params.set("filter[national_destination_code]", area);

      const res = await telnyx(apiKey, `/available_phone_numbers?${params}`);
      if (!res.ok) {
        return json(
          { ok: false, error: telnyxError(res.data, res.status) },
          400,
        );
      }
      const rows = Array.isArray(res.data?.data) ? res.data.data : [];
      const numbers = rows.map((n: any) => {
        const regions = Array.isArray(n?.region_information)
          ? n.region_information
          : [];
        const region = regions
          .filter((r: any) => r?.region_type !== "country_code")
          .map((r: any) => r?.region_name)
          .filter(Boolean)
          .join(", ");
        return {
          phone_number: n?.phone_number ?? "",
          monthly_cost: n?.cost_information?.monthly_cost ?? null,
          upfront_cost: n?.cost_information?.upfront_cost ?? null,
          currency: n?.cost_information?.currency ?? "USD",
          features: (Array.isArray(n?.features) ? n.features : [])
            .map((f: any) => f?.name)
            .filter(Boolean),
          region,
          type: n?.phone_number_type ?? "local",
        };
      }).filter((n: any) => n.phone_number);
      return json({ ok: true, numbers });
    }

    // ---------------- Buy (charges Telnyx balance) ----------------
    if (action === "buy") {
      if (payload.confirm !== true) {
        return json(
          { ok: false, error: "Buy not confirmed; nothing was charged" },
          400,
        );
      }
      const phoneNumber = typeof payload.phone_number === "string"
        ? payload.phone_number.trim()
        : "";
      if (!/^\+[1-9]\d{6,14}$/.test(phoneNumber)) {
        return json(
          { ok: false, error: "phone_number must be E.164, e.g. +12148074898" },
          400,
        );
      }
      const country = typeof payload.country === "string" && payload.country
        ? payload.country
        : "United States";
      const assignedTo = typeof payload.assigned_to === "string" &&
          payload.assigned_to
        ? payload.assigned_to
        : "Main line";
      const monthlyCost = payload.monthly_cost != null
        ? Number(payload.monthly_cost)
        : null;

      if (!serviceKey) {
        return json(
          { ok: false, error: "Server is not configured to save numbers" },
          500,
        );
      }
      // Never buy the same number twice for this account.
      const existing = await findSavedNumber(
        supabaseUrl,
        serviceKey,
        user.id,
        phoneNumber,
      );
      if (existing) {
        return json({
          ok: false,
          error: `${phoneNumber} is already in My Numbers`,
          number: existing,
        }, 400);
      }

      // Resolve assignment BEFORE ordering, so a bought number is never
      // left without voice/SMS routing.
      const connectionId = await resolveConnectionId(apiKey);
      if (!connectionId) {
        return json({
          ok: false,
          error:
            "Voice connection E-Caller2 not found in Telnyx; nothing was charged",
        }, 500);
      }
      const messagingProfileId =
        Deno.env.get("TELNYX_MESSAGING_PROFILE_ID") ?? "";
      if (!messagingProfileId) {
        return json({
          ok: false,
          error:
            "TELNYX_MESSAGING_PROFILE_ID secret is not set; nothing was charged",
        }, 500);
      }

      const order = await telnyx(apiKey, "/number_orders", {
        method: "POST",
        body: JSON.stringify({
          phone_numbers: [{ phone_number: phoneNumber }],
          connection_id: connectionId,
          messaging_profile_id: messagingProfileId,
          customer_reference: `e-caller:${user.id}:${phoneNumber}`,
        }),
      });
      if (!order.ok) {
        return json(
          { ok: false, error: telnyxError(order.data, order.status) },
          400,
        );
      }
      const orderId = order.data?.data?.id ?? "";
      let orderStatus = order.data?.data?.status ?? "pending";

      // US/CA local orders usually activate in seconds. Poll briefly;
      // regulatory countries stay pending and are saved honestly as
      // Pending (the app can re-check with action=status).
      for (let i = 0; i < 5 && orderStatus === "pending" && orderId; i++) {
        await new Promise((r) => setTimeout(r, 3000));
        const check = await telnyx(apiKey, `/number_orders/${orderId}`);
        if (check.ok) orderStatus = check.data?.data?.status ?? orderStatus;
      }

      if (orderStatus === "failure" || orderStatus === "cancelled") {
        return json({
          ok: false,
          error:
            `Telnyx order ${orderStatus} for ${phoneNumber}. Check the Telnyx portal before trying again.`,
          order_id: orderId,
          order_status: orderStatus,
        }, 400);
      }

      const saved = await saveNumber(supabaseUrl, serviceKey, {
        user_id: user.id,
        phone_number: phoneNumber,
        country,
        assigned_to: assignedTo,
        status: orderStatus === "success" ? "Active" : "Pending",
        telnyx_order_id: orderId || null,
        monthly_cost: monthlyCost,
      });
      return json({
        ok: true,
        order_id: orderId,
        order_status: orderStatus,
        number: saved ?? {
          phone_number: phoneNumber,
          country,
          assigned_to: assignedTo,
          status: orderStatus === "success" ? "Active" : "Pending",
        },
        saved: saved != null,
      });
    }

    // ---------------- Order status re-check ----------------
    if (action === "status") {
      const orderId = typeof payload.order_id === "string"
        ? payload.order_id.trim()
        : "";
      if (!orderId) {
        return json({ ok: false, error: "order_id is required" }, 400);
      }
      const res = await telnyx(apiKey, `/number_orders/${orderId}`);
      if (!res.ok) {
        return json(
          { ok: false, error: telnyxError(res.data, res.status) },
          400,
        );
      }
      const orderStatus = res.data?.data?.status ?? "pending";
      let number = null;
      if (serviceKey && orderStatus === "success") {
        number = await updateNumberByOrder(
          supabaseUrl,
          serviceKey,
          user.id,
          orderId,
          { status: "Active" },
        );
      }
      return json({ ok: true, order_id: orderId, order_status: orderStatus, number });
    }

    // ---------------- Sync numbers already owned in Telnyx ----------------
    if (action === "sync") {
      if (!serviceKey) {
        return json(
          { ok: false, error: "Server is not configured to save numbers" },
          500,
        );
      }
      const res = await telnyx(apiKey, "/phone_numbers?page[size]=50");
      if (!res.ok) {
        return json(
          { ok: false, error: telnyxError(res.data, res.status) },
          400,
        );
      }
      const rows = Array.isArray(res.data?.data) ? res.data.data : [];
      let imported = 0;
      const numbers: any[] = [];
      for (const n of rows) {
        const phoneNumber = n?.phone_number ?? "";
        if (!phoneNumber) continue;
        const existing = await findSavedNumber(
          supabaseUrl,
          serviceKey,
          user.id,
          phoneNumber,
        );
        if (existing) {
          numbers.push(existing);
          continue;
        }
        const saved = await saveNumber(supabaseUrl, serviceKey, {
          user_id: user.id,
          phone_number: phoneNumber,
          country: n?.country_code ?? null,
          assigned_to: "Main line",
          status: n?.status === "active" ? "Active" : "Pending",
        });
        if (saved) {
          imported++;
          numbers.push(saved);
        }
      }
      return json({ ok: true, imported, numbers });
    }

    return json({ ok: false, error: `Unknown action: ${action}` }, 400);
  } catch (e) {
    console.error("telnyx-numbers error", e);
    return json({ ok: false, error: `Could not reach Telnyx: ${String(e)}` }, 502);
  }
});
