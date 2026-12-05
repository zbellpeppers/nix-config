#!/usr/bin/env shed
# plasma-update.sh — dump the active Plasma 6 config and rewrite
# home-manager/king/plasma/plasma-manager.nix (ported from plasma-update.xsh).
#
# Run via the `upplasma` alias whenever a Plasma setting changes, otherwise
# the next rebuild overwrites your settings with the stale dump.

set -u

nix_home="$HOME/nix-config"
plasma_conf="$nix_home/home-manager/king/plasma/plasma-manager.nix"

echo "Dumping plasma configuration file"
dumped_conf="$(nix run github:nix-community/plasma-manager)" || {
    echo "nix run plasma-manager failed" >&2
    exit 1
}

# strip the wrapping "{" like the old .strip("{") did
dumped_conf="${dumped_conf#[\{]}"

{
    printf '%s\n' '{ inputs, ... }: {'
    printf '%s\n' '  imports = [ inputs.plasma-manager.homeModules.plasma-manager ];'
    printf '%s\n' "$dumped_conf"
} > "$plasma_conf"

echo "Wrote $plasma_conf"