// auto-recall — per-turn mem0-style memory preflight for OpenClaw.
//
// The counterpart of pi's auto-recall extension
// (home-manager/king/pi/extensions/auto-recall). On every substantive user
// prompt, before the model call:
//
//   memory_query against the local ai-memory server (HTTP MCP, JSON-RPC,
//   same handshake the generated ai-memory plugin uses) with answer:true —
//   the server's LLM (radiance) synthesizes cited context over the top
//   hits. Gated on lexical overlap with hit titles/paths so weak matches
//   inject nothing; falls back to durable-first snippets (sessions/ pages
//   demoted) when the server has no synthesis provider or times out. The
//   result is prepended to the turn as <auto-recall> context.
//
// pi's second half (semantic tool ranking + setActiveTools) is deliberately
// absent: OpenClaw's Tool Search layer owns deferred-tool discovery, and
// before_prompt_build's toolsAllow can only narrow the tool surface.
//
// The corpus is per-project, not per-agent: pi and openclaw sessions both
// write zbellpeppers-nix-config, so recall includes pi's captured assistant
// answers even though openclaw's own stop observations carry no reply text
// (upstream assistant capture does not cover openclaw yet).
//
// Config via env (same names pi's extension uses): PI_AR_MEMORY_URL,
// PI_AR_TOKEN_FILE, PI_AR_TOP_K, PI_AR_MEMORY_TIMEOUT_MS.

import { definePluginEntry } from "openclaw/plugin-sdk/plugin-entry";
import { readFileSync, existsSync } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";

const MEMORY_URL = process.env.PI_AR_MEMORY_URL ?? "http://127.0.0.1:49374/mcp";
const TOKEN_FILE =
  process.env.PI_AR_TOKEN_FILE ??
  join(homedir(), ".local/share/ai-memory/auth-token");
const TOP_K = Number(process.env.PI_AR_TOP_K ?? "3");
// The synthesis half includes an LLM call server-side; give it room. The
// before_prompt_build hook budget is 15 s — stay under it.
const MEMORY_TIMEOUT_MS = Number(process.env.PI_AR_MEMORY_TIMEOUT_MS ?? "8000");
const MEMORY_HIT_LIMIT = 8;
const MEMORY_MAX_CHARS = 1500;
// Insufficiency phrasings from the synthesis LLM: when the answer says the
// snippets lack information it is noise — inject nothing. Broadened after
// the first live turn exposed unqualified phrasings ("do not contain
// information about ...", "I cannot answer this question"): the qualifier
// (enough/any/sufficient) is optional, have/include/provide variants and
// cannot-answer / insufficient / no-information forms are covered.
const INSUFFICIENT_ANSWER = new RegExp(
  [
    String.raw`\b(?:do|does)\s+not\s+(?:contain|have|include|provide)\s+(?:enough\s+|any\s+|sufficient\s+)?(?:information|info\b|data\b|details\b|context\b)`,
    String.raw`\bdo(?:es)?n['’]?t\s+(?:contain|have|include|provide)\s+(?:enough\s+|any\s+|sufficient\s+)?(?:information|info\b|data\b|details\b|context\b)`,
    String.raw`\b(?:cannot|can\s*not|can['’]?t)\s+answer\b`,
    String.raw`\binsufficient\s+(?:information|info\b|data\b|context\b)\b`,
    String.raw`\bno\s+(?:information|info\b|data|records)\s+(?:about|on|regarding|concerning)\b`,
  ].join("|"),
  "i",
);
// Sessions that never recall: subagents, cron, heartbeat, incognito, ACP
// (same gate as the self-review plugin).
const NON_INTERACTIVE = /(^|:)(subagent|cron|heartbeat|incognito|acp)(:|$)/i;
// Platform envelope markers appended to user-role content. Only consulted
// on the fallback path (no currentUserMessage): the user's own text
// precedes the envelope, so cutting at the first marker keeps it.
const ENVELOPE_MARKERS = ["OpenClaw runtime context:", "Current turn instructions"];

function readToken(): string | undefined {
  try {
    if (existsSync(TOKEN_FILE)) {
      const fromFile = readFileSync(TOKEN_FILE, "utf8").trim();
      if (fromFile) return fromFile;
    }
  } catch {
    // Best effort: an unreadable token file leaves auth absent.
  }
  const envToken = process.env.AI_MEMORY_AUTH_TOKEN?.trim();
  return envToken || undefined;
}

function terms(text: string): string[] {
  return text
    .toLowerCase()
    .split(/[^a-z0-9]+/)
    .filter((t) => t.length > 2);
}

async function withTimeout<T>(p: Promise<T>, ms: number): Promise<T | null> {
  return Promise.race([
    p,
    new Promise<null>((r) => setTimeout(() => r(null), ms)),
  ]).catch((err) => {
    console.warn(`auto-recall: failed: ${err?.message ?? err}`);
    return null;
  });
}

