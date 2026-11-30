#!/usr/bin/env xonsh
# agent-nix-rebuild.xsh — the agents' rebuild entry point (xonsh).
#
#   agent-nix-rebuild build|dry-build    rootless: a plain `nix build` of the
#                                        system toplevel — no root, nothing
#                                        activated, /etc/nixos untouched
#   sudo /etc/agent-nix-rebuild …        root: nixos-rebuild straight from the
#                                        repo (--flake), /etc/nixos untouched
#
# Only test/build/dry-build/dry-activate are accepted — switch/boot stay
# human-only via ./rebuild.xsh. dry-activate/test need root
# (switch-to-configuration is root-only), so the rootless path refuses them.
# No git commit/push stage (that belongs to switch/boot); untracked files
# are only marked intent-to-add so the flake sees them.

import os
import subprocess
import sys

nix_home = "/home/zachary/nix-config"
owner = "zachary"
user_home = "/home/zachary"
toplevel = nix_home + "#nixosConfigurations.king.config.system.build.toplevel"

# --- subcommand guard: this script must never switch/boot ──────────────────
args = sys.argv[1:]
rebuild_cmd = args[0] if args else ""
if rebuild_cmd not in ("test", "build", "dry-build", "dry-activate"):
    print("agent-nix-rebuild: only test/build/dry-build/dry-activate are allowed (switch/boot are human-only).", file=sys.stderr)
    sys.exit(2)
args = args[1:]

uid = $(id -u).strip()
uname = $(id -un).strip()
root = uid == "0"
if not root and uname != owner:
    print(f"agent-nix-rebuild: not running as root or as {owner} (id -un = {uname}).", file=sys.stderr)
    sys.exit(3)

if not root:
    # --- rootless: build/dry-build only; no root available, no activation ---
    if rebuild_cmd in ("test", "dry-activate"):
        print(f"agent-nix-rebuild: '{rebuild_cmd}' requires root (switch-to-configuration is root-only).", file=sys.stderr)
        print(f"Run it in your own shell:  nixos-rebuild {rebuild_cmd} --flake {nix_home}", file=sys.stderr)
        sys.exit(2)

    # Untracked files are invisible to flake evaluation from a git repo.
    # Mark them intent-to-add — index-only, nothing staged, no commits.
    git -C @(nix_home) add -N . || echo "⚠️  git add -N . failed (continuing)"

    print(f"Building system toplevel from {nix_home} ({rebuild_cmd}, nothing activated)...")
    try:
        if rebuild_cmd == "dry-build":
            nix build --dry-run @(toplevel)
        else:
            nix build @(toplevel)
    except subprocess.CalledProcessError as e:
        sys.exit(e.returncode)
    sys.exit(0)

# --- root: nixos-rebuild straight from the repo; /etc/nixos is untouched ---
# `test` stays strict, matching human nrt: no intent-to-add, so an
# activated generation only ever contains committed content.
if rebuild_cmd != "test":
    runuser -u @(owner) -- git -C @(nix_home) add -N . || echo "⚠️  git add -N . failed (continuing)"

# Rolling backup of shed shell history (same as rebuild.xsh)
_shed_db = os.path.join(os.path.expanduser("~"), ".local", "state", "shed", "shed_hist.db")
_shed_backup_dir = os.path.join(os.path.expanduser("~"), ".local", "state", "shed-backups")
if os.path.exists(_shed_db):
    os.makedirs(_shed_backup_dir, exist_ok=True)
    subprocess.run(["cp", "-a", _shed_db, os.path.join(_shed_backup_dir, "shed_hist.db")], check=False)

try:
    os.chdir(nix_home)
except OSError:
    sys.exit(1)

try:
    nixos-rebuild @(rebuild_cmd) --flake @(nix_home) @(args)
    sys.exit(0)
except subprocess.CalledProcessError as e:
    sys.exit(e.returncode)
