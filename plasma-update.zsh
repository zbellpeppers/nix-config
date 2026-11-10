#!/usr/bin/env zsh
#
# plasma-update.zsh — re-dump the current Plasma/KDE config into the Nix module
# (migrated from plasma-update.xsh)
#
# Runs `nix run github:nix-community/plasma-manager`, which prints the current
# KDE configuration as a Nix attribute set. That output is wrapped in the
# module header and written to home-manager/king/plasma-manager/default.nix.

plasma_conf="$HOME/nix-config/home-manager/king/plasma-manager/default.nix"

print "Dumping plasma configuration file"
dumped_conf=$(nix run github:nix-community/plasma-manager)

# Mirror the original: strip leading/trailing whitespace, then a leading '{'
dumped_conf="${dumped_conf#"${dumped_conf%%[![:space:]]*}"}"
dumped_conf="${dumped_conf%"${dumped_conf##*[![:space:]]}"}"
dumped_conf="${dumped_conf#\{}"

header='{ inputs, ... }: {
  imports = [ inputs.plasma-manager.homeModules.plasma-manager ];'

printf '%s%s' "$header" "$dumped_conf" > "$plasma_conf"
