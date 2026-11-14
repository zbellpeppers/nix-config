# Central registry for the self-maintained modules in this directory.
#
# Each key maps to the `default.nix` entrypoint of a subdirectory.
# Some entrypoints are NixOS modules (goose, conf-to-nix, nix-iso);
# others are package definitions (dwarftherapist, exiled-exchange, scalpel).
#
# This registry is exposed via `specialArgs`, so it's available as a bare
# `modules` binding in every module. Reference it as `modules.<name>`:
#   NixOS module:   modules.goose
#   package:        modules.scalpel   (in environment.systemPackages)
#
# To add a new module/package: create modules/<name>/default.nix, then
# add one line here. No call sites need to know about the relative path.
{
  goose = import ./goose;
  pi-web = import ./pi-web;
  drm-colortemp = import ./drm-colortemp;
  conf-to-nix = import ./conf-to-nix;
  dwarftherapist = import ./dwarftherapist;
  exiled-exchange = import ./exiled-exchange;
  scalpel = import ./scalpel;
}
