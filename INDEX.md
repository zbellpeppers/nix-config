# nix-config index

One line per entry: what it configures / does. Keep current when files are
added, removed, or move (self-review pass owns this). Paths are relative to
the repo root. Do not index `archive/` or `drafts/` contents — see their
section notes.

## Root

- `flake.nix` — flake entry: inputs (nixpkgs unstable, flakelight, home-manager, plasma-manager, NUR, ragenix, nix-index-database, …) and host/home registry.
- `hosts/default.nix` — host registry: builds `nixosConfigurations.king` + home-manager configs from `hosts/` and `home-manager/`; machine-independent nixpkgs policy.
- `agent-rebuild.xsh` — agent rebuild entrypoint (xonsh): build (rootless, nvd vs result) / dry-activate (preview) / test (live apply) / rollback, all flock-serialized; sudo-path subcommands go through the NOPASSWD wrapper in `hosts/king/ai/agent-rebuild.nix`; switch/boot stay human via `rebuild.xsh`. Skill: `nix-rebuild`.
- `rebuild.xsh` — human activation entrypoint (switch/test/boot + commit flow). Agents verify rootless (eval smoke test + nix build + nvd diff); boot/test stay human.
- `plasma-update.xsh` — plasma-manager input update helper.
- `secrets/secrets.nix` — ragenix declarations (identities, public keys). Never print secret contents.
- `secrets/*.age` — agenix-encrypted files (github token, context7/lcm/mnemosyne/radiance env + keys, opnsense api, restic backup password, ai-memory pi key, hermes gateway env). The openclaw gateway token file is retained for a possible revival though no longer declared.

## hosts/king — system configuration

- `default.nix` — host composition root: imports every subdirectory, hostname, user `zachary` (uid 1000, bash shell).
- `ai/default.nix` — AI stack: MCP servers (mcp-nixos, searxng, github, context7, …), huggingface-cli, ptrace sysctl for games.
- `ai/agent-rebuild.nix` — privileged rebuild wrapper: `agent-rebuild-priv` writeShellScript (flake path hardcoded, subcommand allow-list dry-activate/test/rollback) exposed via systemPackages + NOPASSWD sudoers rules pinned to its store path with exact arguments (sudo canonicalizes the sw/bin symlink before matching); rules live only after activation.
- `ai/agent_packages.nix` — agent-requested CLI tools (git, yq, ripgrep, zip, …); add only after mcp-nixos availability check.
- `ai/ai-memory.nix` — ai-memory long-term memory server (`services.ai-memory`, flake input tracks upstream `main`): hardened systemd unit, dedicated `ai-memory` user (home = data dir, ProtectHome-safe), LAN bind 0.0.0.0 behind root-bearer auth (agenix `ai_memory_env`; firewall scopes 49374 to 192.168.5.0/24) + login-gated web UI, radiance qwen LLM consolidation (incl. dream pass) + llama.cpp qwen3-embedding sidecar; pi reaches it via the generated hooks + routing skills (`install-hooks --agent pi` built in `king/pi/ai-memory/default.nix`, bumps regenerate, no re-vendoring; authenticates with user-scoped aim_ key `ai_memory_pi_key` out-of-store-symlinked to `~/.local/share/ai-memory/auth-token` — root bearer stays sealed in `ai_memory_env`, no user-readable copy), repo scope pinned by root `.ai-memory.toml`.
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
- `programs/default.nix` — system programs: kdeconnect, xwayland, direnv, xonsh, nix-index, ydotool, appimage.
- `secrets/default.nix` — ragenix identities + which secrets mount where under `/run/agenix/`.
- `security/default.nix` — apparmor.
- `services/default.nix` — earlyoom, opensnitch firewall, flatpak svc, openssh, irqbalance, keyd; imports `restic.nix`.
- `services/restic.nix` — daily restic backup of `/var/lib/ai-memory` + `~/Desktop/All` to the TrueNAS NFS mount `/mnt/nfs` (`restic-backups-king`, timer 03:30, password from agenix `restic_backup_password`).

## home-manager — user configuration

