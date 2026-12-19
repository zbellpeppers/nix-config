// tool-search — embedder-backed discovery + frozen-prompt dispatch.
//
// Design B (2026-12-17): the declared tool set is FROZEN at session start.
// The qwen chat template renders the tool block ahead of the conversation,
// so any mid-session setActiveTools() changes the rendered prefix from the
// tool block onward and detonates radiance's APC prefix cache (~16-22s cold
// prefill; measured 2026-12-17: frozen-tool sessions held ttft 0.24-0.55s
// across 15 turns while an activation-based session spiked 16.5-19.2s per
// tool-set change). Instead:
//
//   - tool_search ranks the catalog (embedder + lexical bonus) and RETURNS
//     the matched tools' full input schemas in its result text, pointing at
//     call_tool. It never activates anything. Registered under the exact
//     name `tool_search` (the built-in is disabled via `-builtin:tool-search`
//     in king/pi/default.nix; pi's MCP extension activates and waits-for-
//     servers for a same-name tool only when it declares `reachesTools`,
//     which this does). Already-declared tools (direct MCP tools, built-ins)
//     are echoed back tagged "(already declared — call directly)" so a
//     search never comes up empty for a tool that was in context all along.
//   - call_tool is the single frozen dispatcher: pi's deferred/codemode
//     tools are "callable whenever registered" via ctx.executeTool() WITHOUT
//     activation (pi exposure contract), so running them never changes the
//     tool block. Nested calls get <callerId>/<n> ids, carry
//     parentToolCallId, stay out of the transcript, and are recorded as
//     nestedCalls on this tool's result. Same validation/hooks/permission
//     checks as model-issued calls; never rejects (failures come back
//     isError).
//
// Ranking: the box's local qwen3-embed sidecar (radiance vLLM, openai-compat
// /v1/embeddings) with a lexical-overlap bonus, over the WHOLE catalog.
//
// Config via env: PI_TS_EMBED_URL, PI_TS_EMBED_MODEL, PI_TS_EMBED_BATCH,
// PI_TS_MAX, PI_TS_ACTIVATE_MIN, PI_TS_WEAK_MIN, PI_TS_OVERRIDE_MIN,
// PI_TS_CACHE_FILE, PI_TS_EMBED_KEY_FILE.
// Score bands: >= WEAK_MIN (0.30) show normally; [ACTIVATE_MIN, WEAK_MIN)
// (0.25-0.30) return a weak-results gate message; < ACTIVATE_MIN ->
// no-relevant-tools message. override_results drops the floor to
// OVERRIDE_MIN (0.2) so the agent can opt in to seeing the weak band
// (tagged [weak]); below OVERRIDE_MIN nothing ever shows.
// Embedding vectors persist on disk (keyed by model+description) so a fresh
// session's first search costs 1 request (the query), not a full catalog
// re-embed — that re-embed was the main radiance 429 (admission-queue) load.

import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { Type } from "typebox";
import {
  readFileSync,
  existsSync,
  mkdirSync,
  writeFileSync,
  renameSync,
} from "node:fs";
import { createHash } from "node:crypto";
import { dirname } from "node:path";

const EMBED_URL =
  process.env.PI_TS_EMBED_URL ?? "http://127.0.0.1:8000/v1/embeddings";
const EMBED_MODEL = process.env.PI_TS_EMBED_MODEL ?? "nemotron-35-embed-1b";
const TS_MAX = Number(process.env.PI_TS_MAX ?? "6");
const ACTIVATE_MIN = Number(process.env.PI_TS_ACTIVATE_MIN ?? "0.25");
const WEAK_MIN = Number(process.env.PI_TS_WEAK_MIN ?? "0.3");
const OVERRIDE_MIN = Number(process.env.PI_TS_OVERRIDE_MIN ?? "0.2");
const STOPWORDS = new Set([
  "the", "a", "an", "and", "or", "of", "to", "in", "for", "with", "on", "at",
  "is", "are", "be", "my", "our", "it", "that", "this", "from", "as", "by",
  "how", "do", "does", "can", "i", "you", "we",
]);
const EMBED_BATCH = Number(process.env.PI_TS_EMBED_BATCH ?? "48");
const KEY_FILE =
  process.env.PI_TS_EMBED_KEY_FILE ?? "/run/agenix/radiance_api_key";
