// Shared embedder pipeline for the embedder-backed extensions
// (tool-search, skill-search, auto-recall). Single source for the
// radiance /v1/embeddings client, disk cache, and cosine + lexical
// ranking — the three copies drifted before this existed (retry counts,
// cache-key scheme, model invalidation).
//
// Bundled beside each consumer's index.ts by extensions/default.nix
// (runCommand copies this file into $out/embed.ts), so the relative
// "./embed.ts" import resolves in the store copy too.

import {
  existsSync,
  mkdirSync,
  readFileSync,
  renameSync,
  statSync,
  writeFileSync,
} from "node:fs";
import { createHash } from "node:crypto";
import { dirname } from "node:path";

export const STOPWORDS = new Set([
  "the", "a", "an", "and", "or", "of", "to", "in", "for", "with", "on", "at",
  "is", "are", "be", "my", "our", "it", "that", "this", "from", "as", "by",
  "how", "do", "does", "can", "i", "you", "we",
]);

export const QUERY_PREFIX = "query: ";
export const PASSAGE_PREFIX = "passage: ";

/** Lexical/cosine blend for rank(). Defaults are the shared-bench
 *  winner (shared/bench/); override per embedder only with bench data. */
export interface ScoringOptions {
  /** Weight of the lexical-overlap term. */
  lexicalBonus?: number;
  /** Query/passage terms shorter than this are ignored (default 3). */
  minTermLength?: number;
  /** Drop STOPWORDS from query terms before overlap (default false). */
  filterStopwords?: boolean;
  /** 'additive': cosine + bonus*lexical (unbounded).
   *  'convex': (1-bonus)*cosine + bonus*lexical (bounded in [-1, 1]). */
  blend?: "additive" | "convex";
}

export const DEFAULT_SCORING: Required<ScoringOptions> = {
  lexicalBonus: 0.2,
  minTermLength: 3,
  filterStopwords: false,
  blend: "additive",
};

export interface EmbedderConfig {
  url: string;
  model: string;
  /** radiance admission limit is 48; chunk client-side. */
  batch?: number;
  /** agenix key file; read lazily, cached, re-read on mtime change. */
  keyFile?: string;
  timeoutMs?: number;
  /** 429 retries (exponential backoff from backoffBaseMs). */
  maxRetries?: number;
  backoffBaseMs?: number;
  /** Optional on-disk vector cache (keyed by model + text). */
  cacheFile?: string;
  /** Scoring blend for rank(); defaults to DEFAULT_SCORING. */
  scoring?: ScoringOptions;
  fetchImpl?: typeof fetch;
}

export interface Embedder {
  /** Embed raw texts (no prefixing). */
  embed(texts: string[]): Promise<number[][]>;
  /** Score raw texts against a query: cosine + lexical-overlap bonus. */
  rank(query: string, texts: string[]): Promise<number[]>;
}

const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

