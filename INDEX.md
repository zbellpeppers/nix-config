# nix-config index

One line per entry: what it configures / does. Keep current when files are
added, removed, or move (self-review pass owns this). Paths are relative to
the repo root. Do not index `archive/` or `drafts/` contents — see their
section notes.

## Root

- `flake.nix` — flake entry: inputs (nixpkgs unstable, flakelight, home-manager, plasma-manager, NUR, ragenix, nix-index-database, hermes-agent, …) and host/home registry.
- `hosts/default.nix` — host registry: builds `nixosConfigurations.king` + home-manager configs from `hosts/` and `home-manager/`; machine-independent nixpkgs policy.
- `rebuild.sh` — human-only activation entrypoint (switch/boot). Agents never run it.
- `agent-nix-rebuild.sh` — shed script behind `/etc/agent-nix-rebuild` (build/dry-build/dry-activate; NOPASSWD via `/run/wrappers/bin/sudo`).
- `plasma-update.sh` — plasma-manager input update helper.
- `secrets/secrets.nix` — ragenix declarations (identities, public keys). Never print secret contents.
- `secrets/*.age` — agenix-encrypted files (github token, context7/lcm/mnemosyne/radiance env + keys, opnsense api, restic backup password, hermes ai-memory token).

## hosts/king — system configuration

- `default.nix` — host composition root: imports every subdirectory, hostname, user `zachary` (uid 1000, shed shell).
- `ai/default.nix` — AI stack: MCP servers (mcp-nixos, searxng, github, context7, …), huggingface-cli, ptrace sysctl for games.
- `ai/agent_packages.nix` — agent-requested CLI tools (git, yq, ripgrep, zip, …); add only after mcp-nixos availability check.
- `ai/ai-memory.nix` — ai-memory long-term memory server (`services.ai-memory`, flake input tracks upstream `main`): hardened systemd unit, dedicated `ai-memory` user (home = data dir, ProtectHome-safe), LAN bind 0.0.0.0 behind root-bearer auth (agenix `ai_memory_env`; firewall scopes 49374 to 192.168.5.0/24) + login-gated web UI, radiance qwen LLM consolidation (incl. dream pass) + llama.cpp qwen3-embedding sidecar; pi reaches it via `king/pi/extensions/ai-memory-pi.ts`, generated at build time from the flake input's `install-hooks --agent pi --apply` (bumps regenerate it, no re-vendoring; authenticates with user-scoped aim_ key `ai_memory_pi_key` out-of-store-symlinked to `~/.local/share/ai-memory/auth-token` — root bearer stays sealed in `ai_memory_env`, no user-readable copy), repo scope pinned by root `.ai-memory.toml`.
- `ai/nix-agent.nix` — nix-agent MCP server (flake input pinned v0.15.0, low-trust): NixOS/HM operations against this flake (build, diff, eval_config, locate_option, check, generations); `programs.nix-agent.flake` pinned to the repo, `privilegedAutomation` deliberately off (activation stays human-only); registered in pi's mcp.json via `/run/current-system/sw/bin/nix-agent`.
- `ai/radiance/` — local vLLM "radiance" fleet: `radiance.yaml` (live single-model fleet config, bind-mounted into the `radiance` container since 2026-12-07), `rad_fleet.yaml` (legacy multi-model file, no longer mounted), `templates/` (jinja chat templates), `docs/` (build/convert notes, reference yaml).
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
- `programs/default.nix` — system programs: kdeconnect, xwayland, direnv, shed, nix-index, ydotool, appimage, agent-nix-rebuild wrappers.
- `secrets/default.nix` — ragenix identities + which secrets mount where under `/run/agenix/`.
- `security/default.nix` — apparmor.
- `services/default.nix` — earlyoom, opensnitch firewall, flatpak svc, openssh, irqbalance, keyd; imports `restic.nix`.
- `services/restic.nix` — daily restic backup of `/var/lib/ai-memory` + `~/Desktop/All` to the TrueNAS NFS mount `/mnt/nfs` (`restic-backups-king`, timer 03:30, password from agenix `restic_backup_password`).

