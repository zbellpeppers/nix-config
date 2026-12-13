---
name: pi-tools
description: "Use when managing pi's tool catalog: where tool definitions live, exposure modes (direct/deferred/codemode/hidden), adding or removing a tool from the model's context, tiering an MCP server, removing a built-in tool, or overriding a tool's description (ai-memory bridge). Trigger signals: 'defer this tool', 'too many tools', 'tool bloat', 'exposure', 'toolExposure', 'directTools', 'PI_BG_FEATURES', 'remove builtin tool', 'tool description override', 'patch the bridge', 'tool_search not finding it', 'which tools are direct', 'token cost of my tools', 'bg_run_pi_attested', 'context bloated with tools'."
---

# pi-tools

Tool-catalog management on king: where each tool family is defined, how it
reaches the model, and the knobs that add, remove, or demote it. File layout
and the rebuild flow live in skill `pi-config`; this skill owns tool
definitions.

## Where tools live

| Family | Source of truth | Live path / mechanism |
|---|---|---|
| Built-in core (read/bash/edit/write/bg_*/tool_search/codemode…) | pi-coding-agent bundle (store) | declared by pi; remove via `-builtin:<name>` in `settings.extensions` |
| MCP servers (nix-agent, mcp-nixos, context7, searxng, opnsense, github) | `home-manager/king/pi/mcp.nix` | renders `~/.pi/agent/mcp.json` (store symlink) |
| Extension tools (bg_*, fusion_*, pi-vcc, tokenjuice…) | npm pkgs under `~/.pi/agent/npm/node_modules/` + in-repo `pi/extensions/`; enabled in `settings.extensions` (`pi/default.nix`) | loaded by pi at startup |
| ai-memory `memory_*` (~29 tools) | generated bridge: `pi/ai-memory/default.nix` runCommand (`install-hooks`) → `~/.pi/agent/extensions/ai-memory-pi.ts` | store symlink; regenerated on every ai-memory bump |

## Exposure modes

- `direct` — declared every request; token cost every turn. Reserve for the
  mandatory workflow loop.
- `deferred` — 0 tokens until the built-in `tool_search` (BM25 loader) loads
  it; pi auto-activates `tool_search` for any server with deferred tools.
- `codemode` — reachable only from codemode scripts
  (`tools.mcp__server__tool`); never declared.
- `hidden` — unreachable unless `toolExposure` exposes selected tools.
- `toolExposure` — per-tool override on a server; exact names or `*`
  patterns; exact wins, first pattern match wins.
- Extension tools carry whatever exposure their `registerTool` declares;
  pi-background-tasks exposes NO knob — its tools are gated by whole feature
  lanes in `PI_BG_FEATURES` instead.

Current tiering (2026-12-12): nix-agent `eval_config`/`diff`/`switch`
direct; github `search_issues`/`issue_read` direct; searxng direct with
suggestions/instance_info/reverse_image_search demoted to codemode;
mcp-nixos, context7, opnsense fully deferred.

## Adding / removing tools from context

1. **MCP server or single tool**: edit `exposure` / `toolExposure` in
   `pi/mcp.nix`, rebuild. `/mcp` in a session changes exposure for that
   session only — never persists there.
2. **ai-memory tools**: the `directTools` list in `pi/ai-memory/default.nix`
   (build-time `AI_MEMORY_PI_DIRECT_TOOLS`). Names removed from the list
   register as `deferred` — still reachable via tool_search, zero baseline
   tokens. The bridge is a thin MCP proxy that registers whatever the
   server's `tools/list` returns: ~29 tools ≈ 12–15k tokens before the user's
   first word, so `directTools` is the first-turn token-cost lever. Verify by
   regenerating in a scratch HOME and grepping the emitted bridge for
   `exposure`. (2026-12-12: handoff begin/list/accept moved to deferred;
   `memory_read_session_observations` deferred the same day — the
   self-review nudge mandates it as the review's first call, the
   deterministic activation path deferral usually lacks.)
3. **pi-background-tasks tools**: `PI_BG_FEATURES` in
   `home-manager/king/pi-web/default.nix` (pi-web unit env). `process` is
   mandatory; `delegate`/`fusion`/`attested`/`attribution` are optional
   lanes. Removing a lane deletes its tools from registration entirely —
   there is no deferred/codemode middle ground for them. (2026-12-12:
   `attested` removed; `bg_run_pi_attested` never used.)
