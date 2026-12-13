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

## Authoring local (in-repo) extensions

- **pi-web recreates extension instances per run** — module-level
  in-memory state (Maps/Sets on the extension closure) does NOT survive
  between settles/turns; an anti-spam guard built that way silently
  resets and can cause feedback loops (a nudge → reply → nudge chain).
  Make guard state durable by writing it into the session branch itself
  (e.g. embed a marker/hash in the emitted `custom_message` entries and
  scan the branch backwards to recover it).
- **Completion/trigger lookback scans must be bounded by the last
  triggered action**: only count assistant messages newer than the last
  nudge/action, or the reply-to-that-action re-matches the trigger.
- **Exclude a gate's own continuation region from every other gate**:
  turns between a nudge's marker entry and the next user message are
  that gate's output — another gate counting them (interval counts,
  completion scans) lets a nudge's own reply advance or trigger it.
  Bound the region by the marker's `customType` (verified in the
  self-review/commit fold, 2026-12-12). And when two extensions must
  interpret each other's branch markers, prefer folding them into one
  extension: a shared internal constant beats a cross-file contract
  that breaks silently on rename.
- A turn often ends on a **tool-call-only assistant message** (no text) —
  completion phrasing sits in the message before it; skip empty-text
  messages when scanning.
- **Verifying TS extensions**: `node --check` fails on `.ts` (`import
  type` syntax) — don't use it. Test behavior with a throwaway node
  harness that imports the extension file directly (node ≥24 strips
  types — but the scratch copy must keep the `.ts` extension; an `.mjs`
  copy is parsed as plain JS and dies on `import type`) and feeds it a
  mocked ExtensionAPI + synthetic branch events;
  plus `pi -e <path> --list-models` (below) and the eval smoke test.
  Harness gotchas (verified 2026-12-12, tool-search tuning): ESM resolves
  imports relative to the *importing file*, so a harness in /tmp importing
  the repo extension fails on the extension's own deps (`typebox`) — copy
  the extension into the scratch dir and symlink its npm deps from pi's
  bundled tree (`/nix/store/…-pi-coding-agent-*/lib/node_modules/pi-monorepo/node_modules/`)
  into `<scratch>/node_modules/`. A live `pi -p -e <repo file>` smoke test
  **fails for extensions replacing an already-configured same-name tool**:
  the deployed store copy loads alongside and pi rejects the duplicate
  (`Tool "tool_search" conflicts with <repo path>`) — rebuild first, then
  probe headlessly. And `pi -p --no-extensions -e <file>` does NOT surface
  a `model-only`/`defaultActive:false` extension tool to the model (no MCP
  catalog → nothing promotes it) — the mock harness + post-rebuild `pi -p`
  run is the verification path for such tools. The nix
  build does **not** type-check in-repo extensions (no tsconfig anywhere under
  `pi/`) — a demo run is the real load test; for static checking use
  `nix shell nixpkgs#typescript --command tsc --noEmit --skipLibCheck --module
  esnext --moduleResolution bundler --target es2022 --strict --types node <file>`.
  A print-mode probe (`pi -p '…' -e <debug.ts>`) **also loads every
  extension configured in settings.json** — side-effectful ones fire against
  the probe session itself (observed: a probe run loaded the deployed
  unconditional reaper and prematurely finalized the still-live probe
  session); isolate with a scratch `PI_CODING_AGENT_DIR` when side effects
  matter. Path note: `pi` is a home-manager user package — absolute path
  `/etc/profiles/per-user/zachary/bin/pi`; `/run/current-system/sw/bin/`
  carries system packages only (`ai-memory` is there, `pi` is not).
- **Probing an unverified extension-API seam before building on it**: scratch
  agent dir with `PI_CODING_AGENT_DIR=<dir>/agent`, symlink `auth.json` from
  `~/.pi/agent/`, copy `models.json`/`models-store.json` (chmod u+w before
  jq-editing), then drive it: `pi --extension <probe.ts> -p '<exact task
  sequence>'`. Verified live for the deferred-MCP activation probe below.
  For npm extensions under test: `PI_CODING_AGENT_DIR=<dir> pi install
  npm:<pkg>` installs into the scratch dir only (verified); md5 the live
  `settings.json` before/after as an integrity guard; pre-declare in
  `extensions` any entry the extension would auto-write on first start
  (pi-mcp-adapter adds `-builtin:mcp` otherwise — it leaves an existing
  entry alone), keeping the nix-managed file authoritative.