- `common/default.nix` — shared HM base: imports `configs/` + `services/`, common packages.
- `common/configs/default.nix` — imports the per-tool config modules below.
- `common/configs/foot/default.nix` — foot terminal (runs zellij, maximized).
- `common/configs/helix/default.nix` — helix editor config.
- `common/configs/starship/default.nix` — starship prompt.
- `common/configs/xonsh/` — interactive xonsh config (`default.nix` deploys `rc.xsh` + `aliases.xsh` to `~/.config/xonsh/`; revived 2026-12).
- `common/configs/yazi/default.nix` — yazi file manager (wrapper `y`).
- `common/configs/zed/default.nix` — zed editor (default editor, MCP integration; extensions via HM `extensions` option → registry auto-install).
- `common/configs/zellij/default.nix` — zellij + default layout kdl.
- `common/services/default.nix` — nixos-update-notifier (points at this flake).
- `king/default.nix` — king HM root: common + git + hermes + pi + pi-web (+ plasma when `desktop == "plasma"`).
- `king/git/default.nix` — git identity, LFS, settings.
- `king/hermes/` — hermes-agent (NousResearch) personal agent: gateway + backend user services (dashboard :9119), Electron desktop app, CLI. Flake input `hermes-agent` pinned to tag v1.0.2. Slices: settings.nix (radiance qwen model, delegation ladder, repo-managed skills via external_dirs), plugins/ (advanced-delegation, auto-recall — mem0-style ai-memory turn recall ported from the pi extension, rtk-rewrite, self-review — replaces the built-in background review, intelligent-tool-break + the plugins allow-list), mcp.nix (MCP fleet; agenix secrets read at spawn, never in the store), ai-memory.nix (build-time hook/skill generation, `--agent hermes`); skins + docs/SOUL.md; repo-managed hermes skills under skills/ grouped by category — nix/, code/, home-devices/, hermes/, docker/ (nix-agent skill dropped — the tool was purged in b65d962e; nix-config + nix-rebuild re-synced from the pi catalog 2026-12-11, replacing the stale nix-verify). agenix `hermes_env` (AI_MEMORY_TOKEN bearer for the ai-memory MCP connection). The singular ai-memory auth-token symlink stays declared once in `king/pi/default.nix`; the plural `auth-tokens/default` is declared here. The NoNewPrivileges override is gone (it existed for the purged nix-agent sudo path). Revived 2026-12-11 from the purge-era snapshot (0c5d0ce0^), bumped v1.0.0→v1.0.2.
- `king/hermes/skills/<category>/<name>/SKILL.md` — repo-managed hermes skill catalog (categories: nix, code, home-devices, hermes, docker), exposed READ-ONLY at runtime via `skills.external_dirs`; edit the repo copy, never the installed store path (add/edit workflow: skill `hermes-skills`).
- `king/pi/default.nix` — pi-coding-agent: radiance provider (qwen, contextWindow/maxTokens 262144 = radiance max-model-len; apiKey via `!cat /run/agenix/radiance_api_key`), settings (smart-compact background strategy), npm packages + extensions assembled from `king/pi/extensions/default.nix` + npm names + `"-builtin:tool-search"` (built-in BM25 tool_search disabled; semantic-tool-search is the sole deferred-tool loader); imports `king/pi/mcp.nix` + `king/pi/ai-memory/`. Revived from `archive/pi/` 2026-12-09.
- `king/pi/extensions/default.nix` — the nix-wired extension list (in-repo dirs), imported by `default.nix` into `settings.extensions`; npm-named extensions stay in `default.nix`.
- `king/pi/mcp.nix` — hand-maintained pi MCP config: renders `~/.pi/agent/mcp.json` (imported by `default.nix`); per-server `exposure`/`toolExposure`, agenix secrets via `!…` shell resolution.
- `king/pi/skills/default.nix` — owns `~/.pi/agent/skills/*` symlinks from the pi skill tree (read-only store: edit repo copies).
- `king/pi/skills/<category>/<name>/SKILL.md` — pi skill catalog (categories: code, home-devices, nix, pi; plus flat `radiance-fleet/`). The `modules` skill category was retired 2026-12-09 — its registry docs now live in `modules/README.md`. Skill `nix-verify` merged into `nix-rebuild` 2026-12-10 (verification + rebuild + sudo are one workflow).
- `king/pi/extensions/self-review/index.ts` — self-review nudge extension: parent captures inline (no subagent) — reflect on the window, dedup against ai-memory, route each lesson to exactly one place (repo skill or ai-memory page); long-session turn bypass; watermark state persisted across restarts.
- `king/pi/extensions/soul/` — soul extension: `index.ts` injects `soul.md` (beside it in the store copy) verbatim into the system prompt; replaces npm:pi-soul.
- `king/pi/extensions/git-commit-nudge/index.ts` — commit-message nudge extension (authorizes staging relevant files in pi sessions); churn filter + `pathOf` exported, covered by `churn.test.ts` (`node --test home-manager/king/pi/extensions/git-commit-nudge/churn.test.ts`).
- `king/pi/extensions/disk-cleanup/index.ts` — scratch-file janitor (`/disk-cleanup`; sweeps `/tmp/pi-scratch` after 24h).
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
- `drm-colortemp/` — fixed DRM color temperature for COSMIC (wlr-gamma workaround); `default.nix` = module, `drm-colortemp.nix` = package.
- `helix-trainer/default.nix` — Helix keybinding TUI trainer (FSRS); not in nixpkgs.
- `opnsense-mcp-server/default.nix` — OPNsense firewall MCP server (Python, lucamarien upstream v0.4.2, PyPI sdist, built against sibling fastmcp-slim.nix shim — nixpkgs fastmcp is broken vs mcp 2.x); not in nixpkgs; wired in pi's MCP fleet (replaced the ad-hoc uv-tool install).
- `pi-coding-agent/default.nix` — pi coding-agent CLI (npm @earendil-works/pi-coding-agent); self-maintained to track upstream ahead of nixpkgs; provider catalog restored from the matching pi-ai tarball.
- `pi-web/pi-web.nix` — pi-web package (npm @agegr/pi-web 0.22.1; tarball ships prebuilt .next, npm build skipped; vendored package-lock.json for `npm ci`); callPackage'd directly by `king/pi-web` (not in the modules registry).
- `rtk/default.nix` — rtk (Rust token-efficient CLI), tracked ahead of nixpkgs; in `hosts/king/ai/default.nix` systemPackages. Consumed by pi via the `pi-rtk-optimizer` extension (`home-manager/king/pi/default.nix`).
- `update.py` — shared update helper for module packages.
- `xonsh-prewarmed/default.nix` — anki-code xonsh-prewarmed wrappers (screen/tmux/zellij reserved-session launchers); pinned to the xontribs xonsh in `hosts/king/packages/default.nix`.
- `xonsh-xontribs.nix` — single source of truth for xonsh Python env (vox/jedi/direnv + xontrib-engine-autosuggest); consumed by `programs.xonsh` in `hosts/king/programs/default.nix`.
- `xontrib-engine-autosuggest/` — self-maintained xontrib: fish-style gray autosuggestions (history first, xonsh completion-engine fallback); loaded from `rc.xsh`, installed via `xonsh-xontribs.nix`.

## overlays

- `overlays/rust-app-deps.nix` — appends sqlite/zstd/oniguruma/aws-lc to rust apps' buildInputs (alsa/oniguruma gotcha family).

## desktop-envs — per-DE fragments (selected by `desktop` arg)

- `cosmic/home.nix` — COSMIC home packages (wallpapers).
- `cosmic/host.nix` — COSMIC host side: drm-colortemp import; activation snapshots cosmic-settings.json to `~/Desktop/All/Cosmic-Settings/` (outside the repo — never commits).
- `plasma/default.nix` — plasma home packages.
- `plasma/nixos.nix` — plasma system side: qt platform theme, excluded plasma6 packages.

## Dormant trees (never import, never index their contents)

- `archive/` — retired configs kept for revival-from-history (openclaw gateway stack [benched 2026-12-11: too many issues, chiefly no ai-memory support], pi coding-agent stack [revived 2026-12-09], old system modules, exiled-exchange, scalpel, dropshade [2026-12-09: module + cosmic config], pi-subagents [2026-12-11: self-review went inline]). Gitignored — see skill `nix-config` ("revive my deleted config" / "retire to archive").
- `drafts/` — flake-framework experiments (flakelight, flake-parts, snowfall-lib host shapes). Not referenced by the flake.
