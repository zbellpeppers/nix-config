#!/usr/bin/env shed
# rebuild.sh — NixOS rebuild wrapper (ported from rebuild.xsh, 2026-11-25)
#
# usage: rebuild [boot|switch|test] [extra nixos-rebuild flags...]
#
# - boot/switch: git add/commit/push after success (commit message prompted)
# - boot/switch/test: nvd diff of old vs new system after success
# - on failure: restores /etc/nixos from the pre-rebuild backup
# - while the build runs, prints a heartbeat of active nixbld builders every 30s

set -u

nix_etc="/etc/nixos"
nix_home="$HOME/nix-config"

is_git_command() {
    case "$1" in boot|switch) return 0 ;; *) return 1 ;; esac
}

is_diff_command() {
    case "$1" in boot|switch|test) return 0 ;; *) return 1 ;; esac
}

# boot stages the next system here until reboot
get_current_system() {
    if [ "$1" = "boot" ]; then
        target="/nix/var/nix/profiles/next-system"
    else
        target="/run/current-system"
    fi
    readlink -f "$target" 2>/dev/null
}

backup_helper() {
    # $1 = source, $2 = dest
    echo "↔️Syncing $1 TO $2"
    sudo rsync -a --delete --exclude '.git*' "$1" "$2"
}

nvd_diff_helper() {
    echo "📊 Diffing system changes: $1 → $2"
    nvd diff "$1" "$2" || echo "⚠️  nvd diff failed (rebuild already succeeded)"
}

git_action_helper() {
    echo "Beginning git actions."
    cd "$nix_home" || exit 1
    git add .
    git commit -m "$1"
    git push
}

# Prints active nix build processes every 30s so long silent buildPhases
# (e.g. qmd's node `source build`) don't look like a hung rebuild.
heartbeat() {
    while true; do
        sleep 30
        builders="$(ps -eo etime,pcpu,args 2>/dev/null | grep nixbld | grep -v grep)"
        if [ -n "$builders" ]; then
            echo
            echo "⏳ $(echo "$builders" | head -3 | cut -c1-120 | sed 's/^/  /')"
        else
            echo
            echo "⏳ no active nixbld builders (evaluating, copying, or waiting)"
        fi
    done
}

main() {
    rebuild_cmd="switch"
    if [ $# -gt 0 ]; then
        rebuild_cmd="$1"
        shift
    fi

    do_git=0
    is_git_command "$rebuild_cmd" && do_git=1
    do_diff=0
    is_diff_command "$rebuild_cmd" && do_diff=1

    user="$(id -un)"
    old_sys="$(get_current_system "$rebuild_cmd")"

    temp_build="$(mktemp -d)"
    hb=""
    cleanup() {
        [ -n "$hb" ] && kill "$hb" 2>/dev/null
        # backup_helper copied as root, so chown back before removing
        sudo chown -R "$user" "$temp_build" 2>/dev/null
        rm -rf "$temp_build"
    }
    trap cleanup EXIT

    # Rolling backup of shed shell history (command history AND the
    # show_welcome flag live in this one SQLite DB), taken before anything
    # is touched. Restore: cp ~/.local/state/shed-backups/shed_hist.db ~/.local/state/shed/
    mkdir -p "$HOME/.local/state/shed-backups"
    cp -a "$HOME/.local/state/shed/shed_hist.db" "$HOME/.local/state/shed-backups/shed_hist.db" 2>/dev/null || true

    echo "Creating safety backup of system state to $temp_build..."
    backup_helper "$nix_etc/" "$temp_build/"

    echo "Copying new config to $nix_etc..."
    backup_helper "$nix_home/" "$nix_etc/"

    echo "Attempting rebuild with command: $rebuild_cmd $*"

    cd "$nix_etc" || exit 1
    heartbeat &
    hb=$!

    if sudo nixos-rebuild "$rebuild_cmd" "$@"; then
        # No `wait $hb`: shed blocks until the heartbeat's in-flight `sleep 30`
        # child exits (up to 30s of dead air after every rebuild). The kill is
        # enough; the zombie is reaped at script exit (same as in cleanup).
        kill "$hb" 2>/dev/null
        hb=""
        echo
        echo "✅Rebuild SUCCESSFUL!"

        # Syncing flake.lock back in case of any flake changes
        echo "🔒Updating flake.lock in home directory..."
        sudo rsync -a "$nix_etc/flake.lock" "$nix_home/"
        sudo chown -R "$user":users "$nix_home/flake.lock"

        if [ "$do_git" -eq 1 ]; then
            printf 'Please input your commit message: '
            read -r message
            case "$message" in
                *[![:space:]]*)
                    git_action_helper "$message"
                    ;;
                *)
                    echo "No commit message provided. Skipping Git Actions"
                    ;;
            esac
        fi

        if [ "$do_diff" -eq 1 ]; then
            current_sys="$(get_current_system "$rebuild_cmd")"
            if [ -n "$current_sys" ] && [ "$current_sys" != "$old_sys" ]; then
                nvd_diff_helper "$old_sys" "$current_sys"
            fi
        fi
    else
        rc=$?
        kill "$hb" 2>/dev/null
        hb=""
        echo
        echo "Rebuild FAILED (exit $rc)"
        echo "Restoring original system state from backup..."
        backup_helper "$temp_build/" "$nix_etc/"
        exit 1
    fi
}

main "$@"
