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
    ./goose
    ./mcp.nix
    ./pi
    ./pi-web
  ]
  ++ lib.optionals (desktop == "plasma") [
    ./plasma
  ];
  home.stateVersion = "26.05";
}
