# OpenClaw revival — local-mode gateway on king (2026-12-09)

## Intent

Restore the OpenClaw agent gateway on king, reviving the Dec 8 trial
(`e576d1d` → `ad1e0c5`, removed one hour after landing) rather than building
fresh. The trial was fully working: Home Manager user service, radiance/qwen
backend, ai-memory integration, agenix token auth. The user's stated shape
(2026-12-09): **local mode, no channels — WebUI only**. The removal reason
was never recorded; the user is re-adopting the same shape deliberately, so
the revival reproduces the trial as-is and defers all tuning.

## Goals

- OpenClaw gateway running as a systemd **user** service on king, loopback
  only, token auth, WebUI access. *(Amended 2026-12-09: bind is now
  `0.0.0.0` — the gateway is reverse-proxied by OPNsense as
  `openclaw.bpf.onl`; token auth remains the only gate.)*
- radiance/qwen model backend (127.0.0.1:8000), reusing existing
  `radiance_api_key` agenix secret.
- ai-memory integration exactly as trialed: build-time plugin generation via
  `ai-memory install-hooks --agent openclaw`, home-scope `.ai-memory.toml`
  route pinning (`~/.openclaw/workspace` → `zbellpeppers-nix-config`), MCP
  bridge for memory tools.
- Plugin allowlist discipline (the trial's answer to "openclaw does too
  much"): non-empty `plugins.allow`, bundled plugins enabled by explicit id.
- Restore the `openclaw` pi skill (operating rules for the gateway).

## Non-goals

- Chat channels (Telegram/Discord/WhatsApp/…) — explicitly none.
- System-level NixOS module (`nixosModules.openclaw-gateway` is for headless
  VPS topologies).
- Determinate anything: the Nix installation is untouched; this is one flake
  input + one HM module.
- Adopting prior `~/.openclaw` state — there is none on this box (fresh).
- Phase 2 tuning (below) — separate commits after the revival is healthy.

## Anti-goals

- No `openclaw plugins install/update/uninstall` at runtime —
  `OPENCLAW_NIX_MODE=1` makes those fail by design; config changes go through
  the repo + rebuild.
- No secret values in the nix store or commit messages (agenix paths only).
- No upstream patches — nix-openclaw does not accept PRs; pin and report
  issues upstream via Discord if ever needed.

## Constraints

- nix-openclaw tags sort lexically misleadingly: `v2026.12.3` is the newest
  release tag (resolves to commit `90af261`, current main HEAD, mirroring
  OpenClaw stable v2026.12.3 — the exact version the trial ran).
- Upstream module still renders the systemd unit without an `[Install]`
  section (verified 2026-12-09 against `90af261`); the trial's
  `WantedBy = [ "default.target" ]` override stays.
- The trial's flake input used `nixpkgs.follows` + `home-manager.follows` and
  evaluated cleanly on 2026-12-08; keep that wiring.
- ragenix for secrets; `/run/agenix/` mount points only.

## Decisions (how they were made)

| Decision | Choice | Who / why |
| --- | --- | --- |
| Revive vs rebuild | Revive from `ad1e0c5^` | User pointed at git history; trial was known-good on current upstream version. |
| Channels | None; local mode + WebUI | User, 2026-12-09. |
| Pin | Tag `v2026.12.3` (`github:openclaw/nix-openclaw/v2026.12.3`) | User correction over commit-pin; tag == `90af261` == main HEAD. |
| follows | Keep trial's `nixpkgs` + `home-manager` follows | Proven working Dec 8; overrides the earlier SHA-pin/no-follows proposal. |
| Unit autostart | Keep `WantedBy` override | Verified still needed upstream. |
| SOUL.md | pi's `home-manager/king/pi/soul.md` verbatim | Trial choice; file still exists at that path. |
| Phasing | Phase 1 revive only; Phase 2 tuning after | Each tuning item independent; known-good state first. |

## Implementation (Phase 1)

1. Restore trial tree: `git checkout ad1e0c5^ -- home-manager/king/openclaw/
   secrets/openclaw_gateway_token.age` (module, workspace bootstrap files,
   `ai-memory-home-marker.toml`, secret).
2. Re-add wiring (6 spots, all from `ad1e0c5^` as reference):
   - `flake.nix`: `nix-openclaw` input, `url =
     "github:openclaw/nix-openclaw/v2026.12.3"`, follows nixpkgs +
     home-manager; comment: pinned tag, refresh via
     `nix flake lock --update-input nix-openclaw` to a newer tag.
   - `hosts/default.nix`: `inputs.nix-openclaw.overlays.default` in king's
     overlays (line ~74 in the trial).
   - `home-manager/king/default.nix`: import `./openclaw`.
   - `secrets/secrets.nix`: `openclaw_gateway_token.age` publicKeys entry.
   - `hosts/king/secrets/default.nix`: agenix mount for the token.
   - `home-manager/king/pi/skills/openclaw/SKILL.md`: restore skill; update
     the "User decisions" line (channels: none — WebUI; pin: tag v2026.12.3).
3. `INDEX.md`: restore the openclaw lines (flake inputs, `king/openclaw`,
   secrets list) to match current file states.
4. Eval smoke: `nix eval --raw .#nixosConfigurations.king.config.system.build.toplevel.drvPath`.
5. dry-activate → switch (per nix-verify) → enable the user service if
   activation doesn't autostart it: `systemctl --user enable --now
   openclaw-gateway`.
6. Verify: gateway health on loopback :18789, WebUI login with the agenix
   token, one radiance-backed turn.

## Builder's first check (drift risk)

`ai-memory` tracks main and has moved since Dec 8. Verify
`ai-memory install-hooks --agent openclaw --apply` still emits
`package.json` / `openclaw.plugin.json` / `index.ts` with the same shape the
trial's `runCommand` copies. If drifted: adjust the snippet to current CLI
flags; do not silently pin ai-memory.

## Rollback

Git revert of the revive commit (input, module, secret decl, skill) +
`nixos-rebuild switch` rollback generation. `~/.openclaw` state dir is left
in place (harmless, untracked).

## Phase 2 backlog (post-revival, separate commits)

- Copy pi's MCP server fleet into openclaw (user's last pre-removal request).
- deep-research plugin → searxng instance configuration.
- Drop the browser plugin from the allowlist (user: "we don't need browser").
- rtk for OpenClaw: the agent sets it up for itself (user, 2026-12-09).
  tokenjuice is omitted for OpenClaw entirely — its pi wiring from
  `2026-12-07-tokenjuice-design.md` is unaffected.

## Operating notes

- WebUI: `http://127.0.0.1:18789`, token = `/run/agenix/openclaw_gateway_token`.
- Update path: `nix flake lock --update-input nix-openclaw` → eval smoke →
  switch. Watch for option renames between tags (the module has
  `mkRemovedOptionModule` guards).
- Runtime state (sessions, memory, pairing) lives in `~/.openclaw` and is
  **not** rolled back by generation switches; back it up before downgrades.