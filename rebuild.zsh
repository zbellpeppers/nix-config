#!/usr/bin/env zsh
#
# rebuild.zsh — NixOS rebuild wrapper (migrated from rebuild.xsh)
#
# Usage: rebuild.zsh [command] [flags...]
#   command (default: switch):
#     switch          build + switch  (git commit+push, nvd diff)
#     boot            build + boot    (git commit+push, nvd diff)
#     test            build + test    (nvd diff, no git)
#     dry-build       nixos-rebuild dry-build
#     dry-activate    nixos-rebuild dry-activate
#     dry-run         nixos-rebuild dry-run
#
# Behaviour:
#   1. Backs up /etc/nixos to a temp dir (safety net).
#   2. Syncs ~/nix-config -> /etc/nixos.
#   3. Runs `sudo nixos-rebuild <command> [flags...]`.
#   4. On success: syncs flake.lock back, optionally git commit+push
#      (switch/boot) and runs `nvd diff` (switch/boot/test).
#   5. On failure: restores /etc/nixos from the backup and exits 1.

# --- Config ---
set -o pipefail

typeset -g nix_etc="/etc/nixos"
typeset -g nix_home="$HOME/nix-config"

# --- Helpers ---

# Runs nixos-rebuild from /etc/nixos after clearing any local git state.
# Returns nixos-rebuild's exit status (0 = success).
build_command() {
    local command=$1
    shift
    local flags=("$@")

    cd "$nix_etc" || return 1
    sudo rm -rf ./.git ./.gitignore
    sudo nixos-rebuild "$command" "${flags[@]}"
}

backup_helper() {
    local source=$1
    local dest=$2
    print "↔️Syncing $source TO $dest"
    sudo rsync -a --delete "$source" "$dest"
}

git_action_helper() {
    local commit_msg=$1
    print "Beginning git actions."
    cd "$nix_home" || return 1
    git add .
    git commit -m "$commit_msg" || { print "⚠️  Nothing to commit (no changes staged)."; return 0; }
    git push || print "⚠️  Push failed — committed locally, not pushed. Check the remote and retry."
}

# --- Main ---

main() {
    local command="switch"
    local flags=()
    if (( $# > 0 )); then
        command=$1
        shift
        flags=("$@")
    fi

    local do_git=false
    local do_diff=false
    case $command in
        boot|switch) do_git=true ;;
    esac
    case $command in
        boot|switch|test) do_diff=true ;;
    esac

    local user
    user=$(logname 2>/dev/null)
    [[ -z $user ]] && user=$USER

    local temp_build
    temp_build=$(mktemp -d)
    # Clean up the temp backup on exit: chown back to the user, then remove.
    trap 'sudo chown -R "$user" "$temp_build" 2>/dev/null; rm -rf "$temp_build" 2>/dev/null' EXIT

    print "Creating safety backup of system state to $temp_build..."
    backup_helper "$nix_etc/" "$temp_build/"

    print "Copying new config to /etc/nixos..."
    # Only deploy what Nix needs; exclude repo junk (VCS, index, local dirs).
    sudo rsync -a --delete \
        --exclude .git --exclude .codebase-memory \
        --exclude projects --exclude archive --exclude result \
        "$nix_home/" "$nix_etc/"

    print "Capturing current system packages."
    local old_sys
    old_sys=$(readlink -f /run/current-system)

    print "Attempting rebuild with command: $command ${flags[@]}"

    if build_command "$command" "${flags[@]}"; then
        print ""
        print "✅Rebuild SUCCESSFUL!"
        print ""

        # Sync flake.lock back in case of any flake changes
        print "🔒Updating flake.lock in home directory..."
        sudo rsync -a "$nix_etc/flake.lock" "$nix_home/"
        sudo chown -R "$user":users "$nix_home/flake.lock"

        if [[ $do_git = true ]]; then
            local message
            # zsh: `read -p` means "read from coprocess", NOT a prompt.
            # Print the prompt explicitly, then read.
            print -n "Please input your commit message: "
            read -r message
            if [[ -n ${message//[[:space:]]/} ]]; then
                git_action_helper "$message"
            else
                print "No commit message provided. Skipping Git Actions"
            fi
        fi

        if [[ $do_diff = true ]]; then
            local current_sys
            if [[ $command = boot ]]; then
                # Newest system-*-link profile (target of the symlink)
                current_sys=$(eza -l -t created -d /nix/var/nix/profiles/system-*-link 2>/dev/null | tail -n 1 | sed 's/.*-> //')
            else
                current_sys=$(readlink -f /run/current-system)
            fi
            if [[ -n $current_sys && $old_sys != $current_sys ]]; then
                nvd diff "$old_sys" "$current_sys"
            fi
        fi
    else
        print ""
        print "Rebuild FAILED: nixos-rebuild indicated a build failure. Please check your terminal."
        print "Restoring original system state from backup..."
        backup_helper "$temp_build/" "$nix_etc/"
        exit 1
    fi
}

main "$@"
