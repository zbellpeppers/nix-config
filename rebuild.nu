#!/usr/bin/env nu
#
# rebuild.nu — NixOS rebuild wrapper (flake-based)
#
# Usage: nu rebuild.nu [command] [flags...]
#   command (default: switch):
#     switch          build + switch  (git commit+push, nvd diff)
#     boot            build + boot    (git commit+push, nvd diff)
#     test            build + test    (nvd diff, no git)
#     dry-build       nixos-rebuild dry-build
#     dry-activate    nixos-rebuild dry-activate
#     dry-run         nixos-rebuild dry-run
#
# Flags are declared explicitly (Nushell parses them at call time, so
# arbitrary pass-through flags are not possible):
#   --keep-going(-k), --show-build-outputs, --display-paths, --use-remote
#   Add new nixos-rebuild flags to the `main` signature as needed.
#
# Points nixos-rebuild directly at the flake in ~/nix-config.
# No rsync, no /etc/nixos sync, no backup/restore needed.
#
# Note: nixos-rebuild's stderr streams live to the terminal; its stdout is
# printed when the rebuild finishes (Nushell must capture output to learn
# the exit code, since a failing external would otherwise halt the script).

def get-current-system [mode: string] {
    let path = if $mode == "boot" {
        # nixos-rebuild boot stages the next system here
        "/nix/var/nix/profiles/next-system"
    } else {
        "/run/current-system"
    }

    # `readlink -f` exits 0 as long as the parent path exists, so a
    # not-yet-existing target still resolves (same as the bash version).
    let r = (^readlink -f $path | complete)
    if $r.exit_code == 0 {
        $r.stdout | str trim
    } else {
        ""
    }
}

def git-actions [commit_msg: string] {
    print "Beginning git actions."
    cd $env.HOME/nix-config

    ^git add . | ignore

    let commit = (^git commit -m $commit_msg | complete)
    if $commit.exit_code == 0 {
        if ($commit.stdout | str trim | is-not-empty) { print $commit.stdout }
    } else {
        print "  Nothing to commit (no changes staged)."
    }

    let push = (^git push | complete)
    if $push.exit_code == 0 {
        if ($push.stdout | str trim | is-not-empty) { print $push.stdout }
    } else {
        if ($push.stderr | str trim | is-not-empty) { print $push.stderr }
        print "  Push failed — committed locally, not pushed. Check the remote and retry."
    }
}

def main [
    command: string = "switch",
    --keep-going(-k),
    --show-build-outputs,
    --display-paths,
    --use-remote,
] {
    let nix_home = $env.HOME/nix-config
    let nix_host = "king"
    let flake = $"($nix_home)#($nix_host)"

    let do_git = match $command { "boot" | "switch" => true, _ => false }
    let do_diff = match $command { "boot" | "switch" | "test" => true, _ => false }

    let flags = [
        (if $keep_going { "--keep-going" })
        (if $show_build_outputs { "--show-build-outputs" })
        (if $display_paths { "--display-paths" })
        (if $use_remote { "--use-remote" })
    ] | compact

    let old_sys = get-current-system $command

    print $"Attempting rebuild: nixos-rebuild ($command) --flake ($flake) ($flags | str join " ")"

    let rebuild = (^sudo nixos-rebuild $command --flake $flake ...$flags | complete)

    if $rebuild.exit_code == 0 {
        if ($rebuild.stdout | str trim | is-not-empty) { print $rebuild.stdout }
        print ""
        print "✔ Rebuild SUCCESSFUL!"
        print ""

        if $do_git {
            let message = input "Please input your commit message: "
            if ($message | str trim | is-not-empty) {
                git-actions $message
            } else {
                print "No commit message provided. Skipping Git Actions"
            }
        }

        if $do_diff {
            let current_sys = get-current-system $command
            if ($current_sys | is-not-empty) and ($old_sys != $current_sys) {
                let nvd = (^nvd diff $old_sys $current_sys | complete)
                if $nvd.exit_code != 0 {
                    if ($nvd.stderr | str trim | is-not-empty) { print $nvd.stderr }
                }
            }
        }
    } else {
        if ($rebuild.stdout | str trim | is-not-empty) { print $rebuild.stdout }
        print ""
        print "✘ Rebuild FAILED. Check the output above for details."
        exit 1
    }
}
