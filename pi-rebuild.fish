#!/usr/bin/env fish
# pi-rebuild.fish — the pi agent's rebuild entry point (fish port of
# openclaw-rebuild.sh, same contract):
#   * only test / build / dry-build / dry-activate are accepted — switch/boot
#     stay human-only via ./rebuild.fish
#   * runs as ROOT via the single NOPASSWD sudoers rule for /etc/pi-rebuild,
#     so there are no nested sudo calls at all
#   * no git add/commit/push stage (that belongs to switch/boot)
#
# On failure it restores /etc/nixos from the pre-rebuild backup, same as
# openclaw-rebuild.sh.

set -g nix_etc /etc/nixos
set -g nix_home /home/zachary/nix-config
set -g owner zachary
set -g user_home /home/zachary

# --- subcommand guard: this script must never activate ---------------------
switch $argv[1]
  case test build dry-build dry-activate
    # allowed
  case \*
    echo "pi-rebuild: only test/build/dry-build/dry-activate are allowed (switch/boot are human-only)." >&2
    exit 2
end

set -g rebuild_cmd $argv[1]

# boot stages the next system here until reboot (never: boot is refused)
function get_current_system
  switch $argv[1]
    case boot
      set target /nix/var/nix/profiles/next-system
    case \*
      set target /run/current-system
  end
  readlink -f $target 2>/dev/null
end

function backup_helper
  # $1 = source, $2 = dest — runs as root, no sudo needed
  echo "↔️  Syncing $argv[1] TO $argv[2]"
  rsync -a --delete --exclude '.git*' $argv[1] $argv[2]
end

function nvd_diff_helper
  echo "📊  Diffing system changes: $argv[1] → $argv[2]"
  nvd diff $argv[1] $argv[2] || echo "⚠️  nvd diff failed (rebuild already succeeded)"
end

set -g old_sys (get_current_system $rebuild_cmd)

set -g temp_build (mktemp -d)

# Note: no --on-event EXIT handler — fish runs event handlers as background
# jobs that may not finish before the shell exits, so cleanup is called
# explicitly at every exit point below instead.
function cleanup
  chown -R $owner $temp_build 2>/dev/null
  rm -rf $temp_build
end

# Rolling backup of shed shell history (same as openclaw-rebuild.sh, no sudo needed)
mkdir -p "$user_home/.local/state/shed-backups"
cp -a "$user_home/.local/state/shed/shed_hist.db" "$user_home/.local/state/shed-backups/shed_hist.db" 2>/dev/null; or true

echo "Creating safety backup of system state to $temp_build..."
backup_helper "$nix_etc/" "$temp_build/"

echo "Copying new config to $nix_etc..."
backup_helper "$nix_home/" "$nix_etc/"

echo "Attempting rebuild with command: $rebuild_cmd $argv[2..-1]"

cd $nix_etc; or begin cleanup; exit 1; end

if nixos-rebuild $rebuild_cmd $argv[2..-1]
  echo
  echo "✅  Rebuild ($rebuild_cmd) SUCCESSFUL — nothing activated."

  # Syncing flake.lock back in case of any flake changes
  echo "🔒  Updating flake.lock in home directory..."
  rsync -a "$nix_etc/flake.lock" "$nix_home/"
  chown -R "$owner:users" "$nix_home/flake.lock"

  if test $rebuild_cmd = test
    set current_sys (get_current_system $rebuild_cmd)
    if test -n "$current_sys" -a "$current_sys" != "$old_sys"
      nvd_diff_helper $old_sys $current_sys
    end
  end
  cleanup
  exit 0
else
  set -g rc $status
  echo
  echo "Rebuild ($rebuild_cmd) FAILED (exit $rc)"
  echo "Restoring original system state from backup..."
  backup_helper "$temp_build/" "$nix_etc/"
  cleanup
  exit 1
end
