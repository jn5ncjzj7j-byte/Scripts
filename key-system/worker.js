const DEFAULT_PLANS = [
  { id: "basic", name: "Basic", months: 1, description: "ทดลองใช้งาน 1 เดือน" },
  { id: "plus", name: "Plus", months: 3, description: "ทดลองใช้งาน 3 เดือน" },
  { id: "ultimate", name: "Ultimate", months: 6, description: "ทดลองใช้งาน 6 เดือน" }
];

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
  "Access-Control-Allow-Headers": "Content-Type"
};

function json(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" }
  });
}

function makeKey() {
  const alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
  const bytes = new Uint8Array(12);
  crypto.getRandomValues(bytes);
  const parts = [];
  for (let i = 0; i < 12; i += 4) {
    let part = "";
    for (let j = 0; j < 4; j++) part += alphabet[bytes[i + j] % alphabet.length];
    parts.push(part);
  }
  return "MISG-" + parts.join("-");
}

function addMonths(timestamp, months) {
  const date = new Date(timestamp);
  const day = date.getUTCDate();
  date.setUTCDate(1);
  date.setUTCMonth(date.getUTCMonth() + months);
  const lastDay = new Date(Date.UTC(date.getUTCFullYear(), date.getUTCMonth() + 1, 0)).getUTCDate();
  date.setUTCDate(Math.min(day, lastDay));
  return date.getTime();
}

export default {
  async fetch(request, env) {
    if (request.method === "OPTIONS") return new Response(null, { headers: corsHeaders });

    if (!env.KEYS) return json({ ok: false, error: "KV binding KEYS is not configured." }, 503);

    const url = new URL(request.url);

    if (url.pathname === "/api/plans" && request.method === "GET") {
      return json({ ok: true, plans: DEFAULT_PLANS });
    }

    if (url.pathname === "/api/buy" && request.method === "POST") {
      let body;
      try { body = await request.json(); } catch { return json({ ok: false, error: "Invalid request." }, 400); }
      const plan = DEFAULT_PLANS.find(item => item.id === body.planId);
      if (!plan) return json({ ok: false, error: "Unknown plan." }, 400);

      let key = makeKey();
      while (await env.KEYS.get("key:" + key)) key = makeKey();

      const record = {
        key,
        planId: plan.id,
        planName: plan.name,
        months: plan.months,
        status: "ACTIVE",
        accountId: null,
        createdAt: new Date().toISOString(),
        activatedAt: null,
        expiresAt: null
      };

      await env.KEYS.put("key:" + key, JSON.stringify(record));
      return json({ ok: true, key, plan, message: "Demo purchase complete. No payment was taken." });
    }

    if (url.pathname === "/api/validate" && request.method === "POST") {
      let body;
      try { body = await request.json(); } catch { return json({ ok: false, error: "Invalid request." }, 400); }

      const key = String(body.key || "").trim().toUpperCase();
      const accountId = String(body.accountId || "").trim();
      if (!/^MISG-[A-Z2-9]{4}-[A-Z2-9]{4}-[A-Z2-9]{4}$/.test(key) || !/^\d{1,20}$/.test(accountId)) {
        return json({ ok: false, error: "Invalid key or account." }, 400);
      }

      const storageKey = "key:" + key;
      const raw = await env.KEYS.get(storageKey);
      if (!raw) return json({ ok: false, error: "Key not found." }, 404);

      const record = JSON.parse(raw);
      if (record.status !== "ACTIVE") return json({ ok: false, error: "Key is disabled." }, 403);
      if (record.accountId && record.accountId !== accountId) return json({ ok: false, error: "This key is already linked to another Roblox account." }, 403);

      const now = Date.now();
      if (!record.activatedAt) {
        record.accountId = accountId;
        record.activatedAt = new Date(now).toISOString();
        record.expiresAt = new Date(addMonths(now, record.months)).toISOString();
      }

      if (now >= Date.parse(record.expiresAt)) {
        record.status = "EXPIRED";
        await env.KEYS.put(storageKey, JSON.stringify(record));
        return json({ ok: false, error: "Key expired.", expiresAt: record.expiresAt }, 403);
      }

      await env.KEYS.put(storageKey, JSON.stringify(record));
      return json({
        ok: true,
        status: "VALID",
        plan: record.planName,
        expiresAt: record.expiresAt,
        accountId: record.accountId
      });
    }

    return json({ ok: false, error: "Not found." }, 404);
  }
};