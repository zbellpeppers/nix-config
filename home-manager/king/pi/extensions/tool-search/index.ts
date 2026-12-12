// tool-search — embedder-backed replacement for the built-in BM25 tool_search.
//
// Registered under the exact name `tool_search` (the built-in is disabled via
// `-builtin:tool-search` in king/pi/default.nix; pi's MCP extension activates
// and waits-for-servers for a same-name tool only when it declares
// `reachesTools`, which this does). Ranking: the box's local qwen3-embed
// sidecar (radiance vLLM, openai-compat /v1/embeddings) with a lexical-overlap
// bonus, over the WHOLE catalog — inactive tools (deferred/codemode) are
// activated via pi.setActiveTools() for the next model turn; tools already
// declared (direct MCP tools like mcp__nix_agent__switch/diff, built-ins) are
// echoed back tagged "(already declared — call directly)" so a search never
// comes up empty for a tool that was in context all along.
//
// Config via env: PI_TS_EMBED_URL, PI_TS_EMBED_MODEL, PI_TS_EMBED_BATCH,
// PI_TS_MAX, PI_TS_ACTIVE_ECHO_MIN.

import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { Type } from "typebox";
import { readFileSync, existsSync } from "node:fs";

const EMBED_URL =
  process.env.PI_TS_EMBED_URL ?? "http://127.0.0.1:8000/v1/embeddings";
const EMBED_MODEL = process.env.PI_TS_EMBED_MODEL ?? "qwen3-embed";
// Total matches shown across BOTH categories (activated + already-declared).
// Relative: +1 per significant query word (stopwords filtered), clamped to
// [1, TS_MAX]. So "web_search" -> 1 precise hit, a broad multi-word ask ->
// up to the cap. An explicit `limit` param overrides the computed total.
const TS_MAX = Number(process.env.PI_TS_MAX ?? "6");
const STOPWORDS = new Set([
  "the", "a", "an", "and", "or", "of", "to", "in", "for", "with", "on",
  "at", "is", "are", "be", "my", "our", "it", "that", "this", "from",
  "as", "by", "how", "do", "does", "can", "i", "you", "we",
]);
// radiance refuses embedding batches above its admission limit (observed 48:
// "batch of 158 exceeds this server's admission limit (at most 48); split it"
// -> HTTP 400). Chunk client-side.
const EMBED_BATCH = Number(process.env.PI_TS_EMBED_BATCH ?? "48");
// Echo already-declared matches at or above this cosine (lexical bonus
// included); echoes are tagged, so a weak match is harmless.
const ACTIVE_ECHO_MIN = Number(process.env.PI_TS_ACTIVE_ECHO_MIN ?? "0.2");
// radiance vLLM is key-gated; pi itself reads the same agenix file (models.json)
const KEY_FILE =
  process.env.PI_TS_EMBED_KEY_FILE ?? "/run/agenix/radiance_api_key";

function apiKey(): string | undefined {
  try {
    return existsSync(KEY_FILE) ? readFileSync(KEY_FILE, "utf8").trim() : undefined;
  } catch {
    return undefined;
  }
}
const QUERY_PREFIX =
  "Instruct: Given a task description, retrieve the agent tools that can perform it\nQuery:";
const LEXICAL_BONUS = 0.2;
const MCP_WAIT_MS = 10_000;

// Built-ins pi registers even when deliberately disabled (defaultTools),
// plus codemode/tool_search and our own tool: never candidates — ranking
// them would silently re-activate a disabled built-in or echo noise.
// Everything else (deferred MCP tools, the ai-memory bridge's deferred
// tools, other extensions' tools, active or not) is rankable.
const NEVER_RANK = new Set([
  "read", "bash", "powershell", "edit", "write", "grep", "find", "ls",
  "codemode", "tool_search", "semantic_tool_search",
]);
// Activatable exposure: the built-in loader only searches these; hidden and
// model-only tools must never be activated by a search.
const ACTIVATABLE = new Set(["deferred", "codemode"]);