- **Pre-install screening of a candidate npm extension (zero install)**:
  `npm pack <pkg>@<ver>` in /tmp downloads the tarball and runs NO scripts —
  extract and read the README + `package.json` (`pi.extensions` entry,
  `dependencies`, `scripts.postinstall`, `bin`) and grep the bundle for
  config-write paths and native deps before deciding to install at all. If
  you then boot the candidate's server bundle directly, isolate it with a
  fake HOME (`HOME`/`XDG_CONFIG_HOME`/`XDG_DATA_HOME`/`CLAUDE_CONFIG_DIR` →
  scratch dir) so its state files (session DBs, config caches) can't reach
  `~/.pi`/`~/.claude`; the stdio `tools/list` recipe (Activation &
  verification item 7) then yields the exact tool-schema overhead (sum
  name+description+schema chars ÷ 4 ≈ tokens). Handshake version is
  server-dependent — item 7's 2025-03-26 was silent on a FastMCP server,
  while pi-context-mode accepted 2024-11-05; try both if one is quiet.
  Verified 2026-12-12 against pi-context-mode 1.0.170.
- **Verifying bash-tool hooks (rewrite/compaction extensions)**: the session
  jsonl records the command the model *issued* — an extension's `tool_call`
  hook that mutates `event.input.command` runs *after* that record, so the
  transcript shows the native command even when a rewritten form executed.
  Detect rewriting from the **result format**, not the recorded command
  (compare tool_result text against the native tool's known output — e.g.
  rtk `git status` → `* main…origin/main / clean — nothing to commit` vs
  native `On branch main…`). And **probe bash-hook extensions single-process**:
  running N `pi -p` variants in parallel starved rtk's version-check
  (1s/5s timeouts) → the `guardWhenRtkMissing` runtime guard skipped all
  command handling → `mode:"rewrite"` looked inert until a clean solo run
  showed it firing. Parallel A/B probes can mask load-sensitive guards;
  confirm any "the extension didn't fire" verdict with an isolated run.
- Wrap the handler in try/catch and return silently — a broken gate must
  never disturb the session.
- **`session_start` event payload**: `event.reason` is
  `"startup"|"reload"|"new"|"resume"|"fork"`; `event.previousSessionFile`
  is present for new/resume/fork; current session via
  `ctx.sessionManager.getSessionId()/getSessionFile()` (docs/extensions.md).
  Gate cleanup logic on `reason` so reloads don't double-fire.
- **Siblings travel with directory interpolation**: wire the extension as
  `"${./dir}/index.ts"` (interpolate the *directory*, not the file) so the
  store copy carries sibling data files (e.g. `soul.md`) beside `index.ts`;
  resolve them at runtime with `dirname(fileURLToPath(import.meta.url))` —
  verified under pi's jiti loader (`import.meta.url` and `__dirname` both
  resolve to the extension's real source path; quick probe: an extension
  that writes both to a /tmp file, loaded with `pi -e <file>`).
- **Prompt injection via `before_agent_start`: mutate
  `event.systemPromptOptions.sections.<name>`** — pi diffs sections and
  patches only the changed ones (cache-friendly). Returning `systemPrompt`
  or setting `forceSystemPrompt` replaces the whole prompt for the run (a
  provider cache miss); prefer `sections` unless you truly need a forced
  prompt.
