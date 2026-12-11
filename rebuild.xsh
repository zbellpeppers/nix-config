#!/usr/bin/env xonsh
# rebuild.xsh — NixOS rebuild wrapper
#
# usage: rebuild [boot|switch|test] [extra nixos-rebuild flags...]
#
# - boot/switch: git add/commit/push after success (commit message prompted)
# - boot/switch/test: nvd diff running system vs new generation after success
# - on failure: restores /etc/nixos from the pre-rebuild backup
# - --log-format bar-with-logs streams build output live, so silent buildPhases
#   (e.g. qmd's node `source build`) don't look like a hung rebuild

import os
import subprocess
import sys
import tempfile
from pathlib import Path

GIT_COMMANDS = {"boot", "switch"}
DIFF_COMMANDS = {"boot", "switch", "test"}
NIX_ETC = "/etc/nixos"
NIX_HOME = f"{Path.home()}/nix-config"


def readlink(path):
    # !(...) never raises; inspect the returncode ourselves
    p = !(readlink -f @(path))
    return p.output.strip() if p.rtn == 0 else ""


def backup_helper(source, dest):
    print(f"↔️Syncing {source} TO {dest}")
    sudo rsync -a --delete --exclude '.git*' @(source) @(dest)


args = sys.argv[1:]
command = args[0] if args else "switch"
flags = args[1:]

do_git = command in GIT_COMMANDS
do_diff = command in DIFF_COMMANDS
user = os.getlogin()
old_sys = readlink("/run/current-system")  # running system, pre-rebuild

with tempfile.TemporaryDirectory() as temp_build:
    print(f"Creating safety backup of system state to {temp_build}...")
    backup_helper(f"{NIX_ETC}/", f"{temp_build}/")

    print(f"Copying new config to {NIX_ETC}...")
    backup_helper(f"{NIX_HOME}/", f"{NIX_ETC}/")

    print(f"Attempting rebuild with command: {command} {flags}")

    os.chdir(NIX_ETC)
    try:
        sudo nixos-rebuild @(command) @(flags) --log-format bar-with-logs
    except subprocess.CalledProcessError as e:
        print(f"\nRebuild FAILED (exit {e.returncode})")
        print("Restoring original system state from backup...")
        backup_helper(f"{temp_build}/", f"{NIX_ETC}/")
        sys.exit(1)
    finally:
        # backup_helper copied as root, so chown back before removal
        @error_ignore sudo chown -R @(user) @(temp_build)

    print("\n✅Rebuild SUCCESSFUL!")

    # Syncing flake.lock back in case of any flake changes
    print("🔒Updating flake.lock in home directory...")
    try:
        sudo rsync -a @(f"{NIX_ETC}/flake.lock") @(f"{NIX_HOME}/")
        sudo chown -R @(user):users @(f"{NIX_HOME}/flake.lock")
    except subprocess.CalledProcessError as e:
        print(f"⚠️  flake.lock sync failed (rebuild already succeeded): {e}")

    if do_diff:
        # newest generation profile: updated by switch/test activation and
        # by boot (boot default). For boot this diffs the still-running
        # system against what the next boot will run.
        new_sys = readlink("/nix/var/nix/profiles/system")
        if old_sys and new_sys and new_sys != old_sys:
            print(f"📊 Diffing system changes: {old_sys} → {new_sys}")
            try:
                nvd diff @(old_sys) @(new_sys)
            except subprocess.CalledProcessError:
                print("⚠️  nvd diff failed (rebuild already succeeded)")

    if do_git:
        message = input("Please input your commit message: ")
        if message.strip():
            print("Beginning git actions.")
            os.chdir(NIX_HOME)
            # Post-success housekeeping must never look like a rebuild failure
            try:
                git add .
                git commit -m @(message)
            except subprocess.CalledProcessError:
                print("Nothing to commit.")
            try:
                git push
            except subprocess.CalledProcessError as e:
                print(f"⚠️  git push failed (system already rebuilt): {e}")
        else:
            print("No commit message provided. Skipping Git Actions")
