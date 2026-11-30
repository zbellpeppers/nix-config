#!/usr/bin/env xonsh

import os.path
import os
import subprocess
import tempfile
import sys
import threading

git_commands = ["boot", "switch"]
diff_commands = ["boot", "switch", "test"]
nix_etc = "/etc/nixos"
nix_home = os.path.join($HOME, "nix-config")

def _heartbeat(stop_event):
    # Print active nix build processes every 30s so long silent buildPhases
    # (e.g. qmd's node `source build`) don't look like a hung rebuild.
    while not stop_event.wait(30):
        try:
            out = subprocess.run(
                ["ps", "-eo", "etime,pcpu,args"],
                capture_output=True, text=True, timeout=5,
            ).stdout
        except Exception:
            continue
        lines = [l for l in out.splitlines() if "nixbld" in l]
        if lines:
            print("\n⏳ " + "  |  ".join(l.strip()[:120] for l in lines[:3]), flush=True)
        else:
            print("\n⏳ no active nixbld builders (evaluating, copying, or waiting)", flush=True)

def build_command(command, *flags):
    cd @(nix_etc)
    stop = threading.Event()
    t = threading.Thread(target=_heartbeat, args=(stop,), daemon=True)
    t.start()
    try:
        sudo nixos-rebuild @(command) @(flags) --log-format bar-with-logs
    finally:
        stop.set()

def backup_helper(source, dest):
    print(f"↔️Syncing {source} TO {dest}")
    sudo rsync -a --delete --exclude '.git*' @(source) @(dest)

def get_current_system(command):
    # nixos-rebuild boot stages the next system here until reboot
    target = "/nix/var/nix/profiles/next-system" if command == "boot" else "/run/current-system"
    try:
        result = subprocess.run(["readlink", "-f", target], capture_output=True, text=True)
        return result.stdout.strip()
    except Exception:
        return ""

def nvd_diff_helper(old_sys, new_sys):
    print(f"📊 Diffing system changes: {old_sys} → {new_sys}")
    try:
        nvd diff @(old_sys) @(new_sys)
    except Exception as e:
        print(f"⚠️  nvd diff failed (rebuild already succeeded): {e}")

def git_action_helper(commit_msg):
    print("Beginning git actions.")
    cd @(nix_home)
    git add .
    git commit -m @(commit_msg)
    git push

def main(*args):
    if not args:
        command = "switch"
        flags = []
    else:
        command = args[0]
        flags = args[1:]

    do_git = command in git_commands
    do_diff = command in diff_commands
    user = os.getlogin()
    old_sys = get_current_system(command)

    # Main rebuild
    with tempfile.TemporaryDirectory() as temp_build:
        # Rolling backup of shed shell history (command history AND the
        # show_welcome flag live in this one SQLite DB), taken before
        # anything is touched. Restore:
        #   cp ~/.local/state/shed-backups/shed_hist.db ~/.local/state/shed/
        _shed_db = os.path.join(os.path.expanduser("~"), ".local", "state", "shed", "shed_hist.db")
        _shed_backup_dir = os.path.join(os.path.expanduser("~"), ".local", "state", "shed-backups")
        if os.path.exists(_shed_db):
            os.makedirs(_shed_backup_dir, exist_ok=True)
            subprocess.run(["cp", "-a", _shed_db, os.path.join(_shed_backup_dir, "shed_hist.db")], check=False)

        print(f"Creating safety backup of system state to {temp_build}...")
        backup_helper(source=nix_etc + "/", dest=temp_build + "/")

        print("Copying new config to /etc/nixos...")
        backup_helper(source=nix_home + "/", dest=nix_etc + "/")

        print(f"Attempting rebuild with command: {command} {flags}")

        try:
            build_command(command, *flags)
            print("\n✅Rebuild SUCCESSFUL!\n")

            # Syncing flake.lock back in case of any flake changes
            print("🔒Updating flake.lock in home directory...")
            sudo rsync -a @(nix_etc + "/flake.lock") @(nix_home + "/")
            sudo chown -R @(user):users @(nix_home + "/flake.lock")

            if do_git:
                message = input("Please input your commit message: ")
                if message.strip():
                    git_action_helper(message)
                else:
                    print("No commit message provided. Skipping Git Actions")

            if do_diff:
                current_sys = get_current_system(command)
                if current_sys and current_sys != old_sys:
                    nvd_diff_helper(old_sys, current_sys)

        except Exception as e:
            print(f"\nRebuild FAILED: {e}\n")
            print("Restoring original system state from backup...")
            backup_helper(source=temp_build + "/", dest=nix_etc + "/")
            sys.exit(1)

        finally:
            sudo chown -R @(user) @(temp_build)

if __name__ == "__main__":
    args = sys.argv[1:]
    main(*args)
