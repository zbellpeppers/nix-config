---
name: pi-mcp
description: "Use when adding, editing, removing, or debugging the pi MCP server fleet on king: server declarations, secrets, packaging, per-project overrides, and server probes. Trigger signals: 'add an MCP server', 'edit mcp.json', 'MCP server broken', 'MCP server not showing', 'new MCP tool', 'project MCP override', '.pi/mcp.json', 'per-project exposure', 'ModuleNotFoundError MCP server', 'FastMCP banner on stdout', 'hot-patch mcp.json', 'uv tool install MCP', 'MCP secret', 'wrap an MCP package in nix'."
---

# pi-mcp

The MCP server fleet on king: where servers are declared, how to edit/add
them, per-project exposure overrides, and how to probe a server without a
session. File layout + rebuild flow: skill `pi-config`. Exposure/tiering
strategy (direct/deferred/codemode, which tools to pin): skill `pi-tools`.

## When to Use

Adding/editing/removing MCP servers, fixing a broken server, MCP secrets,
packaging self-maintained MCP servers, per-project `.pi/mcp.json` overrides,
probing servers. NOT: exposure-mode choice (pi-tools), the ai-memory bridge
(pi-tools), disabling built-in MCP support (`-builtin:mcp` — pi-config).

## Where the fleet lives

- Repo: `home-manager/king/pi/mcp/default.nix` — renders
  `~/.pi/agent/mcp.json` (every server + its default exposure).
- Per-project overrides: `mcp/nix-config.nix`, `mcp/college.nix` → rendered
  to `~/nix-config/.pi/mcp.json` and `~/College/.pi/mcp.json` (HM store
  symlinks; `.pi/` is gitignored in nix-config, College is not a git repo).
  Project entries override `enabled`/`exposure`/`toolExposure` ONLY —
  command/env/etc. are inherited from the same-named user-level server.
  Pi reads a project's `.pi/mcp.json` only after project trust is granted.
