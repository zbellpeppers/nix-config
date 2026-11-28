{
  desktop,
  lib,
  pkgs,
  ...
}:
{
  imports = [
    ../common
    ./git
    ./mcp.nix
    ./pi
    ./pi-web
  ]
  ++ lib.optionals (desktop == "plasma") [
    ./plasma
  ];
  home.stateVersion = "26.05";
  home.packages = with pkgs; [
    opencode
    opencode-desktop
  ];
}