// "description text" -> vector, per session; descriptions are static per server version
const embedCache = new Map<string, number[]>();

async function embedChunk(chunk: string[]): Promise<number[][]> {
  for (let attempt = 0; ; attempt++) {
    const res = await fetch(EMBED_URL, {
      method: "POST",
      headers: {
        "content-type": "application/json",
        ...(apiKey() ? { authorization: `Bearer ${apiKey()}` } : {}),
      },
      body: JSON.stringify({ model: EMBED_MODEL, input: chunk }),
      signal: AbortSignal.timeout(15_000),
    });
    if (res.ok) {
      const payload: any = await res.json();
      return [...(payload.data ?? [])]
        .sort((a: any, b: any) => a.index - b.index)
        .map((d: any) => d.embedding as number[]);
    }
    // Admission queue full: retry per the server's "retry after 1s" hint.
    if (res.status === 429 && attempt < 2) {
      await sleep(1100);
      continue;
    }
    throw new Error(`embedder HTTP ${res.status}`);
  }
}

async function embed(texts: string[]): Promise<number[][]> {
  const out: number[][] = [];
  for (let i = 0; i < texts.length; i += EMBED_BATCH) {
    out.push(...(await embedChunk(texts.slice(i, i + EMBED_BATCH))));
  }
  return out;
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

const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

export default function (pi: ExtensionAPI) {
  pi.registerTool({
    name: "tool_search",
    label: "tool_search",
    description:
      "Search the tool catalog by meaning and load matches for the next model call. Covers tools not declared yet (deferred/codemode MCP tools, deferred bridge tools) AND tools already declared (direct MCP tools, built-ins): not-yet-declared matches are activated; already-declared matches come back tagged \"(already declared — call directly)\". For MCP tool discovery, use this. If a search seems to miss a tool you expected, check its \"already declared\" section — it is callable without any loading step.",
    promptGuidelines: [
      "Use tool_search when looking for a tool by meaning; it activates not-yet-declared matches and reports already-declared ones so you never double-load or miss a direct tool.",
    ],
    parameters: Type.Object({
      query: Type.String({
        description: "Plain-language description of the capability needed",
      }),
      limit: Type.Optional(
        Type.Integer({ minimum: 1, maximum: 10, description: "Max total matches to show (activated + already-declared combined). Omit to auto-scale: one per significant query word, capped at 6" }),
      ),
    }),
    exposure: "model-only",
    defaultActive: false,
    // A query can match any tool that is not declared yet; declaring this is
    // what makes pi's MCP extension activate us for deferred servers and
    // wait for servers our call may need.
    reachesTools: () => "all",
    async execute(_toolCallId: string, params: any) {
      const uniqueWords = new Set(
        String(params.query ?? "")
          .toLowerCase()
          .split(/\s+/)
          .filter((w) => w && !STOPWORDS.has(w)),
      );
      const limit =
        params.limit != null
          ? Math.min(Math.max(Number(params.limit), 1), 10)
          : Math.min(Math.max(uniqueWords.size, 1), TS_MAX);
      const activeNow = new Set(pi.getActiveTools());

      // MCP servers register asynchronously; give them a moment before
      // deciding the catalog is complete (pi#12888 race). But if MCP tools
      // are already registered, there is nothing to wait for — skip the
      // 10 s stall.
      const isMcp = (t: any) => String(t.name).startsWith("mcp__");
      const rankable = (t: any) =>
        !NEVER_RANK.has(String(t.name)) && t.exposure !== "hidden";
      const snapshot = () => pi.getAllTools().filter((t: any) => rankable(t));
      let candidates = snapshot();
      const mcpRegistered = pi.getAllTools().some(isMcp);
      for (
        let waited = 0;
        !mcpRegistered &&
          waited < MCP_WAIT_MS &&
          !candidates.some(isMcp);
        waited += 500
      ) {
        await sleep(500);
        candidates = snapshot();
      }

      if (candidates.length === 0) {
        return {
          content: [
            { type: "text", text: "No rankable tools are registered." },
          ],
          details: {},
        };
      }

      const texts = candidates.map(
        (t: any) => `${t.name} ${t.label ?? ""} ${t.description ?? ""}`,
      );
      const queryTerms = terms(params.query);

      try {
        const [queryVec] = await embed([`${QUERY_PREFIX}${params.query}`]);
        const missing = texts
          .map((text, i) => ({ text, i }))
          .filter(({ text }) => !embedCache.has(text));
        if (missing.length > 0) {
          const vecs = await embed(missing.map((m) => m.text));
          // Never cache a missing/invalid vector — an undefined entry
          // would poison scoring for that description until restart.
          missing.forEach((m, j) => {
            if (Array.isArray(vecs[j])) embedCache.set(m.text, vecs[j]);
          });
        }
        const scored = candidates
          .map((t: any, i: number) => ({
            tool: t,
            name: String(t.name),
            score:
              cosine(queryVec, embedCache.get(texts[i])!) +
              LEXICAL_BONUS * lexicalOverlap(queryTerms, texts[i]),
          }))
          .sort((a, b) => b.score - a.score);

        // One combined, score-ranked stream capped at TOP_K total; within
        // it, activation-eligible matches get activated, declared ones echoed.
        const chosen = scored
          .filter(
            (s) =>
              (activeNow.has(s.name) && s.score >= ACTIVE_ECHO_MIN) ||
              (!activeNow.has(s.name) && ACTIVATABLE.has(String(s.tool.exposure))),
          )
          .slice(0, limit);
        const toActivate = chosen.filter(
          (s) => !activeNow.has(s.name) && ACTIVATABLE.has(String(s.tool.exposure)),
        );
        pi.setActiveTools([...pi.getActiveTools(), ...toActivate.map((s) => s.name)]);
        const activeAfter = new Set(pi.getActiveTools());

        const declared = chosen.filter(
          (s) => activeNow.has(s.name) && s.score >= ACTIVE_ECHO_MIN,
        );

        const lines = [
          toActivate.length > 0
            ? `Activated ${toActivate.length} of ${candidates.length} candidates:`
            : `Activated none of ${candidates.length} candidates:`,
          ...toActivate.map(
            (s) =>
              `  ${s.score.toFixed(3)} ${s.name}${activeAfter.has(s.name) ? " [activated]" : " [NOT activated]"}`,
          ),
        ];
        if (declared.length > 0) {
          lines.push(
            "Already declared — call directly, no loading step:",
            ...declared.map((s) => `  ${s.score.toFixed(3)} ${s.name} (already declared)`),
          );
        }
        return {
          content: [{ type: "text", text: lines.join("\n") }],
          details: {
            activated: toActivate.map((s) => s.name),
            declared: declared.map((s) => s.name),
          },
        };
      } catch (err: any) {
        // Embedder down: fall back to lexical ranking (name/description word
        // overlap) so discovery still works, without activations we cannot
        // score — report candidates for both sets instead.
        const lex = candidates
          .map((t: any, i: number) => ({
            name: String(t.name),
            active: activeNow.has(String(t.name)),
            score: lexicalOverlap(queryTerms, texts[i]),
          }))
          .filter((s) => s.score > 0)
          .sort((a, b) => b.score - a.score)
          .slice(0, limit);
        return {
          content: [
            {
              type: "text",
              text: `Embedder unreachable (${err?.message ?? err}); lexical-only matches:\n${
                lex.length > 0
                  ? lex
                      .map(
                        (s) =>
                          `  ${s.score.toFixed(2)} ${s.name}${s.active ? " (already declared — call directly)" : " (not loaded; call again when the embedder is back)"}`,
                      )
                      .join("\n")
                  : "  (none)"
              }`,
            },
          ],
          details: {},
        };
      }
    },
  });
}
