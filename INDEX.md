# nix-config index

One line per entry: what it configures / does. Keep current when files are
added, removed, or move (self-review pass owns this). Paths are relative to
the repo root. Do not index `archive/` or `drafts/` contents — see their
section notes.

## Root

- `flake.nix` — flake entry: inputs (nixpkgs unstable, flakelight, home-manager, plasma-manager, NUR, ragenix, nix-agent, nix-index-database, …) and host/home registry.
- `hosts/default.nix` — host registry: builds `nixosConfigurations.king` + home-manager configs from `hosts/` and `home-manager/`; machine-independent nixpkgs policy.
- `rebuild.nu` — human activation entrypoint (nushell): switch/test/boot + commit flow + nvd diff; `nr*` aliases in the nushell config target it. Agents verify/apply via nix-agent (skill `nix-agent`); boot/test stay human.
- `docs/designs/` — dated design docs (brainstorming-skill output); one file per approved design.
- `secrets/secrets.nix` — ragenix declarations (identities, public keys). Never print secret contents.
- `secrets/*.age` — agenix-encrypted files (github token, context7/lcm/mnemosyne/radiance env + keys, opnsense api, restic backup password, ai-memory pi key, hermes gateway env, trilium api key).

## hosts/king — system configuration

- `default.nix` — host composition root: imports every subdirectory, hostname, user `zachary` (uid 1000, bash shell).
- `ai/default.nix` — AI stack: MCP servers (mcp-nixos, searxng, github, context7, …), huggingface-cli, ptrace sysctl for games; `programs.nix-agent` (flake pin drives the NOPASSWD sudoers narrowing + wrapped systemPackages binary; the pi MCP entry in `king/pi/mcp/default.nix` consumes the raw flake package with its own env pin). Radiance container moved to `ai/radiance/default.nix` 2026-12-12.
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
- `programs/default.nix` — system programs: kdeconnect, xwayland, direnv, nix-index, ydotool, appimage.
- `secrets/default.nix` — ragenix identities + which secrets mount where under `/run/agenix/`.
- `security/default.nix` — apparmor.
- `services/default.nix` — earlyoom, opensnitch firewall, flatpak svc, openssh, irqbalance, keyd; imports `restic.nix`.
- `services/restic.nix` — daily restic backup of `/var/lib/ai-memory` + `~/Desktop/All` + `~/College` to the TrueNAS NFS mount `/mnt/nfs` (`restic-backups-king`, timer 03:30, password from agenix `restic_backup_password`).

## home-manager — user configuration

