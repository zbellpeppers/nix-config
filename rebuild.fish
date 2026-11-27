#!/usr/bin/env fish
# rebuild.fish — NixOS rebuild driver for ~/nix-config (fish port of rebuild.xsh).
#
# Usage: rebuild.fish [command] [flags...]
#   command: switch (default) | boot | test
#
# Behavior:
#   1. Safety-backup /etc/nixos to a temp dir, then mirror ~/nix-config over it
#   2. Run `sudo nixos-rebuild <command> <flags>` with `--log-format bar-with-logs`
#      (in-process progress; no heartbeat script needed)
#   3. On success: sync flake.lock back, git add/commit/push (switch/boot),
#      and `nvd diff` old vs new system (switch/boot/test)
#   4. On rebuild failure: restore /etc/nixos from the safety backup, exit 1

set -l nix_etc /etc/nixos
set -l nix_home "$HOME/nix-config"

# Full mirror rsync, git excluded (same semantics as the xonsh version).
function _sync
    echo "↔️Syncing $argv[1] TO $argv[2]"
    sudo rsync -a --delete --exclude '.git*' "$argv[1]" "$argv[2]"
end

# nixos-rebuild boot stages the next system here until reboot.
function _current_system
    set -l target /run/current-system
    if test "$argv[1]" = boot
        set target /nix/var/nix/profiles/next-system
    end
    readlink -f "$target"
end

# --- args -------------------------------------------------------------------
set -l command switch
set -l flags
if test (count $argv) -gt 0
    set command $argv[1]
    set flags $argv[2..-1]
end

set -l do_git 0
if contains $command boot switch
    set do_git 1
end

set -l do_diff 0
if contains $command boot switch test
    set do_diff 1
end

set -l user (id -un)
set -l old_sys (_current_system $command)
set -l temp_build (mktemp -d)

# --- sync + rebuild ----------------------------------------------------------
echo "Creating safety backup of system state to $temp_build..."
_sync "$nix_etc/" "$temp_build/"

echo "Copying new config to /etc/nixos..."
_sync "$nix_home/" "$nix_etc/"

echo "Attempting rebuild with command: $command $flags"

cd "$nix_etc"
sudo nixos-rebuild $command $flags --log-format bar-with-logs
set -l build_status $status

# --- post-rebuild ------------------------------------------------------------
if test $build_status -eq 0
    echo
    echo "✅Rebuild SUCCESSFUL!"
    echo

    # Syncing flake.lock back in case of any flake changes
    echo "🔒Updating flake.lock in home directory..."
    sudo rsync -a "$nix_etc/flake.lock" "$nix_home/"
    sudo chown -R "$user:users" "$nix_home/flake.lock"

    if test $do_git = 1
        printf "Please input your commit message: "
        set -l msg
        read -l msg
        if test -n (string trim -- $msg)
            echo "Beginning git actions."
            cd "$nix_home"
            git add .
            and git commit -m "$msg"
            and git push
        else
            echo "No commit message provided. Skipping Git Actions"
        end
    end

    if test $do_diff = 1
        set -l new_sys (_current_system $command)
        if test -n "$new_sys"
        and test "$new_sys" != "$old_sys"
            echo "📊 Diffing system changes: $old_sys → $new_sys"
            nvd diff "$old_sys" "$new_sys"
            or echo "⚠️  nvd diff failed (rebuild already succeeded)"
        end
    end
else
    echo
    echo "Rebuild FAILED: nixos-rebuild exited $build_status"
    echo "Restoring original system state from backup..."
    _sync "$temp_build/" "$nix_etc/"
end

# Reclaim the temp dir so plain rm can remove it, then clean up.
sudo chown -R "$user" "$temp_build"
rm -rf "$temp_build"

if test $build_status -ne 0
    exit 1
end
