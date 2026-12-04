{ pkgs, ... }:
let
  # LCM-X plugin (lossless context management). Pinned to the marketplace
  # commit.
  src = pkgs.fetchFromGitHub {
    owner = "electricsheephq";
    repo = "lcm-x";
    rev = "v0.31.0";
    hash = "sha256-VVuvVWsl/4I2om0f4dIjYgAoSk/B2H+g/19b5Wy+dK0=";
  };
in
{
  # Registers as hermes-lcm-x (plugin.yaml), not the directory name.
  name = "hermes-lcm-x";
  src = src;
  # Source tree at the plugin root, used as-is.
  plugin = pkgs.runCommand "hermes-lcm-x" { } ''
    mkdir -p $out
    cp -r ${src}/. $out/
  '';
}
