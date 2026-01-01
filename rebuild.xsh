#!/usr/bin/env nix-shell
#!nix-shell -i xonsh -p xonsh
import os.path
import os
import tempfile
import sys

git_commands = ["boot", "switch"]
diff_commands = ["boot", "switch", "test"]
nix_etc = "/etc/nixos"
nix_home = os.path.join($HOME, "nix-config")

def build_command(command, *flags):
    cd @(nix_etc)
    sudo rm -rf ./.git
    sudo rm -rf ./.gitignore
    subproc = ![sudo nixos-rebuild @(command) @(flags)]
    return bool(subproc)

def backup_helper(source, dest):
    print(f"↔️Syncing {source} TO {dest}")
    sudo rsync -a --delete @(source) @(dest)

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
    user = os.getlogin()

    # Main rebuild
    with tempfile.TemporaryDirectory() as temp_build:
        print(f"Creating safety backup of system state to {temp_build}...")
        backup_helper(source=nix_etc + "/", dest=temp_build + "/")

        print("Copying new config to /etc/nixos...")
        backup_helper(source=nix_home + "/", dest=nix_etc + "/")

        print("Capturing current system packages.")
        old_sys = $(readlink -f /run/current-system).strip()

        print(f"Attempting rebuild with command: {command} {flags}")

        try:
            if not build_command(command, *flags):
                raise Exception("NixOS rebuild indicated a build failure. Please check your terminal.")
            else:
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

            if command in diff_commands:
                if command == "boot":
                    current_sys = $(eza -l -t created -d /nix/var/nix/profiles/system-*-link | tail -n 1).split('->')[1].strip()
                else:
                     current_sys = $(readlink -f /run/current-system).strip()
                if old_sys != current_sys:
                    ![nvd diff @(old_sys) @(current_sys)]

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
