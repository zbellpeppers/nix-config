#!/usr/bin/env bash
#
# rebuild.bash — NixOS rebuild wrapper (flake-based)
#
# Usage: rebuild.bash [command] [flags...]
#   command (default: switch):
#     switch          build + switch  (git commit+push, nvd diff)
#     boot            build + boot    (git commit+push, nvd diff)
#     test            build + test    (nvd diff, no git)
#     dry-build       nixos-rebuild dry-build
#     dry-activate    nixos-rebuild dry-activate
#     dry-run         nixos-rebuild dry-run
#
# Points nixos-rebuild directly at the flake in ~/nix-config.
# No rsync, no /etc/nixos sync, no backup/restore needed.

set -o pipefail
set -u

nix_home="$HOME/nix-config"
nix_host="king"

# --- Helpers ---

git_action_helper() {
    local commit_msg="$1"
    echo "Beginning git actions."
    cd "$nix_home" || return 1
    git add .
    git commit -m "$commit_msg" || { echo "  Nothing to commit (no changes staged)."; return 0; }
    git push || echo "  Push failed — committed locally, not pushed. Check the remote and retry."
}

get_current_system() {
    if [ "$1" = "boot" ]; then
        # nixos-rebuild boot stages the next system here
        readlink -f /nix/var/nix/profiles/next-system 2>/dev/null
    else
        readlink -f /run/current-system 2>/dev/null
    fi
}

# --- Main ---

main() {
    local command="switch"
    local flags=()
    if [ $# -gt 0 ]; then
        command="$1"
        shift
        flags=("$@")
    fi

    local do_git=false
    local do_diff=false
    case "$command" in boot|switch) do_git=true ;; esac
    case "$command" in boot|switch|test) do_diff=true ;; esac

    local old_sys
    old_sys=$(get_current_system "$command")

    echo "Attempting rebuild: nixos-rebuild $command --flake $nix_home#$nix_host ${flags[*]:-}"

    if sudo nixos-rebuild "$command" --flake "$nix_home#$nix_host" "${flags[@]}"; then
        echo ""
        echo "✔ Rebuild SUCCESSFUL!"
        echo ""

        if [ "$do_git" = true ]; then
            local message
            echo -n "Please input your commit message: "
            read -r message
            if [ -n "${message//[[:space:]]/}" ]; then
                git_action_helper "$message"
            else
                echo "No commit message provided. Skipping Git Actions"
            fi
        fi

        if [ "$do_diff" = true ]; then
            local current_sys
            current_sys=$(get_current_system "$command")
            if [ -n "$current_sys" ] && [ "$old_sys" != "$current_sys" ]; then
                nvd diff "$old_sys" "$current_sys"
            fi
        fi
    else
        echo ""
        echo "✘ Rebuild FAILED. Check the output above for details."
        exit 1
    fi
}

main "$@"