- `common/default.nix` — shared HM base: imports `configs/` + `services/`, common packages.
- `common/configs/default.nix` — imports the per-tool config modules below.
- `common/configs/foot/default.nix` — foot terminal (runs zellij, maximized).
- `common/configs/helix/default.nix` — helix editor config.
- `common/configs/nushell/` — interactive nushell config (`default.nix` deploys `config.nu` + `env.nu` + `themes/onedark.nu` to `~/.config/nushell/`; starship prompt + zoxide + fish-style `hinter.closure` autosuggestions; One Dark Pro theme applied in `config.nu` with `highlight_resolved_externals` typo-red; `enable = true`). Active interactive shell since 2026-12-12 (foot → zellij → nu).
- `common/configs/nushell/themes/onedark.nu` — vendored One Dark Pro highlighting theme (nu_scripts; local: auto-activate tail stripped — nu colors only, no terminal repaint, `update terminal` kept for a future foot switch; `shape_external` red bold so unresolved/typo'd commands differ from resolved ones, unlike upstream's all-cyan).
- `common/configs/starship/default.nix` — starship prompt.
- `common/configs/yazi/default.nix` — yazi file manager (wrapper `y`).
- `common/configs/zed/default.nix` — zed editor (default editor, MCP integration; extensions via HM `extensions` option → registry auto-install).
- `common/configs/zellij/default.nix` — zellij + default layout kdl.
- `common/services/default.nix` — nixos-update-notifier (points at this flake).
- `king/default.nix` — king HM root: common + git + pi + pi-web (+ plasma when `desktop == "plasma"`).
- `king/git/default.nix` — git identity, LFS, settings.
- `king/pi/default.nix` — pi-coding-agent: radiance provider (qwen, contextWindow 327680 = radiance max-model-len; maxTokens 65536 output cap; apiKey via `!cat /run/agenix/radiance_api_key`), settings (native compaction ON — pi-vcc algorithmic compactor hooks session_before_compact: no LLM calls, transcript preserved via vcc_recall), npm packages + extensions assembled from `king/pi/extensions/default.nix` + npm names + vendored `rtk/rtk.ts`; declarative `~/.config/rtk/config.toml` (recall sqlite, telemetry off, write-class exclude_commands); imports `king/pi/mcp/` + `king/pi/ai-memory/`. `appendSystem` = `king/pi/SYSTEM.md` (→ `~/.pi/agent/APPEND_SYSTEM.md` store symlink). Revived from `archive/pi/` 2026-12-09.
- `king/pi/top-of-mind.md` — global standing instructions injected by the top-of-mind extension (→ `~/.pi/agent/top-of-mind.md` store symlink via `home.file` in `default.nix`); per-cwd content lives in each repo's `.pi/top-of-mind.md`.
- `king/pi/rtk/rtk.ts` — vendored rtk pi extension (rtk 1.3.0 `rtk init --agent pi --global` output, wired in `king/pi/default.nix` settings.extensions): rewrite-only bash compaction (`rtk rewrite` per command; recall sqlite recovers elided output byte-faithfully). Probe-verified 11/11 round-trip 2026-12-15; write-class commands excluded via `[hooks] exclude_commands`. Replaces tokenjuice (archived 2026-12-15 → `archive/pi/tokenjuice/`).
- `king/pi/extensions/default.nix` — the nix-wired extension list (in-repo dirs), imported by `default.nix` into `settings.extensions`; npm-named extensions stay in `default.nix`.
- `king/pi/mcp/default.nix` — pi MCP fleet: renders `~/.pi/agent/mcp.json` (all servers + default exposures — currently all deferred, agenix secrets via `!…` shell resolution) AND each project's `.pi/mcp.json` override (`home.file` store symlinks into `~/nix-config/.pi/` and `~/College/.pi/`; project entries override enabled/exposure/toolExposure only, rest inherited by name). Pi reads a project override only after project trust.
- `king/pi/mcp/mcp-nix-config.nix` — exposure overrides for pi sessions in ~/nix-config: nix-agent loop tools (eval_config/diff/switch) + mcp-nixos `nix` direct; `nix_versions` stays deferred.
- `king/pi/mcp/mcp-college.nix` — exposure overrides for pi sessions in ~/College: trilium + arxiv direct (notes/papers loop); anki stays deferred (53 tools).
- `king/pi/skills/default.nix` — owns `~/.pi/agent/skills/*` symlinks from the pi skill tree (read-only store: edit repo copies); renders the skills INDEX.md into `programs.pi-coding-agent.context` (~/.pi/agent/AGENTS.md) and eval-fails on tree↔scopes.nix drift (flat skills forbidden under the category taxonomy).
- `king/pi/skills/scopes.nix` — per-skill {scope, direct, blurb}: single source for the INDEX generator, the skill-scope pruning extension (pending), and the drift lint. scope: universal | machine | project:<abs-path>; direct = full description stays in the prompt, deferred = one-line index entry (skill_search finds it).
- `king/pi/skills/{web,college-research}/.gitkeep` — placeholder category dirs (empty until first skill; web = planned searxng search skill, college-research = ~/College-scoped).
- `king/pi/skills/<category>/<name>/SKILL.md` — pi skill catalog (categories: code, planning, homelab, nixos, mcp, pi, radiance, automation). 2026-12-14 reorg: old code/home-devices/nix + flat layout → topic categories; renames homelab-ssh→`ssh`, homelab-opnsense→`opnsense`, opnsense-nginx-vhosts→`nginx-vhosts`, radiance-fleet→`fleet` (frontmatter + cross-refs swept; SYSTEM.md updated). History: The `modules` skill category was retired 2026-12-09 — its registry docs now live in `modules/README.md`. Skill `nix-verify` merged into `nix-rebuild` 2026-12-10; `nix-rebuild` itself removed 2026-12-12 — the vendored upstream `nix-agent` skill covers the tools, machine-specific quirks live in ai-memory page `notes/king-nix-rebuild-quirks`. Skill `code/shell-scripting` (nushell scripting, the unified shell) added 2026-12-12. Skill `pi/pi-tools` (tool-catalog management: where tool definitions live, exposure modes, add/remove from context, ai-memory description overrides) added 2026-12-12, renamed `pi/pi-mcp` 2026-12-13. Skill `kitsune-browser/` (flat; Kitsune browser automation — agent drives the user's open FireDragon through the Kitsune extension + kitsune-mcp server, vendored from upstream v0.9.1) added 2026-12-13. Skill audit 2026-12-13: `pi/pi-extension-dev` (in-repo TS extension authoring — state/lifecycle, gate scanning, TS-load verification, API-seam probing) split out of `pi-config`; `pi-config` also shed tool-quirks/MCP-server-quirks (→ ai-memory `gotchas/pi-harness-tool-quirks.md` + `gotchas/pi-mcp-server-quirks.md`) and deferred-tool/exposure-tiering (→ `pi-tools`); `nix-agent/TESTING.md` removed (unreferenced); `home-devices/nginx-vhosts/` dir renamed → `opnsense-nginx-vhosts/` to match frontmatter; live-state moved out of `homelab-opnsense`/`ai-memory`/`nix-config` into ai-memory pages (`notes/opnsense-live-state.md`, `notes/embedding-model-benchmarks.md`, `notes/nix-config-revival-incidents.md`, `procedures/age-rekey-rotated-host-key.md`). Skill `pi/pi-mcp` (MCP server fleet: declarations, secrets, packaging, per-project `.pi/mcp.json` overrides, hot-patch, stdio/HTTP probes, non-portable description overrides) split out of `pi-config` 2026-12-13, folded back into the catalog skill and renamed `pi-mcp` the same day (one skill: MCP fleet + tool catalog; dated tiering/experiment history → ai-memory `notes/pi-tool-catalog-history.md`; skill body carries no snapshot — read live mcp.json).
- `king/pi/extensions/self-review/index.ts` — settle-time gates extension (git-commit-nudge folded in 2026-12-12): self-review capture nudge (parent captures inline — mandatory first action grounds the window via memory_read_session_observations (2026-12-12; survives compaction), then reflect on the window, dedup against ai-memory, route each lesson to exactly one place; task answer saved to a /tmp/agents scratch file and the capture closes with ONE combined report — answer verbatim + review summary — so the review never swallows it; long-session turn bypass; watermark state persisted across restarts) + commit-message nudge (authorizes staging relevant files in pi sessions); capture-pass turns are excluded from the commit gate's interval count and completion scan. Churn filter + `pathOf` + `lastAssistantText` exported, covered by `churn.test.ts` (`node --test home-manager/king/pi/extensions/self-review/churn.test.ts`).
- `king/pi/extensions/soul/` — soul extension: `index.ts` injects `soul.md` (beside it in the store copy) verbatim into the system prompt; replaces npm:pi-soul.
- `king/pi/extensions/tool-search/index.ts` — embedder-backed `tool_search` replacement (built-in BM25 disabled via `-builtin:tool-search` in `king/pi/default.nix`; pi's MCP extension activates + waits-for-servers for a same-name tool that declares `reachesTools`, which this does): qwen3-embed (radiance `/v1/embeddings`, key from `/run/agenix/radiance_api_key`) + lexical bonus over the WHOLE catalog — not-yet-declared (deferred/codemode) matches activated via `setActiveTools`, already-declared ones (direct MCP tools, built-ins) echoed back tagged "(already declared — call directly)" so a search never misses a tool that was in context all along; lexical-only fallback when the embedder is down. Env: `PI_TS_*`. Replaces the 2026-12-12 `semantic-tool-search` (removed then because it wasn't named `tool_search`; revived same day under the native name with the already-declared echo).
- `king/pi/extensions/tool-search/bench/` — calibration bench for the `PI_TS_*` gates (pure repo tooling, not wired into the build): `bench.mjs` runs `../index.ts` with floors disabled (limit=10, mocked pi, prod embed cache) over a relevant/ambiguous/junk query battery and reports top-1-by-kind min/max; `probe-dump.ts` snapshots the live catalog to `catalog.json` (generated, gitignored); `README.md` documents the flow + the 2026-12-12 baseline (junk ceiling 0.746 / relevant minimum 0.807 → 0.75 / 0.80 / override 0.70).
- `king/pi/extensions/skill-search/index.ts` — embedder-backed semantic skill discovery (`skill_search`, direct exposure): ranks the `loadSkills` catalog for the session cwd (global `~/.pi/agent/skills` + project `.pi/skills` — the same scan as the system prompt; `disable-model-invocation` skills excluded) via radiance embed + lexical bonus, returning name/score/path/description-snippet pointers — read-to-load, no activation (unlike tool_search); disk-cached embeddings keyed by model+text (`~/.cache/pi/skill-search/`), lexical-only fallback when the embedder is down. Bands: ≥ `PI_SS_SHOW_MIN` (0.8) shows; `override_results` drops the floor to 0.7, tagged `[weak]`. Env: `PI_SS_*`.
- `king/pi/extensions/skill-scope/index.ts` — per-cwd skill prompt pruning (route B, 2026-12-14): `before_agent_start` filters `systemPromptOptions.skills` (fresh per-run copy — no base leakage) to direct∩scope per `skills/scopes.nix`, shipped as `scopes.json` beside it via a runCommand bundle in `extensions/default.nix`. Deferred skills stay catalog-visible: context INDEX + skill_search + `/skill:name` all read the full catalog. Fail-open on unmapped skills / missing mapping; broken gate is a silent no-op.
- `king/pi/extensions/auto-recall/index.ts` — mem0-style turn preflight: on each substantive user message injects a memory briefing (memory_query top-8 hits via local ai-memory HTTP MCP, summarized by our own summarize-only radiance chat call — the server's answer:true synthesis answers the query instead of reporting memory; INSUFFICIENT → inject nothing, summary-call failure → durable-first snippet list) + semantic tool top-3 at ≥ 0.8 cosine (activates ≥ 0.95; lists 0.8–0.95 without activating; drops below 0.8); both timeout-bounded, silently skip on failure.
- `king/pi/extensions/top-of-mind/index.ts` — goose-TOM-style standing reminder (design: `docs/designs/2026-12-15-top-of-mind-design.md`): `before_agent_start` (user runs only) appends a persistent custom message merging global `~/.pi/agent/top-of-mind.md` + per-cwd `.pi/top-of-mind.md` (ancestor-walked, deepest last) + `PI_TOP_OF_MIND` env; 64 KB/source cap, tail append keeps the prefix cache, re-read every run (content edits need no rebuild).
- `king/pi/ai-memory/default.nix` — ai-memory pi integration module (imported by `king/pi/default.nix`): builds the bridge extension at build time (`install-hooks --agent pi` from the flake input, no committed copy; `.source` points at the file inside `$out` — a directory symlink is silently ignored by pi's loader), post-patches the generated bridge to swap in reviewed tool descriptions via `ai-memory-patch-bridge.py` (build fails loudly on upstream anchor drift), and declares the auth-token out-of-store symlink `~/.local/share/ai-memory/auth-token` (one declaration site).
- `king/pi/ai-memory/ai-memory-descriptions.json` — reviewed condensed descriptions for 8 ai-memory tools — the 4 direct ones pay first-turn token cost; deferred tools use theirs when tool_search loads them; injected into the generated bridge at build time by `ai-memory-patch-bridge.py`.
- `king/pi/ai-memory/ai-memory-patch-bridge.py` — build-time bridge patcher: swaps the pass-through `description: tool.description` for the override map; asserts on both anchors so an ai-memory bump that moves them fails the build instead of silently dropping overrides.
- `king/pi/extensions/ai-memory-reaper/index.ts` — on `session_start` (reason new/startup) finalizes this project's stale ai-memory pi sessions: newest non-current session only past 10min of transcript silence (LEAVE_BEHIND_QUIET_MS), older ones past 1h; root token + --all-owners, best-effort/silent.
- `king/pi-web/default.nix` — pi-web HM systemd user service (LAN 0.0.0.0:8504, no auth — trusted network; firewall opens 8504).
- `king/plasma/default.nix` — plasma HM root: imports plasma-manager + desktop entries.
- `king/plasma/plasma-manager.nix` — plasma-manager: shortcuts, kwin, panel, workspace rules.
- `king/plasma/kde-desktop-entries/default.nix` — xdg desktop entries (dbeaver, …).

## modules — self-maintained packages/NixOS modules (registry: `modules/default.nix`)

- `default.nix` — central registry: key → subdirectory, exposed as `modules` via specialArgs. Docs/patterns/gotchas: `README.md` in this directory.
- `anki-mcp-server/default.nix` — Anki MCP server (Node/TS, ankimcp upstream v0.28.0, codeload tarball + npmDepsHash, nest build); stdio bridge to AnkiConnect :8765; not in nixpkgs; wired in pi's MCP fleet.
- `arxiv-mcp-server/default.nix` — arXiv literature MCP server (Python, blazickjp upstream v0.8.2, PyPI sdist; pinned to `mcp_1` — nixpkgs `mcp` is 2.x, server requires <2.0); not in nixpkgs; wired in pi's MCP fleet.
- `conf-to-nix/` — python tool converting conf files to nix (acquire/main/setup + package).
- `helix-trainer/default.nix` — Helix keybinding TUI trainer (FSRS); not in nixpkgs.
- `kitsune-mcp/default.nix` — Kitsune browser-automation MCP server (Python, junyeong-nero upstream v0.9.1, kitsune-browser PyPI sdist + postPatch'd `kitsune-browser-mcp` wrapper entry points; mcp extra pinned to `mcp_1`); not in nixpkgs; wired in pi's MCP fleet; companion extension installed manually in FireDragon (profile state, not policy).
- `mcp-nixos/default.nix` — override of nixpkgs' mcp-nixos: anchor-asserted postPatch swaps the `nix` tool docstring for the condensed `description.txt` (~920→~440 tok; direct in nix-config); companions `patch-description.py` + `description.txt`; wired in pi's MCP fleet.
- `opnsense-mcp-server/default.nix` — OPNsense firewall MCP server (Python, lucamarien upstream v0.4.2, PyPI sdist, built against sibling fastmcp-slim.nix shim — nixpkgs fastmcp is broken vs mcp 2.x); not in nixpkgs; wired in pi's MCP fleet (replaced the ad-hoc uv-tool install).
- `pi-web/pi-web.nix` — pi-web package (npm @agegr/pi-web 0.22.2; tarball ships prebuilt .next, npm build skipped; vendored package-lock.json for `npm ci`); callPackage'd directly by `king/pi-web` (not in the modules registry).

## overlays

- `overlays/rust-app-deps.nix` — appends sqlite/zstd/oniguruma/aws-lc to rust apps' buildInputs (alsa/oniguruma gotcha family).

## desktop-envs — per-DE fragments (selected by `desktop` arg)

- `cosmic/home.nix` — COSMIC home packages (wallpapers).
- `cosmic/host.nix` — COSMIC host side: activation snapshots cosmic-settings.json to `~/Desktop/All/Cosmic-Settings/` (outside the repo — never commits).
- `plasma/default.nix` — plasma home packages.
- `plasma/nixos.nix` — plasma system side: qt platform theme, excluded plasma6 packages.

## Dormant trees (never import, never index their contents)

- `archive/` — retired configs kept for revival-from-history (pi coding-agent stack [revived 2026-12-09], old system modules, exiled-exchange, scalpel, dropshade [2026-12-09: module + cosmic config], pi-subagents [2026-12-11: self-review went inline], hermes-agent stack [2026-12-12: self-maintenance whittling], pi-coding-agent package module [2026-12-12: terminal CLI tracks nixpkgs 1.8.0; pi-web bundles its own 1.10.0], drm-colortemp [2026-12-12: COSMIC color-temp daemon, machine moved to Plasma]. Gitignored — see skill `nix-config` ("revive my deleted config" / "retire to archive").
- `drafts/` — flake-framework experiments (flakelight, flake-parts, snowfall-lib host shapes). Not referenced by the flake.
