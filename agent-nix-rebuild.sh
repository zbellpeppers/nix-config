#!/usr/bin/env shed
# agent-nix-rebuild.sh — the pi agent's rebuild entry point (shed port of
# pi-rebuild.fish, same contract):
#   * only test / build / dry-build / dry-activate are accepted — switch/boot
#     stay human-only via ./rebuild.sh
#   * two ways to run, both allowed:
#       sudo /etc/agent-nix-rebuild …     (runs as root via the NOPASSWD rule)
#       agent-nix-rebuild …                (runs directly as zachary — rootless;
#                                           use this in sandboxes where setuid
#                                           sudo cannot escalate, e.g. with
#                                           NoNewPrivs set)
#   * no git commit/push stage (that belongs to switch/boot); inert
#     commands (build/dry-build/dry-activate) only mark untracked files
#     intent-to-add, so the flake at $nix_home sees them
#
# On failure it restores /etc/nixos from the pre-rebuild backup.

nix_etc="/etc/nixos"
nix_home="/home/zachary/nix-config"
owner="zachary"
user_home="/home/zachary"

# --- root vs. rootless detection ──────────────────────────────────────────────
root=0
if [ "$(id -u)" = "0" ]; then
  root=1
else
  if [ "$(id -un)" != "$owner" ]; then
    echo "agent-nix-rebuild: not running as root or as $owner (id -un = $(id -un))." >&2
    exit 3
  fi
fi

# --- subcommand guard: this script must never activate ──────────────────────
rebuild_cmd="${1:-}"
case "$rebuild_cmd" in
  test|build|dry-build|dry-activate)
    # allowed
    ;;
  *)
    echo "agent-nix-rebuild: only test/build/dry-build/dry-activate are allowed (switch/boot are human-only)." >&2
    exit 2
    ;;
esac
shift

# `test` activates the new generation and needs root — the rootless path
# refuses it up front with a clear message.
if [ "$root" = "0" ] && [ "$rebuild_cmd" = "test" ]; then
  echo "agent-nix-rebuild: 'test' activates the new generation and requires root; use ./rebuild.sh (human-only) instead." >&2
  exit 2
fi

# Untracked files (e.g. a new skill dir) are invisible to flake evaluation
# from a git repo. Mark them intent-to-add — index-only, nothing staged,
# no commits — so `nix eval`/`nix build .#...` from $nix_home work.
# `test` stays strict, matching human nrt: an activated generation only
# ever contains committed content.
if [ "$rebuild_cmd" != "test" ]; then
  if [ "$root" = "1" ]; then
    runuser -u "$owner" -- git -C "$nix_home" add -N . \
      || echo "⚠️  git add -N . failed (continuing)"
  else
    git -C "$nix_home" add -N . \
      || echo "⚠️  git add -N . failed (continuing)"
  fi
fi

get_current_system() {
  readlink -f /run/current-system 2>/dev/null
}

backup_helper() {
  # $1 = source, $2 = dest — runs as root or directly, no sudo needed
  echo "↔️  Syncing $1 TO $2"
  rsync -a --delete --exclude '.git*' "$1" "$2"
}

nvd_diff_helper() {
  echo "📊  Diffing system changes: $1 → $2"
  nvd diff "$1" "$2" || echo "⚠️  nvd diff failed (rebuild already succeeded)"
}

old_sys="$(get_current_system)"

temp_build="$(mktemp -d)"

cleanup() {
  if [ "$root" = "1" ]; then
    chown -R "$owner" "$temp_build" 2>/dev/null
  fi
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

# Rootless path: skip the systemd-run wrapper so switch-to-configuration
# dry-activate runs in this sandbox — setting it skips the transient-service
# step, which needs privileges this agent cannot obtain (NoNewPrivs).
# Inert commands only (dry-activate); `test` is refused before this point.
if [ "$root" = "0" ]; then
  export NIXOS_REBUILD_NO_SYSTEMD_RUN=1
fi

if nixos-rebuild "$rebuild_cmd" "$@"; then
  rc=0
else
  rc=$?
fi

if [ "$rc" = "0" ]; then
  echo
  echo "✅  Rebuild ($rebuild_cmd) SUCCESSFUL — nothing activated."

  # Syncing flake.lock back in case of any flake changes
  echo "🔒  Updating flake.lock in home directory..."
  rsync -a "$nix_etc/flake.lock" "$nix_home/"
  if [ "$root" = "1" ]; then
    chown -R "$owner:users" "$nix_home/flake.lock"
  fi

  if [ "$rebuild_cmd" = "test" ]; then
    current_sys="$(get_current_system)"
    if [ -n "$current_sys" ] && [ "$current_sys" != "$old_sys" ]; then
      nvd_diff_helper "$old_sys" "$current_sys"
    fi
  fi
  exit 0
else
  echo
  echo "Rebuild ($rebuild_cmd) FAILED (exit $rc)"
  echo "Restoring original system state from backup..."
  backup_helper "$temp_build/" "$nix_etc/"
  exit 1
fi
