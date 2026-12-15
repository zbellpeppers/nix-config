---
name: pi-mcp
description: "Use when managing pi's MCP server fleet or tool catalog: adding/editing MCP servers (declarations, secrets, packaging), per-project .pi/mcp.json overrides, probing servers, exposure modes (direct/deferred/codemode/hidden), adding or removing tools from context, tool-description overrides. Trigger signals: 'add an MCP server', 'edit mcp.json', 'MCP server broken', 'MCP server not showing', 'new MCP tool', 'project MCP override', '.pi/mcp.json', 'per-project exposure', 'ModuleNotFoundError MCP server', 'FastMCP banner on stdout', 'hot-patch mcp.json', 'MCP secret', 'wrap an MCP package in nix', 'defer this tool', 'too many tools', 'tool bloat', 'exposure', 'toolExposure', 'directTools', 'PI_BG_FEATURES', 'remove builtin tool', 'tool description override', 'tool_search not finding it', 'which tools are direct', 'token cost of my tools', 'context bloated with tools'."
---

# pi-mcp

Tool-catalog + MCP-fleet management on king: where each tool family is
defined, how it reaches the model, and how to add, demote, edit, or probe
it. File layout + rebuild flow: skill `pi-config`. Current tiering/state is
changeable — read the live files (jq `~/.pi/agent/mcp.json` + project
`.pi/mcp.json`), never a documented snapshot.

## Where tools live

| Family | Source of truth | Live path / mechanism |
|---|---|---|
| Built-in core (read/bash/edit/write/bg_*/tool_search/codemode…) | pi-coding-agent bundle (store) | declared by pi; remove via `-builtin:<name>` in `settings.extensions` |
| MCP servers (nix-agent, mcp-nixos, context7, searxng, opnsense, github, …) | `home-manager/king/pi/mcp/default.nix` | renders `~/.pi/agent/mcp.json` (store symlink) + per-project `.pi/mcp.json` overrides — see MCP fleet |
| Extension tools (bg_*, fusion_*, pi-vcc, rtk…) | npm pkgs under `~/.pi/agent/npm/node_modules/` + in-repo `pi/extensions/`; enabled in `settings.extensions` (`pi/default.nix`) | loaded by pi at startup |
| ai-memory `memory_*` (~29 tools) | generated bridge: `pi/ai-memory/default.nix` runCommand (`install-hooks`) → `~/.pi/agent/extensions/ai-memory-pi.ts` | store symlink; regenerated on every ai-memory bump |

## MCP fleet

### Where it lives

- `pi/mcp/default.nix` renders `~/.pi/agent/mcp.json` (every server +
  default exposure) and the per-project overrides.
- Per-project: `mcp/mcp-nix-config.nix`, `mcp/mcp-college.nix` → `~/nix-config/.pi/mcp.json`,
  `~/College/.pi/mcp.json` (HM store symlinks; `.pi/` is gitignored in
  nix-config, College is not a repo). Project entries override
  `enabled`/`exposure`/`toolExposure` ONLY — command/env inherit from the
  same-named user-level server. Pi reads them after project trust.
- Live `~/.pi/agent/mcp.json` is read-only. To inspect a rendered file
  WITHOUT building it (`nix build`/`nix-store --realise` refuse a writeText
  out-path — "no substituter"; `--query --deriver` fails on an invalid
  path): eval the source attrset directly —
  `nix eval --impure --expr 'builtins.toJSON { mcpServers = import ./<project>.nix; }'`.

### Adding / editing a server

1. Edit the `builtins.toJSON { mcpServers = ... }` block in
   `pi/mcp/default.nix`. `lib.getExe` for commands.
2. Secrets: `!cat /run/agenix/<name>` (pi resolves `!…` via shell).
   Multi-value secret: ONE ragenix file with `export VAR=…` lines;
   `!grep VAR /run/agenix/<secret> | cut -d= -f2` is format-agnostic.
   Never print values.