const CACHE_FILE =
  process.env.PI_TS_CACHE_FILE ??
  `${process.env.HOME ?? "/home/zachary"}/.cache/pi/tool-search/embeddings.json`;

function apiKey(): string | undefined {
  try {
    return existsSync(KEY_FILE)
      ? readFileSync(KEY_FILE, "utf8").trim()
      : undefined;
  } catch {
    return undefined;
  }
}
const QUERY_PREFIX = "query: ";
const LEXICAL_BONUS = 0.2;
const MCP_WAIT_MS = 10_000;

const NEVER_RANK = new Set([
  "read",
  "bash",
  "powershell",
  "edit",
  "write",
  "grep",
  "find",
  "ls",
  "codemode",
  "tool_search",
  "semantic_tool_search",
  "call_tool",
]);
// Tools a search result may route through call_tool: registered but NOT
// declared. Deferred and codemode tools are callable via ctx.executeTool()
// without activation (pi exposure contract), so no tool-set change is ever
// needed to run them.
const DISPATCHABLE = new Set(["deferred", "codemode"]);

const embedCache = new Map<string, number[]>();
let diskCacheLoaded = false;

const cacheKey = (text: string) =>
  createHash("sha256").update(`${EMBED_MODEL}\n${text}`).digest("hex");

function loadDiskCache(): void {
  if (diskCacheLoaded) return;
  diskCacheLoaded = true;
  try {
    const raw = JSON.parse(readFileSync(CACHE_FILE, "utf8"));
    for (const [k, v] of Object.entries(raw))
      if (Array.isArray(v)) embedCache.set(k, v as number[]);
  } catch {
    // absent/corrupt cache: cold start, no harm
  }
}

