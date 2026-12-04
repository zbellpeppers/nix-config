---
name: memory
description: "Use to store and recall the user's persistent memory (Mnemosyne)."
---

# Mnemosyne memory (king)

## When to Use

- Storing durable facts/preferences (layer choice), recalling, diagnosing,
  or maintaining the Mnemosyne memory stack (consolidation, hygiene, cleanup).

## What is where

- Provider: native to the hermes-agent package (nix-managed, NOT pip). The
  bundled `hermes-memory-providers` skill is an install guide for pip setups
  and does not apply here.
- DB: `~/.hermes/mnemosyne/data/mnemosyne.db` (WAL).
- Embeddings: OpenAI-compatible `qwen3-embedding` at 127.0.0.1:9931 —
  system service `llama-cpp` (hosts/king/ai/default.nix). No fastembed:
  diagnose reporting "fastembed MISSING" is expected and harmless.
- Terminal CLI: `hermes mnemosyne {stats|sleep|inspect|export|import|clear|version}`.
  The standalone `mnemosyne` CLI (hygiene subcommands) is NOT on PATH — the
  core library is vendored into the hermes-agent env only.

## Layer choice (narrowest wins)

- `mnemosyne_remember` — ordinary facts, preferences, insights.
- `mnemosyne_remember_canonical` — stable single-source-of-truth slots
  (identity/voice/preference); one current value per (category, name);
  restating the same body is a no-op, a new body supersedes (history kept).
- `mnemosyne_triple_add` — explicit subject-predicate-object / temporal facts.
- `mnemosyne_graph_link` / `graph_query` — relations between existing memories.
- `mnemosyne_validate` / `invalidate` / `update` — provenance, corrections, staleness.
- `mnemosyne_scratchpad_*` — temporary working notes, not durable.
- `mnemosyne_shared_*` — only compact stable cross-agent metadata.

## Scope pitfall

`scope='session'` rows are only recalled from the same session. A 0-result
recall for a row written in another session is correct behavior, not a
failure. Use `scope='global'` for facts that must surface cross-session.

## Recall

Hybrid ranking: ~50% vector / 30% FTS / 20% importance, optional temporal
boost. Pipeline health check: write a probe memory, recall it, inspect
`voice_scores` (vec/fts/keyword arms) in the response.

## Lifecycle — nothing is auto-deleted (additive design)

- `mnemosyne_sleep` (`all_sessions=true`) — consolidates working rows older
  than ~3.5 days (MNEMOSYNE_WM_TTL_HOURS=168, cutoff = TTL/2) into episodic
  summaries. Source rows are KEPT (stamped `consolidated_at`), stay
  recallable; `pinned=1` rows never consolidate.
- `valid_until` — soft expiry: row stops surfacing in recall after the date,
  stays on disk.
- `mnemosyne_invalidate` — mark expired/superseded (stops surfacing, history
  preserved).
- `mnemosyne_forget` — the only real DELETE.
- Before any bulk delete: `mnemosyne_export` → JSON backup.

## Hygiene (noise cleanup)

Deterministic noise scoring (regex + arithmetic, no LLM):

- `mnemosyne_hygiene_audit` (read-only) → candidates
- `mnemosyne_hygiene_clean` action=archive|delete (dry-run without confirm)
- archive = importance 0 (reversible, drops out of ranking); delete = gone

On king the hygiene MCP tools may not be exposed in every session, and the
standalone `mnemosyne hygiene` CLI is not on PATH. If a session has neither,
surface the gap rather than improvising a direct DB edit.

## Diagnostics

- `mnemosyne_stats` — counts (working/episodic/embedding rows).
- `mnemosyne_diagnose` — 44 checks; expect "fastembed MISSING" on king.

## History

Legacy built-in memory (`~/.hermes/memories/{MEMORY,USER}.md`) deleted
2026-12-02; its 8 entries migrated into canonical slots + durable memories
(source tag: `legacy-memory-migration`).
