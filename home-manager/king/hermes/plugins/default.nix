# The external-plugin registry, as a plain function (not a module):
#
#   import ./plugins { inherit lib pkgs; }
#
# returns one attrset:  <key> -> { name; src; plugin }  where
#   name   — the registered plugin name (from its plugin.yaml)
#   src    — the raw source tree
#   plugin — the tree to hand to extraPlugins
#
# One directory per plugin; each plugins/<name>/default.nix takes { pkgs }
# and returns the three values above. service.nix (extraPlugins) and
# settings.nix (plugins.enabled) both read from here, so a plugin is
# declared exactly once.
{ lib, pkgs, ... }:
lib.mapAttrs (_: pluginDir: import pluginDir { inherit pkgs; }) {
  "advanced-delegation" = ./advanced-delegation;
  "tokenjuice" = ./tokenjuice;
}