## home-manager — user configuration

- `common/default.nix` — shared HM base: imports `configs/` + `services/`, common packages.
- `common/configs/default.nix` — imports the per-tool config modules below.
- `common/configs/foot/default.nix` — foot terminal (runs zellij, maximized).
- `common/configs/helix/default.nix` — helix editor config.
- `common/configs/shed/default.nix` — shed shell config (login shell + repo scripting; renders `~/.config/shed/shedrc`).
- `common/configs/starship/default.nix` — starship prompt.
- `common/configs/yazi/default.nix` — yazi file manager (wrapper `y`).
- `common/configs/zed/default.nix` — zed editor (default editor, MCP integration; extensions via HM `extensions` option → registry auto-install).
- `common/configs/zellij/default.nix` — zellij + default layout kdl.
- `common/services/default.nix` — nixos-update-notifier (points at this flake).
- `king/default.nix` — king HM root: common + git + mcp + pi + pi-web (+ plasma when `desktop == "plasma"`).
- `king/git/default.nix` — git identity, LFS, settings.
- `king/mcp.nix` — declarative MCP for HM-managed programs (zed); NOTE: pi uses its own hand-maintained `~/.pi/agent/mcp.json` — the two can drift.
- `king/hermes/default.nix` — hermes-agent (NousResearch) via its flake's HM module (pinned v1.0.0): gateway + dashboard :9119 user services + Electron desktop app, radiance/qwen backend, SOUL.md + dark-kanagawa skin seeds, hygiene settings, CLI via `programs.hermes-agent`.
- `king/hermes/ai-memory.nix` — ai-memory lifecycle hooks (6 shell-hook events, `hooks_auto_accept`) + routing skills generated at build time from the flake input's `setup --agent hermes`; hook CLI auth via out-of-store symlink to the agenix aim_ key. Server = the system service (:49374), `--no-service`.
- `king/hermes/mcp.nix` — declarative MCP servers for the hermes gateway (ai-memory + pi-fleet mirror: mcp-nixos, nix-agent, context7, docker, searxng, opnsense, github); agenix secrets read at spawn time by wrapper scripts, none enter the store.
- `king/hermes/skills/<name>/SKILL.md` — repo-managed hermes skills (nix-config, nix-verify, hermes-config, hermes-skills, coding, find-docs, install-plugin, mcp-nixos, radiance-fleet, homelab-ssh, homelab-opnsense, opnsense-nginx-vhosts); loaded READ-ONLY via `skills.external_dirs` (store-pinned, edit repo + rebuild). `skills.write_approval` gates every skill_manage mutation (foreground + background review fork) behind /skills approve.
- `king/hermes/plugins/self-review/` — repo-managed hermes plugin (extraPlugins + plugins.enabled): pi-style periodic session self-review. post_llm_call watermark gate (user-turn interval + user-correction/tool-failure signals) spends the turn's side_question_token on ctx.fork_session; the reviewer fork edits the repo skills above + INDEX.md directly (never skill_manage, never commits). Replaces the built-in auxiliary.background_review fork (disabled in default.nix); needs plugins.entries.self-review granted_capabilities (llm.session_fork) + fork_tools.
- `king/pi/default.nix` — pi-coding-agent: radiance provider (qwen/qwen4, contextWindow/maxTokens 327680), settings, in-repo extensions (self-review, git-commit-nudge, disk-cleanup, vendored tokenjuice), ai-memory pi extension generated at build time (`install-hooks` from the flake input, no committed copy), skills import.
- `king/pi/skills/default.nix` — owns `~/.agents/skills/*` symlinks from the repo skill tree (read-only store: edit repo copies).
- `king/pi/skills/<category>/<name>/SKILL.md` — skill catalog (code, home-devices, modules, nix, pi, radiance-fleet); see each SKILL.md frontmatter for triggers.
- `king/pi/self-review/index.ts` — self-review nudge extension: periodic reviewer subagent patches/creates skills AND keeps this INDEX.md current.
- `king/pi/git-commit-nudge/index.ts` — commit-message nudge extension (authorizes staging relevant files).
- `king/pi/disk-cleanup/index.ts` — scratch-file janitor (`/disk-cleanup`; sweeps `/tmp/pi-scratch` after 24h).
- `king/pi-web/default.nix` — pi-web HM systemd user service (LAN 0.0.0.0:8504, no auth — trusted network).
- `king/soul.md` — pi soul/persona file.
- `king/plasma/default.nix` — plasma HM root: imports plasma-manager + desktop entries.
- `king/plasma/plasma-manager.nix` — plasma-manager: shortcuts, kwin, panel, workspace rules.
- `king/plasma/kde-desktop-entries/default.nix` — xdg desktop entries (dbeaver, …).

