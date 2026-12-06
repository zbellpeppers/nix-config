---
name: nix-systemd-hardening
description: "Use when a hardened NixOS systemd service fails or needs env overrides."
author: "Zachary Bell Peppers"
version: "1"
metadata:
  hermes:
    tags: [nix, nixos, systemd, hardening, debugging, environment]
    related_skills: [nix-config, nix-verify]
---

# nix-systemd-hardening

Debug and fix hardened NixOS systemd services — especially the `$HOME`/
environment trap that appears when a service runs as an existing user under
`ProtectHome=`, and how to override a flake module's `serviceConfig` cleanly.

## When to Use

- A service with `User=<existing user>` + `ProtectHome=true` crashes on start.
- Logs show `failed to stat '$HOME/.gitconfig'` (libgit2) or another
  `$HOME`-based fatal error before the service binds its port.
- You need to set/override `Environment=` for a systemd unit that comes from a
  flake module, and want to know it merges without clobbering the sandbox.
- You need to know whether `Environment=HOME=` beats the user-database `HOME`.

## The core trap: `User=` + `ProtectHome=true` + `$HOME`

- With `User=<someone>`, systemd sets `$HOME`/`$LOGNAME`/`$SHELL` from the user
  database (unless `SetLoginEnvironment=false`).
- `ProtectHome=true` makes `/home` inaccessible, so `$HOME=/home/<user>` points
  at a hidden path.
- A tool that stats `$HOME/.gitconfig` (libgit2, used by git-aware apps) gets a
  **hard** error there — not the benign ENOENT it tolerates — and can exit
  fatally before serving.
- Fix: point `HOME` at a directory the service already owns and can reach
  (typically its `StateDirectory`, e.g. `/var/lib/<svc>`). The global-config
  lookup then returns ENOENT ("no global config"), which is non-fatal. This is
  the same `HOME` the module's own dedicated user would get (`home = dataDir`).

## `Environment=` precedence (the non-obvious part)

`Environment=HOME=...` **wins** over the user-database `HOME`. Verified in
systemd source (v262):

- `build_environment()` puts the user-record `HOME` into `our_env`
  (`src/core/exec-invoke.c`).
- Final env is
  `strv_env_merge(params->environment, our_env, joined_exec_search_path,
  pass_env, context->environment, files_env)`.
- `strv_env_merge` -> `env_append` **overrides an existing matching key — last
  set wins** (`src/basic/env-util.c`).
- Order (low -> high): manager env < `our_env` (user-record `HOME`) < PATH <
  `PassEnvironment=` < `Environment=` (`context->environment`) <
  `EnvironmentFile=` (`files_env`). So `Environment=` beats user-DB `HOME`, and
  `EnvironmentFile=` beats `Environment=`.
- `SetLoginEnvironment=` is **not** exposed by NixOS `serviceConfig` (zero hits
  in nixpkgs) — you cannot disable user-record injection declaratively.
  `Environment=` is the only lever, and it is the winning one.

## Overriding a flake module's `serviceConfig` cleanly

Modules build `serviceConfig` with `lib.mkMerge [ ... ]`; it is a typed attrset
and `Environment` is a list option that merges by concatenation. From host
config, add:

```nix
systemd.services.<name>.serviceConfig.Environment = [
  "HOME=/var/lib/<name>"
];
```

This merges without touching the module's hardening (`ProtectHome`,
`ProtectSystem`, `CapabilityBoundingSet`, ...). Verify the merged result:

```
nix eval --impure --expr 'let c = (builtins.getFlake "/path/to/flake").nixosConfigurations.<host>.config.systemd.services.<name>.serviceConfig; in { User = c.User; ProtectHome = c.ProtectHome; Environment = c.Environment; }'
```

(`nix eval --raw` errors on a list — drop `--raw` for list-valued keys.)

## Debug workflow

1. `journalctl -u <svc> -n 50` — find the fatal line (e.g.
   `failed to stat '/home/<user>/.gitconfig'; class=Config`).
2. `systemctl show <svc> -p Environment -p ActiveState -p SubState -p NRestarts
   -p ExecMainPID` — confirm the applied env and that it is `active (running)`
   with `NRestarts=0` (not crash-looping).
3. Read the upstream module from the store to see how `serviceConfig` is built:
   - `nix eval --raw --impure --expr '(builtins.getFlake "/path/to/flake").inputs.<input>.outPath'`
   - `rg -n 'serviceConfig|ProtectHome|Environment' <outPath> --glob '*.nix'`
4. The live process's `/proc/<pid>/environ` is **unreadable** after systemd
   setuid's root->user (the kernel clears the dumpable flag, so even the owner
   gets EACCES without CAP_SYS_PTRACE). Do not rely on it — use
   `systemctl show -p Environment` plus observed behavior instead.
5. Confirm end-to-end: rebuild, `systemctl status <svc>`, check the journal for
   the gone error, and probe the service (e.g. `curl -m5
   http://127.0.0.1:<port>/healthz` expecting 200).

## Pre-existing gotcha spotted in the wild

`StartLimitIntervalSec` / `StartLimitBurst` placed in `[Service]` are ignored by
modern systemd (they belong in `[Unit]`); the unit logs `Unknown key ... in
section [Service]`. Harmless, but the restart rate-limit is then inert. If an
upstream module sets them in `serviceConfig`, that is the cause.

## Related

- `nix-config` — repo layout, rebuild entrypoints, store search.
- `nix-verify` — `agent-nix-rebuild`, `dry-activate`, sudo rules.