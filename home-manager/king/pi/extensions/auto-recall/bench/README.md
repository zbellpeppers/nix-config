# auto-recall calibration bench

Recalibrate auto-recall's bands (`PI_AR_STRONG_MIN` / `PI_AR_MIDDLE_MIN` /
`PI_AR_SKILL_MIN`) against real score data — run it after catalog changes,
embedder swaps, or prefix changes. Both ranked halves are measured: MCP
tools (from tool-search's `catalog.json`) and the skill catalog
(`loadSkills` for the repo cwd).

## Flow

1. Catalog snapshot (shared with tool-search's bench):

   ```sh
   pi -p -e ../../tool-search/bench/probe-dump.ts "ok"   # from this dir
   ```

2. Run the battery (19 queries, dual-kind relevant/ambiguous/junk labels
   per half):

   ```sh
   node bench.mjs                     # default
   AR_BONUS=0.1 node bench.mjs        # LEXICAL_BONUS variant (patches the copy)
   node bench.mjs "your query" ...    # custom queries
   ```

   The real `../index.ts` runs with floors off, `TOP_K=10`, activation
   off (unreachable threshold), and the memory half pointed at a dead URL
   (no ai-memory load). Output: per-query tool/skill tops + full top-5
   table + TOP-1 BY KIND min/max per half.

3. Calibration rules:
   - `MIDDLE_MIN` above the true-junk tool ceiling, below the lowest
     relevant correct-tool score.
   - `STRONG_MIN` (silent activation — costly: mid-session tool-set change)
     above the ambiguous ceiling.
   - `SKILL_MIN` above the true-junk skill ceiling, below the relevant
     correct-skill scores worth listing (weak ones are covered by the
     tool half).
   - Junk queries score pure cosine (zero term overlap) — the lexical
     bonus cannot lift them; verify junk immunity in the table.

## Baselines

2026-12-15 (264-tool catalog, model-card prefixes `query: ` / `passage: `,
`LEXICAL_BONUS` 0.2):

- tools: junk ceiling 0.13, relevant correct 0.41–0.75, amb ceiling 0.55
  → `STRONG_MIN` 0.6 / `MIDDLE_MIN` 0.25.
- skills: junk ceiling 0.12, relevant correct 0.25–0.66 → `SKILL_MIN` 0.35.

Notes:

- `catalog.json` is generated and gitignored; the bench reads it from
  `../../tool-search/bench/`.
- Scratch copies live under `/tmp/agents/auto-recall-bench*` (tmpfiles-
  swept >1d idle); `AR_BONUS` variants get their own dir.
- Not wired into the nix build — pure repo tooling.