- **ai-memory bridge tool exposure = first-turn token cost.** The generated
  `ai-memory-pi.ts` is a thin MCP proxy: it registers whatever the server's
  `tools/list` returns — ~29 tools ≈ 12–15k tokens before the user's first
  word. To keep only a few direct, pass `AI_MEMORY_PI_DIRECT_TOOLS='[...]'
  (JSON array) as a build-time env to the `install-hooks` runCommand
  (current: `directTools` in `pi/ai-memory/default.nix`); the generator bakes
  `exposure: "direct"/"deferred"` into the bridge, whose `tool_search`
  references (prompt guideline + self-enable `setActiveTools`) work as
  generated against the built-in `tool_search` loader (re-enabled
  2026-12-12 — the patcher no longer retargets them; see Deferred-tool
  mechanics).
  Verify by regenerating in a scratch HOME and grepping the
  emitted bridge for `exposure`. Tool descriptions come from the server's
  `tools/list` at runtime; reviewed condensed overrides for the direct tools
  live in `pi/ai-memory/ai-memory-descriptions.json` and are injected into the bridge
  at build time by `pi/ai-memory/ai-memory-patch-bridge.py` (asserts on both
  anchor lines — an ai-memory bump that moves one fails the build
  loudly). Edit
  the JSON to re-condense; rebuild to apply. New-session stale-session
  cleanup is the in-repo `ai-memory-reaper` extension (newest prior session
  finalized on `session_start` only after 10 min transcript silence — quiet-gate
  so opening a new tab can't close a live pi-web tab's session; older ones
  past 1h silence). It must
  authenticate itself: pi-web's process env carries no
  `AI_MEMORY_AUTH_TOKEN`, so an extension shelling out to the `ai-memory`
  CLI without exporting the root token eats a **silent 401** that looks
  exactly like "the extension never fired" — the reaper reads the root
  token from `/run/agenix/ai_memory_env` and passes `--all-owners` + the
  exact `--session-id` (owner-filter interaction: skill `ai-memory`).
  Debugging a deployed-but-not-firing extension: diff the repo eval
  (`.#nixosConfigurations.king.config.home-manager.users.zachary.`
  `programs.pi-coding-agent.settings.extensions`) against the deployed
  `settings.json`, inspect the host process env (`tr '\0' '\n' <
  /proc/<pid>/environ`), then reproduce the child CLI call by hand.
  **Silent no-ops leave no server-side trace — log silence ≠ didn't fire**:
  every ai-memory CLI invocation writes a microsecond-stamped
  `ai-memory starting …` line to
  `~/.local/share/ai-memory/logs/ai-memory.log.<YYYY-MM-DD>`, so an
  extension's fan-out `execFile` shows up as a burst of N spawns within a
  few ms; attribute a burst by matching the count against expected targets
  (observed: 13 = 12 stale >1h + entries[0]). To debug a
  `session_start`-gated extension, replicate its decision logic in a debug
  extension that logs each decision point (reason, session file, entry
  count, token presence — never the token value) to /tmp and run it in
  print mode (side-effect caveat below).
- **Deferred-tool mechanics**: deferred/codemode tools cost 0 tokens until a
  loader declares them. The built-in BM25 `tool_search` **is** the loader —
  built-in extensions load by default, and `-builtin:<name>` in
  `settings.extensions` removes one (docs/settings.md). Pi activates
  `tool_search` automatically for any server with `deferred` exposure
  (docs/mcp.md); an extension registering a *replacement* tool is only
  auto-activated for MCP servers when it declares `reachesTools`
  (docs/mcp.md). That is why the in-repo `semantic-tool-search` extension
  (tool name `semantic_tool_search`, no `reachesTools`) was **removed
  2026-12-12**: pi's native deferred activation targets a tool named
  `tool_search`, so the replacement never auto-activated — tool discovery
  leaned entirely on auto-recall + the model calling the loader by hand.
  Don't disable the built-in loader unless the replacement is named
  `tool_search` and declares `reachesTools`. `auto-recall` (per-message
  injector on the `before_agent_start` hook — fires on every user run with
  `event.prompt`, can inject a session message and call `setActiveTools`
  inline; memory side = `memory_query` retrieval only (no `answer:true` —
  the server's synthesis prompt is hardcoded to ANSWER the query, injecting
  a reply to the user instead of a memory briefing, and `[query_answer]`
  exposes no prompt knob) + our own radiance chat call with a summarize-only
  prompt; model replies `INSUFFICIENT` → inject nothing; a failed summary
  call falls back to the durable-first snippet list) remains the
  per-message preflight + silent-activation layer. **Verified live (Dec
  2026)** — deferred MCP tools are registered and visible via
  `pi.getAllTools()` (just undeclared to the model), and
  `pi.setActiveTools(["mcp__server__tool"])` activates them: the model calls
  the tool next turn, activation is recorded in the session (sticky).
  getAllTools quirks: (1) names are sanitized — hyphens → underscores
  (`mcp-nixos` → `mcp__mcp_nixos__nix`); read exact names from
  `getAllTools()`, never construct them; (2) MCP servers register
  asynchronously — wait/retry loop (≤10 s) before first use; (3)
  `getAllTools()` includes deliberately-disabled built-ins (`edit`, `grep`,
  `codemode`). Prompt-level nudges ("use tool_search when…", even via
  AGENTS.md) don't reliably force a search: pi lists every deferred/codemode
  server in the system prompt (docs/mcp.md), so a smart model answers
  meta-questions ("do you have a tool for X?") from the catalog at zero cost
  — force routing with the per-message injector, and test with task-phrased
  queries ("look up what my live config says about earlyoom"), not
  tool-presence questions. **Validating discovery**: aim at a *fully
  deferred* server (`mcp-nixos`) — servers whose main tools are `direct`
  never exercise it (`searxng`'s `web_search`/`web_url_read` are direct;
  only `search_suggestions`/`instance_info`/`reverse_image_search` are
  codemode). Observables: pi activates `tool_search` itself for deferred
  servers (docs/mcp.md), and auto-recall scores each turn against inactive
  `mcp__*` tools — at ≥ `ACTIVATE_MIN` (0.45, `PI_AR_ACTIVATE_MIN`) it
  silently `setActiveTools()` (the agent calls the tool directly with **no
  loader call**), below which it injects `[call tool_search to activate]`
  (the loader band; raise `PI_AR_ACTIVATE_MIN` to isolate the loader).
  Verify from the session jsonl (tool calls keyed `"name":"<tool>"`): grep
  `tool_search` / `mcp__<server>__*` plus the `[activated]` / `[call
  tool_search to activate]` markers. Full tool-catalog reference (where each
  tool family is defined, per-family add/remove knobs, description
  overrides): skill `pi-tools`.
