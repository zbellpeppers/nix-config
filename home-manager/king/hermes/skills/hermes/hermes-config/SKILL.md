---
name: hermes-config
description: "Use when editing hermes config: settings, plugins, files."
---

# hermes-agent declarative config

## When to Use

Changes under `home-manager/king/hermes/` — agent settings, plugins, MCP
servers, HERMES_HOME files — or debugging how a setting reaches the live
`~/.hermes/config.yaml`. Generic hermes usage (the CLI/app itself, other
boxes): skill `hermes-agent`. Repo layout, rebuilds, secrets: skill
`nix-config`.

## Layout

- `default.nix` — root wiring: `programs.hermes-agent` (CLI + desktop app) +
  `services.hermes-agent` skeleton (package pin, gateway/backend units,
  `workingDirectory`, general `extraPackages`, `hermesHomeFiles`,
  `environmentFiles`); imports the slices below
- `settings.nix` — the `settings` block except `plugins.*` (model, hygiene,
  toolsets, display, skills, delegation ladder)
- `plugins/default.nix` — imports the per-plugin modules; single declaration
  site for the `plugins.enabled`/`disabled` allow-list (the settings
  deep-merge REPLACES lists — declaring one in two files makes the winner
  depend on module order)
- `plugins/<name>.nix` — one HM module per plugin: its `extraPlugins`
  derivation + `settings.plugins.entries` grants + companion binaries (rtk
  rides in `rtk-rewrite.nix`)
- `ai-memory.nix` — lifecycle hooks + generated routing skills (flake input)
- `mcp.nix` — MCP server declarations for the gateway
- `skills/` — repo-managed skills, grouped into category subdirs
  (`nix/`, `code/`, `home-devices/`, `hermes/`, `docker/`); see skill `hermes-skills`
- `docs/SOUL.md` — installed via hermesHomeFiles;
  `docs/hermes-yaml-reference.yml` — vendored full settings-key schema

## MCP servers

- stdio servers spawn with a safe-key baseline env (PATH/HOME/USER/LANG/
  LC_ALL/TERM/SHELL/TMPDIR + `XDG_*` + injected secrets); the entry's
  `env` overlays it PER KEY — an entry `PATH` REPLACES the gateway's
  curated one. A server that shells out to system binaries (nix-agent
  spawns bare nix/sudo/nixos-rebuild/systemctl) therefore needs the full
  PATH value: `/run/wrappers/bin:/run/current-system/sw/bin` (wrappers
  first — the store sudo has no setuid). Source: hermes
  `tools/mcp/transport.py` `_build_safe_env` / `_SAFE_ENV_KEYS`.
