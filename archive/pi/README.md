# archive/pi — pi coding-agent stack (retired 2026-12-08, revived 2026-12-09)

The pi coding agent (CLI, web UI, extensions, skill catalog, soul) was
shelved 2026-12-08 in favor of hermes-agent, then revived 2026-12-09 to run
alongside it. Revived trees (`git mv`'d back, history intact):

    home-manager/king/pi          (CLI config, extensions, skill catalog, soul)
    home-manager/king/pi-web      (web UI user service, LAN :8504)
    modules/pi-coding-agent       (self-maintained CLI package)
    modules/pi-subagents          (self-maintained, king defer-wake fix)
    modules/pi-web                (self-maintained web UI package)

Wiring re-added at revival: `home-manager/king/default.nix` imports `./pi` +
`./pi-web`; `modules/default.nix` registry entries (pi-coding-agent,
pi-subagents); firewall TCP 8504 (`hosts/king/network/default.nix`); agenix
`radiance_api_key` mount restored (`hosts/king/secrets/default.nix` — pi's
provider reads it via `!cat`). The `ai_memory_pi_key` secret stays shared with
hermes. pi's `~/.local/share/ai-memory/auth-token` symlink is NOT re-declared
here: `home-manager/king/hermes/ai-memory.nix` owns both symlinks (shared data
dir, one declaration site — the two agents share the user-scoped aim_ key).

## Still archived

- `modules/tokenjuice` — shelved 2026-12-08 (rtk won the one-slot token-cost
  decision for hermes). Revival: `git mv archive/pi/modules/tokenjuice
  modules/tokenjuice` + re-add to the `modules/default.nix` registry +
  `hosts/king/ai/default.nix` systemPackages. pi's vendored tokenjuice
  extension (`home-manager/king/pi/tokenjuice/tokenjuice.js`) rides with the
  pi tree and is a self-contained bundle — it does not need the CLI.
- Runtime-state backup: `~/Desktop/All/pi-runtime-backup-2026-12-08.tar.zst`.

Retired 2026-12-08 with user approval ("Lets go ahead and shelf pi");
revived 2026-12-09.