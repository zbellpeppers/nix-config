{ inputs, pkgs, ... }:
{
  environment.systemPackages = [
    inputs.zen-browser.packages."x86_64-linux".default
    (import ../../../modules/conf-to-nix/package.nix { inherit pkgs; })
  ];
}
