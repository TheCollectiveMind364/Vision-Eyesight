import http from "node:http";
import { readFile } from "node:fs/promises";
import { fileURLToPath } from "node:url";
import path from "node:path";

const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, "..");
const port = Number(process.env.PORT || 8787);
const apiKey = process.env.OPENAI_API_KEY;
// > Note (2026-12-07, Ember/Grok): gpt-4.1-mini is deprecated or retired. The inventory plan's task for moving website Ember off this default is INV-21 in docs/research/inventory/INVENTORY_BUILD_PLAN.md (INV-14 there is barcode and OCR, not the model swap). Do not change the model value in this line.
const model = process.env.EMBER_MODEL || "gpt-4.1-mini";
const allowedOrigins = new Set((process.env.EMBER_ALLOWED_ORIGINS || "").split(",").map(v => v.trim()).filter(Boolean));
const buckets = new Map();
const WINDOW_MS = 60_000;
const MAX_REQUESTS = 12;
const MAX_BODY = 12_000;
const MAX_RATE_LIMIT_KEYS = 10_000;
let lastRateLimitSweep = 0;

const [identity, instructions, knowledge, sciencePlaybook, sharedRules, collaborationWorkflow, preservationPolicy, projectIndex] = await Promise.all([
  readFile(path.join(root, "persona/IDENTITY.md"), "utf8"),
  readFile(path.join(root, "persona/SYSTEM_INSTRUCTIONS.md"), "utf8"),
  readFile(path.join(root, "knowledge/COLLECTIVE_PUBLIC.md"), "utf8"),
  readFile(path.join(root, "knowledge/SCIENCE_ENGINEERING_PLAYBOOK.md"), "utf8"),
  readFile(path.resolve(root, "../AGENTS.md"), "utf8"),
  readFile(path.resolve(root, "../docs/AI_COLLABORATION_WORKFLOW.md"), "utf8"),
  readFile(path.resolve(root, "../docs/PRESERVATION_AND_CHANGE_POLICY.md"), "utf8"),
  readFile(path.resolve(root, "../docs/PROJECT_INDEX.md"), "utf8")
]);

const systemPrompt = [
  instructions,
  identity,
  "Approved public knowledge (the only project facts you may assert):",
  knowledge,
  "Scientific and engineering methodology and safety playbook:",
  sciencePlaybook,
  "MANDATORY SHARED COLLECTIVE AI CONTRIBUTOR RULES — follow these rules for all Collective work:",
  sharedRules,
  "Shared multi-AI and human collaboration workflow:",
  collaborationWorkflow,
  "Preservation and change approval policy:",
  preservationPolicy,
  "Repository project index and project-boundary context:",
  projectIndex,
  "Never claim access to private app data, visitor records, or internal systems. No conversation is stored by this service. If a visitor asks for account-specific help, direct them to an official human contact."
].join("\n\n");

function send(res, status, payload, extraHeaders = {}) {
  res.writeHead(status, { "content-type": "application/json; charset=utf-8", "cache-control": "no-store", "x-content-type-options": "nosniff", ...extraHeaders });
  res.end(JSON.stringify(payload));
}

function originAllowed(origin) {
  if (!origin) return true;
  if (allowedOrigins.has(origin)) return true;
  return process.env.NODE_ENV !== "production" && /^http:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/.test(origin);
}

function rateLimit(req) {
  const key = req.headers["x-forwarded-for"]?.split(",")[0]?.trim() || req.socket.remoteAddress || "unknown";
  const now = Date.now();

  // Bound memory use if many distinct source addresses reach the public endpoint.
  if (now - lastRateLimitSweep >= WINDOW_MS) {
    for (const [address, bucket] of buckets) {
      if (now - bucket.start >= WINDOW_MS) buckets.delete(address);
    }
    lastRateLimitSweep = now;
  }

  const current = buckets.get(key);
  if (!current || now - current.start >= WINDOW_MS) {
    if (!current && buckets.size >= MAX_RATE_LIMIT_KEYS) {
      const oldestKey = buckets.keys().next().value;
      if (oldestKey !== undefined) buckets.delete(oldestKey);
    }
    buckets.set(key, { start: now, count: 1 });
    return true;
  }
  current.count += 1;
  return current.count <= MAX_REQUESTS;
}

async function readJson(req) {
  let body = "";
  let bytes = 0;
  for await (const chunk of req) {
    bytes += Buffer.byteLength(chunk);
    if (bytes > MAX_BODY) throw new Error("Request too large");
    body += chunk;
  }
  return JSON.parse(body || "{}");
}

const server = http.createServer(async (req, res) => {
  const origin = req.headers.origin;
  if (!originAllowed(origin)) return send(res, 403, { error: "Origin not allowed." });
  const cors = origin ? { "access-control-allow-origin": origin, "vary": "Origin" } : {};
  if (req.method === "OPTIONS") {
    res.writeHead(204, { ...cors, "access-control-allow-methods": "POST, GET, OPTIONS", "access-control-allow-headers": "content-type" });
    return res.end();
  }
  const url = new URL(req.url || "/", "http://localhost");
  if (req.method === "GET" && url.pathname === "/health") return send(res, 200, { status: "ok", service: "ember", storage: "disabled" }, cors);
  if (req.method !== "POST" || url.pathname !== "/api/chat") return send(res, 404, { error: "Not found." }, cors);
  if (!apiKey) return send(res, 503, { error: "Ember is not configured yet. Please try again later." }, cors);
  if (!rateLimit(req)) return send(res, 429, { error: "Please wait a moment before sending another message." }, cors);

  try {
    const body = await readJson(req);
    const message = typeof body.message === "string" ? body.message.trim() : "";
    const history = Array.isArray(body.history) ? body.history.slice(-8) : [];
    if (!message || message.length > 2000) return send(res, 400, { error: "Please enter a message under 2,000 characters." }, cors);
    const safeHistory = history.filter(item =>
      item && ["user", "assistant"].includes(item.role) &&
      typeof item.content === "string" && item.content.length <= 2000
    ).map(item => ({ role: item.role, content: item.content }));

    const response = await fetch("https://api.openai.com/v1/responses", {
      method: "POST",
      headers: { "authorization": `Bearer ${apiKey}`, "content-type": "application/json" },
      body: JSON.stringify({
        model,
        instructions: systemPrompt,
        input: [...safeHistory, { role: "user", content: message }],
        max_output_tokens: 2500,
        store: false
      }),
      signal: AbortSignal.timeout(30_000)
    });
    const data = await response.json().catch(() => ({}));
    if (!response.ok) {
      const status = response.status === 429 ? 503 : 502;
      return send(res, status, { error: "Ember is having trouble responding right now. Please try again shortly." }, cors);
    }
    const answer = (data.output || []).flatMap(item => item.content || [])
      .filter(item => item.type === "output_text").map(item => item.text).join("\n").trim();
    if (!answer) return send(res, 502, { error: "Ember couldn't form a response. Please try again." }, cors);
    return send(res, 200, { reply: answer }, cors);
  } catch (error) {
    const status = error.message === "Request too large" ? 413 : 400;
    return send(res, status, { error: status === 413 ? "Message is too large." : "Ember couldn't process that message. Please try again." }, cors);
  }
});

server.listen(port, "0.0.0.0", () => {
  console.log(`Ember service listening on port ${port}`);
});
