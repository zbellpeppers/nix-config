{ inputs, pkgs, ... }:
{
  environment.systemPackages = [
    inputs.zen-browser.packages."x86_64-linux".default
    pkgs.shed
    pkgs.ion
    pkgs.elvish
  ];
}
