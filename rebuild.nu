#!/usr/bin/env nu
# rebuild.nu — NixOS rebuild wrapper (nushell port of rebuild.xsh)
#
# usage: rebuild.nu [boot|switch|test] [-- extra-nixos-rebuild-flags...]
#   nu parses --flags as its own, so extra flags go after `--`
#
# - boot/switch: git add/commit/push after success (commit message prompted)
# - boot/switch/test: nvd diff running system vs new generation after success
# - on failure: restores /etc/nixos from the pre-rebuild backup
# - --log-format bar-with-logs streams build output live, so silent buildPhases
#   (e.g. qmd's node `source build`) don't look like a hung rebuild

const git_commands = ["boot" "switch"]
const diff_commands = ["boot" "switch" "test"]
const nix_etc = "/etc/nixos"

# nu raises on non-zero external exits; `complete` captures without raising
def readlink-resolved [path: string] {
    let result = (^readlink -f $path | complete)
    if $result.exit_code == 0 { $result.stdout | str trim } else { "" }
}

def backup [source: string, dest: string] {
    print $"↔️Syncing ($source) TO ($dest)"
    ^sudo rsync -a --delete --exclude ".git*" $source $dest
}

def main [cmd: string = "switch", ...flags: string] {
    let nix_home = $"($env.HOME)/nix-config"
    let do_git = ($git_commands | any {|candidate| $candidate == $cmd})
    let do_diff = ($diff_commands | any {|candidate| $candidate == $cmd})
    let user = (^whoami | str trim)
    let old_sys = (readlink-resolved "/run/current-system")  # running system, pre-rebuild

    let temp_build = (mktemp -d | str trim)
    print $"Creating safety backup of system state to ($temp_build)..."
    backup $"($nix_etc)/" $"($temp_build)/"

    print $"Copying new config to ($nix_etc)/..."
    backup $"($nix_home)/" $"($nix_etc)/"

    print $"Attempting rebuild with command: ($cmd) ($flags)"

    cd $nix_etc
    try {
        ^sudo nixos-rebuild $cmd ...$flags --log-format bar-with-logs
    } catch {|error|
        # nu gotcha: literal (parens) inside $"..." parse as subexpressions;
        # keep them out and put values in ($...)
        print $"\nRebuild FAILED — exit code: ($error.exit_code)"
        print "Restoring original system state from backup..."
        backup $"($temp_build)/" $"($nix_etc)/"
        # backup copied as root; chown back before removal (never fatal)
        do -i { ^sudo chown -R $user $temp_build }
        do -i { ^rm -rf $temp_build }
        exit 1
    }
    # backup_helper copied as root, so chown back before removal
    do -i { ^sudo chown -R $user $temp_build }

    print "\n✅Rebuild SUCCESSFUL!"

    # Syncing flake.lock back in case of any flake changes
    print "🔒Updating flake.lock in home directory..."
    try {
        ^sudo rsync -a $"($nix_etc)/flake.lock" $nix_home
        ^sudo chown -R $"($user):users" $"($nix_home)/flake.lock"
    } catch {|error|
        print $"⚠️  flake.lock sync failed — rebuild already succeeded: ($error.msg)"
    }

    if $do_diff {
        # newest generation profile: updated by switch/test activation and
        # by boot (boot default). For boot this diffs the still-running
        # system against what the next boot will run.
        let new_sys = (readlink-resolved "/nix/var/nix/profiles/system")
        if ($old_sys != "" and $new_sys != "" and $new_sys != $old_sys) {
            print $"📊 Diffing system changes: ($old_sys) → ($new_sys)"
            try {
                ^nvd diff $old_sys $new_sys
            } catch {
                print "⚠️  nvd diff failed (rebuild already succeeded)"
            }
        }
    }

    if $do_git {
        print "Please input your commit message: "
        let message = (^head -n1 | str trim)
        if $message != "" {
            print "Beginning git actions."
            cd $nix_home
            # Post-success housekeeping must never look like a rebuild failure
            try {
                ^git add .
                ^git commit -m $message
            } catch {
                print "Nothing to commit."
            }
            try {
                ^git push
            } catch {|error|
                print $"⚠️  git push failed — system already rebuilt: ($error.msg)"
            }
        } else {
            print "No commit message provided. Skipping Git Actions"
        }
    }

    # xonsh's TemporaryDirectory auto-removal has no nu equivalent; clean up
    do -i { ^rm -rf $temp_build }
}
