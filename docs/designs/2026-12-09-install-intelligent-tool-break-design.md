# Install intelligent-tool-break plugin — design

Date: 2026-12-09 · Status: approved (chat, before implementation)

## Intent and why

A stalled in-flight tool call currently forces cancelling the whole turn.
`intelligent-tool-break` (catalog plugin, v1.3.6, MIT) marks the stalled
call broken via `/break` and keeps the turn alive: `/break {note}` rides
the note into the broken tool result, `/again` reissues the call once.
The operator wants it installed declaratively from the plugin catalog.

## Goals / non-goals / anti-goals

- **Goal:** the plugin loads in the gateway/backend and desktop app via the
  repo's declarative plugin path (`extraPlugins` + `plugins.enabled`).
- **Goal:** pinned to the exact tree this hermes release's
  `plugin-catalog/intelligent-tool-break.yaml` ships (same pinning policy as
  `advanced-delegation`).
- **Non-goal:** tracking upstream `main` — bumps happen when the hermes
  release's catalog moves, not ad hoc.
- **Anti-goal:** `hermes plugins install` / the desktop catalog deep link —
  both install into mutable state outside the store and are lost on every
  rebuild (`security.allow_lazy_installs = false` box).

## Constraints

- `extraPlugins` wants `plugin.yaml` + `__init__.py` at the package root;
  upstream keeps the plugin in a repo subdirectory
  (`public/intelligent-tool-break/`).
- The gateway's curated PATH omits nix profiles — not applicable here: the
  plugin is stdlib-only Python, no binary, no env, no capability grants
  (`requires_env: []`, manifest declares no requested capabilities).
- `plugins.enabled` is a nix-owned list; activation replaces the on-disk
  list wholesale.

## Approaches

Chosen: **vendor the catalog pin via `fetchFromGitHub`**, whole subdirectory
copied to `$out` (root manifest + `desktop/` UI strip), matching the
`advanced-delegation` derivation shape. Rejected: the catalog's own
installer (mutable, anti-goal above); hash from `nix-prefetch-url` pasted
from a transcript (truncation risk — used the empty-hash build-error
flow instead).

## Design

- `home-manager/king/hermes/default.nix`:
  - `extraPlugins` += derivation `intelligent-tool-break` 1.3.6,
    `fetchFromGitHub` `apoapostolov/hermes-agent-awesome-plugins` @
    `2d72584692123172705769b9de7fcee00af6a0d7` (catalog sha),
    `installPhase` copies `$src/public/intelligent-tool-break/.` to `$out/`.
  - `plugins.enabled` += `"intelligent-tool-break"` (manifest name).
- No `plugins.entries` grants, no `extraPackages`, no secrets.
- Prerequisite found during verification (committed separately):
  `home-manager/king/hermes/mcp.nix` wraps the nix-agent MCP command to
  prepend `/run/wrappers/bin` to PATH — nix-agent's privileged tools invoke
  bare `sudo -n`, which the gateway's curated PATH resolves to the store
  sudo (never setuid). Without the wrapper, dry-activate/switch fail before
  sudoers is ever consulted.

Known limitation (upstream, documented in the plugin's own docstring):
desktop `slash.exec` runs `/break` while a turn is live; the classic CLI
queues slash commands until the turn ends. Hooks still apply in-process.

## Verification

1. Standalone fetch with `hash = ""` → SRI from the build error (done:
   `sha256-XHnPffW8DBVe4YbDoqXR1Hbb4lZ2y7XZUMng6ayjUks=`).
2. Eval smoke test — passed (2026-12-09).
3. dry-activate — blocked in the 2026-12-09 session: no usable sudo path
   (`/run` mounted `nosuid`; `/run/wrappers/bin/sudo` and the store sudo are
   owned by 65534, so setuid cannot escalate — both nix-agent and a manual
   full-path wrapper call fail with "must be owned by uid 0 and have the
   setuid bit set"). Activation handed to the operator.
4. After switch + hermes restart: `hermes plugins list` shows it loaded.