export function cosine(a: number[], b: number[]): number {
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

export function terms(
  text: string,
  opts: Pick<ScoringOptions, "minTermLength" | "filterStopwords"> = {},
): string[] {
  const minLen = opts.minTermLength ?? DEFAULT_SCORING.minTermLength;
  const out = text
    .toLowerCase()
    .split(/[^a-z0-9]+/)
    .filter((t) => t.length >= minLen);
  return opts.filterStopwords ?? DEFAULT_SCORING.filterStopwords
    ? out.filter((t) => !STOPWORDS.has(t))
    : out;
}

export function lexicalOverlap(
  queryTerms: string[],
  text: string,
  opts: Pick<ScoringOptions, "minTermLength"> = {},
): number {
  if (queryTerms.length === 0) return 0;
  const hay = new Set(terms(text, opts));
  let hits = 0;
  for (const t of queryTerms) if (hay.has(t)) hits++;
  return hits / queryTerms.length;
}

/** Pure scoring of one passage against a query vector — the single
 *  formula every consumer ranks with. Bench-sweepable without HTTP:
 *  embed once, then score with any ScoringOptions. */
export function scorePair(
  queryVec: number[],
  passageVec: number[],
  query: string,
  text: string,
  opts: ScoringOptions = {},
): { cosine: number; lexical: number; score: number } {
  const scoring = { ...DEFAULT_SCORING, ...opts };
  const cos = cosine(queryVec, passageVec);
  const lexical = lexicalOverlap(terms(query, scoring), text, scoring);
  const score =
    scoring.blend === "convex"
      ? (1 - scoring.lexicalBonus) * cos + scoring.lexicalBonus * lexical
      : cos + scoring.lexicalBonus * lexical;
  return { cosine: cos, lexical, score };
}

export function createEmbedder(cfg: EmbedderConfig): Embedder {
  const batch = cfg.batch ?? 48;
  const timeoutMs = cfg.timeoutMs ?? 15_000;
  const maxRetries = cfg.maxRetries ?? 4;
  const backoffBaseMs = cfg.backoffBaseMs ?? 1000;
  const fetchImpl = cfg.fetchImpl ?? fetch;

  const cacheKey = (text: string) =>
    createHash("sha256").update(`${cfg.model}\n${text}`).digest("hex");

  const embedCache = new Map<string, number[]>();
  let diskCacheLoaded = false;

  let cachedKey: { mtimeMs: number; value: string | undefined } | undefined;
  function apiKey(): string | undefined {
    if (!cfg.keyFile) return undefined;
    try {
      const mtimeMs = statSync(cfg.keyFile).mtimeMs;
      if (cachedKey?.mtimeMs === mtimeMs) return cachedKey.value;
      const value = existsSync(cfg.keyFile)
        ? readFileSync(cfg.keyFile, "utf8").trim() || undefined
        : undefined;
      cachedKey = { mtimeMs, value };
      return value;
    } catch {
      return undefined;
    }
  }

  function loadDiskCache(): void {
    if (diskCacheLoaded || !cfg.cacheFile) return;
    diskCacheLoaded = true;
    try {
      const raw = JSON.parse(readFileSync(cfg.cacheFile, "utf8"));
      for (const [k, v] of Object.entries(raw))
        if (Array.isArray(v)) embedCache.set(k, v as number[]);
    } catch {
      // absent/corrupt cache: cold start, no harm
    }
  }

  function saveDiskCache(): void {
    if (!cfg.cacheFile) return;
    try {
      mkdirSync(dirname(cfg.cacheFile), { recursive: true });
      const obj: Record<string, number[]> = {};
      for (const [k, v] of embedCache) obj[k] = v;
      const tmp = `${cfg.cacheFile}.${process.pid}.tmp`;
      writeFileSync(tmp, JSON.stringify(obj));
      renameSync(tmp, cfg.cacheFile);
    } catch {
      // a lost cache write only costs the next session some embed requests
    }
  }

  async function embedChunk(chunk: string[]): Promise<number[][]> {
    for (let attempt = 0; ; attempt++) {
      const res = await fetchImpl(cfg.url, {
        method: "POST",
        headers: {
          "content-type": "application/json",
          ...(apiKey() ? { authorization: `Bearer ${apiKey()}` } : {}),
        },
        body: JSON.stringify({ model: cfg.model, input: chunk }),
        signal: AbortSignal.timeout(timeoutMs),
      });
      if (res.ok) {
        const payload: any = await res.json();
        return [...(payload.data ?? [])]
          .sort((a: any, b: any) => a.index - b.index)
          .map((d: any) => d.embedding as number[]);
      }
      // Admission queue full: exponential backoff, then give up.
      if (res.status === 429 && attempt < maxRetries) {
        await sleep(backoffBaseMs * 2 ** attempt);
        continue;
      }
      throw new Error(`embedder HTTP ${res.status}`);
    }
  }

  async function embed(texts: string[]): Promise<number[][]> {
    const out: number[][] = [];
    for (let i = 0; i < texts.length; i += batch) {
      out.push(...(await embedChunk(texts.slice(i, i + batch))));
    }
    return out;
  }

  async function rank(query: string, texts: string[]): Promise<number[]> {
    loadDiskCache();
    const embedTexts = texts.map((t) => `${PASSAGE_PREFIX}${t}`);
    const [queryVec] = await embed([`${QUERY_PREFIX}${query}`]);
    const missing = embedTexts
      .map((text, i) => ({ text, i }))
      .filter(({ text }) => !embedCache.has(cacheKey(text)));
    if (missing.length > 0) {
      const vecs = await embed(missing.map((m) => m.text));
      // Never cache a missing/invalid vector — an undefined entry
      // would poison scoring for that candidate until restart.
      missing.forEach((m, j) => {
        if (Array.isArray(vecs[j])) embedCache.set(cacheKey(m.text), vecs[j]);
      });
      saveDiskCache();
    }
    return texts.map(
      (text, i) =>
        scorePair(
          queryVec,
          embedCache.get(cacheKey(embedTexts[i]))!,
          query,
          text,
          cfg.scoring,
        ).score,
    );
  }

  return { embed, rank };
}