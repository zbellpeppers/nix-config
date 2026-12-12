# nix-config index

One line per entry: what it configures / does. Keep current when files are
added, removed, or move (self-review pass owns this). Paths are relative to
the repo root. Do not index `archive/` or `drafts/` contents — see their
section notes.

## Root

- `flake.nix` — flake entry: inputs (nixpkgs unstable, flakelight, home-manager, plasma-manager, NUR, ragenix, nix-agent, nix-index-database, …) and host/home registry.
- `hosts/default.nix` — host registry: builds `nixosConfigurations.king` + home-manager configs from `hosts/` and `home-manager/`; machine-independent nixpkgs policy.
- `rebuild.xsh` — human activation entrypoint (xonsh): switch/test/boot + commit flow + nvd diff. Agents verify/apply via nix-agent (skill `nix-agent`); boot/test stay human.
- `rebuild.nu` — nushell port of `rebuild.xsh` (evaluation candidate, not yet wired to aliases): same contract — safety backup/restore, commit flow, nvd diff. Invoke as `nu rebuild.nu [boot|switch|test] [-- extra-flags]` (nu not yet on system PATH).
- `plasma-update.xsh` — plasma-manager input update helper (xonsh; `upplasma` alias).
- `secrets/secrets.nix` — ragenix declarations (identities, public keys). Never print secret contents.
- `secrets/*.age` — agenix-encrypted files (github token, context7/lcm/mnemosyne/radiance env + keys, opnsense api, restic backup password, ai-memory pi key, hermes gateway env). The openclaw gateway token file is retained for a possible revival though no longer declared.

## hosts/king — system configuration

- `default.nix` — host composition root: imports every subdirectory, hostname, user `zachary` (uid 1000, bash shell).
- `ai/default.nix` — AI stack: MCP servers (mcp-nixos, searxng, github, context7, …), huggingface-cli, ptrace sysctl for games; `programs.nix-agent` (flake pin drives the NOPASSWD sudoers narrowing + wrapped systemPackages binary; the pi MCP entry in `king/pi/mcp.nix` consumes the raw flake package with its own env pin). Radiance container moved to `ai/radiance/default.nix` 2026-12-12.
- `ai/agent_packages.nix` — agent-requested CLI tools (git, yq, ripgrep, zip, …); add only after mcp-nixos availability check.
- `ai/ai-memory.nix` — ai-memory long-term memory server (`services.ai-memory`, flake input tracks upstream `main`): hardened systemd unit, dedicated `ai-memory` user (home = data dir, ProtectHome-safe), LAN bind 0.0.0.0 behind root-bearer auth (agenix `ai_memory_env`; firewall scopes 49374 to 192.168.5.0/24) + login-gated web UI, radiance qwen LLM consolidation (incl. dream pass) + llama.cpp qwen3-embedding sidecar; pi reaches it via the generated hooks + routing skills (`install-hooks --agent pi` built in `king/pi/ai-memory/default.nix`, bumps regenerate, no re-vendoring; authenticates with user-scoped aim_ key `ai_memory_pi_key` out-of-store-symlinked to `~/.local/share/ai-memory/auth-token` — root bearer stays sealed in `ai_memory_env`, no user-readable copy), repo scope pinned by root `.ai-memory.toml`.
- `ai/radiance/` — local vLLM "radiance" fleet: `radiance.yaml` (live single-model fleet config, bind-mounted into the `radiance` container since 2026-12-07), `rad_fleet.yaml` (legacy multi-model file, no longer mounted), `templates/` (jinja chat templates), `docs/` (build/convert notes, reference yaml), `default.nix` (oci-containers definition, extracted from `ai/default.nix` 2026-12-12).
- `audio/default.nix` — pipewire + pulse + alsa, rtkit.
- `boot/default.nix` — bootloader, supported filesystems, kernel choice (linuxPackages_latest).
- `docker/default.nix` — docker enablement.
- `environment/default.nix` — session variables (e.g. goose MOIM file path).
- `flatpak/default.nix` — nix-flatpak: flathub remote, per-app installs, update-on-activation.
- `fonts/default.nix` — font packages (iosevka nerd fonts) + fontconfig.
- `gaming/default.nix` — wine/winetricks, mangohud, packwiz, game tools.
- `hardware/default.nix` — hardware-configuration (generated), GPU/CPU specifics.
- `network/default.nix` — NetworkManager + wifi/ethernet, wait-online.
- `nix/default.nix` — nix settings: flakes, gc, substituters, experimental features.
- `packages/default.nix` — general system packages (incl. self-maintained helix-trainer).
- `printer/default.nix` — CUPS + Canon laser driver, avahi browsing.
- `programs/default.nix` — system programs: kdeconnect, xwayland, direnv, xonsh, nix-index, ydotool, appimage.
- `secrets/default.nix` — ragenix identities + which secrets mount where under `/run/agenix/`.
- `security/default.nix` — apparmor.
- `services/default.nix` — earlyoom, opensnitch firewall, flatpak svc, openssh, irqbalance, keyd; imports `restic.nix`.
- `services/restic.nix` — daily restic backup of `/var/lib/ai-memory` + `~/Desktop/All` to the TrueNAS NFS mount `/mnt/nfs` (`restic-backups-king`, timer 03:30, password from agenix `restic_backup_password`).

