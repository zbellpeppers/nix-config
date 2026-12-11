#!/usr/bin/env xonsh
# plasma-update.xsh — dump the active Plasma 6 config and rewrite
# home-manager/king/plasma/plasma-manager.nix
#
# Run via the `upplasma` alias whenever a Plasma setting changes, otherwise
# the next rebuild overwrites your settings with the stale dump.

import subprocess
import sys
from pathlib import Path

plasma_conf = Path.home() / "nix-config/home-manager/king/plasma/plasma-manager.nix"

print("Dumping plasma configuration file")
try:
    # nix's build chatter goes to stderr; stdout is the dumped config
    dumped = $(nix run github:nix-community/plasma-manager)
except subprocess.CalledProcessError:
    print("nix run plasma-manager failed", file=sys.stderr)
    sys.exit(1)

# strip the wrapping "{" (shed version: ${dumped_conf#[\{]})
if dumped.startswith("{"):
    dumped = dumped[1:]

header = (
    "{ inputs, ... }:\n"
    "  imports = [ inputs.plasma-manager.homeModules.plasma-manager ];\n"
)
plasma_conf.write_text(header + dumped.rstrip("\n") + "\n")

print(f"Wrote {plasma_conf}")
