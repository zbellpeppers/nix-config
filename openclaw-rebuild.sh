#!/usr/bin/env bash
# openclaw-rebuild.sh — near carbon-copy of rebuild.sh for the OpenClaw agent.
#
# Differences vs rebuild.sh:
#   * Only test / build / dry-build / dry-activate are accepted.
#     switch/boot stay human-only via ./rebuild.sh.
#   * Runs as ROOT via the single NOPASSWD sudoers rule for this script,
#     so there are no nested sudo calls at all.
#   * No git add/commit/push stage (that belongs to switch/boot, which this
#     script refuses) and no interactive commit-message prompt.
#
# On failure it restores /etc/nixos from the pre-rebuild backup, same as
# rebuild.sh.

set -u

nix_etc="/etc/nixos"
nix_home="/home/zachary/nix-config"
owner="zachary"
user_home="/home/zachary"

# --- subcommand guard: this script must never activate ---------------------
case "${1:-}" in
  test|build|dry-build|dry-activate) : ;;
  *)
    echo "openclaw-rebuild: only test/build/dry-build/dry-activate are allowed (switch/boot are human-only)." >&2
    exit 2
    ;;
esac

rebuild_cmd="$1"
shift

# boot stages the next system here until reboot (never: boot is refused)
get_current_system() {
  case "$1" in
    boot) target="/nix/var/nix/profiles/next-system" ;;
    *)    target="/run/current-system" ;;
  esac
  readlink -f "$target" 2>/dev/null
}

backup_helper() {
  # $1 = source, $2 = dest — runs as root, no sudo needed
  echo "↔️  Syncing $1 TO $2"
  rsync -a --delete --exclude '.git*' "$1" "$2"
}

nvd_diff_helper() {
  echo "📊  Diffing system changes: $1 → $2"
  nvd diff "$1" "$2" || echo "⚠️  nvd diff failed (rebuild already succeeded)"
}

# Prints active nix build processes every 30s so long silent buildPhases
# don't look like a hung rebuild.
heartbeat() {
  while true; do
    sleep 30
    builders="$(ps -eo etime,pcpu,args 2>/dev/null | grep nixbld | grep -v grep)"
    if [ -n "$builders" ]; then
      echo
      echo "⏳ $(echo "$builders" | head -3 | cut -c1-120 | sed 's/^/  /')"
    else
      echo
      echo "⏳  no active nixbld builders (evaluating, copying, or waiting)"
    fi
  done
}

is_diff_command() {
  case "$1" in boot|switch|test) return 0 ;; *) return 1 ;; esac
}

do_diff=0
is_diff_command "$rebuild_cmd" && do_diff=1

old_sys="$(get_current_system "$rebuild_cmd")"

temp_build="$(mktemp -d)"
hb=""
cleanup() {
  [ -n "$hb" ] && kill "$hb" 2>/dev/null
  chown -R "$owner" "$temp_build" 2>/dev/null
  rm -rf "$temp_build"
}
trap cleanup EXIT

# Rolling backup of shed shell history (same as rebuild.sh, no sudo needed)
mkdir -p "$user_home/.local/state/shed-backups"
cp -a "$user_home/.local/state/shed/shed_hist.db" "$user_home/.local/state/shed-backups/shed_hist.db" 2>/dev/null || true

echo "Creating safety backup of system state to $temp_build..."
backup_helper "$nix_etc/" "$temp_build/"

echo "Copying new config to $nix_etc..."
backup_helper "$nix_home/" "$nix_etc/"

echo "Attempting rebuild with command: $rebuild_cmd $*"

cd "$nix_etc" || exit 1
heartbeat &
hb=$!

if nixos-rebuild "$rebuild_cmd" "$@"; then
  kill "$hb" 2>/dev/null
  hb=""
  echo
  echo "✅  Rebuild ($rebuild_cmd) SUCCESSFUL — nothing activated."

  # Syncing flake.lock back in case of any flake changes
  echo "🔒  Updating flake.lock in home directory..."
  rsync -a "$nix_etc/flake.lock" "$nix_home/"
  chown -R "$owner:users" "$nix_home/flake.lock"

  if [ "$do_diff" -eq 1 ]; then
    current_sys="$(get_current_system "$rebuild_cmd")"
    if [ -n "$current_sys" ] && [ "$current_sys" != "$old_sys" ]; then
      nvd_diff_helper "$old_sys" "$current_sys"
    fi
  fi
  exit 0
else
  rc=$?
  kill "$hb" 2>/dev/null
  hb=""
  echo
  echo "Rebuild ($rebuild_cmd) FAILED (exit $rc)"
  echo "Restoring original system state from backup..."
  backup_helper "$temp_build/" "$nix_etc/"
  exit 1
fi
