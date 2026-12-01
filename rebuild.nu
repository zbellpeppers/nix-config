#!/usr/bin/env nu
# rebuild.nu — NixOS rebuild wrapper (port of rebuild.sh)
#
# usage: rebuild [boot|switch|test] [-- extra nixos-rebuild flags...]
#
#   boot/switch : git add/commit/push after success (commit message prompted)
#   boot/switch/test : nvd diff of old vs new system after success
#   on failure  : restores /etc/nixos from the pre-rebuild backup
#   --log-format bar-with-logs streams build output live, so silent buildPhases
#     (e.g. qmd's node `source build`) don't look like a hung rebuild
#
# NOTE: nushell treats flags given after the script name as the script's own
# flags, so extra nixos-rebuild flags must follow a `--` separator; the command
# itself (boot|switch|test) needs none:
#   ./rebuild.nu test -- --profile dev -v

# boot stages the next system here until reboot; everything else is the live system
def get_current_system [cmd: string] {
    let target = (if $cmd == "boot" { "/nix/var/nix/profiles/next-system" } else { "/run/current-system" })
    try { readlink -f $target } catch { |e| "" }
}

# $source -> $dest (as root, --delete so /etc/nixos mirrors the flake)
def backup_helper [source: string, dest: string] {
    print "↔️ Syncing $source TO $dest"
    sudo rsync -a --delete --exclude '.git*' $source $dest
}

def nvd_diff_helper [from: string, to: string] {
    print "📊 Diffing system changes: $from → $to"
    try { nvd diff $from $to } catch { |e| print "⚠️ nvd diff failed (rebuild already succeeded)" }
}

def git_action_helper [message: string, home: string] {
    print "Beginning git actions."
    cd $home
    try {
        git add .
        git commit -qm $message
        git push
    } catch { |e| print "⚠️ Git action failed (system already rebuilt)" }
}

def main [...rest: any] {
    # first arg is the rebuild command (default switch); the rest are nixos-rebuild flags
    let cmd = (if ($rest | is-empty) { "switch" } else { $rest.0 })
    let extra = (if ($rest | is-empty) { [] } else { $rest | drop 1 })

    # validate the command before touching anything
    let valid = ["boot", "switch", "test"]
    if ($valid | where $it == $cmd | is-empty) {
        print -e "Usage: rebuild [boot|switch|test] [-- extra nixos-rebuild flags]"
        exit 1
    }

    # which post-rebuild steps to run
    let do_git = ($cmd == "boot" or $cmd == "switch")
    let do_diff = ($cmd == "boot" or $cmd == "switch" or $cmd == "test")

    # paths & identity
    let nix_etc = "/etc/nixos"
    let nix_home = ($env.HOME + "/nix-config")
    let user = (id -un)
    let old_sys = (get_current_system $cmd)

    # temp dir for the safety backup; ownership restored and removed on every exit path
    let temp_build = (mktemp -d)

    # Rolling backup of shell history, taken before anything is touched.
    # Restore: cp ~/.local/state/shed-backups/shed_hist.db ~/.local/state/shed/
    try {
        ^mkdir -p ($env.HOME + "/.local/state/shed-backups")
        ^cp -a ($env.HOME + "/.local/state/shed/shed_hist.db") ($env.HOME + "/.local/state/shed-backups/shed_hist.db")
    } catch { |e| }

    # Safety backup of /etc/nixos, then copy the new config in. Best-effort: a
    # failure here is reported but does not abort (matches the shell script).
    try {
        backup_helper "$nix_etc/" "$temp_build/"
        backup_helper "$nix_home/" "$nix_etc/"
    } catch { |e| print "⚠️ Pre-build backup step failed; continuing" }

    print "Attempting rebuild with command: " + $cmd + " " + ($extra | str join " ")

    # run the rebuild; only the rebuild itself triggers a restore on failure
    let rebuilt = try {
        cd $nix_etc
        sudo nixos-rebuild $cmd ...$extra --log-format bar-with-logs
        true
    } catch { |e|
        print ""
        print "Rebuild FAILED"
        try {
            print "Restoring original system state from backup..."
            backup_helper "$temp_build/" "$nix_etc/"
        } catch { |e| print "⚠️ Restore also failed — your system may be inconsistent" }
        false
    }

    # post-rebuild steps, only after a successful rebuild
    if $rebuilt {
        print ""
        print "✅ Rebuild SUCCESSFUL!"
        # pull flake.lock back in case the build changed it (failure here is non-fatal)
        try {
            sudo rsync -a "$nix_etc/flake.lock" "$nix_home/"
            sudo chown -R "$user:users" "$nix_home/flake.lock"
        } catch { |e| print "⚠️ Failed to sync flake.lock back" }

        if $do_git {
            print "Please input your commit message: "
            let message = (input)
            if ($message | str trim | is-not-empty) {
                git_action_helper $message $nix_home
            } else {
                print "No commit message provided. Skipping Git Actions"
            }
        }

        if $do_diff {
            let current_sys = (get_current_system $cmd)
            if ($current_sys | is-not-empty) and ($current_sys != $old_sys) {
                nvd_diff_helper $old_sys $current_sys
            }
        }
    }

    # defer equivalent: always restore ownership and remove the temp dir
    try {
        sudo chown -R $user $temp_build
        ^rm -rf $temp_build
    } catch { |e| }

    # exit code
    if not $rebuilt { exit 1 }
}