function saveDiskCache(): void {
  try {
    mkdirSync(dirname(CACHE_FILE), { recursive: true });
    const obj: Record<string, number[]> = {};
    for (const [k, v] of embedCache) obj[k] = v;
    const tmp = `${CACHE_FILE}.${process.pid}.tmp`;
    writeFileSync(tmp, JSON.stringify(obj));
    renameSync(tmp, CACHE_FILE);
  } catch {
    // a lost cache write only costs the next session some embed requests
  }
}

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
    if (res.status === 429 && attempt < 4) {
      await sleep(1000 * 2 ** attempt);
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
      'Search the tool catalog by meaning. Returns matching tools with their FULL input schemas; invoke any of them with call_tool(name, arguments). Also covers tools already declared (direct MCP tools, built-ins): those come back tagged "(already declared — call directly)", no wrapper needed. If the response says weak results were found, retry with override_results=true. For MCP tool discovery, use this.',
    promptGuidelines: [
      "Use tool_search when looking for a tool by meaning. It returns schemas, not activations: run the tool with call_tool(name, arguments). Never guess tool names or schemas — search first.",
    ],
    parameters: Type.Object({
      query: Type.String({
        description: "Plain-language description of the capability needed",
      }),
      limit: Type.Optional(
        Type.Integer({
          minimum: 1,
          maximum: 10,
          description:
            "Max total matches to show (dispatchable + already-declared combined). Omit to auto-scale: one per significant query word, capped at 6",
        }),
      ),
      override_results: Type.Optional(
        Type.Boolean({
          description:
            "Show weak-band results too (floor drops to 0.2, matches tagged [weak]). Use after a 'Weak results were found' response when you judge the weak matches worth seeing.",
        }),
      ),
    }),
    exposure: "model-only",
    defaultActive: false,
    // A query can match any registered tool; declaring this is what makes
    // pi's MCP extension activate us for deferred servers and wait for
    // servers our call may need.
    reachesTools: () => "all",
    async execute(_toolCallId: string, params: any) {
      loadDiskCache();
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
      // deciding the catalog is complete. Skip the wait once any mcp__ tool
      // is registered.
      const isMcp = (t: any) => String(t.name).startsWith("mcp__");
      const rankable = (t: any) =>
        !NEVER_RANK.has(String(t.name)) && t.exposure !== "hidden";
      const snapshot = () => pi.getAllTools().filter((t: any) => rankable(t));
      let candidates = snapshot();
      const mcpRegistered = pi.getAllTools().some(isMcp);
      for (
        let waited = 0;
        !mcpRegistered && waited < MCP_WAIT_MS && !candidates.some(isMcp);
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
          // Keep the details shape identical on every return — tsc infers
          // TDetails from the first return.
          details: { dispatchable: [], declared: [], weak_gate: false },
        };
      }

      const texts = candidates.map(
        (t: any) => `${t.name} ${t.label ?? ""} ${t.description ?? ""}`,
      );
      const embedTexts = texts.map((t) => `passage: ${t}`);
      const queryTerms = terms(params.query);

      try {
        const [queryVec] = await embed([`${QUERY_PREFIX}${params.query}`]);
        const missing = embedTexts
          .map((text, i) => ({ text, i }))
          .filter(({ text }) => !embedCache.has(cacheKey(text)));
        if (missing.length > 0) {
          const vecs = await embed(missing.map((m) => m.text));
          missing.forEach((m, j) => {
            if (Array.isArray(vecs[j]))
              embedCache.set(cacheKey(m.text), vecs[j]);
          });
          saveDiskCache();
        }
        const scored = candidates
          .map((t: any, i: number) => ({
            tool: t,
            name: String(t.name),
            score:
              cosine(queryVec, embedCache.get(cacheKey(embedTexts[i]))!) +
              LEXICAL_BONUS * lexicalOverlap(queryTerms, texts[i]),
          }))
          .sort((a, b) => b.score - a.score);

        const override = params.override_results === true;
        const floor = override ? OVERRIDE_MIN : ACTIVATE_MIN;
        const chosen = scored
          .filter(
            (s) =>
              s.score >= floor &&
              (activeNow.has(s.name) ||
                DISPATCHABLE.has(String(s.tool.exposure))),
          )
          .slice(0, limit);

        if (chosen.length === 0) {
          return {
            content: [
              {
                type: "text",
                text: "No relevant tools were located. Refine your search phrasing or request additional tools be added by the user.",
              },
            ],
            details: { dispatchable: [], declared: [], weak_gate: false },
          };
        }

        // Weak-band gate: best match in [floor, WEAK_MIN) and no override.
        if (!override && chosen[0].score < WEAK_MIN) {
          return {
            content: [
              {
                type: "text",
                text: `Weak results were found (best ${chosen[0].score.toFixed(3)}) but unlikely to be useful. Refine your search terms or run the query again with override_results to see weak results.`,
              },
            ],
            details: { dispatchable: [], declared: [], weak_gate: true },
          };
        }

        const dispatchable = chosen.filter(
          (s) =>
            !activeNow.has(s.name) &&
            DISPATCHABLE.has(String(s.tool.exposure)),
        );
        const declared = chosen.filter((s) => activeNow.has(s.name));

        const lines: string[] = [
          dispatchable.length > 0
            ? `Found ${dispatchable.length} tool(s) of ${candidates.length} candidates — invoke with call_tool(name, arguments); arguments must match the schema:`
            : `No dispatchable tools among ${candidates.length} candidates.`,
        ];
        for (const s of dispatchable) {
          lines.push(
            `  ${s.score.toFixed(3)} ${s.name}${s.score < WEAK_MIN ? " [weak]" : ""}`,
            `      ${(s.tool.description ?? "").replace(/\s+/g, " ").slice(0, 300)}`,
            `      schema: ${JSON.stringify((s.tool as any).parameters ?? {})}`,
          );
        }
        if (declared.length > 0) {
          lines.push(
            "Already declared — call directly, no wrapper needed:",
            ...declared.map(
              (s) =>
                `  ${s.score.toFixed(3)} ${s.name} (already declared)${s.score < WEAK_MIN ? " [weak]" : ""}`,
            ),
          );
        }
        if (override) {
          lines.push(
            `Note: override_results — scores in or near the weak band (< ${WEAK_MIN.toFixed(2)}); use judgment before relying on these.`,
          );
        }
        return {
          content: [{ type: "text", text: lines.join("\n") }],
          details: {
            dispatchable: dispatchable.map((s) => s.name),
            declared: declared.map((s) => s.name),
            weak_gate: false,
          },
        };
      } catch (err: any) {
        // Embedder down: lexical fallback (no schema dump — keep it short).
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
                          `  ${s.score.toFixed(2)} ${s.name}${s.active ? " (already declared — call directly)" : " (call via call_tool)"}`,
                      )
                      .join("\n")
                  : "  (none)"
              }`,
            },
          ],
          details: { dispatchable: [], declared: [], weak_gate: false },
        };
      }
    },
  });

  pi.registerTool({
    name: "call_tool",
    label: "call_tool",
    description:
      "Run a tool found via tool_search. Pass the exact tool name and its arguments as an object matching the schema tool_search returned. Tools already declared to you (direct tools, built-ins) do NOT go through this wrapper — call those directly. This wrapper keeps the prompt's tool block frozen so the provider prefix cache stays warm.",
    promptGuidelines: [
      "Deferred/undisclosed tools are invoked with call_tool(name, arguments) after tool_search returns their schema. Never invent tool names; never wrap already-declared tools.",
    ],
    parameters: Type.Object({
      name: Type.String({
        description:
          "Exact tool name from a tool_search result (e.g. mcp__searxng__searxng_web_search)",
      }),
      arguments: Type.Optional(
        Type.Record(Type.String(), Type.Any()),
      ),
    }),
    exposure: "direct",
    async execute(
      toolCallId: string,
      params: any,
      _signal: AbortSignal | undefined,
      _onUpdate: any,
      ctx: any,
    ) {
      const name = String(params?.name ?? "").trim();
      const err = (text: string) => ({
        content: [{ type: "text" as const, text }],
        details: { called: name, isError: true },
        isError: true,
      });

      if (!name) return err("call_tool: missing tool name.");
      if (name === "call_tool" || name === "tool_search")
        return err(
          `call_tool: cannot call ${name} through the wrapper — it is declared; call it directly.`,
        );

      const declared = new Set(pi.getActiveTools());
      if (declared.has(name))
        return err(
          `call_tool: ${name} is already declared — call it directly, no wrapper needed.`,
        );

      const tools: readonly any[] = ctx?.tools ?? [];
      const target = tools.find((t) => t.name === name);
      if (!target) {
        const tokens = terms(name);
        const near = tools
          .filter((t) => {
            const tn = terms(String(t.name));
            return tokens.some((tok) => tn.includes(tok));
          })
          .slice(0, 8)
          .map((t) => t.name);
        return err(
          `call_tool: no registered tool named "${name}".${near.length > 0 ? ` Closest names: ${near.join(", ")}.` : ""} Run tool_search first.`,
        );
      }

      const args =
        params?.arguments && typeof params.arguments === "object"
          ? params.arguments
          : {};
      const outcome = await ctx.executeTool(name, args);
      const result = outcome.result;
      return {
        content: result?.content ?? [
          { type: "text" as const, text: "(empty result)" },
        ],
        details: {
          called: name,
          isError: outcome.isError,
          durationMs: outcome.durationMs,
        },
        isError: outcome.isError,
      };
    },
  });
}
