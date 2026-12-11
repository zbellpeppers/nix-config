// semantic-tool-search — load deferred/codemode tools by meaning.
//
// The built-in BM25 tool_search is disabled (`-builtin:tool-search` in
// settings.extensions); this extension is the sole discovery loader. It
// embeds the query with the box's local qwen3-embed sidecar (radiance
// vLLM, openai-compat /v1/embeddings) and reranks a BM25-ish lexical
// shortlist by cosine similarity, then activates the top matches with
// pi.setActiveTools() (verified: deferred MCP tools activate and are
// callable on the next model turn).
//
// Config via env: PI_STS_EMBED_URL, PI_STS_EMBED_MODEL, PI_STS_EMBED_BATCH,
// PI_STS_TOP_K.

import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { Type } from "typebox";
import { readFileSync, existsSync } from "node:fs";

const EMBED_URL =
  process.env.PI_STS_EMBED_URL ?? "http://127.0.0.1:8000/v1/embeddings";
const EMBED_MODEL = process.env.PI_STS_EMBED_MODEL ?? "qwen3-embed";
const TOP_K = Number(process.env.PI_STS_TOP_K ?? "5");
// radiance refuses embedding batches above its admission limit (observed 48:
// "batch of 158 exceeds this server's admission limit (at most 48); split it"
// -> HTTP 400). Chunk client-side.
const EMBED_BATCH = Number(process.env.PI_STS_EMBED_BATCH ?? "48");
// radiance vLLM is key-gated; pi itself reads the same agenix file (models.json)
const KEY_FILE =
  process.env.PI_STS_EMBED_KEY_FILE ?? "/run/agenix/radiance_api_key";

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
// them would silently re-activate a disabled built-in. Everything else
// inactive (deferred MCP tools, the ai-memory bridge's deferred tools,
// other extensions' inactive tools) is rankable.
const NEVER_RANK = new Set([
  "read", "bash", "powershell", "edit", "write", "grep", "find", "ls",
  "codemode", "tool_search", "semantic_tool_search",
]);

// description -> vector, per session; descriptions are static per server version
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
    name: "semantic_tool_search",
    label: "Semantic Tool Search",
    description:
      "Find and activate tools that are not currently declared (deferred MCP servers, deferred bridge tools, codemode tools) by describing the capability needed in plain language. Returns the activated tool names with relevance scores; call them next.",
    promptGuidelines: [
      "Use semantic_tool_search when looking for a deferred tool by meaning; it activates the best matches so they are callable on the next turn.",
    ],
    parameters: Type.Object({
      query: Type.String({
        description: "Plain-language description of the capability needed",
      }),
      limit: Type.Optional(
        Type.Integer({ minimum: 1, maximum: 10, description: "Matches to activate" }),
      ),
    }),
    async execute(_toolCallId: string, params: any) {
      const limit = Math.min(Number(params.limit ?? TOP_K), 10);
      const activeNow = new Set(pi.getActiveTools());

      // MCP servers register asynchronously; give them a moment before
      // deciding the catalog is complete (pi#12888 race). But if MCP tools
      // are already registered and merely all active, there is nothing to
      // wait for — skip the 10 s stall.
      const isMcp = (t: any) => String(t.name).startsWith("mcp__");
      const snapshot = () =>
        pi
          .getAllTools()
          .filter(
            (t: any) => !activeNow.has(t.name) && !NEVER_RANK.has(String(t.name)),
          );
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
            { type: "text", text: "No deferred or inactive tools are registered." },
          ],
          details: {},
        };
      }

      const texts = candidates.map(
        (t: any) => `${t.name} ${t.label ?? ""} ${t.description ?? ""}`,
      );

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
        const queryTerms = terms(params.query);
        const scored = candidates
          .map((t: any, i: number) => ({
            name: String(t.name),
            score:
              cosine(queryVec, embedCache.get(texts[i])!) +
              LEXICAL_BONUS * lexicalOverlap(queryTerms, texts[i]),
          }))
          .sort((a, b) => b.score - a.score)
          .slice(0, limit);

        pi.setActiveTools([...pi.getActiveTools(), ...scored.map((s) => s.name)]);
        const activeAfter = new Set(pi.getActiveTools());
        const lines = scored.map(
          (s) =>
            `${s.score.toFixed(3)} ${s.name}${activeAfter.has(s.name) ? " [activated]" : " [NOT activated]"}`,
        );
        return {
          content: [
            {
              type: "text",
              text: `Activated ${scored.length} of ${candidates.length} candidates:\n${lines.join("\n")}`,
            },
          ],
          details: { scored },
        };
      } catch (err: any) {
        return {
          content: [
            {
              type: "text",
              text: `Embedder unreachable (${err?.message ?? err}). Cannot rank; candidates are: ${candidates
                .slice(0, 20)
                .map((t: any) => t.name)
                .join(", ")}`,
            },
          ],
          details: {},
        };
      }
    },
  });
}