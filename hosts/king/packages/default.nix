{ inputs, pkgs, ... }:
{
  environment.systemPackages = [
    inputs.zen-browser.packages."x86_64-linux".default
    (import ../../../modules/json-to-nix/package.nix { inherit pkgs; })
    (import ../../../modules/toml-to-nix/package.nix { inherit pkgs; })
  ];
}
