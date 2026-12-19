# tool-search calibration bench

Recalibrate the `tool_search` result gates (`PI_TS_ACTIVATE_MIN` /
`PI_TS_WEAK_MIN` / `PI_TS_OVERRIDE_MIN`) against real score data instead of
guessing — run it after adding tools, swapping the embedder, or when search
quality feels off. The point: deferred tools cost nothing until activated, so
more can be registered safely as long as the gates keep weak matches out.

## Flow

1. **Snapshot the live catalog** (once per catalog change):

   ```sh
   pi -p -e ./probe-dump.ts "ok"     # writes ./catalog.json (~189 tools)
   ```

2. **Run the bench** (default battery of relevant/ambiguous/junk queries, or
   pass your own):

   ```sh
   nix shell nixpkgs#nodejs -c node bench.mjs
   nix shell nixpkgs#nodejs -c node bench.mjs "your query" "another one"
   ```

   It runs the real `../index.ts` (+ `shared/embed.ts`) with floors disabled
   and `limit=10`, so every query shows its full top-10 score profile —
   including matches that would fall below production floors. Scoring
   variants are decided in the shared bench (`../shared/bench/`); this
   harness recalibrates the `PI_TS_*` gates against the shipped formula.

3. **Read the output**: per-query top-1 summary, full score table, and a
   TOP-1 BY KIND min/max block. Calibration rule:

   - floor (`PI_TS_ACTIVATE_MIN`) **above** the junk top-1 ceiling,
   - weak gate (`PI_TS_WEAK_MIN`) **below** the lowest relevant correct-tool
     score (so correct queries never hit the weak message),
   - junk battery = queries with no tool that could answer them.

   2026-12-12 baseline (189-tool catalog, instruct prefix — superseded):
   junk top-1 ceiling 0.746, relevant correct-tool minimum 0.807 → floors
   0.75 / 0.80 / override 0.70.

   2026-12-15 baseline (264-tool catalog, model-card prefixes `query: ` /
   `passage: `): junk top-1 ceiling 0.141, amb max 0.546, relevant
   correct-tool minimum ≈0.35 (memory_write_page; nix_agent switch 0.411)
   → floors 0.25 / 0.30 / override 0.20. Separation is far wider than the
   instruct format (junk sat 0.06 below the relevant floor back then);
   junk queries score pure cosine (zero term overlap), so the lexical
   bonus cannot bridge a junk query into the bands.

## Notes

- `bench.mjs` copies `../index.ts` into `/tmp/agents/tool-search-bench` and
  symlinks `typebox` from pi's bundled `node_modules` (ESM resolves deps
  relative to the importing file, so the repo copy can't resolve them in
  place). Scratch dir is tmpfiles-swept after >1d idle; it recreates itself.
- The bench uses the production embed cache
  (`~/.cache/pi/tool-search/embeddings.json`) when warm — a cold cache just
  means the first query embeds the catalog (a few radiance batches).
- Mocked `pi`: direct tools + core built-ins active, `setActiveTools` is a
  no-op so pools stay stable across queries. Scores match production; the
  `[activated]`/`[NOT activated]` tags in output are harness artifacts.
- Neither file is wired into the nix build or deployed anywhere — pure repo
  tooling.