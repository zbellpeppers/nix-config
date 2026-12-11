---
name: hermes-plugin
description: "Use when developing or editing hermes plugin code in nix-config: hooks, capability grants, inject_message routing, fork tool whitelists, live verification & trigger testing — and the session_key kwarg redaction pitfall."
---

# hermes plugin development

## When to Use

Editing plugin code or plugin config under
`home-manager/king/hermes/plugins/` — hook behavior, capability grants,
`inject_message` routing — or debugging a plugin that misbehaves at runtime.
Installing a plugin from scratch (the extraPlugins / settings triad,
fetchFromGitHub hashes, API-key secrets): skill `install-plugin`. Agent
settings and the plugins config surface: skill `hermes-config`. Repo layout,
rebuilds: skill `nix-config`.

## Anatomy (orienting)

A plugin is a directory — `plugin.yaml` (name, version, `capabilities`,
`provides_hooks`) + `__init__.py` (hook implementations) — wrapped
declaratively in `<name>.nix`: a `stdenvNoCC.mkDerivation` whose installPhase
copies `plugin.yaml` + `__init__.py`, listed in
`services.hermes-agent.extraPlugins`, plus `settings.plugins.entries.<name>`
for grants (`granted_capabilities`, `fork_tools`, `allow_gateway_injection`,
…). Bump the version in BOTH the mkDerivation and `plugin.yaml` on a behavior
change. Hooks fire across the turn lifecycle (`pre_llm_call`, `post_llm_call`,
`post_tool_call`, `post_compaction`, …). The fullest in-repo reference is
self-review (`plugins/self-review/`); the gateway-side API is
`hermes_cli/plugins_context.py` (`PluginContext`).

## Pitfalls (verified)

- **The `session_key` kwarg is redacted at write time.** The agent transcript
  filter rewrites the value of any `session_key` keyword argument to `***` as
  tool input is written, silently corrupting plugin source. Write-probe
  evidence (Dec 2026, confirmed with `od -c`): the natural kwarg form — a
  session key passed as `session_key` — comes back with its value replaced by
  `***`, whether the value is bare or a string; dict unpacking
  `**{"session_key": value}`, other kwarg names, and bare variable references
  all survive intact. Symptom: a mysterious `SyntaxError: invalid syntax`
  right at an `inject_message(...)` / session-routing call, with the file
  otherwise sound. Fix: pass the key by dict unpacking —
  `_CTX.inject_message(text, **{"session_key": key})` — and after writing any
  plugin code that routes by session key, confirm with `py_compile` plus
  `grep -n '\*\*\*' <file>` (expect zero hits).
- **A fork's tool whitelist is an intersection.** A background fork may call
  only the tools it NAMES ∩ `fork_tools` in `<name>.nix`; a mismatch on either
  side yields a tool-less fork ("This background task may only call: no
  tools."). Keep `FORK_TOOLS` in `__init__.py` and `fork_tools` in the nix
  entry in lockstep.
- **Injected messages are gated and must not become user turns.**
  `PluginContext.inject_message` requires `allow_gateway_injection = true` in
  the plugin's `settings.plugins.entries.<name>`. Route plugin reports/pings
  as one-shot context (e.g. the `pre_llm_call` channel), never as persisted
  user turns — user turns get recorded as ai-memory observations and replayed
  by session recovery, which compounds plugin control text into memory.

## Live verification & trigger testing

- **What the gateway actually loaded**: activation symlinks each extraPlugins
  derivation as `~/.hermes/plugins/nix-managed-<pname>`; `ls -la
  ~/.hermes/plugins/` shows the exact store path + version per plugin.
  Plugins load at gateway startup — after a rebuild the gateway must be
  restarted before new code runs (`hermes plugins list` reads disk state:
  what the next startup loads, not necessarily what the running process
  holds).
- **Post-rebuild sanity checks** on the installed copy: grep for the
  change's behavior markers; `grep -c '\*\*\*' __init__.py` = 0 (redaction
  pitfall above); `py_compile` from a writable copy (`cp` to `/tmp/agents/`
  — the store is read-only, `__pycache__` writes fail there).
- **Self-review gate mechanics** (reference plugin): first fire needs ≥ 8
  assistant turns + ≥ 2 user messages + a learning signal (a `CORRECTION`
  regex hit in a user message, ≥ 3 failed tool calls in the window, or the
  ≥ 40-turn bypass); later fires need ≥ 15 assistant turns past the
  watermark. State lives in `$HERMES_HOME/self-review-watermarks.json`
  (v2: watermarks/failures/turn_counts), loaded only at registration —
  editing it under a running gateway does nothing. The nudge phase
  (pending → nudged) is in-memory only: a restart drops a queued nudge, and
  the scope marker is consumed only while the phase exists (2 h TTL from
  delivery).
- **Observation points** (`agent.log`, logger `hermes_plugins.self_review`):
  `nudge queued sid=` → `context delivered via pre_llm_call sid=` →
  `parent skipped the review` | `self-review fork sid=… scope=… outcome=…
  report=…` | `completion ping sent|not routed`. The fork run itself logs
  `agent.plugin_session_fork: session_fork plugin=<name> outcome=… calls=…`,
  and its turns show `origin=plugin_fork:<name>`.
- **No external trigger exists**: the gate is evaluated in-process from turn
  and friction accumulation — there is no CLI/config lever, and pasting
  nudge text as a user message does not arm the flow (the marker is only
  consumed when the gateway's in-memory phase exists for that sid). Pasting
  control text as a user turn is also the compounding anti-pattern above.
  Let the gate fire naturally.