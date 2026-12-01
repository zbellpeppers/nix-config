#!/usr/bin/env xonsh

import os.path
import os
import subprocess
import tempfile
import sys

git_commands = ["boot", "switch"]
diff_commands = ["boot", "switch", "test"]
nix_etc = "/etc/nixos"
nix_home = os.path.join($HOME, "nix-config")

def build_command(command, *flags):
    cd @(nix_etc)
    sudo nixos-rebuild @(command) @(flags) --log-format bar-with-logs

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
    # Git housekeeping runs AFTER a successful rebuild, so it must never roll
    # the system back. Use subprocess + check=False so a failing git command
    # can't raise into the outer try/except that restores system state. A new
    # branch with no upstream (or a clean tree) is expected and handled here.
    print("Beginning git actions.")
    subprocess.run(["git", "add", "."], cwd=nix_home, check=False)
    # Commit only when there is something staged (avoid "nothing to commit").
    staged = subprocess.run(
        ["git", "diff", "--cached", "--quiet"],
        cwd=nix_home, capture_output=True,
    )
    if staged.returncode != 0:
        subprocess.run(
            ["git", "commit", "-m", commit_msg],
            cwd=nix_home, check=False,
        )
    # Push, creating upstream tracking for a new branch on first push. A push
    # failure is reported but does not undo the successful rebuild.
    try:
        subprocess.run(
            ["git", "push", "--set-upstream", "origin", "HEAD"],
            cwd=nix_home, check=True,
        )
    except subprocess.CalledProcessError as e:
        print(f"⚠️  git push failed (system already rebuilt; not rolling back): {e}")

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
