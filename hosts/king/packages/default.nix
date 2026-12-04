{ inputs, pkgs, ... }:
{
  environment.systemPackages = [
    (pkgs.callPackage ../../../modules/xonsh-prewarmed/default.nix { })
  ];
}
