# nix-config index

One line per entry: what it configures / does. Keep current when files are
added, removed, or move (self-review pass owns this). Paths are relative to
the repo root. Do not index `archive/` or `drafts/` contents — see their
section notes.

## Root

- `flake.nix` — flake entry: inputs (nixpkgs unstable, flakelight, home-manager, plasma-manager, NUR, ragenix, nix-index-database, hermes-agent, …) and host/home registry.
- `hosts/default.nix` — host registry: builds `nixosConfigurations.king` + home-manager configs from `hosts/` and `home-manager/`; machine-independent nixpkgs policy.
- `rebuild.sh` — human activation entrypoint (switch/test/boot + commit flow). Agents verify with nix-agent dry-build/diff; agent-run activation restored 2026-12-09 (nix-agent privilegedAutomation + wrapper-sudo PATH), pending AGENTS.md consolidation; boot/test stay human.
- `plasma-update.sh` — plasma-manager input update helper.
- `secrets/secrets.nix` — ragenix declarations (identities, public keys). Never print secret contents.
- `secrets/*.age` — agenix-encrypted files (github token, context7/lcm/mnemosyne/radiance env + keys, opnsense api, restic backup password, ai-memory pi key, hermes gateway env, openclaw gateway token).

## hosts/king — system configuration

