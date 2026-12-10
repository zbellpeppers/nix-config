// auto-recall — turn preflight, mem0-style.
//
// On every substantive user message, before the first model call:
//   1. memory_query top-3 against the local ai-memory server (HTTP MCP,
//      same handshake the generated pi bridge uses).
//   2. Semantic tool ranking (qwen3-embed rerank + lexical bonus, same
//      scoring as semantic-tool-search) over inactive tools; matches above
//      the activation threshold are activated via pi.setActiveTools(),
//      weaker ones are injected as name-only hints.
// Both parts are independent and timeout-bounded: a slow or dead
// embedder/server silently skips its half and never blocks the turn.
//
// Config via env: PI_AR_MEMORY_URL, PI_AR_TOKEN_FILE, PI_AR_EMBED_URL,
// PI_AR_EMBED_MODEL, PI_AR_TOP_K, PI_AR_ACTIVATE_MIN, PI_AR_TIMEOUT_MS.

import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { readFileSync, existsSync } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";

const MEMORY_URL = process.env.PI_AR_MEMORY_URL ?? "http://127.0.0.1:49374/mcp";
const TOKEN_FILE =
  process.env.PI_AR_TOKEN_FILE ??
  join(homedir(), ".local/share/ai-memory/auth-token");
const EMBED_URL =
  process.env.PI_AR_EMBED_URL ?? "http://127.0.0.1:8000/v1/embeddings";
const EMBED_MODEL = process.env.PI_AR_EMBED_MODEL ?? "qwen3-embed";
const TOP_K = Number(process.env.PI_AR_TOP_K ?? "3");
const ACTIVATE_MIN = Number(process.env.PI_AR_ACTIVATE_MIN ?? "0.45");
const TIMEOUT_MS = Number(process.env.PI_AR_TIMEOUT_MS ?? "2500");
const MEMORY_MAX_CHARS = 1500;
const QUERY_PREFIX =
  "Instruct: Given a task description, retrieve the agent tools that can perform it\nQuery:";
const LEXICAL_BONUS = 0.2;

const embedCache = new Map<string, number[]>();

function readToken(): string | undefined {
  try {
    return existsSync(TOKEN_FILE)
      ? readFileSync(TOKEN_FILE, "utf8").trim()
      : undefined;
  } catch {
    return undefined;
  }
}

function withTimeout<T>(p: Promise<T>, label: string): Promise<T | null> {
  return Promise.race([
    p,
    new Promise<null>((r) => setTimeout(() => r(null), TIMEOUT_MS)),
  ]).catch((err) => {
    console.warn(`auto-recall: ${label} failed: ${err?.message ?? err}`);
    return null;
  });
}

async function memoryTopK(prompt: string): Promise<string | null> {
  const token = readToken();
  const headers: Record<string, string> = {
    "content-type": "application/json",
    accept: "application/json, text/event-stream",
  };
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
      signal: AbortSignal.timeout(TIMEOUT_MS),
    });
    if (!res.ok) throw new Error(`HTTP ${res.status}`);
    const payload: any = await res.json();
    if (payload?.error) throw new Error(payload.error.message ?? "rpc error");
    return payload?.result;
  };
  await rpc("initialize", {
    protocolVersion: "2025-03-26",
    capabilities: {},
    clientInfo: { name: "auto-recall", version: "0.0.0" },
  });
  const result = await rpc("tools/call", {
    name: "memory_query",
    arguments: { query: prompt, limit: TOP_K },
  });
  const text = (result?.content ?? [])
    .filter((c: any) => c.type === "text")
    .map((c: any) => c.text)
    .join("\n")
    .trim();
  if (!text) return null;
  // Compact the memory_query JSON into readable lines; fall back to the
  // raw text when the shape changes.
  try {
    const parsed = JSON.parse(text);
    const hits = parsed?.hits ?? parsed?.results ?? [];
    if (Array.isArray(hits) && hits.length > 0) {
      return hits
        .slice(0, TOP_K)
        .map((h: any) => {
          const snippet = String(h.snippet ?? "")
            .replace(/<\/?mark>/g, "")
            .replace(/\s+/g, " ")
            .trim()
            .slice(0, 220);
          return `- ${h.path ?? h.id ?? "?"} — ${h.title ?? ""}${snippet ? `: ${snippet}` : ""}`;
        })
        .join("\n");
    }
  } catch {
    /* not JSON — use raw text below */
  }
  return text.length > MEMORY_MAX_CHARS
    ? `${text.slice(0, MEMORY_MAX_CHARS)}…`
    : text;
}

