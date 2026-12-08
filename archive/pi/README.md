# archive/pi — pi coding-agent stack (retired 2026-12-08)

The pi coding agent (CLI, web UI, extensions, skill catalog, soul) was
shelved in favor of hermes-agent as the box's agent. Nothing here is
imported by the flake; the trees below are `git mv`'d originals with
history intact.

## Revival

`git mv` each tree back to its original path, then re-wire (read the
retiring commit's diff for the exact lines):

    git mv archive/pi/home-manager/king/pi     home-manager/king/pi
    git mv archive/pi/home-manager/king/pi-web home-manager/king/pi-web
    git mv archive/pi/modules/pi-coding-agent  modules/pi-coding-agent
    git mv archive/pi/modules/pi-subagents     modules/pi-subagents
    git mv archive/pi/modules/pi-web           modules/pi-web
    git mv archive/pi/modules/tokenjuice       modules/tokenjuice

Wiring points removed at retirement:

- `home-manager/king/default.nix` — imports `./pi`, `./pi-web`
- `modules/default.nix` — `pi-coding-agent`, `pi-subagents` registry entries
- `hosts/king/network/default.nix` — firewall TCP 8504 (pi-web dashboard)

Notes:

- `programs.pi-coding-agent` is an upstream home-manager module — it
  survives the retirement; only this repo's configuration of it is gone.
- pi's ai-memory client was generated at build time from the ai-memory
  flake input (`install-hooks --agent pi`); hermes keeps its own
  generated hooks (`home-manager/king/hermes/ai-memory.nix`).
- The `ai_memory_pi_key` agenix secret (user-scoped aim_) is shared —
  legacy name; hermes still uses it (`auth-tokens/default` symlink).
- The `radiance_api_key` mount was removed 2026-12-08 (pi was its only
  consumer; radiance serves loopback no-auth). The `.age` file and its
  `secrets/secrets.nix` recipient entry are kept for revival.
- The pi skill catalog (28 SKILL.md files) lives here; hermes' adapted
  copies are at `home-manager/king/hermes/skills/`.
- tokenjuice CLI was shelved 2026-12-08 too — rtk-rewrite won the
  one-slot token-cost decision (first-party hermes plugin, already
  enabled). Revival: `git mv archive/pi/modules/tokenjuice
  modules/tokenjuice` + re-add to `modules/default.nix` registry +
  `hosts/king/ai/default.nix` systemPackages. Its vendored pi
  extension rides with the pi tree above.
- Runtime-state backup: `~/Desktop/All/pi-runtime-backup-2026-12-08.tar.zst`.

Retired 2026-12-08 with user approval ("Lets go ahead and shelf pi").