// skill-search — embedder-backed semantic discovery of skills.
//
// Registers `skill_search` (direct exposure): ranks the skill catalog pi
// loads for the current cwd — the same scan the system prompt uses
// (loadSkills includeDefaults: <agentDir>/skills + <cwd>/.pi/skills) —
// with the same embedder + lexical-overlap bonus as tool-search, and
// returns name/score/path pointers. Skills are read-to-load: a result
// names the SKILL.md to read; there is no activation machinery (unlike
// tool_search). Complements the always-injected core set: when per-project
// skill pruning lands, hidden skills stay discoverable here.
//
// Config via env: PI_SS_EMBED_URL, PI_SS_EMBED_MODEL, PI_SS_EMBED_BATCH,
// PI_SS_MAX, PI_SS_SHOW_MIN, PI_SS_OVERRIDE_MIN, PI_SS_CACHE_FILE,
// PI_SS_EMBED_KEY_FILE. Bands: >= SHOW_MIN (0.35) shows normally;
// override_results drops the floor to OVERRIDE_MIN (0.2, tagged [weak]);
// below the floor nothing shows. Embedding vectors persist on disk (keyed
// by model+text) like tool-search, so a fresh session's first search costs
// one query embed, not a full catalog re-embed.

import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { loadSkills } from "@earendil-works/pi-coding-agent";
import { Type } from "typebox";
import {
  readFileSync,
  existsSync,
  mkdirSync,
  writeFileSync,
  renameSync,
} from "node:fs";
import { createHash } from "node:crypto";
import { homedir } from "node:os";
import { dirname, join } from "node:path";

const EMBED_URL =
  process.env.PI_SS_EMBED_URL ?? "http://127.0.0.1:8000/v1/embeddings";
const EMBED_MODEL = process.env.PI_SS_EMBED_MODEL ?? "nemotron-35-embed-1b";
// Total matches shown. Relative: +1 per significant query word (stopwords
// filtered), clamped to [1, SS_MAX]. An explicit `limit` param overrides.
const SS_MAX = Number(process.env.PI_SS_MAX ?? "6");
// Show floor: matches below it neither show nor (n/a) activate.
// 2026-12-15 card-prefix bench (auto-recall's bench/ — same corpus +
// formula): true-junk ceiling 0.12, relevant correct skills 0.25-0.66.
const SHOW_MIN = Number(process.env.PI_SS_SHOW_MIN ?? "0.35");
// override_results floor: the absolute "never show" line.
const OVERRIDE_MIN = Number(process.env.PI_SS_OVERRIDE_MIN ?? "0.2");
const STOPWORDS = new Set([
  "the",
  "a",
  "an",
  "and",
  "or",
  "of",
  "to",
  "in",
  "for",
  "with",
  "on",
  "at",
  "is",
  "are",
  "be",
  "my",
  "our",
  "it",
  "that",
  "this",
  "from",
  "as",
  "by",
  "how",
  "do",
  "does",
  "can",
  "i",
  "you",
  "we",
]);
// radiance refuses embedding batches above its admission limit; chunk.
const EMBED_BATCH = Number(process.env.PI_SS_EMBED_BATCH ?? "48");
const KEY_FILE =
  process.env.PI_SS_EMBED_KEY_FILE ?? "/run/agenix/radiance_api_key";
const CACHE_FILE =
  process.env.PI_SS_CACHE_FILE ??
  `${process.env.HOME ?? "/home/zachary"}/.cache/pi/skill-search/embeddings.json`;
// Nemotron-3.5-Embed model-card retrieval markers: "query: " on the query
// side, "passage: " on skill texts. Prefixed texts change the cache key
// (sha256 of model+text), so the switch re-embeds cleanly; old entries
// orphan harmlessly.
const QUERY_PREFIX = "query: ";
const LEXICAL_BONUS = 0.2;
const DESC_SNIPPET_CHARS = 160;

function apiKey(): string | undefined {
  try {
    return existsSync(KEY_FILE)
      ? readFileSync(KEY_FILE, "utf8").trim()
      : undefined;
  } catch {
    return undefined;
  }
}

