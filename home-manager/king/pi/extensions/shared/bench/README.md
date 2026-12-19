# Shared scoring bench — embed.ts calibration authority

One formula (`cosine + bonus·lexicalOverlap`, `embed.ts:scorePair`) ranks
every consumer — tool-search, skill-search, auto-recall. This bench is
where that formula and its per-consumer constants get decided; the
per-extension benches only recalibrate *floors* against the shipped
formula. Folding scoring into one place is feasible; folding the
*constants* into one global value is not — short search queries and
raw user prompts are different input distributions, and the corpora
differ in size/text length. What is shared: the scoring function, the
prefixes, the cache. What is per-consumer: `lexicalBonus` (via
`cfg.scoring`) and the display floors.

## Method

Embed every passage + query **once** through `createEmbedder` (live
radiance, production `query: `/`passage: ` prefixes), then sweep pure
`ScoringOptions` variants over the held vectors — no re-embedding per
variant, so a sweep costs one embedding pass. Corpora use the exact
text construction of the consumers: tools `${name} ${label}
${description}` (NEVER_RANK/hidden filtered, from tool-search's
`catalog.json`); skills `${name} ${description}` from the repo skill
tree's frontmatter (22 skills — no pi import needed).

Metrics per corpus: Recall@1/@3/@6 + MRR on labelled relevant queries
(short queries and prompt-style queries scored separately — they are
different distributions), junk top-1 ceiling (what a floor must beat),
ambiguous top-1 max, and the minimum score of the best-ranked expected
item. Battery: `TOOL_BATTERY` / `SKILL_BATTERY` in `bench.mjs`
(rel/amb/junk/prompt, expected names verified against the catalog).

## Run

```sh
node bench.mjs                    # both corpora, all variants
node bench.mjs --corpus skills    # one corpus
node bench.mjs "free query" ...   # unlabelled top-5 under DEFAULT_SCORING
```

Prereq: `../tool-search/bench/catalog.json` (regenerate with
`pi -p -e ../tool-search/bench/probe-dump.ts "ok"`). Env:
`PI_BENCH_EMBED_URL`, `PI_BENCH_EMBED_MODEL`, `PI_BENCH_EMBED_KEY_FILE`.
Not wired into the nix build — pure repo tooling.

## Baseline — 2026-12-19 (254 tools, 22 skills, nemotron-35-embed-1b)

Ranking is cosine-dominated: no lexical variant moves R@1 on either
corpus; the lexical term only rescues expected items ranked 1–5.

| corpus | shipped bonus | R@1 / R@3 / R@6 | junkCeil | relMin | why |
|---|---|---|---|---|---|
| tools (short) | 0.3 | 0.50 / 0.75 / 1.00 | 0.217 | 0.371 | best R@6; floor 0.25 sits in the gap |
| skills (short) | 0.1 | 0.91 / 1.00 / 1.00 | 0.230 | 0.232 | ranking bonus-insensitive; lowest junk ceiling |
| auto-recall (prompts) | 0.2 (default) | prompt MRR 0.410 | — | — | prompt MRR degrades as bonus rises (0.421 @ 0.1 → 0.376 @ 0.5) |

Tested and rejected: convex blend (never beats additive on R@6),
stopword-filtered terms (hurts R@3 on tools), minlen=4 (hurts tools
R@3; helps skills junk ceiling only), IDF-weighted lexical (helps
tools R@6, hurts skills junk ceiling — corpus-dependent, so not
promoted to the shared formula).

Floors shipped with these constants: tool-search 0.25 / 0.30 / 0.20
(junk 0.217 < 0.25 < relMin 0.371); skill-search 0.35 / 0.20;
auto-recall 0.60 / 0.25 / 0.35 (unchanged — prompt floors are about
listing, not top-1 precision).

Caveat: batteries are 12–19 queries per corpus — treat the bonuses as
starting points with floor margin, and re-run after catalog or
embedder changes before trusting a new constant.