---
name: pi-auto-recall
description: "Operate and maintain king's auto-recall turn-preflight extension — the memory briefing + semantic tool ranking + skill suggestions injected before each substantive user message: features, knobs, band calibration, smoke-testing against the real embedder, deploy/verify loop. Trigger signals: 'auto-recall', 'auto-recall not firing', 'auto-recall gate', 'auto-recall suppressed', 'recall too noisy', 'PI_AR_', 'recall bands', 'recalibrate recall', 'skill suggestions not showing', 'tool suggestions', 'context bloated before first message', 'ai-memory too many tools', 'weak recall matches'."
---

# pi-auto-recall

Turn preflight (`before_agent_start`): before the first model call of
each substantive user message, inject an `<auto-recall>` block — memory
briefing, ranked MCP tools, ranked skills. Extension:
`home-manager/king/pi/extensions/auto-recall/index.ts` (wired via
`pi/extensions/default.nix`; no env wiring — defaults are baked in,
`PI_AR_*` env overrides for testing).

## When to Use

- Tuning what auto-recall injects (bands, top-K, gates), debugging why
  it injected nothing or too much, recalibrating after an embedder/model
  swap, smoke-testing extension changes against the real embedder.
- Not: tool_search catalog + exposure (skill `pi-mcp`), general
  extension authoring (skill `pi-extension-dev`), pi file layout
  (skill `pi-config`).

## Features

1. **Memory** — `memory_query` top-8 against the local ai-memory HTTP
   MCP; a lexical-overlap gate requires a query term in some hit's
   title/path; hits go to a summarize-only radiance chat call (the
   server's own `answer:true` synthesis would reply to the user instead
   of briefing); INSUFFICIENT → inject nothing; summary-call failure →
   durable-first snippet list (sessions/ demoted).
2. **Tools** — embed rerank + lexical bonus over MCP tools (declared
   included, tagged already-loaded). **Suggest-only since Design B
   (2026-12-17) — never activates** (mid-session activation would change
   the tool block and invalidate radiance's APC prefix cache; deferred
   matches run through the tool-search extension's `call_tool` instead).
   ≥ STRONG_MIN suggests with an invocation pointer (already-declared:
   "call directly"; otherwise "invoke via call_tool"); ≥ MIDDLE_MIN lists
   plainly; below dropped.
3. **Skills** — same pipeline over `event.systemPromptOptions.skills`
   (`disableModelInvocation` filtered). ≥ SKILL_MIN lists top TOP_K as
   read-to-load pointers (`- name (score) — read <SKILL.md path>`). A
   listed tool whose `mcp__<server>__` prefix maps to a skill the
   section didn't list (exact name, or hyphen-prefix: `kitsune` →
   `kitsune-browser`) gets `(skill: name — read <path>)` on its line —
   pairing never lost, never duplicated.

All three run in parallel, each `withTimeout`-bounded; a slow/dead half
silently skips and never blocks the turn. Skip rule: prompts with < 3
lexical terms ("ok", "yes") inject nothing.

## Knobs (env → default)

| env | default | what |
|---|---|---|
| `PI_AR_MEMORY_URL`, `PI_AR_TOKEN_FILE` | ai-memory MCP, `~/.local/share/ai-memory/auth-token` | memory half |
| `PI_AR_EMBED_URL`, `PI_AR_EMBED_MODEL`, `PI_AR_EMBED_BATCH` | radiance, `nemotron-35-embed-1b`, 48 | embedder; batch = radiance admission cap, chunked client-side |
| `PI_AR_CHAT_URL`, `PI_AR_SUMMARY_MODEL`, `PI_AR_SUMMARY_SNIPPET_CHARS` | radiance, `qwen`, 600 | memory summarizer |
| `PI_AR_TOP_K` | 3 | per-section cap |
| `PI_AR_STRONG_MIN`, `PI_AR_MIDDLE_MIN`, `PI_AR_SKILL_MIN` | 0.6 / 0.25 / 0.35 | strong-suggest (with call pointer) / tool-list / skill-list floors — nothing activates |
| `PI_AR_TIMEOUT_MS`, `PI_AR_MEMORY_TIMEOUT_MS` | 2500 / 8000 | embed+rank budget / memory budget |

## Bands & calibration

Bands are bench-derived, not guessed: `bench/bench.mjs` (its README has
the flow + baselines) runs the real extension against the tool catalog +
skill catalog with floors off, and reports TOP-1 BY KIND per half. 2026-12-15
card-prefix baseline: tools junk ceiling 0.13 / correct 0.41–0.75 / amb
ceiling 0.55 → 0.6 / 0.25; skills junk ceiling 0.12 / correct 0.25–0.66 →
0.35. Junk queries score pure cosine (zero term overlap) — the lexical
bonus can't lift them; `AR_BONUS` patches the constant for variant runs.
Re-run the bench after catalog changes, embedder swaps, or prefix changes;
never move a floor without bench data.

## Smoke harness (fake pi + real embedder)

Proven pattern: copy the extension into a scratch dir, symlink
pi-web's `node_modules` as the scratch `node_modules/` (bare imports
resolve), fake `pi = { getAllTools, getActiveTools, setActiveTools,
on }` capturing the handler from `on()`, fake event
`{ messageType: "user", prompt, systemPromptOptions: { skills } }`,
`await import(file)`, invoke the handler, assert on the injected text.
Env overrides force paths: `PI_AR_MIDDLE_MIN=0.5` + `PI_AR_SKILL_MIN=
0.99` → annotation path; `PI_AR_SKILL_MIN=0.6` → section path;
`PI_AR_TIMEOUT_MS=20000` for a cold embedder. Skill texts must be the
REAL descriptions — synthetic thin descriptions score below every floor
and fake the failures.

## Deploy & verify loop

1. Edit the repo file. TS is type-stripped at session start — no build
   catches syntax slips; node import check first (skill
   `pi-extension-dev`).
2. Eval smoke + switch via nix-agent (skill `nix-agent`).
3. Extensions load at session start — a running session keeps the old
   code; test in a fresh pi session. Injection visibility is the
   gateway log (ai-memory
   `decisions/auto-recall-visibility-is-log-only.md`).
4. In-session check: the `<auto-recall>` header above the first message.

## Pitfalls

- **Silent timeout**: a half over its budget injects nothing and logs
  nothing (only thrown errors reach `console.warn`). A vanished section
  with a warm embedder = suspect `PI_AR_TIMEOUT_MS`, not a bug.
- **Embed cache is a per-process Map keyed by raw text** (no model in
  the key, unlike skill-search/tool-search disk caches): an embedder
  model swap mid-process serves stale-dim vectors. Swap procedure:
  ai-memory `gotchas/radiance-embedder-swap-cache-collision.md`.
- **Never reintroduce `pi.setActiveTools()` here.** Mid-session tool-set
  changes invalidate radiance's APC prefix cache (~16–22s TTFT); Design B
  (2026-12-17) made auto-recall AND tool_search suggest-only — deferred
  tools run via the tool-search extension's `call_tool` dispatcher
  (deferred/codemode tools are callable via `ctx.executeTool()` without
  activation). Diagnosis + proof: ai-memory
  `gotchas/radiance-tool-activation-prefix-cache-break.md` and
  `notes/design-b-frozen-tool-dispatch-verified.md`.
- **radiance refuses embed batches > 48** — keep `PI_AR_EMBED_BATCH`
  at or below the admission limit.
- "already loaded" tags on declared tools are informational; they are
  ranked but never re-activated.
