#!/usr/bin/env nix-shell
#!nix-shell -i xonsh -p xonsh

import os
import os.path
import sys

git_commands = ["boot", "switch"]
diff_commands = ["boot", "switch", "test"]
nix_home = os.path.join($HOME, "nix-config")
nix_host = "king"


def git_action_helper(commit_msg):
    print("Beginning git actions.")
    cd @(nix_home)
    git add .
    git commit -m @(commit_msg)
    rc = $?.returncode
    if rc != 0:
        print("  Nothing to commit (no changes staged).")
        return
    git push
    rc = $?.returncode
    if rc != 0:
        print("  Push failed — committed locally, not pushed. Check the remote and retry.")


def get_current_system(command):
    if command == "boot":
        # nixos-rebuild boot stages the next system here
        return `readlink -f /nix/var/nix/profiles/next-system`.strip()
    return `readlink -f /run/current-system`.strip()


def main(*args):
    if not args:
        command = "switch"
        flags = []
    else:
        command = args[0]
        flags = args[1:]

    do_git = command in git_commands
    do_diff = command in diff_commands

    old_sys = get_current_system(command)

    flags_str = " ".join(flags)
    print(f"Attempting rebuild: nixos-rebuild {command} --flake {nix_home}#{nix_host} {flags_str}".rstrip())

    try:
        sudo nixos-rebuild @(command) --flake @(nix_home)@("#")@(nix_host) *flags
        rc = $?.returncode
        if rc != 0:
            raise SystemExit(1)

        print("\n✔ Rebuild SUCCESSFUL!\n")

        if do_git:
            message = input("Please input your commit message: ")
            if message.strip():
                git_action_helper(message)
            else:
                print("No commit message provided. Skipping Git Actions")

        if do_diff:
            current_sys = get_current_system(command)
            if current_sys and current_sys != old_sys:
                nvd diff @(old_sys) @(current_sys)

    except SystemExit:
        print("\n✘ Rebuild FAILED. Check the output above for details.\n")
        sys.exit(1)


if __name__ == "__main__":
    main(*sys.argv[1:])
