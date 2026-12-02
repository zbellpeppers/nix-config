{ pkgs, ... }:
let
  # Read-only dashboard of the mnemosyne memory
  src = pkgs.fetchFromGitHub {
    owner = "wysie";
    repo = "mnemosyne-dashboard";
    rev = "v0.14.0";
    hash = "sha256-4qaJIlOyHCFKONtv177DXbLBOUYvM3vIO9Rzr/oLEDM=";
  };
in
{
  # Registers as mnemosyne-dashboard (plugin.yaml), not the directory name.
  name = "mnemosyne-dashboard";
  src = src;
  # Source tree at the plugin root, used as-is.
  plugin = pkgs.runCommand "mnemosyne-dashboard" { } ''
    mkdir -p $out
    cp -r ${src}/. $out/
  '';
}