- **Exposure tiering — a server whose tools are the mandatory workflow loop
  must NOT sit fully deferred** (user correction, 2026-12-12, nix-agent): a
  fully-deferred server forces `tool_search` activation on every use, which
  is the friction the tiering exists to remove. Pin the high-frequency core tools `"direct"` via
  `toolExposure` (the github precedent in `pi/mcp.nix`; searxng's codemode
  demotions are for genuinely marginal tools only — never demote a core-loop
  tool to codemode as the fix). Current state: nix-agent `eval_config`/`diff`/
  `switch` direct (the mandatory eval→diff→switch loop); `check`/`build`/
  `generations`/`locate_option` deferred (episodic; auto-recall activates them
  on relevance). Measure the per-turn token cost before tiering: probe the
  server's own `tools/list` over stdio (recipe in "Activation & verification"
  item 7 — newline-delimited initialize → notifications/initialized →
  tools/list, `protocolVersion` "2025-03-26" verified; a 2024-11-05 handshake
  produced no response) and sum description lengths (direct cost ≈ total
  bytes / ~4 tokens). FastMCP-based servers (nix-agent runs FastMCP 3.x)
  pollute **stdout** with a banner + INFO log lines — filter with `rg '^\{'`
  before JSON-parsing the stream.
- **home.file `.source` on a runCommand `$out` links the *directory*.** A
  `runCommand` that `cp`s the file into `$out` yields a directory output;
  home-manager then symlinks that whole directory to the target path.
  pi's extension loader only picks up `extensions/*.ts` **files**,
  `*/index.ts`, or manifest subdirs — a directory sitting at
  `~/.pi/agent/extensions/ai-memory-pi.ts` is silently ignored: the
  extension never loads, its MCP tools never register, and the only trace
  is a "MCP tool discovery failed" line in the session log. Fix: point
  `.source` at the file inside `$out` (`"${ext}/ai-memory-pi.ts"`).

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

## Tool quirks

