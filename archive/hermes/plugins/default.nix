# The external-plugin registry, as a plain function (not a module):
#
#   import ./plugins { inherit lib pkgs; }
#
# returns one attrset:  <key> -> { name; src; plugin }  where
#   name   — the registered plugin name (from its plugin.yaml)
#   src    — the raw source tree (for cross-refs: the lcm-x bundled
#            skill, the rtk-rewrite desktop UI)
#   plugin — the tree to hand to extraPlugins
#
# One directory per plugin; each plugins/<name>/default.nix takes { pkgs }
# and returns the three values above. service.nix (extraPlugins),
# settings.nix (plugins.enabled), skills/ (hermes-lcm) and the rtk desktop
# link (service.nix) all read from here, so a plugin is declared exactly
# once.
{ lib, pkgs, ... }:
lib.mapAttrs (_: pluginDir: import pluginDir { inherit pkgs; }) {
  "advanced-delegation" = ./advanced-delegation;
  "lcm-x" = ./lcm-x;
  "mnemosyne-nudge" = ./mnemosyne-nudge;
  "rtk-rewrite" = ./rtk-rewrite;
  "tokenjuice" = ./tokenjuice;
  "mnemosyne-dashboard" = ./mnemosyne-dashboard;
}
