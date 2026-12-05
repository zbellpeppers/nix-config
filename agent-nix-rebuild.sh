#!/usr/bin/env shed
# agent-nix-rebuild.sh — the agents' rebuild entry point (shed).
#
#   agent-nix-rebuild build|dry-build    rootless: a plain `nix build` of the
#                                        system toplevel — no root, nothing
#                                        activated, /etc/nixos untouched
#   sudo /etc/agent-nix-rebuild …        root: nixos-rebuild straight from the
#                                        repo (--flake), /etc/nixos untouched
#
# Only test/build/dry-build/dry-activate are accepted — switch/boot stay
# human-only via ./rebuild.sh. dry-activate/test need root
# (switch-to-configuration is root-only), so the rootless path refuses them.
# No git commit/push stage (that belongs to switch/boot); untracked files
# are only marked intent-to-add so the flake sees them.
# build/dry-activate end with an nvd closure diff vs /run/current-system —
# the fast check for catastrophic package removals. dry-build realises nothing.

nix_home="/home/zachary/nix-config"
owner="zachary"
user_home="/home/zachary"
toplevel="$nix_home#nixosConfigurations.king.config.system.build.toplevel"

# closure diff vs the running system — flags catastrophic package removals.
# --print-out-paths resolution is a no-op when the toplevel is already built.
nvd_vs_running() {
  if ! command -v nvd >/dev/null 2>&1 || [ ! -e /run/current-system ]; then
    echo "⚠️  nvd or /run/current-system missing — skipping closure diff" >&2
    return 0
  fi
  new_toplevel=$(nix build --no-link --print-out-paths "$toplevel" 2>/dev/null) || new_toplevel=""
  if [ -z "$new_toplevel" ]; then
    echo "⚠️  could not resolve toplevel — skipping closure diff" >&2
    return 0
  fi
  echo ""
  echo "── closure diff vs running system ──"
  nvd diff /run/current-system "$new_toplevel" || echo "⚠️  nvd diff failed" >&2
}

# --- subcommand guard: this script must never switch/boot ──────────────────
rebuild_cmd="${1:-}"
case "$rebuild_cmd" in
  test|build|dry-build|dry-activate)
    ;;
  *)
    echo "agent-nix-rebuild: only test/build/dry-build/dry-activate are allowed (switch/boot are human-only)." >&2
    exit 2
    ;;
esac
shift

root=0
if [ "$(id -u)" = "0" ]; then
  root=1
else
  if [ "$(id -un)" != "$owner" ]; then
    echo "agent-nix-rebuild: not running as root or as $owner (id -un = $(id -un))." >&2
    exit 3
  fi
fi

if [ "$root" = "0" ]; then
  # --- rootless: build/dry-build only; no root available, no activation ---
  case "$rebuild_cmd" in
    test|dry-activate)
      echo "agent-nix-rebuild: '$rebuild_cmd' requires root (switch-to-configuration is root-only)." >&2
      echo "Run it in your own shell:  nixos-rebuild $rebuild_cmd --flake $nix_home" >&2
      exit 2
      ;;
  esac

  # Untracked files are invisible to flake evaluation from a git repo.
  # Mark them intent-to-add — index-only, nothing staged, no commits.
  git -C "$nix_home" add -N . \
    || echo "⚠️  git add -N . failed (continuing)"

  echo "Building system toplevel from $nix_home ($rebuild_cmd, nothing activated)..."
  if [ "$rebuild_cmd" = "dry-build" ]; then
    nix build --dry-run "$toplevel"   # realises nothing — no closure diff
    exit $?
  fi
  nix build "$toplevel"
  rc=$?
  if [ "$rc" = "0" ]; then
    nvd_vs_running
  fi
  exit $rc
fi

# --- root: nixos-rebuild straight from the repo; /etc/nixos is untouched ---
# `test` stays strict, matching human nrt: no intent-to-add, so an
# activated generation only ever contains committed content.
if [ "$rebuild_cmd" != "test" ]; then
  runuser -u "$owner" -- git -C "$nix_home" add -N . \
    || echo "⚠️  git add -N . failed (continuing)"
fi

# Rolling backup of shed shell history (same as rebuild.sh)
mkdir -p "$user_home/.local/state/shed-backups"
cp -a "$user_home/.local/state/shed/shed_hist.db" "$user_home/.local/state/shed-backups/shed_hist.db" 2>/dev/null || true

cd "$nix_home" || exit 1
nixos-rebuild "$rebuild_cmd" --flake "$nix_home" "$@"
rc=$?
# dry-build realises nothing; test runs a VM and keeps its own output.
if [ "$rc" = "0" ] && [ "$rebuild_cmd" != "dry-build" ] && [ "$rebuild_cmd" != "test" ]; then
  nvd_vs_running
fi
exit $rc