4. **Built-in tools**: `-builtin:<name>` in `settings.extensions`. Don't
   remove `tool_search` unless the replacement is named `tool_search` AND
   declares `reachesTools` — pi's native deferred activation targets that
   exact name. That contract is now filled in-repo:
   `king/pi/extensions/tool-search/` (qwen3-embed ranking over the whole
   catalog; activates deferred/codemode matches AND echoes already-declared
   ones as "call directly" — the built-in can never return direct tools,
   which is why a long session could search for `mcp__nix_agent__switch`
   and get nothing). Built-in stays disabled via `-builtin:tool-search`;
   same-name registration alone is not enough (first registration per
   name wins). The earlier `semantic-tool-search` was removed 2026-12-12
   for missing both contract halves; revived same day under the native
   name with the already-declared echo.
5. **auto-recall** (per-message injector) ranks `mcp__*` tools — declared
   ones included, tagged `[… already loaded]`, never re-activated — and acts
   by band: ≥ `PI_AR_STRONG_MIN` (0.95) silently activates (rare by design,
   since auto-recall fires untargeted); > `PI_AR_MIDDLE_MIN` (0.8) lists as
   mild-relevance without activating; ≤ 0.8 is weak. Its band targets
   MCP tools — extension-registered tools (`memory_*`, `bg_*`) fall outside
   it, so `tool_search` is their only loader; any prompt that mandates a
   deferred extension tool must spell out the tool_search step.

## Overriding tool descriptions (ai-memory)

The bridge registers whatever the server's `tools/list` returns, with
upstream descriptions. Reviewed condensed overrides live in
`pi/ai-memory/ai-memory-descriptions.json` (8 keys as of 2026-12-12 — the
direct-era tools; deferred tools keep their overrides too, used when
tool_search loads them). `ai-memory-patch-bridge.py` injects them at build
time and asserts two anchor lines in the generated bridge
(`description: tool.description,` and `const DIRECT_TOOLS = new Set(`); an
ai-memory bump that moves an anchor fails the build loudly. Rewrite the
JSON to re-condense; rebuild to apply.

**MCP tools — the bridge trick does not port.** MCP descriptions arrive at
runtime from each server's `tools/list`: no generated artifact to patch, no
per-tool description knob (`mcp.json` carries a server-level `description`
only; the extension same-name-override path covers the 8 built-ins only;
`tool_call` mutates call inputs, not definitions). The working path is to
patch the server's source package in nix — `postPatch`/overlay for nixpkgs
pkgs, flake `patches` for inputs — replicating the anchor-assert pattern so
a bump fails the build instead of silently reverting. Reserve it for tools
kept `direct`; deferred ones already cost zero until loaded, and prompt
caching concentrates the definition cost on cache-miss turns. (pi 1.8.0
docs + dist, verified 2026-12-12.)

## Verification

- Bridge contents: build the extension derivation, extract its output with
  the `nix derivation show` jq recipe (ai-memory page
  `notes/king-nix-rebuild-quirks`), then grep: `DIRECT_TOOLS = new Set(...)`
  membership + `AIMEM_DESC_OVERRIDES` keys.
- Real token cost: session JSONL `usage` blocks
  (`grep -o '"usage":{[^}]*' <session>.jsonl`; sum input+cacheRead) —
  measure before/after tiering, never estimate. To size a server's direct
  cost before tiering, probe its own `tools/list` over stdio (newline-delimited
  `initialize` → `notifications/initialized` → `tools/list`, protocolVersion
  "2025-03-26"; a 2024-11-05 handshake produced no response) and sum
  description lengths (≈ total bytes / 4 tokens). FastMCP-based servers (nix-agent
  runs FastMCP 3.x) pollute **stdout** with a banner + INFO lines — filter with
  `rg '^\{'` before JSON-parsing the stream.
- `pi.getAllTools()` quirks: names are sanitized (hyphens → underscores),
  MCP servers register asynchronously (≤10 s retry), deliberately-disabled
  built-ins still appear.
- After rebuild: new sessions pick up the change (MCP servers attach at
  session start); `/mcp` shows effective exposure per tool.

## Pitfalls

- A server whose tools are the mandatory workflow loop must NOT sit fully
  deferred — it forces tool_search friction on every use (user correction,
  2026-12-12). Pin the loop's tools `direct`; demote only genuinely
  marginal tools.
- `mcp.nix` entry `env` REPLACES the inherited env per key — PATH must be
  the full value (see the nix-agent entry comment).
- Never edit live `~/.pi/agent/mcp.json` except the emergency hot-patch
  (skill `pi-config` rule 1) and mirror the edit into `pi/mcp.nix`.
- `AI_MEMORY_PI_DIRECT_TOOLS` is build-time: editing it without a rebuild
  changes nothing live.