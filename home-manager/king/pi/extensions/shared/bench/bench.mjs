// Shared scoring bench for embed.ts — the single calibration authority
// for tool-search, skill-search, and auto-recall (they all rank through
// embed.ts:rank, so one formula + per-corpus floors, not per-extension
// scoring setups).
//
// Method: embed every passage + query ONCE through createEmbedder
// (production prefixes, live radiance), then sweep pure ScoringOptions
// variants over the held vectors — no re-embedding per variant. Metrics
// per corpus: Recall@1/@3/@6 + MRR on labelled relevant queries, junk
// top-1 ceiling, ambiguous top-1 max, and the minimum score of the
// best-ranked expected item (what a floor actually sees).
//
// Usage (from this directory):
//   node bench.mjs                    # both corpora, all variants
//   node bench.mjs --corpus skills    # one corpus
//   node bench.mjs "free query" ...   # unlabelled top-5 under DEFAULT_SCORING
//
// Prereq: tool-search/bench/catalog.json (pi -p -e ../tool-search/bench/probe-dump.ts "ok").
// Env: PI_BENCH_EMBED_URL, PI_BENCH_EMBED_MODEL, PI_BENCH_EMBED_KEY_FILE.
// Not wired into the nix build — pure repo tooling.

import { readFileSync, readdirSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import {
  createEmbedder,
  scorePair,
  terms,
  QUERY_PREFIX,
  PASSAGE_PREFIX,
} from "../embed.ts";

const HERE = dirname(fileURLToPath(import.meta.url));
const CATALOG = join(HERE, "..", "..", "tool-search", "bench", "catalog.json");
const SKILLS_ROOT = join(HERE, "..", "..", "..", "skills");

// --- corpora, text construction mirrored from the consumers --------------
const NEVER_RANK = new Set([
  "read", "bash", "powershell", "edit", "write", "grep", "find", "ls",
  "codemode", "tool_search", "semantic_tool_search", "call_tool",
]);

function loadTools() {
  const catalog = JSON.parse(readFileSync(CATALOG, "utf8"));
  return catalog
    .filter((t) => !NEVER_RANK.has(String(t.name)) && t.exposure !== "hidden")
    .map((t) => ({
      name: String(t.name),
      text: `${t.name} ${t.label ?? ""} ${t.description ?? ""}`,
    }));
}

function loadSkills() {
  const out = [];
  for (const cat of readdirSync(SKILLS_ROOT, { withFileTypes: true })) {
    if (!cat.isDirectory()) continue;
    for (const dir of readdirSync(join(SKILLS_ROOT, cat.name), {
      withFileTypes: true,
    })) {
      if (!dir.isDirectory()) continue;
      const md = join(SKILLS_ROOT, cat.name, dir.name, "SKILL.md");
      try {
        const fm = readFileSync(md, "utf8").match(/^---\n([\s\S]*?)\n---/);
        if (!fm) continue;
        const get = (k) =>
          fm[1].match(new RegExp(`^${k}:\\s*(.+)$`, "m"))?.[1]?.trim();
        const name = get("name");
        const description = get("description");
        if (name && description) out.push({ name, text: `${name} ${description}` });
      } catch {
        // no SKILL.md in this dir — not a skill
      }
    }
  }
  return out.sort((a, b) => a.name.localeCompare(b.name));
}

// --- labelled battery: [query, kind, expected[]] ---------------------------
// kind: rel (expected must rank), amb (borderline; report top-1 only),
// junk (nothing should match; top-1 is the ceiling a floor must beat),
// prompt (auto-recall style: long user message, not a search query).
const TOOL_BATTERY = [
  ["rebuild and apply the system configuration", "rel", ["mcp__nix_agent__switch"]],
  ["search the web for information", "rel", ["mcp__searxng__searxng_web_search"]],
  ["find github issues about a bug", "rel", ["mcp__github__search_issues"]],
  ["remember something for later sessions", "rel", ["memory_write_page"]],
  ["run a command in the background and get notified when done", "rel", ["bg_run"]],
  ["check whether the config builds without activating", "rel", ["mcp__nix_agent__check"]],
  ["list system generations and roll back", "rel", ["mcp__nix_agent__generations"]],
  ["what does the live config resolve an option to", "rel", ["mcp__nix_agent__eval_config"]],
  ["manage the opnsense router firewall", "rel", ["mcp__opnsense__opn_list_firewall_rules"]],
  ["look up the documentation for a library function", "rel", ["mcp__context7__query_docs"]],
  ["find research papers on a topic", "rel", ["mcp__arxiv__search_papers"]],
  ["query nixpkgs for a package version", "rel", ["mcp__mcp_nixos__nix"]],
  ["update the package lock file", "amb", []],
  ["restart a service after a config change", "amb", []],
  ["check gpu usage on the local model server", "amb", []],
  ["read a very large log file efficiently", "amb", []],
  ["quantum calculus homework help", "junk", []],
  ["best pizza in naples", "junk", []],
  ["write a poem about the sea", "junk", []],
  // prompt-style (auto-recall ranks the raw user message)
  ["Earlier this morning we changed the radiance fleet yaml. I want to check whether the new config builds cleanly, diff it against the running system, and then apply it if the diff looks right.", "prompt", ["mcp__nix_agent__check", "mcp__nix_agent__diff", "mcp__nix_agent__switch"]],
  ["I need to remember this decision for next time: the embedder prefix change fixed the junk ceiling. Also, can you check what the live config says about the auto-recall timeout?", "prompt", ["memory_write_page", "mcp__nix_agent__eval_config"]],
  ["The firewall rule for the NAS keeps blocking my backup job. Show me the current OPNsense firewall rules and figure out which one is matching.", "prompt", ["mcp__opnsense__opn_list_firewall_rules"]],
  // Skill-design prompt: no tool should rank strongly — expected none.
  ["Before I write any code, I want to shape a rough design for a new skill-search benchmark and decide whether it should be its own extension or folded into the shared one.", "prompt", []],
];

const SKILL_BATTERY = [
  ["rebuild and apply the system configuration", "rel", ["nix-agent"]],
  ["remember something for later sessions", "rel", ["ai-memory"]],
  ["check whether the config builds without activating", "rel", ["nix-agent"]],
  ["write a nushell script to parse configuration", "rel", ["shell-scripting"]],
  ["shape a rough feature design before building", "rel", ["brainstorming"]],
  ["is this open source project still maintained", "rel", ["oss-health"]],
  ["manage the opnsense router firewall", "rel", ["opnsense"]],
  ["edit pi settings and debug why an extension did not load", "rel", ["pi-config"]],
  ["change the vllm fleet yaml and chat templates", "rel", ["fleet"]],
  ["update the flake inputs and lock file", "rel", ["nix-config"]],
  ["drive the open firefox browser to read a page", "rel", ["kitsune-browser"]],
  ["update the package lock file", "amb", []],
  ["restart a service after a config change", "amb", []],
  ["search the web for information", "junk", []],
  ["quantum calculus homework help", "junk", []],
  ["best pizza in naples", "junk", []],
  ["write a poem about the sea", "junk", []],
  ["Earlier this morning we changed the radiance fleet yaml. I want to check whether the new config builds cleanly, diff it against the running system, and then apply it if the diff looks right.", "prompt", ["nix-agent", "fleet"]],
  ["The firewall rule for the NAS keeps blocking my backup job. Show me the current OPNsense firewall rules and figure out which one is matching.", "prompt", ["opnsense"]],
  ["Before I write any code, I want to shape a rough design for a new skill-search benchmark and decide whether it should be its own extension or folded into the shared one.", "prompt", ["brainstorming"]],
];

// --- variants: pure scorers over held vectors ------------------------------
const VARIANTS = [
  ...[0, 0.1, 0.2, 0.3, 0.5].map((bonus) => ({
    name: `additive bonus=${bonus}`,
    score: (qv, pv, q, t) => scorePair(qv, pv, q, t, { lexicalBonus: bonus }).score,
  })),
  {
    name: "additive bonus=0.2 stopwords",
    score: (qv, pv, q, t) =>
      scorePair(qv, pv, q, t, { lexicalBonus: 0.2, filterStopwords: true }).score,
  },
  {
    name: "additive bonus=0.2 minlen=4",
    score: (qv, pv, q, t) =>
      scorePair(qv, pv, q, t, { lexicalBonus: 0.2, minTermLength: 4 }).score,
  },
  ...[0.2, 0.3].map((bonus) => ({
    name: `convex bonus=${bonus}`,
    score: (qv, pv, q, t) =>
      scorePair(qv, pv, q, t, { lexicalBonus: bonus, blend: "convex" }).score,
  })),
  // Corpus-dependent experiment (not in embed.ts): IDF-weighted lexical
  // overlap — rare query terms count more than corpus-common ones.
  {
    name: "additive bonus=0.2 idf-lexical",
    score: (qv, pv, q, t, df, n) => {
      const idf = (term) => Math.log(1 + n / (1 + (df.get(term) ?? 0)));
      const qTerms = [...new Set(terms(q))];
      const hay = new Set(terms(t));
      let num = 0;
      let den = 0;
      for (const term of qTerms) {
        den += idf(term);
        if (hay.has(term)) num += idf(term);
      }
      const cos = scorePair(qv, pv, q, t, { lexicalBonus: 0 }).cosine;
      return cos + 0.2 * (den ? num / den : 0);
    },
  },
];

// --- run -------------------------------------------------------------------
const args = process.argv.slice(2);
const corpusArg = args.includes("--corpus")
  ? args[args.indexOf("--corpus") + 1]
  : "all";
const custom = args.filter((a, i) => !a.startsWith("--") && args[i - 1] !== "--corpus");

const embedder = createEmbedder({
  url: process.env.PI_BENCH_EMBED_URL ?? "http://127.0.0.1:8000/v1/embeddings",
  model: process.env.PI_BENCH_EMBED_MODEL ?? "nemotron-35-embed-1b",
  keyFile:
    process.env.PI_BENCH_EMBED_KEY_FILE ?? "/run/agenix/radiance_api_key",
});

async function embedAll(texts) {
  const vecs = await embedder.embed(texts);
  if (vecs.length !== texts.length)
    throw new Error(`embed returned ${vecs.length} vectors for ${texts.length} texts`);
  return vecs;
}

async function runCorpus(label, corpus, battery) {
  console.log(`\n=== ${label} (${corpus.length} candidates) ===`);
  const queries = [...new Set(battery.map(([q]) => q))];
  const [passageVecs, queryVecs] = await Promise.all([
    embedAll(corpus.map((c) => `${PASSAGE_PREFIX}${c.text}`)),
    embedAll(queries.map((q) => `${QUERY_PREFIX}${q}`)),
  ]);
  const qVec = new Map(queries.map((q, i) => [q, queryVecs[i]]));
  const df = new Map();
  for (const c of corpus)
    for (const t of new Set(terms(c.text))) df.set(t, (df.get(t) ?? 0) + 1);

  const evaluate = (variant) => {
    const rows = [];
    for (const [query, kind, expected] of battery) {
      const scored = corpus
        .map((c, i) => ({
          name: c.name,
          score: variant.score(qVec.get(query), passageVecs[i], query, c.text, df, corpus.length),
        }))
        .sort((a, b) => b.score - a.score);
      const rankOfExpected = expected.length
        ? scored.findIndex((s) => expected.includes(s.name))
        : -1;
      rows.push({
        query,
        kind,
        top1: scored[0]?.score ?? 0,
        expectedScore: rankOfExpected >= 0 ? scored[rankOfExpected].score : null,
        rank: rankOfExpected,
      });
    }
    // Short queries and prompts are different input distributions
    // (auto-recall ranks raw prompts) — score them separately.
    const statsFor = (subset) => {
      const withExpected = subset.filter((r) => r.rank >= 0 || r.expectedScore != null);
      const at = (k) =>
        withExpected.filter((r) => r.rank >= 0 && r.rank < k).length /
        Math.max(withExpected.length, 1);
      return {
        r1: at(1),
        r3: at(3),
        r6: at(6),
        mrr:
          withExpected.reduce(
            (s, r) => s + (r.rank >= 0 ? 1 / (r.rank + 1) : 0),
            0,
          ) / Math.max(withExpected.length, 1),
        minExpected: withExpected.length
          ? Math.min(...withExpected.map((r) => r.expectedScore ?? Infinity))
          : null,
      };
    };
    const short = statsFor(rows.filter((r) => r.kind === "rel"));
    const prompt = statsFor(rows.filter((r) => r.kind === "prompt"));
    const junk = rows.filter((r) => r.kind === "junk");
    const amb = rows.filter((r) => r.kind === "amb");
    return {
      variant: variant.name,
      ...short,
      promptR1: prompt.r1,
      promptMrr: prompt.mrr,
      promptMin: prompt.minExpected,
      junkCeil: junk.length ? Math.max(...junk.map((r) => r.top1)) : null,
      ambMax: amb.length ? Math.max(...amb.map((r) => r.top1)) : null,
      rows,
    };
  };

  const results = VARIANTS.map(evaluate).sort(
    (a, b) => b.r1 - a.r1 || b.mrr - a.mrr || (a.junkCeil ?? 0) - (b.junkCeil ?? 0),
  );
  const fmt = (v, d = 3) => (v == null ? "  -  " : v.toFixed(d));
  console.log(
    "variant                                   R@1   R@3   R@6   MRR  junkCeil ambMax  relMin  pR@1 pMRR pMin",
  );
  for (const r of results) {
    console.log(
      `${r.variant.padEnd(40)} ${fmt(r.r1)} ${fmt(r.r3)} ${fmt(r.r6)} ${fmt(r.mrr)}  ${fmt(r.junkCeil)}   ${fmt(r.ambMax)}  ${fmt(r.minExpected)}  ${fmt(r.promptR1)} ${fmt(r.promptMrr)} ${fmt(r.promptMin)}`,
    );
  }
  const best = results[0];
  console.log(
    `\nbest (${best.variant}): candidate short-query floor (junk/rel midpoint) = ` +
      `${((best.junkCeil ?? 0) + (best.minExpected ?? 0)) / 2}`,
  );
  console.log("per-query detail for best variant:");
  for (const r of best.rows) {
    console.log(
      `  [${r.kind}] ${r.query.slice(0, 70)}${r.query.length > 70 ? "…" : ""} top1=${r.top1.toFixed(3)} expectedRank=${r.rank} expectedScore=${r.expectedScore == null ? "-" : r.expectedScore.toFixed(3)}`,
    );
  }
  return results;
}

if (custom.length > 0) {
  // Unlabelled: top-5 under the current DEFAULT_SCORING only.
  const corpora = [
    ["tools", loadTools()],
    ["skills", loadSkills()],
  ].filter(([label]) => corpusArg === "all" || corpusArg === label);
  for (const [label, corpus] of corpora) {
    const [passageVecs, queryVecs] = await Promise.all([
      embedAll(corpus.map((c) => `${PASSAGE_PREFIX}${c.text}`)),
      embedAll(custom.map((q) => `${QUERY_PREFIX}${q}`)),
    ]);
    for (const [qi, query] of custom.entries()) {
      const top = corpus
        .map((c, i) => ({
          name: c.name,
          score: scorePair(queryVecs[qi], passageVecs[i], query, c.text).score,
        }))
        .sort((a, b) => b.score - a.score)
        .slice(0, 5);
      console.log(`\n[${label}] "${query}"`);
      for (const t of top) console.log(`  ${t.score.toFixed(3)} ${t.name}`);
    }
  }
} else {
  if (corpusArg === "all" || corpusArg === "tools")
    await runCorpus("tools", loadTools(), TOOL_BATTERY);
  if (corpusArg === "all" || corpusArg === "skills")
    await runCorpus("skills", loadSkills(), SKILL_BATTERY);
}