- **`rg -r` consumes the NEXT argument as its replacement string**: `rg -rn 'pat'` parses as `--replace n` and silently rewrites every match to `n` in the output (e.g. `run_dream_pass` renders as `ln`) — corrupted greps mislead schema/source reading. The corruption gets **misattributed to the source**: `rg -rln 'batched'` rendered `max-num-batched-tokens` as `max-num-ln-tokens` and a session concluded "the mirror garbles strings" (Dec 2026) — check your rg flags before blaming a mirror/checkout. For line numbers use `rg -n`, for filenames `rg -l`; `-r` is only for deliberate `--replace <text>`.
- **Quote patterns; bracket hyphenated jq keys**: a double-quoted `rg`/grep pattern passes through bash — backticks inside it (markdown lines like INDEX.md entries are full of them) execute as command substitution and fail the whole command (`—: command not found`); single-quote patterns. jq attrpaths with hyphens need bracket notation — `.nodes.nix-index-database` parses as `.nodes.nix - index - database` (error `index/0 is not defined`); use `.nodes["nix-index-database"]` (flake.lock input names are hyphenated everywhere).
- **Very large `write` tool calls can be truncated by the output token limit** —
  the harness rejects them ("arguments may be truncated; re-issue with complete
  arguments"). Write big generated files as several smaller fragments and
  concatenate/assemble with a script, instead of one huge `write`.
- **`edit` exact-match retries on long blocks**: re-read the region fresh
  first — an earlier read in a long session may not match what's on disk now
  (observed: a flake.nix read earlier in-session contained lines no longer
  present). A multi-edit call is **atomic**: one block that fails rejects the
  whole call — the error names only the failing index, and the matching
  sibling blocks are NOT applied (verify file state before re-running).
  Mismatches can also occur on blocks whose exact bytes `grep`/`cat -A`
  confirm are on disk — opaque; don't debug it, treat it as the
  scripted-replacement trigger at once. If bytes still mismatch (long
  comment blocks, non-ASCII encoding drift), switch to line-based scripted
  replacement (`sed -i '<start>,<end>d'` / python), then verify with
  `nix-instantiate --parse` — an off-by-one range silently leaves a dangling
  line.
- **The `read` tool's rendering re-wraps long lines — it is not the file's
  bytes**: an `edit` anchor copied from `read` output can fail exact match
  even when the file is unchanged (observed Dec 2026: a comment line rendered
  split one word earlier than on disk — the trailing word moved to the next
  line — and the multi-edit batch was atomically rejected on that block).
  This is the concrete cause behind the "grep/cat -A confirm the bytes but
  edit rejects" mismatches above on long comment blocks. Source every
  `oldText` anchor from raw bash output (`sed -n '<start>,<end>p'` /
  `cat -A`), never from `read` rendering.
- **Check store paths by their exact names, never a guessed shape**:
  file-interpolated extension entries are single store *files* named
  `<hash>-index.ts` (verbatim in `settings.json`); testing the directory
  form `/nix/store/<hash>` reports false MISSING and can send you chasing a
  phantom "paths were GC'd" (observed Dec 2026 — six extensions
  misjudged gone, all present). Verify each entry exactly as spelled in
  `~/.pi/agent/settings.json` or the eval'd attr.
- **The harness redactor mangles tool args that look like secret
  extraction**: `TOK=$(cat …/auth-token)` and a sed pattern against
  `AI_MEMORY_AUTH_TOKEN=` both reached the executed/written command as
  `***` / `[pattern ok]`, producing baffling `syntax error near
  unexpected token ')'`. Extract secrets in scripts with
  `grep '^VAR=' <file> | cut -d= -f2-`, and `grep -n`/`head` a written
  secret-handling script before running it — a syntax error right after
  `export VAR=` is redaction, not quoting.
- **Per-model `maxTokens` defaults to 16384** (`models` entries in
  `pi/default.nix` need it explicitly; `contextWindow` alone doesn't raise it).
  A reply that exceeds it dies with max-output truncation — an agent that
  "died before making any changes" with no other error is a truncation
  victim; raise `maxTokens` on the model (the qwen entry sets
  262144 since the fleet carries two full sessions) and/or instruct the agent
  to keep messages short.
- **The session JSONL records the real per-turn API `usage`** (`input`,
  `output`, `cacheRead`, `cacheWrite`, `reasoning`, `totalTokens` per
  assistant message) — grep/parse it to measure context size instead of
  estimating from char counts (`grep -o '"usage":{[^}]*' <session>.jsonl`).
  cacheRead arrives in cache-block units (multiples of 16384 observed), so
  sum input+cacheRead for the effective context of a turn. Verified Dec 2026
  against the user's "just under 30k" first-turn figure.
- **Session forensics**: child/subagent transcripts nest under the parent's
  tree — a parent transcript `sessions/<proj>/<stamp>_<parent-id>.jsonl`
  has a same-named *directory* holding `<runId>/run-0/*.jsonl` children;
  a parent's hand-run CLI calls (e.g. a self-finalize test) are visible
  only in the parent's own transcript. Transcript timestamps are
  zero-padded ISO UTC — compare/sort them as strings or convert in a
  batch; per-line `date -d` via awk getline produced uniformly bogus
  ~57000 s gaps on a continuous transcript — sanity-check any gap
  computation against a known-continuous file before trusting it.
  Greps of session jsonl through the bash tool can come back
  **tokenjuice-compacted** (char elisions + `[tokenjuice compacted bash
  output (raw artifact: tj_…)]` marker) — fine for counts, lossy for
  evidence; when a forensic pass must quote exact lines, extract with a
  python/json parse into a /tmp file and read that (verified Dec 2026).
- **Chat-template/control tokens are radioactive in agent output**: reading or
  emitting files containing model special tokens (`<|...|>`) or plain-text think
  markers can kill a pi turn silently (assistant text stops mid-task, no error).
  When a turn dies repeatedly with no error, suspect such strings in recent tool
  output or the assistant's own text; switch to masked copies + scripted token
  injection (procedure: skill `radiance-fleet`).
- **pi-hang-guard's idle watchdog only judges non-self-timed commands**: a
  command that bounds itself (`timeout 110 sleep 110`) is classified
  SELF_TIMED and measured against the much longer runtime threshold — it
  never trips the 90 s idle-silence warning (defaults with no config file:
  observe mode, warn 90 s / critical 150 s). To test the watchdog, run a
  plain `sleep 100` and let it pass the threshold. Proof it fired is a
  `"customType":"pi-hang-guard"` custom message in the session jsonl — an
  extension name merely appearing in the transcript is not evidence it
  loaded or fired. pi-break's `/break` SIGKILLs the in-flight call
  (exit 137, "Broken by /break"); the turn continues.

### Configured MCP servers

- **`mcp__github__search_issues` doubles the repo when given both
  `owner` + `repo`** (`repo:owner/repo/owner/repo` → 422 "resources do not
  exist"). Pass `repo` only, or put `repo:owner/name` in the query alone.
- **github-mcp-server requires an explicit `method` argument on every
  tool call** (e.g. `mcp__github__issue_read` with `method: "get"`);
  omitting it fails with `Validation failed … method: missing`.
- **`mcp__github__search_code` can return empty results for code that
  exists** (unauthenticated code-search limits) — don't conclude "not
  there" from `total_count: 0`; fetch the file raw (GitHub contents API
  via searxng `web_url_read`, or a shallow clone) and grep locally —
  faster than paginating the search API anyway.
- **`ask_user_question` wants `questions` as a real array of objects** — a
  JSON-serialized *string* fails validation ("expected object, got
  string"). Same rule for any tool argument: don't double-serialize nested
  JSON.
- **searxng's duckduckgo engine is routinely CAPTCHA-blocked** — results
  carry a "Some search engines were unavailable: duckduckgo (CAPTCHA)"
  banner (brave can fail with an HTTP error or "Suspended: too many
  requests" when queries fire back-to-back); treat rankings as partial.
  An empty/degraded result is not absence — retry with a reworded query
  before concluding anything (a Dec 2026 research session found its
  target product only after the first pass came back degraded). Ambiguous single terms pull noise
  (e.g. "cosmic" → Hubble / Cosmic Cube / parallel-computing PDFs) — add
  qualifying words to the query.
- **`web_url_read` on JS-rendered docs sites returns
  only the site nav** — no article body, no error. Fetch the project's raw
  markdown from its GitHub repo instead
  (`raw.githubusercontent.com/<org>/<repo>/main/docs/...`). For an
  *installed* desktop app instead of repo docs, grep its bundle directly:
  `rg -a` reads Electron `app.asar` (JS is stored uncompressed). Find the
  store path with `fd -H -t d '<pkg>' /nix/store`; the bundle usually
  sits at `share/<pkg>/resources/app.asar`. Verified 2026-12-13:
  confirmed trilium-desktop's built-in MCP rides the default web port
  (37840) and that `/mcp` joins the token-auth group
  `["/mcp","/api/clipper","/etapi"]` — the docs site returned only nav.
