#!/usr/bin/env shed
# agent-rebuild.sh — the agent rebuild entrypoint (skill: nix-rebuild).
#
# Subcommands:
#   build         rootless: nixos-rebuild build, then nvd diff vs result
#   dry-activate  sudo: activation preview (run `build` first for the
#                 package-level diff — dry-activate moves no generation)
#   test          sudo: live apply, no boot entry; nvd diff old→new
#   rollback      sudo: switch --rollback to the previous generation
#
# switch/boot stay human-only via ./rebuild.xsh. flock serializes concurrent
# invocations (human or agent): first holder wins, the rest fail fast with
# a clear message instead of racing the nix daemon lock or the profile
# swap. The sudo wrapper (hosts/king/ai/agent-rebuild.nix) hardcodes the
# flake — no caller-injectable paths.

set -u

repo="/home/zachary/nix-config"
sudo_bin="/run/wrappers/bin/sudo"
# sudo 1.9.17 matches the command path LITERALLY against sudoers — it does
# not canonicalize the /run/current-system symlink chain. The rules pin the
# store path, so resolve the wrapper before invoking sudo.
priv="$(readlink -f /run/current-system/sw/bin/agent-rebuild-priv)"

sub="${1:-}"
case "$sub" in
    build|dry-activate|test|rollback) ;;
    *)
        echo "usage: agent-rebuild.sh (build|dry-activate|test|rollback)" >&2
        exit 2
        ;;
esac

exec 9>/tmp/agent-rebuild.lock
flock -n 9 || {
    echo "AGENT-REBUILD: another rebuild is already running"
    exit 1
}

cd "$repo" || exit 1

# rebuild.xsh's pattern: capture the running generation BEFORE anything
# can move it, diff against the new one after.
old_sys="$(readlink -f /run/current-system 2>/dev/null)"

case "$sub" in
    build)
        nixos-rebuild build --flake "$repo" --log-format bar-with-logs || {
            echo "AGENT-REBUILD: build FAILED"
            exit 1
        }
        new_sys="$(readlink -f result 2>/dev/null)"
        if [ -z "$new_sys" ]; then
            # nixos-rebuild build didn't leave a result symlink; realize
            # the toplevel ourselves so there's still something to diff.
            new_sys="$(nix build --no-link --print-out-paths \
                .#nixosConfigurations.king.config.system.build.toplevel)" || {
                echo "AGENT-REBUILD: build FAILED"
                exit 1
            }
        fi
        ;;
    dry-activate)
        "$sudo_bin" "$priv" "$sub" || {
            echo "AGENT-REBUILD: dry-activate FAILED"
            exit 1
        }
        echo "AGENT-REBUILD: dry-activate ok — preview above; run 'agent-rebuild.sh build' for the package-level nvd diff"
        exit 0
        ;;
    test|rollback)
        "$sudo_bin" "$priv" "$sub" || {
            echo "AGENT-REBUILD: $sub FAILED"
            exit 1
        }
        if [ "$sub" = "rollback" ]; then
            new_sys="$(readlink -f /run/current-system 2>/dev/null)"
        else
            new_sys="$(readlink -f /nix/var/nix/profiles/system 2>/dev/null)"
        fi
        ;;
esac

if [ -n "$old_sys" ] && [ -n "$new_sys" ] && [ "$old_sys" != "$new_sys" ]; then
    echo "AGENT-REBUILD: nvd diff $old_sys → $new_sys"
    nvd diff "$old_sys" "$new_sys" || echo "AGENT-REBUILD: nvd diff failed (rebuild itself succeeded)"
fi

echo "AGENT-REBUILD: $sub ok"