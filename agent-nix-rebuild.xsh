#!/usr/bin/env xonsh
# agent-nix-rebuild.xsh — the agents' rebuild entry point (xonsh).
#
#   agent-nix-rebuild build|dry-build    rootless: a plain `nix build` of the
#                                        system toplevel — no root, nothing
#                                        activated, /etc/nixos untouched
#   sudo /etc/agent-nix-rebuild …        root: nixos-rebuild straight from the
#                                        repo (--flake), /etc/nixos untouched
#
# build/dry-build/dry-activate/test are accepted (dry-activate and test need
# root, i.e. the sudo wrapper). switch/boot stay human-only via ./rebuild.xsh.
# No git commit/push stage (that belongs to switch/boot); untracked files
# are only marked intent-to-add so the flake sees them.

import os
import subprocess
import sys

nix_home = "/home/zachary/nix-config"
owner = "zachary"
toplevel = nix_home + "#nixosConfigurations.king.config.system.build.toplevel"

# --- subcommand guard: this script only ever builds, never activates ────────
args = sys.argv[1:]
rebuild_cmd = args[0] if args else ""
if rebuild_cmd not in ("build", "dry-build", "dry-activate", "test"):
    print("agent-nix-rebuild: only build/dry-build/dry-activate/test are allowed (switch/boot are human-only).", file=sys.stderr)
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
    if rebuild_cmd in ("dry-activate", "test"):
        print(f"agent-nix-rebuild: {rebuild_cmd} needs root — use: sudo /etc/agent-nix-rebuild {rebuild_cmd}", file=sys.stderr)
        sys.exit(3)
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
# Untracked files are marked intent-to-add so the flake sees them (index-only,
# nothing staged or committed). git by absolute path: it is not in root's
# PATH. Prefer the system env copy; fall back to the user-profile copy
# (home-manager programs.git) until a system git exists.
git_bin = "/run/current-system/sw/bin/git" if os.path.exists("/run/current-system/sw/bin/git") else "/etc/profiles/per-user/zachary/bin/git"
runuser -u @(owner) -- @(git_bin) -C @(nix_home) add -N . || echo "⚠️  git add -N . failed (continuing)"

try:
    os.chdir(nix_home)
except OSError:
    sys.exit(1)

try:
    nixos-rebuild @(rebuild_cmd) --flake @(nix_home) @(args)
    sys.exit(0)
except subprocess.CalledProcessError as e:
    sys.exit(e.returncode)