- `default.nix` — host composition root: imports every subdirectory, hostname, user `zachary` (uid 1000, shed shell).
- `ai/default.nix` — AI stack: MCP servers (mcp-nixos, searxng, github, context7, …), huggingface-cli, ptrace sysctl for games.
- `ai/agent_packages.nix` — agent-requested CLI tools (git, yq, ripgrep, zip, …); add only after mcp-nixos availability check.
- `ai/ai-memory.nix` — ai-memory long-term memory server (`services.ai-memory`, flake input tracks upstream `main`): hardened systemd unit, dedicated `ai-memory` user (home = data dir, ProtectHome-safe), LAN bind 0.0.0.0 behind root-bearer auth (agenix `ai_memory_env`; firewall scopes 49374 to 192.168.5.0/24) + login-gated web UI, radiance qwen LLM consolidation (incl. dream pass) + llama.cpp qwen3-embedding sidecar; pi reaches it via the generated hooks + routing skills (`install-hooks --agent pi` built in `king/pi/default.nix`, bumps regenerate, no re-vendoring; authenticates with user-scoped aim_ key `ai_memory_pi_key` out-of-store-symlinked to `~/.local/share/ai-memory/auth-token` — root bearer stays sealed in `ai_memory_env`, no user-readable copy), repo scope pinned by root `.ai-memory.toml`.
- `ai/nix-agent.nix` — nix-agent MCP server (flake input pinned v0.15.0): NixOS/HM operations against this flake (build, diff, eval_config, locate_option, check, generations, switch); `programs.nix-agent.flake` pinned to the repo; `privilegedAutomation` ON for zachary (NOPASSWD dry-activate/switch pinned to this flake + rollback/generation-switch — agent-run activation restored 2026-12-09; sudo resolves to the setuid wrapper via the PATH-prepending MCP wrapper in `king/pi/default.nix`); registered in pi's MCP fleet (`king/pi/default.nix` mcp.json).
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
- `programs/default.nix` — system programs: kdeconnect, xwayland, direnv, shed, nix-index, ydotool, appimage.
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
- `king/default.nix` — king HM root: common + git + hermes + mcp + pi + pi-web (+ plasma when `desktop == "plasma"`).
- `king/git/default.nix` — git identity, LFS, settings.
- `king/mcp.nix` — declarative MCP for HM-managed programs (zed).
- `king/openclaw/default.nix` — openclaw agent gateway (revived 2026-12-09 from the Dec 8 trial): imports the nix-openclaw flake input's HM module (pinned tag v2026.12.3); `openclaw-gateway` systemd **user** service on 0.0.0.0:18789 (`bind = "custom"` + `customBindHost`; boot-wired via `Install.WantedBy`), local mode — no channels, WebUI access only via OPNsense vhost `openclaw.bpf.onl`, agenix token auth; vllm/qwen backend (radiance vLLM at 127.0.0.1:8000); build-time ai-memory plugin generation (`install-hooks --agent openclaw`) + home-scope `.ai-memory.toml` project routing; workspace bootstrap files (SOUL.md = pi's soul.md). Skill: `openclaw`.
- `king/openclaw/plugins/` — `config.plugins` (allowlist, load.paths, entries) split out of `default.nix`, the vendored upstream rtk-rewrite plugin (rtk repo `openclaw/` @ v1.3.0, matching `modules/rtk`): rewrites exec tool calls to `rtk` equivalents; the gateway gets the `rtk` binary via `runtimePackages` for the plugin's `rtk rewrite` delegate; and the self-review plugin (ported from `king/pi/self-review`): watermark-gated `agent_end` forks a reviewer run that edits skills + INDEX.md here, never commits.
- `king/openclaw/mcp.nix` — openclaw `mcp.servers`: pi's MCP fleet copied over (mcp-nixos, nix-agent, context7, codebase-memory, docker, searxng, opnsense, github) + ai-memory bridge; agenix secrets resolved at spawn via wrapper scripts (never in the store). Imported by `king/openclaw/default.nix`.
- `king/openclaw/skills/` — openclaw declarative skills bundle: copy of the pi skill catalog (verbatim at first contact; openclaw-specific adaptations diverge by design, machine-fact fixes stay synced), store-packaged via `runCommand cp -r` and loaded through `skills.load.extraDirs` (lowest precedence tier). Adding a skill = adding a directory; no Nix edit needed.
- `king/hermes/` — hermes-agent (NousResearch) personal agent: gateway + backend user services (dashboard :9119), Electron desktop app, CLI. Flake input `hermes-agent` pinned to tag v1.0.0; the build-affecting subtree (nixpkgs, flake-parts, pyproject-nix, uv2nix, pyproject-build-systems) is pinned to the pre-retirement last-known-good revs — upstream tracks nixos-unstable/default branches that drift out from under their uv2nix python build (shed precedent). Slices: settings.nix (radiance qwen model, delegation ladder, repo-managed skills via external_dirs), plugins/ (advanced-delegation, rtk-rewrite, self-review — replaces the built-in background review, intelligent-tool-break + the plugins allow-list), mcp.nix (MCP fleet; agenix secrets read at spawn, never in the store), ai-memory.nix (build-time hook/skill generation, `--agent hermes`); skins + docs/SOUL.md; repo-managed hermes skills under skills/. agenix `hermes_env` (AI_MEMORY_TOKEN bearer for the ai-memory MCP connection). The singular ai-memory auth-token symlink stays declared once in `king/pi/default.nix`; the plural `auth-tokens/default` is declared here. Retired 2026-12-09 (6fed7f5), revived 2026-12-10.
- `king/pi/default.nix` — pi-coding-agent: radiance provider (qwen, contextWindow/maxTokens 327680; apiKey via `!cat /run/agenix/radiance_api_key`), settings (smart-compact background strategy), npm packages + in-repo extensions (self-review nudge, git-commit-nudge, disk-cleanup, pi-rtk-optimizer), ai-memory pi extension generated at build time (`install-hooks --agent pi` from the flake input, no committed copy; `.source` points at the file inside `$out` — a directory symlink is silently ignored by pi's loader); nix-agent MCP entry spawns via a wrapper prepending `/run/wrappers/bin` to PATH so bare `sudo` hits the setuid wrapper; owns the ai-memory auth-token symlink `~/.local/share/ai-memory/auth-token` (moved here from the retired hermes module — one declaration site). Revived from `archive/pi/` 2026-12-09.
- `king/pi/skills/default.nix` — owns `~/.pi/agent/skills/*` symlinks from the pi skill tree (read-only store: edit repo copies).
- `king/pi/skills/<category>/<name>/SKILL.md` — pi skill catalog (categories: code, home-devices, nix, pi; plus flat `radiance-fleet/`). The `modules` skill category was retired 2026-12-09 — its registry docs now live in `modules/README.md`.
- `king/pi/self-review/index.ts` — self-review nudge extension (edits repo skills + INDEX.md directly, never commits).
- `king/pi/git-commit-nudge/index.ts` — commit-message nudge extension (authorizes staging relevant files in pi sessions).
- `king/pi/disk-cleanup/index.ts` — scratch-file janitor (`/disk-cleanup`; sweeps `/tmp/pi-scratch` after 24h).
- `king/pi-web/default.nix` — pi-web HM systemd user service (LAN 0.0.0.0:8504, no auth — trusted network; firewall opens 8504).
- `king/plasma/default.nix` — plasma HM root: imports plasma-manager + desktop entries.
- `king/plasma/plasma-manager.nix` — plasma-manager: shortcuts, kwin, panel, workspace rules.
- `king/plasma/kde-desktop-entries/default.nix` — xdg desktop entries (dbeaver, …).

## modules — self-maintained packages/NixOS modules (registry: `modules/default.nix`)

- `default.nix` — central registry: key → subdirectory, exposed as `modules` via specialArgs. Docs/patterns/gotchas: `README.md` in this directory.
- `conf-to-nix/` — python tool converting conf files to nix (acquire/main/setup + package).
- `drm-colortemp/` — fixed DRM color temperature for COSMIC (wlr-gamma workaround); `default.nix` = module, `drm-colortemp.nix` = package.
- `helix-trainer/default.nix` — Helix keybinding TUI trainer (FSRS); not in nixpkgs.
- `opnsense-mcp-server/default.nix` — OPNsense firewall MCP server (Python, lucamarien upstream v0.4.2, PyPI sdist, built against sibling fastmcp-slim.nix shim — nixpkgs fastmcp is broken vs mcp 2.x); not in nixpkgs; wired in pi's MCP fleet (replaced the ad-hoc uv-tool install).
- `pi-coding-agent/default.nix` — pi coding-agent CLI (npm @earendil-works/pi-coding-agent 1.8.0); self-maintained to track upstream ahead of nixpkgs; provider catalog restored from the matching pi-ai tarball.
- `pi-subagents/default.nix` — pi delegation extension (npm pi-subagents 0.90.0, prebuilt bundle) + the king defer-wake-while-busy delivery fix (patch script fails loudly if upstream reshapes the bundle).
- `pi-web/pi-web.nix` — pi-web package (npm @agegr/pi-web 0.21.0; tarball ships prebuilt .next, npm build skipped); callPackage'd directly by `king/pi-web` (not in the modules registry).
- `rtk/default.nix` — rtk (Rust token-efficient CLI), tracked ahead of nixpkgs; in `hosts/king/ai/default.nix` systemPackages. Consumed by pi via the `pi-rtk-optimizer` extension (`home-manager/king/pi/default.nix`).
- `update.py` — shared update helper for module packages.

## overlays

- `overlays/rust-app-deps.nix` — appends sqlite/zstd/oniguruma/aws-lc to rust apps' buildInputs (alsa/oniguruma gotcha family).

## desktop-envs — per-DE fragments (selected by `desktop` arg)

- `cosmic/home.nix` — COSMIC home packages (wallpapers).
- `cosmic/host.nix` — COSMIC host side: drm-colortemp import; activation snapshots cosmic-settings.json to `~/Desktop/All/Cosmic-Settings/` (outside the repo — never commits).
- `plasma/default.nix` — plasma home packages.
- `plasma/nixos.nix` — plasma system side: qt platform theme, excluded plasma6 packages.

## Dormant trees (never import, never index their contents)

- `archive/` — retired configs kept for revival-from-history (hermes agent stack [retired 2026-12-09, revived 2026-12-10], pi coding-agent stack [revived 2026-12-09], old system modules, exiled-exchange, scalpel, dropshade [2026-12-09: module + cosmic config]). Gitignored — see skill `nix-config` ("revive my deleted config" / "retire to archive").
- `drafts/` — flake-framework experiments (flakelight, flake-parts, snowfall-lib host shapes). Not referenced by the flake.
