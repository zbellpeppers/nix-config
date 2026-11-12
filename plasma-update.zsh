#!/usr/bin/env zsh
#
# plasma-update.zsh — re-dump the current Plasma/KDE config into the Nix module
# (migrated from plasma-update.xsh)
#
# Runs `nix run github:nix-community/plasma-manager`, which prints the current
# KDE configuration as a Nix attribute set. That output is wrapped in the
# module header and written to home-manager/king/desktop-envs/plasma/plasma-manager.nix.

typeset -g user=$(hostname)
plasma_conf="$HOME/nix-config/home-manager/$user/plasma/plasma-manager.nix"

print "Dumping plasma configuration file"
dumped_conf=$(nix run github:nix-community/plasma-manager)

# Mirror the original: strip leading/trailing whitespace, then a leading '{'
dumped_conf="${dumped_conf#"${dumped_conf%%[![:space:]]*}"}"
dumped_conf="${dumped_conf%"${dumped_conf##*[![:space:]]}"}"
dumped_conf="${dumped_conf#\{}"

header='{ inputs, ... }: {
  imports = [ inputs.plasma-manager.homeModules.plasma-manager ];'

printf '%s%s' "$header" "$dumped_conf" > "$plasma_conf"

# Format the generated file with nixfmt.
# The `nixfmt-rs` package installs a binary named `nixfmt`, so check for that
# first; fall back to `nixfmt-rs` if present, else `nix run`.
print "Formatting $plasma_conf with nixfmt..."
if command -v nixfmt >/dev/null 2>&1; then
    nixfmt "$plasma_conf"
elif command -v nixfmt-rs >/dev/null 2>&1; then
    nixfmt-rs "$plasma_conf"
else
    nix run github:numtide/nixfmt-rs -- "$plasma_conf"
fi

print "✅Wrote and formatted $plasma_conf"