## modules — self-maintained packages/NixOS modules (registry: `modules/default.nix`)

- `default.nix` — central registry: key → subdirectory, exposed as `modules` via specialArgs. Skill: `modules-registry`.
- `conf-to-nix/` — python tool converting conf files to nix (acquire/main/setup + package).
- `drm-colortemp/` — fixed DRM color temperature for COSMIC (wlr-gamma workaround); `default.nix` = module, `drm-colortemp.nix` = package. Skill: `drm-colortemp`.
- `dropshade/package.nix` — drop-down terminal for COSMIC (wlr-layer-shell). Skill: `dropshade`.
- `helix-trainer/default.nix` — Helix keybinding TUI trainer (FSRS); not in nixpkgs.
- `opnsense-mcp-server/default.nix` — OPNsense firewall MCP server (Python, lucamarien upstream v0.4.2, PyPI sdist, built against sibling fastmcp-slim.nix shim — nixpkgs fastmcp is broken vs mcp 2.x); not in nixpkgs; wired in pi's mcp.json (replaced the ad-hoc uv-tool install).
- `pi-coding-agent/default.nix` — pi CLI (npm @earendil-works/pi-coding-agent), tracked ahead of nixpkgs.
- `tokenjuice/default.nix` — tokenjuice output-compaction CLI (npm tarball, bundled dist, zero runtime deps); not in nixpkgs. Companion vendored pi extension: `home-manager/king/pi/tokenjuice/tokenjuice.js`.
- `pi-web/pi-web.nix` — pi-web package (npm @agegr/pi-web, prebuilt .next tarball).
- `rtk/default.nix` — rtk (Rust token-efficient CLI), tracked ahead of nixpkgs. Feeds hermes' rtk-rewrite plugin (`home-manager/king/hermes/default.nix`: extraPackages + extraPlugins).
- `update.py` — shared update helper for module packages.

## overlays

- `overlays/rust-app-deps.nix` — appends sqlite/zstd/oniguruma/aws-lc to rust apps' buildInputs (alsa/oniguruma gotcha family).

## desktop-envs — per-DE fragments (selected by `desktop` arg)

- `cosmic/home.nix` — COSMIC home packages (wallpapers, dropshade).
- `cosmic/host.nix` — COSMIC host side: drm-colortemp import, cosmic-settings backup dir.
- `cosmic/dropshade/` — dropshade config.toml + gruvbox theme (machine-generated churn: exclude from commits).
- `cosmic/cosmic-ctl-back/cosmic-settings.json` — machine-generated; exclude from commits.
- `plasma/default.nix` — plasma home packages.
- `plasma/nixos.nix` — plasma system side: qt platform theme, excluded plasma6 packages.

## Dormant trees (never import, never index their contents)

- `archive/` — retired configs kept for revival-from-history (hermes agent stack, old system modules, exiled-exchange + scalpel). Gitignored — see skill `nix-config` ("revive my deleted config" / "retire to archive").
- `drafts/` — flake-framework experiments (flakelight, flake-parts, snowfall-lib host shapes). Not referenced by the flake.