- Live `~/.pi/agent/mcp.json` is a home-manager store symlink — read-only.
- To inspect a rendered override/`mcp.json` WITHOUT building the store path
  (`nix build` / `nix-store --realise` refuse a writeText out-path — "no
  substituter"; `nix-store --query --deriver` fails on an invalid path too):
  eval the source attrset directly —
  `nix eval --impure --expr 'builtins.toJSON { mcpServers = import ./<project>.nix; }'`.

## Adding / editing a server

1. Edit the `builtins.toJSON { mcpServers = ... }` block in
   `pi/mcp/default.nix`. `lib.getExe` for commands.
2. Secrets: `!cat /run/agenix/<name>` — pi resolves `!…` values via shell.
   Multi-value secret: ONE ragenix file with `export VAR=…` lines, not one
   secret per value; `!grep VAR /run/agenix/<secret> | cut -d= -f2` is
   format-agnostic (works with plain `VAR=value` too). Never print values.
3. Not in nixpkgs: package as `modules/<name>/` and wire with
   `pkgs.python3Packages.callPackage` (Python; precedents:
   `modules/arxiv-mcp-server`, `modules/kitsune-mcp`) or `pkgs.callPackage`
   (`modules/anki-mcp-server`). Stopgap, not target: `uv tool install <pkg>`
   + absolute `command` path (`/home/zachary/.local/bin/<exe>`) — pi's spawn
   PATH does not include `~/.local/bin`. Such binaries can vanish silently:
   when a server is "broken", `ls` its command path first; `uv tool list`
   empty = `~/.local` cleanup wiped it (reinstall; nothing to rebuild).
4. Packaging gotcha: nix python wrappers inject deps **in-process** (the
   `site.addsitedir` list in the generated `.-wrapped` script); a server
   that spawns its own children via `sys.executable -m <pkg>` (kitsune
   spawns bridge + script_worker) hits
   `ModuleNotFoundError: No module named '<pkg>'` in the children. Fix: a
   `postFixup` that greps the site-packages closure out of the generated
   wrapper and exports it as `PYTHONPATH` from the entrypoint wrappers
   (worked example: `modules/kitsune-mcp/default.nix`).
5. Rebuild (`./rebuild.nu` human / nix-agent agent). MCP servers attach at
   session start — a running session never sees a newly configured server;
   only a fresh session does.

## Emergency hot-patch (pre-rebuild)

Only when an MCP URL/env fix must take effect before the human runs
`./rebuild.nu`: edit `~/.pi/agent/mcp.json` in place
(`jq '…' … > /tmp/x && mv /tmp/x …` — the mv replaces the store symlink
with a real file); the next pi start / pi-web restart picks it up. HM
overwrites the live file from source at the next rebuild — mirror the edit
into `pi/mcp/default.nix` immediately (pi-config rule 1).

## Probing servers (from inside a running session)

- **stdio**: spawn the server yourself and speak newline-delimited JSON-RPC:
  `initialize` (id 1, protocolVersion `"2025-03-26"` — a 2024-11-05
  handshake produced no response) → `notifications/initialized` →
  `tools/list` (id 2). FastMCP-based servers (nix-agent runs FastMCP 3.x)
  pollute **stdout** with a banner + INFO lines — filter with `rg '^\{'`
  before JSON-parsing. A banner-on-stderr + immediate exit means a startup
  crash (missing env vars): read the full stderr, not the banner.
- **HTTP (streamable)** — pi mcp.json `url` entries (e.g. Trilium's built-in
  MCP on :37840/mcp): curl POST the same `initialize` with
  `Content-Type: application/json` AND
  `Accept: application/json, text/event-stream` (streamable HTTP wants
  both). Two stages: unauthenticated → expect 401 (endpoint up and gated);
  authenticated → 200. Inline the secret via command substitution directly
  in the curl header — a variable assignment holding it is what the harness
  redactor hits; print only the status code. (Verified 2026-12-13 against
  trilium-desktop.)
- **Sizing a server's direct token cost** before tiering: sum its
  `tools/list` description lengths (≈ total bytes / 4 tokens).
- **Registration timing**: direct-tool servers are only waited for/declared
  at the first prompt — a `getAllTools()` dump hooked at `session_start`
  shows zero MCP tools even in a healthy config (observed 2026-12-12). Hook
  `before_agent_start` instead, with a ≤10 s retry loop for async
  registration; healthy baseline: built-in `tool_search` active,
  direct-pinned tools active, deferred tools visible but inactive.

## MCP tool-description overrides do not port

MCP descriptions arrive at runtime from each server's `tools/list`: no
generated artifact to patch, no per-tool description knob (`mcp.json`
carries a server-level `description` only; the extension same-name-override
path covers the 8 built-ins only; `tool_call` mutates call inputs, not
definitions). The working path is to patch the server's source package in
nix — `postPatch`/overlay for nixpkgs pkgs, flake `patches` for inputs —
replicating the anchor-assert pattern so a bump fails the build instead of
silently reverting. Reserve it for tools kept `direct`; deferred ones cost
zero until loaded. (pi 1.8.0 docs + dist, verified 2026-12-12.)

## Pitfalls

- A `pi/mcp/default.nix` entry's `env` REPLACES the inherited env per key —
  `PATH` must be the full value (`/run/wrappers/bin:/run/current-system/sw/bin`
  for nix-agent; see the entry comment).
- Server probes healthy but its tools absent from the session → suspect
  wiring: `readlink ~/.pi/agent/extensions/*` — a directory target means
  pi's loader silently skipped the extension.
- Per-server runtime quirks (github, searxng, `web_url_read`) and
  harness/tool quirks (secret redaction, session forensics): ai-memory
  pages `gotchas/pi-mcp-server-quirks.md` +
  `gotchas/pi-harness-tool-quirks.md` — search by the literal error string.