async function memoryQuery(
  prompt: string,
  args: Record<string, unknown>,
): Promise<any | null> {
  const headers: Record<string, string> = {
    "content-type": "application/json",
    accept: "application/json, text/event-stream",
    "x-ai-memory-client": "openclaw",
  };
  const token = readToken();
  if (token) headers.authorization = `Bearer ${token}`;
  const rpc = async (method: string, params?: unknown) => {
    const res = await fetch(MEMORY_URL, {
      method: "POST",
      headers,
      body: JSON.stringify({
        jsonrpc: "2.0",
        id: Math.floor(Math.random() * 1e9),
        method,
        ...(params ? { params } : {}),
      }),
      signal: AbortSignal.timeout(MEMORY_TIMEOUT_MS),
    });
    if (!res.ok) throw new Error(`HTTP ${res.status}`);
    const payload: any = await res.json();
    if (payload?.error) throw new Error(payload.error.message ?? "rpc error");
    return payload?.result;
  };
  await rpc("initialize", {
    protocolVersion: "2025-03-26",
    capabilities: {},
    clientInfo: { name: "openclaw-auto-recall", version: "1.0.0" },
  });
  const result = await rpc("tools/call", {
    name: "memory_query",
    arguments: args,
  });
  const text = (result?.content ?? [])
    .filter((c: any) => c.type === "text")
    .map((c: any) => c.text)
    .join("\n")
    .trim();
  if (!text) return null;
  try {
    return JSON.parse(text);
  } catch {
    return null;
  }
}

function renderHit(h: any): string {
  const snippet = String(h.snippet ?? "")
    .replace(/<\/?mark>/g, "")
    .replace(/\s+/g, " ")
    .trim()
    .slice(0, 220);
  return `- ${h.path ?? h.id ?? "?"} — ${h.title ?? ""}${snippet ? `: ${snippet}` : ""}`;
}

function stripEnvelope(text: string): string {
  let out = text;
  // Trailing platform envelope: everything from the first known marker.
  let cut = out.length;
  for (const m of ENVELOPE_MARKERS) {
    const i = out.indexOf(m);
    if (i >= 0) cut = Math.min(cut, i);
  }
  out = out.slice(0, cut);
  // Leading admission header when present: "[date]" line plus the optional
  // "Conversation info" fenced block that follows it.
  out = out.replace(
    /^\s*\[[^\]]*\]\s*\n(?:Conversation info:[^\n]*\n)?(?:```[^\n]*\n[\s\S]*?\n```\s*\n)?/,
    "",
  );
  return out.trim();
}

async function memoryContext(prompt: string): Promise<string | null> {
  const parsed = await memoryQuery(prompt, {
    query: prompt,
    limit: MEMORY_HIT_LIMIT,
    answer: true,
    reasoning: "minimal",
  });
  if (!parsed) return null;
  const hits: any[] = parsed.hits ?? parsed.results ?? [];
  if (hits.length === 0) return null;

  // Relevance gate: require a query term to appear in some hit's title
  // or path. Snippet-level overlap false-positives on generic words
  // ("memory", "extension"); titles are the honest signal.
  const queryTerms = terms(prompt).filter((t) => t.length > 3);
  const relevant = hits.some((h) => {
    const hay = new Set(terms(`${h.title ?? ""} ${h.path ?? ""}`));
    return queryTerms.some((t) => hay.has(t));
  });
  if (!relevant) return null;

  const answer = String(parsed.answer?.text ?? "").trim();
  if (answer) {
    // Insufficiency gate: when the synthesis LLM says the snippets lack
    // information, the answer is noise — inject nothing instead, as
    // if the extension never fired (see INSUFFICIENT_ANSWER above).
    if (INSUFFICIENT_ANSWER.test(answer)) {
      return null;
    }
    const cites: string[] = (parsed.answer.citations ?? []).map(String);
    const sources = cites.length
      ? cites
      : hits.slice(0, TOP_K).map((h) => String(h.path ?? h.id ?? "?"));
    return `${answer}\n(sources: ${sources.join(", ")})`;
  }

  // Fallback (no synthesis provider / degraded server): durable pages
  // first; episodic session transcripts only when nothing durable hit.
  const durable = hits.filter((h) => !String(h.path ?? "").startsWith("sessions/"));
  const pool = durable.length > 0 ? durable : hits;
  const lines = pool.slice(0, TOP_K).map(renderHit);
  const text = lines.join("\n");
  return text.length > MEMORY_MAX_CHARS ? `${text.slice(0, MEMORY_MAX_CHARS)}…` : text;
}

export default definePluginEntry({
  id: "auto-recall",
  name: "auto-recall",
  description:
    "Per-turn mem0-style ai-memory recall: memory_query answer synthesis over the project corpus, injected as prompt context on substantive turns.",
  register(api) {
    api.on("before_prompt_build", async (event: any, ctx: any) => {
      const key = String(
        ctx?.sessionKey ?? ctx?.sessionId ?? event?.sessionKey ?? event?.sessionId ?? "",
      );
      if (key && NON_INTERACTIVE.test(key)) return undefined;
      // Prefer the explicit current request (clean user text) for intent
      // detection; `prompt` may carry reconstructed history + envelope.
      const raw =
        typeof event?.currentUserMessage === "string" && event.currentUserMessage.trim()
          ? event.currentUserMessage
          : typeof event?.prompt === "string"
            ? stripEnvelope(event.prompt)
            : "";
      const prompt = raw.trim();
      // Skip trivial turns ("ok", "yes", "lgtm") — no recall value, pure noise.
      if (terms(prompt).length < 3) return undefined;
      const memory = await withTimeout(memoryContext(prompt), MEMORY_TIMEOUT_MS);
      if (!memory) return undefined;
      console.log(`auto-recall: inject ${JSON.stringify({ session: key, memory })}`);
      return {
        prependContext: `<auto-recall>\nmemory (top matches):\n${memory}\n</auto-recall>`,
      };
    });
  },
});
