---
name: nix-rebuild
description: "Use when rebuilding, activating, or rolling back this NixOS config from an agent session — applying changes, previewing activation, diffing generations, or recovering from a bad apply. Trigger signals: 'rebuild', 'apply the config', 'activate', 'agent-rebuild', 'nixos-rebuild', 'dry-activate', 'nvd diff', 'rollback', 'what would change', 'apply with test'."
---

# nix-rebuild

Rebuild this config through `~/nix-config/agent-rebuild.sh` — the agent
entrypoint. It enforces the policy (flake pinned, subcommand allow-list,
nvd diff after every change) so you never assemble a raw `nixos-rebuild`
invocation yourself. `switch`/`boot` stay human-only via `./rebuild.sh`.

## Subcommands

| Command | Privilege | What it does | Diff |
|---|---|---|---|
| `build` | rootless | `nixos-rebuild build` | `nvd diff /run/current-system result` |
| `dry-activate` | sudo (NOPASSWD wrapper) | builds + prints what activation would do (units restarted, etc); moves **no** generation | none — its output *is* the preview |
| `test` | sudo (NOPASSWD wrapper) | **live apply** — full activation, no boot entry | `nvd diff` old→new profile |
| `rollback` | sudo (NOPASSWD wrapper) | `switch --rollback` to the previous generation | `nvd diff` of what moved |

The sudo wrapper (`hosts/king/ai/agent-rebuild.nix`) hardcodes
`--flake /home/zachary/nix-config` and pins exact arguments in sudoers —
there is nothing to inject. The script `flock`s `/tmp/agent-rebuild.lock`:
if another rebuild is running, it fails fast with
`AGENT-REBUILD: another rebuild is already running` — wait for it (it
wakes you if you started it via bg_run) rather than retrying in a loop.

## The flow

1. **Eval smoke first** (rootless, ~10–15 s):
   `nix eval --raw .#nixosConfigurations.king.config.system.build.toplevel.drvPath`
   — catches eval errors without building. New files need `git add -N`
   first (flake imports a git snapshot).
2. **`agent-rebuild.sh build`** — package-level changeset via nvd. A large
   removed list or shrinking closure: investigate before applying.
3. **`agent-rebuild.sh dry-activate`** — activation preview (which units
   restart, etc). Apply freely only after the nvd diff in step 2 showed
   no catastrophic package changes.
4. **`agent-rebuild.sh test`** — the apply. On this host `test` is a real
   switch (no VM); the script diffs old→new generation for you.
5. **Bad apply?** `agent-rebuild.sh rollback` puts the previous generation
   back.

## Long runs → bg_run

Builds and applies take minutes. Run them through `bg_run`
(`agent-rebuild.sh test`) — the completion notification wakes the session;
never block inline, never poll. Parse the terminal line: `AGENT-REBUILD:
<sub> ok` / `AGENT-REBUILD: <sub> FAILED` / `another rebuild is already
running`.

## Gotchas

- **NOPASSWD rules need activation.** The sudoers rules render from
  `hosts/king/ai/agent-rebuild.nix` at activation — they exist on the
  running system only after a `./rebuild.sh` (or an earlier successful
  `test`). Before the rules are live, sudo-path subcommands fail with
  "a password is required"; that's the chicken-and-egg, not a bug.
- **sudo = the setuid wrapper.** The script calls
  `/run/wrappers/bin/sudo` by full path; the store `sudo` is not
  setuid-capable. Never call bare `sudo` from an agent session.
- **Root evaluates the flake as root** — system `git`
  (`/run/current-system/sw/bin/git`, declared in `agent_packages.nix`)
  must stay installed or sudo'd `nixos-rebuild` fails to read the repo.
- **`dry-activate` produces no diff** — it activates nothing. The
  package-level diff comes from `build`; don't wait for nvd output after
  `dry-activate`.
- **Concurrent rebuilds** (human `./rebuild.sh` + agent, or two agents):
  the lock covers agent-vs-agent; `./rebuild.sh` doesn't take this lock,
  so a human rebuild racing an agent one is still possible — check
  `pgrep -f nixos-rebuild` if something looks wedged.