- OAuth servers (url + `auth = "oauth"`): consent runs via `hermes mcp
  login <name>` (browser PKCE; ~5-min callback timeout — finish it or
  rerun). The CLI saves tokens under `~/.hermes/mcp-tokens/` but CANNOT
  persist the `auth: oauth` marker — managed mode refuses config.yaml
  writes — so declare `auth = "oauth"` in the mcp.nix entry or every
  connection runs unauthenticated (`hermes mcp test` shows `Auth: none` →
  401 parked). Scope narrowing happens on the server's consent screen:
  hermes requests every advertised scope (per-server `oauth.scope` pinning
  exists in config.yaml, but the HM module doesn't expose the key).
  Proven with moneymatter, Dec 2026 (91ec457f).

## Declarative settings & the managed config file

- `services.hermes-agent.settings` is a freeform attrset (dotted paths like
  `agent.disabled_toolsets` are fine). At activation the module deep-merges
  these keys into `~/.hermes/config.yaml` — Nix keys win, runtime keys the
  nix block never declares are preserved — and hermes runs in managed mode
  (`.managed` marker), refusing to write the file itself. Never hand-edit
  the live file.
- Deep-merge recurses only into dicts: a list nix declares (`plugins.enabled`,
  …) REPLACES the on-disk list wholesale, never appends — declared lists are
  re-asserted over desktop-app runtime toggles at every activation.
- Deep-merge NEVER DELETES: a key nix stops declaring stays in the live file
  forever (proved with the codebase-memory MCP server, Dec 2026 — removed
  from hermes/mcp.nix, still spawned-and-failing at every gateway start until
  hand-deleted). Removing a setting = delete it from nix AND from the live
  config (backup first; restart hermes afterwards). Hand-deleting such a
  leftover is the one sanctioned exception to "never hand-edit" — the merge
  preserves absences, so the deletion survives future activations. (`hermes mcp remove <name>` prints "✓ Removed" but cannot save in managed mode — verify with grep, never trust that success line; `hermes config unset` likewise refuses in managed mode.)
- `tools.tool_search.defer` behaves the same way: an explicit declaration REPLACES upstream's default defer list wholesale — keep the upstream defaults plus additions. Observed Dec 2026: `manage_connections` showed eager despite being in upstream defaults (suspected platform-level override); declaring it explicitly is the lever to try.
- Consult `docs/hermes-yaml-reference.yml` before guessing key names (it documents e.g. per-model `agent.reasoning_overrides`); keys the schema doesn't know are silently ignored yet still merged into the live file (example: `compression.summary_model` never existed — the summarizer knob is `auxiliary.compression.model`, found Dec 2026). Settings whose keys contain dots (`reasoning_overrides` entries) have no `hermes config set` CLI support — the declarative block is the only path.
- Effort display ≠ effort wiring: the desktop composer's effort picker reads
  the GLOBAL `agent.reasoning_effort` for its label; when it is unset the
  picker shows the route default (custom route = medium) even though
  `agent.reasoning_overrides.<model>` already pins actual requests higher.
  Declare the global too when you want the UI to agree with the wire.
- Thinking-block display is NOT a config.yaml key: the desktop "Collapse
  thinking" toggle (Settings → Appearance) persists as
  `hermes.desktop.reasoning.collapsedByDefault` in `~/.hermes/ui-preferences.json`
  — runtime UI state, no declarative lever. CLI/TUI equivalents:
  `display.show_reasoning` (default true) and `display.reasoning_full`
  (default false = recap collapses to 10 lines).
- Verify merge behavior without activating: run the store's
  `hermes-config-merge` script (built alongside the generation) over a temp
  copy of the live `~/.hermes/config.yaml` + the built `hermes-config.yaml`
  JSON — usage `hermes-config-merge <nix.json> <config.yaml>`, rewrites the
  config in place (deep_merge(existing, nix), YAML 1.1). Find the
  generation's exact built JSON deterministically:
  `nix-store --query --requisites <new toplevel .drv> | rg hermes-config`
  yields the `hermes-config.yaml.drv`; `nix-store --realise` it (the realised
  output path differs from the .drv basename). Content-grep over
  `/nix/store/*-hermes-config.yaml` finds stale files — every store path
  carries an epoch mtime, so `ls -t` misleads.

## Plugins

A third-party plugin hermes loads needs the **triad** (proven with
rtk-rewrite, Dec 2026):

1. `extraPlugins` entry — a derivation with `plugin.yaml` + `__init__.py` at
   the package root. Activation deletes stale `nix-managed-*` symlinks, then
   symlinks each entry as `plugins/nix-managed-<pname>`; a missing
   plugin.yaml fails activation, and duplicate derivation names are asserted
   against.
2. The manifest `name:` in the `plugins.enabled` allow-list (flat-tree
   plugins key on the manifest name, not the symlink name). `plugins.disabled`
   wins over `enabled`. Nix owns both lists.
3. Any binary the plugin shells out to in `extraPackages` — the gateway's
   curated PATH omits nix profiles, so `environment.systemPackages` alone
   never reaches the plugin's subprocess (process PATH = hermes package +
   bash/coreutils/git + extraPackages).

- Upstream ad-hoc installers (`rtk init --agent hermes`) write a real dir
  `~/.hermes/plugins/<name>/` and patch `config.yaml` directly. Managed-mode
  caveat: activation re-asserts the nix-owned lists, so declare the entry in
  `plugins.enabled` too; after activation delete the ad-hoc copy so the
  plugin has one source (`hermes plugins list` shows Source).
- Plugins load at hermes startup — a restart is required after any install
  or config change. `hermes plugins list` reads disk state without restart.
- Pin plugin derivations to the same upstream tag the companion binary module
  builds (rtk-rewrite: rev = the v1.3.0 tag sha; the fetch hash then equals
  the rtk module's src hash — same tree).

## HERMES_HOME files

- `hermesHomeFiles` keys are paths relative to `$HERMES_HOME` (the module
  creates subdirectories); use path literals for repo files
  (`"SOUL.md" = ./docs/SOUL.md`).
- **String values are written as literal file content** — passing an
  interpolated store path as a string installs a junk file whose content is
  the path text, not the file. Install files from store derivations (generated
  skills, etc.) with `home.file."<path-under-HERMES_HOME>".source = "<store
  path>"`, and verify by reading the installed file back at its target path —
  an eval/build pass does not catch a wrong install location.