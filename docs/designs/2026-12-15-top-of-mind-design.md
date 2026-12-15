# top-of-mind extension — design (2026-12-15)

## Intent

Port Goose's "Top Of Mind" (tom) idea to pi: standing instructions that stay
in the model's attention without the every-turn cost. Goose injects text into
working memory on every turn (fresh, never fades, but transcript/cache cost
per turn). The chosen variant (user-approved 2026-12-15): inject **once after
each user message** — as if the reminder were appended to every message the
user sends — via `before_agent_start` returning a persistent custom message.
Appended at the transcript tail, so the provider prefix cache survives
(unlike the `context` hook, which rewrites the head and busts radiance's APC
every turn).

## Goals

- Per-CWD tunable content (`.pi/top-of-mind.md`, checked into each repo's
  git — declarative per soul).
- Global floor content (`~/.pi/agent/top-of-mind.md`, nix-managed).
- No rebuild to edit content: re-read every run.

## Non-goals

- Per-turn re-injection (cache cost); system-prompt `sections` layer
  (compaction-immune belt-and-braces) — deferred until proven necessary.
- Dedup across queued messages: each user message is its own run and gets
  its own injection (that IS the agreed semantics).

## Design

Extension `home-manager/king/pi/extensions/top-of-mind/index.ts`:

- Hook: `before_agent_start`; skip `event.messageType !== "user"` (bg wakes /
  custom-triggered runs don't re-inject).
- Sources, concatenated in order, each capped 64 KB (UTF-8-safe byte truncation,
  goose parity):
  1. global `~/.pi/agent/top-of-mind.md` (home.file store symlink from
     `king/pi/top-of-mind.md` in this repo)
  2. `.pi/top-of-mind.md` walked up from `ctx.cwd` to `/`, root-first so the
     deepest/most-specific file lands last (closest to the user's message)
  3. `PI_TOP_OF_MIND` env literal, last (goose escape hatch, mutable — kept
     secondary)
- Injection: `{ message: { customType: "top-of-mind", content: "<top-of-mind>…</top-of-mind>", display: false } }`.
- Fail-open: any error → no injection, never a disturbed session.

Known tradeoff: a transcript custom message can be summarized away by
compaction in very long sessions (a system-prompt section would survive).
Accepted for v1; revisit if guardrail drift shows up.

## Decisions made while designing

- `context`-hook per-turn injection rejected: breaks prefix cache + bloats
  transcript one message per turn.
- Env-var-only config (goose style) rejected as primary: mutable, not
  declarative; kept as an append-only escape hatch.
- Per-CWD file over a nix per-project map (pi/mcp style): AGENTS.md proves
  live per-tree files work, and it travels with the project's git.

## Builder notes

- Wire in `king/pi/extensions/default.nix` list; global file via `home.file`
  in `king/pi/default.nix`.
- Verify: node import harness (no npm deps — `import type` only + node
  builtins), eval smoke via nix-agent, then rebuild.