## home-manager — user configuration

- `common/default.nix` — shared HM base: imports `configs/` + `services/`, common packages.
- `common/configs/default.nix` — imports the per-tool config modules below.
- `common/configs/foot/default.nix` — foot terminal (runs xonsh-prewarmed → zellij, maximized).
- `common/configs/helix/default.nix` — helix editor config.
- `common/configs/nushell/` — interactive nushell config (`default.nix` deploys `config.nu` + `env.nu` to `~/.config/nushell/`; starship prompt + zoxide + fish-style `hinter.closure` autosuggestions wired; `enable = true`). Ported from the xonsh config 2026-12-12 as a shell-evaluation candidate — not the active shell (xonsh still is).
- `common/configs/starship/default.nix` — starship prompt.
- `common/configs/xonsh/` — interactive xonsh config (`default.nix` deploys `rc.xsh` + `aliases.xsh` to `~/.config/xonsh/`; revived 2026-12-12). Login shells are bash; xonsh is the interactive/terminal shell via foot+zellij.
- `common/configs/yazi/default.nix` — yazi file manager (wrapper `y`).
- `common/configs/zed/default.nix` — zed editor (default editor, MCP integration; extensions via HM `extensions` option → registry auto-install).
- `common/configs/zellij/default.nix` — zellij + default layout kdl.
- `common/services/default.nix` — nixos-update-notifier (points at this flake).
- `king/default.nix` — king HM root: common + git + pi + pi-web (+ plasma when `desktop == "plasma"`).
- `king/git/default.nix` — git identity, LFS, settings.
- `king/pi/default.nix` — pi-coding-agent: radiance provider (qwen, contextWindow 327680 = radiance max-model-len; maxTokens 65536 output cap; apiKey via `!cat /run/agenix/radiance_api_key`), settings (native compaction ON — pi-vcc algorithmic compactor hooks session_before_compact: no LLM calls, transcript preserved via vcc_recall), npm packages + extensions assembled from `king/pi/extensions/default.nix` + npm names + vendored `tokenjuice/tokenjuice.js` + `"-builtin:tool-search"` (built-in BM25 tool_search disabled; semantic-tool-search is the sole deferred-tool loader); imports `king/pi/mcp.nix` + `king/pi/ai-memory/`. Revived from `archive/pi/` 2026-12-09.
- `king/pi/tokenjuice/tokenjuice.js` — vendored tokenjuice pi extension (v0.11.3 `tokenjuice install pi` output, wired in `king/pi/default.nix` settings.extensions): result-replacement bash compaction via deterministic JSON rules + lossless raw-output artifact sidecar; no command rewriting. Replaces pi-rtk-optimizer (removed 2026-12-12: live command rewriting + head-only truncation bricks).
- `king/pi/extensions/default.nix` — the nix-wired extension list (in-repo dirs), imported by `default.nix` into `settings.extensions`; npm-named extensions stay in `default.nix`.
- `king/pi/mcp.nix` — hand-maintained pi MCP config: renders `~/.pi/agent/mcp.json` (imported by `default.nix`); per-server `exposure`/`toolExposure`, agenix secrets via `!…` shell resolution.
- `king/pi/skills/default.nix` — owns `~/.pi/agent/skills/*` symlinks from the pi skill tree (read-only store: edit repo copies).
- `king/pi/skills/<category>/<name>/SKILL.md` — pi skill catalog (categories: code, home-devices, nix, pi; plus flat `radiance-fleet/`). The `modules` skill category was retired 2026-12-09 — its registry docs now live in `modules/README.md`. Skill `nix-verify` merged into `nix-rebuild` 2026-12-10; `nix-rebuild` itself removed 2026-12-12 — the vendored upstream `nix-agent` skill covers the tools, machine-specific quirks live in ai-memory page `notes/king-nix-rebuild-quirks`.
- `king/pi/extensions/self-review/index.ts` — settle-time gates extension (git-commit-nudge folded in 2026-12-12): self-review capture nudge (parent captures inline — reflect on the window, dedup against ai-memory, route each lesson to exactly one place; task answer saved to a /tmp/agents scratch file and the capture closes with ONE combined report — answer verbatim + review summary — so the review never swallows it; long-session turn bypass; watermark state persisted across restarts) + commit-message nudge (authorizes staging relevant files in pi sessions); capture-pass turns are excluded from the commit gate's interval count and completion scan. Churn filter + `pathOf` + `lastAssistantText` exported, covered by `churn.test.ts` (`node --test home-manager/king/pi/extensions/self-review/churn.test.ts`).
- `king/pi/extensions/soul/` — soul extension: `index.ts` injects `soul.md` (beside it in the store copy) verbatim into the system prompt; replaces npm:pi-soul.
- `king/pi/extensions/semantic-tool-search/index.ts` — embedding-backed loader for deferred/codemode tools: qwen3-embed rerank (radiance, bearer via `/run/agenix/radiance_api_key`) + lexical bonus, activates top matches via `pi.setActiveTools()`; sole discovery loader (built-in `tool_search` disabled via `"-builtin:tool-search"` in `king/pi/default.nix`); ranks every inactive tool except a built-in-name blocklist (`NEVER_RANK`), so ai-memory bridge deferred tools are reachable too.
- `king/pi/extensions/auto-recall/index.ts` — mem0-style turn preflight: on each substantive user message injects a memory briefing (memory_query top-8 hits via local ai-memory HTTP MCP, summarized by our own summarize-only radiance chat call — the server's answer:true synthesis answers the query instead of reporting memory; INSUFFICIENT → inject nothing, summary-call failure → durable-first snippet list) + semantic tool top-3 (activates matches ≥ 0.45 cosine, hints below); both timeout-bounded, silently skip on failure.
- `king/pi/ai-memory/default.nix` — ai-memory pi integration module (imported by `king/pi/default.nix`): builds the bridge extension at build time (`install-hooks --agent pi` from the flake input, no committed copy; `.source` points at the file inside `$out` — a directory symlink is silently ignored by pi's loader), post-patches to swap in reviewed direct-tool descriptions and retarget the bridge's `tool_search` references (prompt guideline + self-enable) at `semantic_tool_search` (build fails loudly on upstream anchor drift), and declares the auth-token out-of-store symlink `~/.local/share/ai-memory/auth-token` (one declaration site).
- `king/pi/ai-memory/ai-memory-descriptions.json` — reviewed condensed descriptions for the 8 direct ai-memory tools (first-turn token cost); injected into the generated bridge at build time by `ai-memory-patch-bridge.py`.
- `king/pi/ai-memory/ai-memory-patch-bridge.py` — build-time bridge patcher: swaps the pass-through `description: tool.description` for the override map and retargets `tool_search` → `semantic_tool_search`; asserts on all four anchors so an ai-memory bump that moves them fails the build instead of silently dropping overrides.
- `king/pi/extensions/ai-memory-reaper/index.ts` — on `session_start` (reason new/startup) finalizes this project's stale ai-memory pi sessions: newest non-current session only past 10min of transcript silence (LEAVE_BEHIND_QUIET_MS), older ones past 1h; root token + --all-owners, best-effort/silent.
- `king/pi-web/default.nix` — pi-web HM systemd user service (LAN 0.0.0.0:8504, no auth — trusted network; firewall opens 8504).
- `king/plasma/default.nix` — plasma HM root: imports plasma-manager + desktop entries.
- `king/plasma/plasma-manager.nix` — plasma-manager: shortcuts, kwin, panel, workspace rules.
- `king/plasma/kde-desktop-entries/default.nix` — xdg desktop entries (dbeaver, …).

## modules — self-maintained packages/NixOS modules (registry: `modules/default.nix`)

- `default.nix` — central registry: key → subdirectory, exposed as `modules` via specialArgs. Docs/patterns/gotchas: `README.md` in this directory.
- `conf-to-nix/` — python tool converting conf files to nix (acquire/main/setup + package).
- `helix-trainer/default.nix` — Helix keybinding TUI trainer (FSRS); not in nixpkgs.
- `opnsense-mcp-server/default.nix` — OPNsense firewall MCP server (Python, lucamarien upstream v0.4.2, PyPI sdist, built against sibling fastmcp-slim.nix shim — nixpkgs fastmcp is broken vs mcp 2.x); not in nixpkgs; wired in pi's MCP fleet (replaced the ad-hoc uv-tool install).
- `pi-web/pi-web.nix` — pi-web package (npm @agegr/pi-web 0.22.2; tarball ships prebuilt .next, npm build skipped; vendored package-lock.json for `npm ci`); callPackage'd directly by `king/pi-web` (not in the modules registry).
- `xonsh/prewarmed/default.nix` — anki-code xonsh-prewarmed wrappers (screen/tmux/zellij reserved-session launchers); pinned to the xontribs xonsh in `hosts/king/packages/default.nix`. The zellij wrapper is rewritten locally: upstream's `zellij -s NAME run` reserve step can't create sessions on zellij 0.46 — now attach-or-create of the persistent `xonsh_sess_reserve` session.
- `xonsh/xontribs.nix` — single source of truth for xonsh Python env (vox/jedi/direnv + engine-autosuggest); consumed by `programs.xonsh` in `hosts/king/programs/default.nix`.
- `xonsh/engine-autosuggest/` — self-maintained xontrib: fish-style gray autosuggestions (history first, xonsh completion-engine fallback); loaded from `rc.xsh`, installed via `xonsh/xontribs.nix`.

## overlays

- `overlays/rust-app-deps.nix` — appends sqlite/zstd/oniguruma/aws-lc to rust apps' buildInputs (alsa/oniguruma gotcha family).

## desktop-envs — per-DE fragments (selected by `desktop` arg)

- `cosmic/home.nix` — COSMIC home packages (wallpapers).
- `cosmic/host.nix` — COSMIC host side: activation snapshots cosmic-settings.json to `~/Desktop/All/Cosmic-Settings/` (outside the repo — never commits).
- `plasma/default.nix` — plasma home packages.
- `plasma/nixos.nix` — plasma system side: qt platform theme, excluded plasma6 packages.

## Dormant trees (never import, never index their contents)

- `archive/` — retired configs kept for revival-from-history (openclaw gateway stack [benched 2026-12-11: too many issues, chiefly no ai-memory support], pi coding-agent stack [revived 2026-12-09], old system modules, exiled-exchange, scalpel, dropshade [2026-12-09: module + cosmic config], pi-subagents [2026-12-11: self-review went inline], hermes-agent stack [2026-12-12: self-maintenance whittling], pi-coding-agent package module [2026-12-12: terminal CLI tracks nixpkgs 1.8.0; pi-web bundles its own 1.10.0], drm-colortemp [2026-12-12: COSMIC color-temp daemon, machine moved to Plasma]). Gitignored — see skill `nix-config` ("revive my deleted config" / "retire to archive").
- `drafts/` — flake-framework experiments (flakelight, flake-parts, snowfall-lib host shapes). Not referenced by the flake.
