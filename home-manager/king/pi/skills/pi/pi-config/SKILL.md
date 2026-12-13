---
name: pi-config
description: "Use when editing pi (pi-coding-agent / pi-web) configuration: extensions, skills, MCP servers, models, soul.md, or debugging why a pi change didn't take effect. Trigger signals: 'add a pi extension', 'pi mcp', 'pi settings', 'pi skill not loading', 'pi-web config', 'which .md files does pi load', 'background task survived', 'bg job after restart', 'pi-background-tasks', 'hang-guard didn't fire', 'pi-break', 'ai-memory too many tools', 'context bloated before first message', 'tool_search', 'deferred MCP tools', 'auto-recall gate', 'auto-recall suppressed', 'extension never fired', 'reaper closed my live session'."
---

# pi-config

Where pi's files live, which are nix-managed, and how to change them.
Applies to both the pi CLI and pi-web — they share the same user config
(`~/.pi/agent/settings.json`).

## Layout

Repo-side (the source of truth — `~/nix-config/home-manager/king/pi/`):

| Repo path | What it owns |
|---|---|
| `pi/default.nix` | `programs.pi-coding-agent`: models/providers, `settings` (defaultTools, `packages`, `extensions`); imports `pi/mcp.nix` |
| `pi/mcp.nix` | Hand-maintained pi MCP config: renders `~/.pi/agent/mcp.json` (`builtins.toJSON { mcpServers = ... }`) |
| `pi/ai-memory/` | ai-memory pi integration module (imported by `default.nix`): builds + patches the bridge extension at build time; declares the auth-token out-of-store symlink `~/.local/share/ai-memory/auth-token` |
| `pi/skills/` | Pi skills, two levels: `skills/<category>/<name>/SKILL.md` (categories `nix/`, `code/`, `pi/`, `home-devices/`) plus a few flat `skills/<name>/`; the `skills/` module auto-discovers every SKILL.md recursively — **no Nix edit needed to add a skill** |
| `pi/extensions/` | All nix-wired extensions live here; `pi/extensions/default.nix` returns the path list (`settings.extensions` imports it). Includes the soul extension — `pi/extensions/soul/index.ts` injects `soul.md` (beside it in the store copy) verbatim into the system prompt — replaces npm:pi-soul, no preamble. The soul is the user's **official position** on agent behavior; when it conflicts with AGENTS.md/skills, surface the conflict for the user to adjudicate, don't pick a side |
| `pi/extensions/self-review/index.ts` | In-repo extension (settle-time gates: self-review capture nudge + commit-message nudge, folded 2026-12-12; the commit nudge's injected text documents machine-generated files like `.pi/` to ignore) |
| `pi-web/default.nix` | pi-web systemd user service only (no agent config) |

Live side (`~/.pi/agent/`):

| Path | Managed by |
|---|---|
| `settings.json`, `mcp.json`, `models.json` | **home-manager store symlinks — READ-ONLY.** Edit the repo copy, never these. `settings` renders into settings.json; the `models` option renders to its own models.json (NOT inside settings.json). |
| `skills/*` (i.e. `~/.pi/agent/skills/`) | **Store symlinks — READ-ONLY.** Owned by `pi/skills/` (sole owner of those home.file keys). |
| `sessions/` | pi (live, append-only transcripts) |
| `npm/` | pi package installs (the `packages = [...]` npm entries land here; extensions moved from npm to nix-loading leave stale remnants here) |
| `extensions/` | pi-owned live extension dir — survives rebuilds, drifts from the repo (skill `install-pi-extension` warns against writing here). npm extensions may keep **user-owned config** here as plain files (verified: pi-rtk-optimizer → `extensions/pi-rtk-optimizer/config.json`; found via `CONFIG_PATH` in its source) — unlike `settings.json`/`mcp.json` these are NOT store symlinks, so in-place edits are safe and survive rebuilds; it's runtime state, not nix-managed. To find any extension's config location, grep its installed source for `CONFIG_PATH`/config-store |
| `memories/`, `missions/`, `pi-plan-mode/`, `pi-web-run/` | extension runtime data (live) |
| `auth.json`, `models-store.json`, `self-review-watermarks.json`, `web-push.json`, `pi-web-session-*.json`, `mcp.log` | pi runtime state (live) |

## Native Markdown files (what pi loads on its own)

In the agent dir (`~/.pi/agent/`) and the project tree (cwd + ancestors):

| File | Effect |
|---|---|
| `AGENTS.md` (also `AGENTS.MD`, `CLAUDE.md`, `CLAUDE.MD`) | user instructions, applied across working directories; the closest per-directory set wins |
| `AGENTS.override.md` | replaces `AGENTS.md`/`CLAUDE.md` **in that directory only** |
| `SYSTEM.md` | **replaces** pi's default system prompt |
| `APPEND_SYSTEM.md` | appends to the system prompt |
| `skills/**/SKILL.md` | skills (name+description indexed, body on demand) |
| `prompts/*.md` | prompt templates exposed as `/name` slash commands |

`soul.md` is **not** native — the `pi/extensions/soul/` extension injects it; there is no
`~/.pi/agent/soul.md` link anymore. `README.md`
is never loaded.

Repo-tree `AGENTS.md` is read **live** at session start — an edit there takes
effect in the next session with no rebuild (only extensions/skills/settings
need `./rebuild.nu`).

## Editing rules

1. **Never edit a live file under `~/.pi/agent/`** —
   store symlinks get clobbered on the next rebuild and the edit is lost.
   **One emergency exception — `mcp.json` hot-patch**: when an MCP URL/env
   fix must take effect before the human runs `./rebuild.nu`, edit
   `~/.pi/agent/mcp.json` in place (`jq '…' … > /tmp/x && mv /tmp/x …` —
   the mv replaces the store symlink with a real file). The next pi start /
   pi-web restart picks it up. Home-manager overwrites the live file from
   source at the next rebuild, so the nix source stays authoritative —
   always make the identical edit in `pi/mcp.nix` too.
2. **New skill**: create `home-manager/king/pi/skills/<category>/<name>/SKILL.md`
   (frontmatter: `name` + `description` with trigger signals). Discovered
   automatically. Then `git add -N`.
3. **New npm extension/package**: add to both `packages` and `extensions`
   arrays in `pi/default.nix` (packages installs it, extensions enables it).
   `settings` is a **free-form JSON passthrough** — keys land verbatim in
   `~/.pi/agent/settings.json` with zero validation. A typo (`enable` vs
   `enabled`) passes the build and only surfaces as a runtime warning;
   verify the exact key name against the pi docs / mcp-nixos before writing
   it.
4. **In-repo extension**: lives in `pi/extensions/<name>/`; add its file path to that dir's `default.nix` list, e.g. `"${./self-review}/index.ts"`. Live path: the extension file is copied into the store at build time (`settings.json` references the store derivation), so repo edits need `./rebuild.nu` before the next pi start picks them up.
5. **MCP server**: edit the `builtins.toJSON { mcpServers = ... }` block in
   `pi/mcp.nix`. Use `lib.getExe` for commands; `!cat /run/agenix/<name>`
   for secrets (pi resolves `!...` apiKey-style values via shell).
   Tool not in nixpkgs (e.g. PyPI): `uv tool install <pkg>`, then point
   `command` at the **absolute** path (`/home/zachary/.local/bin/<exe>`) —
   pi's spawn PATH does not include `~/.local/bin`. Such binaries are
   **not nix-managed and can vanish** (`~/.local/bin` may be wiped or never
   created); when an MCP server is "broken", `ls` its absolute `command`
   path first — a missing binary fails every spawn silently. Confirm with
   `uv tool list`: an empty/missing entry means a `~/.local` cleanup wiped
   the tool (nothing in the nix config to fix). Fix: re-run
   `uv tool install <pkg>` (restores the symlink; nothing to rebuild —
   mcp.json is unchanged). If it recurs, package it via nix for durability. Deterministic house style (since 2026-12-13): a self-maintained `modules/<name>/` `buildPythonPackage` called via `pkgs.python3Packages.callPackage modules.<name> { }` (precedents: `modules/arxiv-mcp-server`, `modules/kitsune-mcp`) — the `~/.local` uv-tool copy is the stopgap, not the target. Packaging gotcha: nix python wrappers inject deps **in-process** (the `site.addsitedir` list in the generated `.-wrapped` script); if the server spawns its own children via `sys.executable -m <pkg>` (kitsune spawns bridge + script_worker), children inherit only `os.environ` → `ModuleNotFoundError: No module named '<pkg>'`. Fix: a `postFixup` that greps the site-packages closure out of the generated wrapper and exports it as `PYTHONPATH` from the entrypoint wrappers (worked example: `modules/kitsune-mcp/default.nix` postFixup).
   Multi-value secret: one ragenix secret file containing both values
   (sourceable `export VAR=...` lines), not one secret per value.
   `!grep VAR /run/agenix/<secret> | cut -d= -f2` is format-agnostic — it
   works with plain `VAR=value` files too; don't force a shape on the user.
6. **Models/providers**: `models.providers` in `pi/default.nix`
   (radiance = local vLLM at 127.0.0.1:8000). Keep the radiance entry's
   `contextWindow`/`maxTokens` in sync with `radiance.yaml`'s `max-model-len`
   (262144 as of 2026-12) — pi compacts early against a window smaller than
   the server's; raising the server alone doesn't help pi.
7. **`./rebuild.nu` is the human entrypoint** — agents verify and apply via
   the nix-agent MCP server (skill `nix-agent`).
   Git stage/commit/push IS authorized via the commit nudge (self-review
   extension's gate 2); machine-generated churn (`.pi/` bg-job logs) stays
   out of commits.

## Related: extension authoring & tool wiring

- **Authoring in-repo (TypeScript) extensions** — state/lifecycle, gate
  scanning, TS load verification, API-seam probing, sibling-file wiring,
  `before_agent_start` prompt injection: skill `pi-extension-dev`.
- **Tool exposure/tiering, deferred tools, ai-memory bridge description
  overrides**: skill `pi-tools` (it owns the tool catalog).

## Activation & verification

1. Inert validation of the Nix side: the eval smoke test.
2. Skill / settings / mcp.json changes reach the live dir only after the
   human runs `./rebuild.nu`.
3. In an active pi session: `/reload` picks up extension and skill changes.
   A *running* session keeps the skill list and extension code it loaded at
   startup — new skills appear only in sessions started, **or resumed**, after
   the pi-web restart / pi start (resuming rebuilds the system prompt from
   disk, so a resumed session does pick them up). The embedder-backed
   `tool_search` replacement shows this viscerally: after an embed-model swap
   + rebuild, a pre-swap session still calls the OLD model name and answers
   `Embedder unreachable (embedder HTTP 404); lexical-only matches` (verified
   2026-12-13, gemma2-embed swap). And when the user asks to run tool_search
   requests (e.g. to measure embedder latency), call the `tool_search` tool
   itself with keyword queries — invoking underlying tools directly does not
   exercise the loader/embedder path (user correction, 2026-12-13).
4. Extension load failures show as warnings at pi startup — check with
   `pi -e <path> --list-models` (clean output = loaded). **Re-run this after
   EVERY edit to an extension file** — a syntax slip (e.g. an unescaped
   backtick inside a template string) only surfaces at load, and the
   store-rendered copy in `settings.json` keeps serving the old file until
   the next rebuild. A clean `pi -e <repo file>` run does **not** prove a
   healthy startup: pi also loads every configured extension from its store
   copy, so a stale broken store copy still fails startup until the rebuild
   refreshes it.
5. pi-web needs a service restart to pick up new settings:
   `systemctl --user restart pi-web`.
6. **A pi-web version bump can break third-party TUI-flavored
   extensions.** pi-web 0.21.0 switched `bindExtensions` from
   `mode:"rpc"` to `mode:"tui"`; extensions that gate on
   `ctx.hasUI && ctx.mode === "tui"` (e.g. pi-open-tui) then think
   they're in a real terminal and spew mount errors ("Open TUI editor
   is not mounted") on every event. Diagnose by grepping the pi-web
   store bundle for `bindExtensions` / `mode:"` and comparing against
   the previous version's bundle, and grepping the extension source for
   `mode === "tui"` / `isTuiContext`.
7. **MCP servers attach at session start** — a running session never sees a
   newly configured server; only a fresh session (after pi-web restart) does.
   To verify the whole chain (mcp.json → secret → binary → remote API) from
   inside a running session, spawn the server yourself and speak stdio
   JSON-RPC: newline-delimited `initialize` (id 1) →
   `notifications/initialized` → `tools/list` (id 2). A banner-on-stderr +
   immediate exit means a startup crash (missing env vars); read the full
   stderr, not the banner. If the server probes healthy but its tools are
   absent from the session, suspect the wiring: `readlink`
   `~/.pi/agent/extensions/*` — a directory target means pi's loader
   silently skipped the extension.
   For HTTP (streamable) servers — pi mcp.json `url` entries, e.g.
   Trilium's built-in MCP — curl POST the same `initialize` JSON-RPC to
   the endpoint with `Content-Type: application/json` and
   `Accept: application/json, text/event-stream` (streamable HTTP wants
   both). Verify in two stages: unauthenticated → expect 401 (endpoint
   up and gated); authenticated → 200. For the authed probe, inline the
   secret via command substitution directly in the curl header — a
   variable assignment holding it is what the harness redactor hits
   (see tool quirks); print only the status code. Verified 2026-12-13
   against trilium-desktop.
8. **MCP tool-registration timing for probes**: `session_start` fires before
   the first prompt, and direct-tool servers are only waited for/declared at
   the first prompt (docs/mcp.md) — a `getAllTools()` dump hooked at
   session_start shows zero MCP tools even in a healthy config (observed
   2026-12-12). Hook `before_agent_start` instead, with a ≤10 s retry loop
   for async server registration; the healthy baseline is: built-in
   `tool_search` active, direct-pinned tools active, deferred tools visible
   but inactive.

## pi-background-tasks (durable bg jobs)

- **`isAgent` is a required boolean on `bg_run`** — omit it and the call
  is rejected (`bg_run requires isAgent boolean`); `false` for
  scripts/builds/tests/servers/ordinary commands, `true` only for LLM/agent
  tasks.
- **Survival matrix**: a `surviveReload:true` job (`bg_run` with
  `isAgent:false`, or `/bg --survive-reload`) keeps its exact PID/output
  across a real **same-process `/reload`** only. Default jobs (no flag)
  are killed on reload. **Process restart (pi-web gateway restart), quit,
  hard crash, and SDK dispose are NOT survival paths** — the registry is
  in-memory and never restored from metadata, so children are killed or
  orphaned untracked. Never test durability by restarting the gateway —
  that always "fails" by design; use `/reload`.
- Jobs write durable output under `<cwd>/.pi/tasks/<session>-<...>/`
  (`.output` + `.json`); read with `bg_logs <taskId>`. These are runtime
  logs, not config — never commit them (the commit nudge's churn filter
  excludes them too).
- `bg_run` jobs default to terminal notification + automatic follow-up
  wake; user-launched `/bg` tasks are notification-only (no model wake).
- `PI_BG_FEATURES=process` is set in the pi-web unit environment
  (`home-manager/king/pi-web/default.nix`). `process` is mandatory; other
  lanes are `delegate,fusion,attested,attribution` — `attested` dropped
  2026-12-12 (never used; `bg_run_pi_attested` then registers as absent,
  ~450 tok), `delegate`/`fusion` are pi-core's
  native subagent lanes, kept trimmed to avoid duplicating the removed
  pi-subagents extension (2026-12-11).
- Authoritative detail: the extension's own README at
  `~/.pi/agent/npm/node_modules/pi-background-tasks/README.md`.

## Related: harness & MCP quirks

Tool-usage quirks (rg `-r`, jq hyphen keys, `edit`/`read`/`write` gotchas,
secret redaction, session forensics) and per-MCP-server quirks (github,
searxng, `web_url_read`) live in ai-memory gotcha pages
`gotchas/pi-harness-tool-quirks.md` and `gotchas/pi-mcp-server-quirks.md` —
search them by the literal error string when a tool misbehaves.
