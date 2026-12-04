---
name: nix-verify
description: "Use when verifying nix-config changes via agent rebuilds."
author: "Zachary Bell Peppers"
version: "2"
metadata:
  hermes:
    tags: [nix, nixos, rebuild, verification]
    related_skills: [nix-config]
---

# nix-verify

Verify nix-config changes with agent rebuilds; know which rebuild paths exist and which need sudo.

## When to Use

- After editing the nix-config flake (hosts/king, home-manager/king, modules/, overlays/), before calling the change done.
- When it is unclear why sudo fails — or must not be used — in an agent session.

## Verifying a change (in-sandbox, no sudo)

1. If you created new files (or new dirs whose files the flake imports), run `git add -N .` first — the flake imports via a git snapshot and untracked/new files are invisible (imports fail with "does not exist in Git repository"). Modified tracked files are visible in a dirty tree.
2. Run `agent-nix-rebuild build` (pre-authorized, rootless, works under NoNewPrivs): a plain `nix build` of the system toplevel from the repo. `dry-build` is eval-only, no store builds. Both are inert validation — no activation, /etc/nixos untouched.
3. Read the build log: the toplevel appears as `.../nixos-system-king-<rev>.drv`. The "Git tree ... is dirty" warning is expected and benign.
4. Inspect the built toplevel — `agent-nix-rebuild build` leaves a `~/nix-config/result` symlink (gitignored) pointing at the toplevel it just built, so use that as `<toplevel>`. Units live under `<toplevel>/systemd/` in this layout (not `nixosUnits/`); `fd -H 'pattern' ~/nix-config/result` finds the artifacts (unit files, etc/ entries). Zero hits where a change should land = the change is not in effect.
5. A successful build is NOT activation. The live system stays on the current generation until a human runs `./rebuild.sh` (nrs=switch, nrt=test, nrb=boot; switch/boot also commit and push). Never activate, commit, or push from the sandbox.

## Sudo quirks

- Store `sudo` (`/run/current-system/sw/bin/sudo`) is unusable: the immutable store cannot permit setuid, so it errors "sudo must be owned by uid 0 and have the setuid bit set". Never call it.
- Working sudo = the setuid wrapper `/run/wrappers/bin/sudo` (mode 4511). xonsh agent sessions are non-login and don't source /etc/profile, and the harness PATH lacks /run/wrappers/bin — plain `sudo` can resolve to the broken store binary. Always call the wrapper by full path.
- In agent sandboxes (NoNewPrivs) setuid wrappers cannot escalate at all: sudo fails with `no new privileges flag is set`. Don't try sudo there — the rootless `agent-nix-rebuild` above is the only in-sandbox option.
- Root path (user's own shell only): `/run/wrappers/bin/sudo /etc/agent-nix-rebuild <build|dry-build>` — sudoers rule is NOPASSWD for zachary; it runs `nixos-rebuild --flake ~/nix-config` (no /etc/nixos sync). `nixos-rebuild test`/`dry-activate` are likewise user-shell only, since they activate.

## Pitfalls

- `nix path-info <file.drv>` returns the drv path, not its outputs. Read the `Derive([("out","/nix/store/...` line at the top of the drv file to get the output path.
- This box's Nix (fork) `builtins.getFlake` does not expose standard flake attributes (`.inputs`/`.name` fail). To find the current system's nixpkgs source: `nix path-info -rS /run/current-system | grep -oE '/nix/store/[a-z0-9]+-source'`.
- Store path lookup by name: `fd -H 'pattern' /nix/store` (sub-second to ~9s, always current). plocate is not in the config.
