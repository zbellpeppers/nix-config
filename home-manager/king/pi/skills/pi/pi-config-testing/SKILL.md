---
name: pi-config-testing
description: "Behaviorally test pi config changes (extensions, skills, prompt behavior) against the built/switched config in fresh headless pi sessions, without touching the live session: prompt-battery harness, transcript injection assertions, class expectations. Trigger signals: 'test the pi change', 'pi-config-testing', 'test auto-recall live', 'headless pi test', 'does the new extension fire', 'prompt battery', 'test without disturbing the session', 'pi -p test', 'verify extension behavior'."
---

# pi-config-testing

Verify that a pi config change (extension, skill, injection) *behaves* as
intended after a switch — in fresh headless sessions, leaving the live
session untouched.

## When to Use

- After switching a config change whose effect is behavioral: "does
  auto-recall fire on this prompt class", "does the new skill rank",
  "does the extension's injection show up".
- Complements, never replaces: syntax/load checks (skill
  `pi-extension-dev`), build/activation (skill `nix-agent`), extension
  internals (their own maintenance skills, e.g. `pi-auto-recall`).

## Mechanism

Extensions, skills, and settings load **at session start**. A fresh
`pi -p` process therefore exercises the switched-in config while the
current session keeps its startup snapshot — the test never disturbs
the live session. The `before_agent_start` injection (e.g.
`<auto-recall>`) is recorded in the session transcript as a top-level
entry (`customType: "auto-recall"`) **before the first model call
completes**, so killing the run with a timeout is safe — the assertion
target already exists.

## Procedure

1. Switch the change (skill `nix-agent`) and confirm the deployed store
   path carries the edit (rg the settings-referenced store file).
2. Run the battery: `references/battery.sh` (kept in this skill dir) —
   one `pi -p` per prompt class, isolated `--session-dir` under
   `/tmp/agents/`, `--thinking off`, `timeout 25` kill,
   `PI_AR_TIMEOUT_MS=15000`, cwd = the project whose skills should load
   (project-scope skills are cwd-keyed).
3. Parse each run's newest transcript: assert injection presence/absence
   and section shape (`memory` / `relevant tools` / `relevant skills`),
   not exact membership — embed scores vary run to run.
4. Prompt battery classes (one per behavior under test):
   - memory-heavy nix prompt → memory section (+ skills/tools when
     scores clear floors)
   - skill-only task ("write a nushell script to …") → skills section,
     no tool dependency
   - tool-heavy task ("search the web for …") → tools section
   - trivial ("ok") → NO injection (skip rule: < 3 lexical terms)
   - mixed ("rebuild and roll back …") → all three sections
5. A missing section is a signal, not a bug: check score gating first
   (calibration data lives in the component's skill, e.g.
   `pi-auto-recall`), then MCP attach timing (Pitfalls).

## Pitfalls

- **Cold embed cache**: a fresh `pi -p` process re-embeds everything;
  the default 2500 ms budget silently drops both ranked halves (no log
  line). Observed 2026-12-15: first battery run showed memory-only.
  Always set `PI_AR_TIMEOUT_MS=15000` in the harness.
- **Missing tools section, no warning**: score gating or MCP attach
  race (MCP servers connect async at session start; tool ranking waits
  only 1200 ms for candidates, then silently yields none). Rule out the
  race by rerunning once; then discriminate with an
  offline score probe (embed query + tool text, cosine + 0.2×overlap —
  see `pi-auto-recall` smoke harness). Measured: the web-search battery
  prompt scores 0.55 against the searxng tool — correctly gated, not a
  race.
- Sessions land **flat** in `--session-dir` (one jsonl per run, no
  per-cwd subdir); `find <dir> -name '*.jsonl'` is the robust locator.
- The battery's model calls are real agent turns killed mid-work —
  harmless locally (radiance), but don't point `--session-dir` at the
  real session store.
- Trivial-prompt NO-INJECTION is correct behavior, not a failure.

## Verified baseline (2026-12-15)

nix-verify → memory only (skill scores ≈ 0.77, below the 0.8 floor —
expected); nu-script → memory + skills section, `shell-scripting`;
web-search → memory only (searxng tool 0.55, gated); rebuild-rb →
memory + tools + skills (`nix-agent`); trivial → no injection.