3. Not in nixpkgs: package as `modules/<name>/` + `pkgs.python3Packages.callPackage`
   (Python; precedents `modules/arxiv-mcp-server`, `modules/kitsune-mcp`) or
   `pkgs.callPackage` (`modules/anki-mcp-server`). Stopgap: `uv tool install`
   + absolute `/home/zachary/.local/bin/<exe>` — pi's spawn PATH lacks
   `~/.local/bin`, and such binaries vanish silently: when a server is
   "broken", `ls` its command path first; `uv tool list` empty = cleanup
   wiped it (reinstall; nothing to rebuild).
4. Packaging gotcha: nix python wrappers inject deps **in-process**
   (`site.addsitedir` in the `.-wrapped` script); a server spawning children
   via `sys.executable -m <pkg>` (kitsune) hits
   `ModuleNotFoundError: No module named '<pkg>'` in the children. Fix:
   `postFixup` exporting the site-packages closure as `PYTHONPATH` from the
   entrypoint wrappers (worked example: `modules/kitsune-mcp/default.nix`).
5. Rebuild (`./rebuild.nu` human / nix-agent agent). MCP servers attach at
   session start — a running session never sees a newly configured server.

### Emergency hot-patch (pre-rebuild)

Only when an MCP URL/env fix must land before `./rebuild.nu`: edit
`~/.pi/agent/mcp.json` in place (`jq '…' … > /tmp/x && mv /tmp/x …` — the
mv replaces the store symlink); next pi start / pi-web restart picks it up.
HM overwrites it at the next rebuild — mirror the edit into
`pi/mcp/default.nix` immediately (pi-config rule 1).

### Probing (from inside a running session)

- **stdio**: spawn the server, newline-delimited JSON-RPC: `initialize`
  (id 1, protocolVersion `"2025-03-26"` — 2024-11-05 got no response) →
  `notifications/initialized` → `tools/list` (id 2). FastMCP servers
  (nix-agent: FastMCP 3.x) pollute **stdout** with banner + INFO — filter
  `rg '^\{'` before parsing. Banner-on-stderr + immediate exit = startup
  crash (missing env): read the full stderr.
- **HTTP (streamable)** (e.g. Trilium :37840/mcp): curl POST `initialize`
  with `Content-Type: application/json` AND
  `Accept: application/json, text/event-stream`. Unauth → expect 401 (up +
  gated); authed → 200. Inline the secret via command substitution in the
  header (harness redactor hits variable assignments); print status only.
- **Sizing a server's direct token cost**: sum `tools/list` description
  lengths (≈ bytes / 4).
- **Registration timing**: direct-tool servers are declared at the first
  prompt — a `getAllTools()` dump at `session_start` shows zero MCP tools
  even when healthy. Hook `before_agent_start` with a ≤10 s retry; healthy
  baseline: `tool_search` active, direct tools active, deferred visible.

### Description overrides

- **ai-memory bridge**: registers whatever `tools/list` returns, upstream
  descriptions. Condensed overrides in `pi/ai-memory/ai-memory-descriptions.json`
  (8 keys); `ai-memory-patch-bridge.py` injects them at build time and
  asserts two anchor lines — a bump that moves an anchor fails the build
  loudly. Rewrite JSON to re-condense; rebuild to apply.
- **MCP servers — the bridge trick does not port**: descriptions arrive at
  runtime; no artifact to patch, no per-tool knob (`mcp.json` has a
  server-level `description` only; extension same-name-override covers the
  8 built-ins; `tool_call` mutates inputs, not definitions). Working path:
  patch the server's source package in nix (`postPatch`/overlay, flake
  `patches`), anchor-asserted. Reserve for `direct` tools.

## Exposure

- `direct` — declared every request; token cost every turn. Reserve for the
  mandatory workflow loop.
- `deferred` — 0 tokens until `tool_search` loads it; pi auto-activates
  `tool_search` for any server with deferred tools.
- `codemode` — reachable only from codemode scripts; never declared.
- `hidden` — unreachable unless `toolExposure` exposes selected tools.
- `toolExposure` — per-tool override; exact names or `*` patterns; exact
  wins, first match wins.
