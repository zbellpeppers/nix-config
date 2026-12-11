#!/usr/bin/env xonsh
# agent-rebuild.xsh — the agent rebuild entrypoint (skill: nix-rebuild).
#
# Subcommands:
#   build         rootless: nixos-rebuild build, then nvd diff vs result
#   dry-activate  sudo: activation preview (run `build` first for the
#                 package-level diff — dry-activate moves no generation)
#   test          sudo: live apply, no boot entry; nvd diff old→new
#   rollback      sudo: switch --rollback to the previous generation
#
# switch/boot stay human-only via ./rebuild.xsh. flock serializes concurrent
# invocations (human or agent): first holder wins, the rest fail fast with
# a clear message instead of racing the nix daemon lock or the profile
# swap. The sudo wrapper (hosts/king/ai/agent-rebuild.nix) hardcodes the
# flake — no caller-injectable paths.

import fcntl
import os
import subprocess
import sys

REPO = "/home/zachary/nix-config"
SUDO = "/run/wrappers/bin/sudo"
LOCK_FILE = "/tmp/agent-rebuild.lock"
SUBCOMMANDS = ("build", "dry-activate", "test", "rollback")


def readlink(path):
    # !(...) never raises; inspect the returncode ourselves
    p = !(readlink -f @(path))
    return p.output.strip() if p.rtn == 0 else ""


def run_priv(sub):
    # sudo 1.9.17 matches the command path LITERALLY against sudoers — it
    # does not canonicalize the /run/current-system symlink chain. The
    # rules pin the store path, so resolve the wrapper before invoking.
    priv = readlink("/run/current-system/sw/bin/agent-rebuild-priv")
    if not priv:
        print("AGENT-REBUILD: agent-rebuild-priv not found on the running system")
        sys.exit(1)
    @(SUDO) @(priv) @(sub)


args = sys.argv[1:]
sub = args[0] if args else ""
if sub not in SUBCOMMANDS:
    print("usage: agent-rebuild.xsh (build|dry-activate|test|rollback)", file=sys.stderr)
    sys.exit(2)

# Same flock semantics as the old shell version: non-blocking exclusive
# lock held for the script's lifetime, rest fail fast.
lock = open(LOCK_FILE, "a")
try:
    fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
except BlockingIOError:
    print("AGENT-REBUILD: another rebuild is already running")
    sys.exit(1)

os.chdir(REPO)

# rebuild.xsh's pattern: capture the running generation BEFORE anything
# can move it, diff against the new one after.
old_sys = readlink("/run/current-system")

new_sys = ""
if sub == "build":
    try:
        nixos-rebuild build --flake @(REPO) --log-format bar-with-logs
    except subprocess.CalledProcessError:
        print("AGENT-REBUILD: build FAILED")
        sys.exit(1)
    new_sys = readlink(f"{REPO}/result")
    if not new_sys:
        # nixos-rebuild build didn't leave a result symlink; realize
        # the toplevel ourselves so there's still something to diff.
        try:
            # quoted: an unquoted .#flake-attr would parse as a comment start
            new_sys = $(nix build --no-link --print-out-paths \
                ".#nixosConfigurations.king.config.system.build.toplevel").strip()
        except subprocess.CalledProcessError:
            print("AGENT-REBUILD: build FAILED")
            sys.exit(1)
elif sub == "dry-activate":
    try:
        run_priv(sub)
    except subprocess.CalledProcessError:
        print("AGENT-REBUILD: dry-activate FAILED")
        sys.exit(1)
    print("AGENT-REBUILD: dry-activate ok — preview above; run 'agent-rebuild.xsh build' for the package-level nvd diff")
    sys.exit(0)
else:  # test | rollback
    try:
        run_priv(sub)
    except subprocess.CalledProcessError:
        print(f"AGENT-REBUILD: {sub} FAILED")
        sys.exit(1)
    if sub == "rollback":
        new_sys = readlink("/run/current-system")
    else:
        new_sys = readlink("/nix/var/nix/profiles/system")

if old_sys and new_sys and old_sys != new_sys:
    print(f"AGENT-REBUILD: nvd diff {old_sys} → {new_sys}")
    try:
        nvd diff @(old_sys) @(new_sys)
    except subprocess.CalledProcessError:
        print("AGENT-REBUILD: nvd diff failed (rebuild itself succeeded)")

print(f"AGENT-REBUILD: {sub} ok")
