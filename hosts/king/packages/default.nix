{ zen-browser, pkgs, ... }:
{
  environment.systemPackages = [
    zen-browser.packages."x86_64-linux".default
    (import ../../../modules/json-to-nix/package.nix { inherit pkgs; })
  ];
}