- Extension tools carry their `registerTool` exposure; pi-background-tasks
  has NO knob — whole feature lanes in `PI_BG_FEATURES` (`process`
  mandatory; `delegate`/`fusion` optional; `attested` removed 2026-12-12).
- **A server whose tools are the mandatory workflow loop must NOT sit fully
  deferred** — it forces tool_search friction on every use (user
  correction). Pin the loop's tools `direct`; demote only marginal tools.
- In-session `/mcp` exposure changes never persist.

## Adding / removing tools from context

1. **MCP server/tool**: `exposure`/`toolExposure` in `pi/mcp/default.nix`
   (user level) or `pi/mcp/<project>.nix` (per project), rebuild.
2. **ai-memory**: the `directTools` list in `pi/ai-memory/default.nix`
   (build-time `AI_MEMORY_PI_DIRECT_TOOLS`); names removed register as
   `deferred`. ~29 tools ≈ 12–15k tokens before the first word — the
   lever. Verify: regenerate in a scratch HOME, grep the bridge for
   `exposure`. Editing it without a rebuild changes nothing live.
3. **pi-background-tasks**: `PI_BG_FEATURES` in
   `home-manager/king/pi-web/default.nix` (pi-web unit env). Removing a
   lane deletes its tools from registration entirely.
4. **Built-ins**: `-builtin:<name>` in `settings.extensions`. Don't remove
   `tool_search` unless the replacement is named `tool_search` AND declares
   `reachesTools` — pi's native deferred activation targets that exact
   name. Filled in-repo: `king/pi/extensions/tool-search/` (qwen3-embed
   ranking; activates deferred/codemode matches AND echoes already-declared
   ones). Built-in stays disabled via `-builtin:tool-search`; first
   registration per name wins.
5. **auto-recall** ranks `mcp__*` tools per message and acts by band:
   ≥ `PI_AR_STRONG_MIN` silently activates; ≥ `PI_AR_MIDDLE_MIN`
   lists without activating; below MIDDLE_MIN is not listed at all
   (bands are bench-derived — skill `pi-auto-recall`,
   `extensions/auto-recall/bench/README.md`).
   Extension tools (`memory_*`, `bg_*`)
   fall outside it — `tool_search` is their only loader; prompts that
   mandate a deferred extension tool must spell out the tool_search step.

## Verification

- Bridge contents: build the derivation, extract via the `nix derivation
  show` jq recipe (ai-memory `notes/king-nix-rebuild-quirks`), grep
  `DIRECT_TOOLS = new Set(...)` + `AIMEM_DESC_OVERRIDES` keys.
- Real token cost: session JSONL `usage` blocks
  (`grep -o '"usage":{[^}]*' <session>.jsonl`; sum input+cacheRead) —
  measure before/after, never estimate.
- `pi.getAllTools()` quirks: names sanitized (hyphens → underscores), MCP
  registers async (≤10 s retry), disabled built-ins still appear.
- After rebuild: new sessions pick up changes; `/mcp` shows effective
  exposure per tool.

## Pitfalls

- A `pi/mcp/default.nix` entry's `env` REPLACES the inherited env per key —
  `PATH` must be the full value (`/run/wrappers/bin:/run/current-system/sw/bin`
  for nix-agent; see the entry comment).
- Never edit live `~/.pi/agent/mcp.json` except the hot-patch above.
- Project-override keys must match the user-level server key EXACTLY
  (hyphens included — `mcp-nixos`, not `mcp_nixos`; server keys are not
  sanitized the way tool names are). A mismatch is silently ignored —
  verify by jq-ing the rendered project `mcp.json`.
- Server probes healthy but tools absent from the session → check wiring:
  `readlink ~/.pi/agent/extensions/*` — a directory target means pi's
  loader silently skipped the extension.
- Per-server runtime quirks (github, searxng, `web_url_read`) and harness
  quirks: ai-memory `gotchas/pi-mcp-server-quirks.md` +
  `gotchas/pi-harness-tool-quirks.md` — search by literal error string.
- Dated tiering/experiment history: ai-memory `notes/pi-tool-catalog-history.md`.