async function embed(texts: string[]): Promise<number[][]> {
  const res = await fetch(EMBED_URL, {
    method: "POST",
    headers: {
      "content-type": "application/json",
      ...(existsSync("/run/agenix/radiance_api_key")
        ? {
            authorization: `Bearer ${readFileSync(
              "/run/agenix/radiance_api_key",
              "utf8",
            ).trim()}`,
          }
        : {}),
    },
    body: JSON.stringify({ model: EMBED_MODEL, input: texts }),
    signal: AbortSignal.timeout(TIMEOUT_MS),
  });
  if (!res.ok) throw new Error(`embedder HTTP ${res.status}`);
  const payload: any = await res.json();
  return [...(payload.data ?? [])]
    .sort((a: any, b: any) => a.index - b.index)
    .map((d: any) => d.embedding as number[]);
}

function cosine(a: number[], b: number[]): number {
  let dot = 0;
  let na = 0;
  let nb = 0;
  for (let i = 0; i < a.length; i++) {
    dot += a[i] * b[i];
    na += a[i] * a[i];
    nb += b[i] * b[i];
  }
  return dot / (Math.sqrt(na) * Math.sqrt(nb) || 1);
}

function terms(text: string): string[] {
  return text
    .toLowerCase()
    .split(/[^a-z0-9]+/)
    .filter((t) => t.length > 2);
}

function lexicalOverlap(queryTerms: string[], text: string): number {
  if (queryTerms.length === 0) return 0;
  const hay = new Set(terms(text));
  let hits = 0;
  for (const t of queryTerms) if (hay.has(t)) hits++;
  return hits / queryTerms.length;
}

async function toolMatches(
  pi: ExtensionAPI,
  prompt: string,
): Promise<{ name: string; score: number }[]> {
  const snapshot = () => {
    const activeNow = new Set(pi.getActiveTools());
    // MCP tools only: inactive built-ins are deliberately off (--tools /
    // defaultTools) and must not be auto-activated.
    return pi
      .getAllTools()
      .filter(
        (t: any) =>
          String(t.name).startsWith("mcp__") && !activeNow.has(t.name),
      ) as any[];
  };
  // MCP servers register asynchronously; give them a moment before
  // ranking (bounded well under TIMEOUT_MS so the embed call still fits).
  let candidates = snapshot();
  for (
    let waited = 0;
    waited < 1200 && candidates.length === 0;
    waited += 300
  ) {
    await new Promise((r) => setTimeout(r, 300));
    candidates = snapshot();
  }
  if (candidates.length === 0) return [];
  const texts = candidates.map(
    (t: any) => `${t.name} ${t.label ?? ""} ${t.description ?? ""}`,
  );
  const [queryVec] = await embed([`${QUERY_PREFIX}${prompt}`]);
  const missing = texts
    .map((text, i) => ({ text, i }))
    .filter(({ text }) => !embedCache.has(text));
  if (missing.length > 0) {
    const vecs = await embed(missing.map((m) => m.text));
    missing.forEach((m, j) => embedCache.set(m.text, vecs[j]));
  }
  const queryTerms = terms(prompt);
  return candidates
    .map((t: any, i: number) => ({
      name: String(t.name),
      score:
        cosine(queryVec, embedCache.get(texts[i])!) +
        LEXICAL_BONUS * lexicalOverlap(queryTerms, texts[i]),
    }))
    .sort((a, b) => b.score - a.score)
    .slice(0, TOP_K);
}

export default function (pi: ExtensionAPI) {
  pi.on("before_agent_start", async (event) => {
    if (event.messageType !== "user") return;
    const prompt = (event.prompt ?? "").trim();
    // Skip trivial turns ("ok", "yes", "lgtm") — no recall value, pure noise.
    if (terms(prompt).length < 3) return;

    const [memory, tools] = await Promise.all([
      withTimeout(memoryTopK(prompt), "memory_query"),
      withTimeout(toolMatches(pi, prompt), "tool ranking"),
    ]);

    const lines: string[] = [];
    if (memory) lines.push("memory (top matches):", memory);
    if (tools && tools.length > 0) {
      const activate = tools.filter((t) => t.score >= ACTIVATE_MIN);
      const hint = tools.filter((t) => t.score < ACTIVATE_MIN);
      if (activate.length > 0) {
        pi.setActiveTools([
          ...pi.getActiveTools(),
          ...activate.map((t) => t.name),
        ]);
      }
      lines.push(
        "relevant tools:",
        ...activate.map((t) => `- ${t.name} (${t.score.toFixed(2)}) [activated]`),
        ...hint.map((t) => `- ${t.name} (${t.score.toFixed(2)}) [call semantic_tool_search to activate]`),
      );
    }
    if (lines.length === 0) return;
    return {
      message: {
        customType: "auto-recall",
        content: `<auto-recall>\n${lines.join("\n")}\n</auto-recall>`,
        display: true,
      },
    };
  });
}