// "description text" -> vector, in memory + on disk; keyed by embed model so
// a model swap invalidates without a manual purge (same pattern as
// tool-search; its cache is tool-keyed and stays separate).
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
    // Admission queue full: exponential backoff per the server's hint.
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
    name: "skill_search",
    label: "skill_search",
    description:
      "Search the skill catalog by meaning and return SKILL.md pointers to read (name, score, path, description snippet). Skills are read-to-load — reading the named file loads the skill; nothing is auto-activated. Covers the skills loaded for this cwd (global + project). Use before falling back to generic work when no direct tool fits.",
    promptGuidelines: [
      "Use skill_search when a task may match a specialized skill; results name the SKILL.md to read — the skill is not loaded until you read it.",
    ],
    parameters: Type.Object({
      query: Type.String({
        description: "Plain-language description of the task or capability",
      }),
      limit: Type.Optional(
        Type.Integer({
          minimum: 1,
          maximum: 10,
          description:
            "Max matches to show. Omit to auto-scale: one per significant query word, capped at 6",
        }),
      ),
      override_results: Type.Optional(
        Type.Boolean({
          description:
            "Show sub-floor results too (floor drops to 0.2, matches tagged [weak]).",
        }),
      ),
    }),
    exposure: "direct",
    async execute(
      _toolCallId: string,
      params: any,
      _signal: AbortSignal | undefined,
      _onUpdate: any,
      ctx: any,
    ) {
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
          : Math.min(Math.max(uniqueWords.size, 1), SS_MAX);

      // The same scan pi feeds the system prompt: global + project-local
      // skills for the session cwd. Use ctx.cwd, not process.cwd(): pi-web
      // runs pi in-process, so process.cwd() is the server's cwd, not the
      // session's.
      const { skills } = loadSkills({
        cwd: ctx?.cwd ?? process.cwd(),
        agentDir:
          process.env.PI_CODING_AGENT_DIR ?? join(homedir(), ".pi", "agent"),
        skillPaths: [],
        includeDefaults: true,
      });
      // disable-model-invocation skills are user-invoked only (/skill:name);
      // never surface them to the model.
      const catalog = skills.filter((s) => !s.disableModelInvocation);

      if (catalog.length === 0) {
        return {
          content: [
            {
              type: "text",
              text: "No skills are loaded for this cwd.",
            },
          ],
          details: { matches: [] as string[] },
        };
      }

      const texts = catalog.map((s) => `${s.name} ${s.description}`);
      const embedTexts = texts.map((t) => `passage: ${t}`);
      const queryTerms = terms(params.query);

      try {
        const [queryVec] = await embed([`${QUERY_PREFIX}${params.query}`]);
        const missing = embedTexts
          .map((text, i) => ({ text, i }))
          .filter(({ text }) => !embedCache.has(cacheKey(text)));
        if (missing.length > 0) {
          const vecs = await embed(missing.map((m) => m.text));
          // Never cache a missing/invalid vector — an undefined entry
          // would poison scoring for that skill until restart.
          missing.forEach((m, j) => {
            if (Array.isArray(vecs[j]))
              embedCache.set(cacheKey(m.text), vecs[j]);
          });
          saveDiskCache();
        }
        const scored = catalog
          .map((s, i) => ({
            skill: s,
            score:
              cosine(queryVec, embedCache.get(cacheKey(embedTexts[i]))!) +
              LEXICAL_BONUS * lexicalOverlap(queryTerms, texts[i]),
          }))
          .sort((a, b) => b.score - a.score);

        const override = params.override_results === true;
        const floor = override ? OVERRIDE_MIN : SHOW_MIN;
        const chosen = scored
          .filter((s) => s.score >= floor)
          .slice(0, limit);

        if (chosen.length === 0) {
          return {
            content: [
              {
                type: "text",
                text: `No relevant skills among ${catalog.length} loaded. Refine your search phrasing, or retry with override_results to see weak matches.`,
              },
            ],
            details: { matches: [] as string[] },
          };
        }

        const lines = [
          `Ranked ${chosen.length} of ${catalog.length} skills — read the named SKILL.md to load one:`,
          ...chosen.map(
            (s) =>
              `  ${s.score.toFixed(3)} ${s.skill.name} — ${s.skill.filePath}: ${s.skill.description.replace(/\s+/g, " ").slice(0, DESC_SNIPPET_CHARS)}${s.score < SHOW_MIN ? " [weak]" : ""}`,
          ),
        ];
        if (override) {
          lines.push(
            `Note: override_results — scores in or near the weak band (< ${SHOW_MIN.toFixed(2)}); use judgment before relying on these.`,
          );
        }
        return {
          content: [{ type: "text", text: lines.join("\n") }],
          details: { matches: chosen.map((s) => s.skill.name) },
        };
      } catch (err: any) {
        // Embedder down: fall back to lexical ranking so discovery still
        // works (name/description word overlap).
        const lex = catalog
          .map((s, i) => ({
            skill: s,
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
                          `  ${s.score.toFixed(2)} ${s.skill.name} — ${s.skill.filePath}`,
                      )
                      .join("\n")
                  : "  (none)"
              }`,
            },
          ],
          details: { matches: [] as string[] },
        };
      }
    },
  });
}