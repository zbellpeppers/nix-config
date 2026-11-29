{
  desktop,
  lib,
  ...
}:
{
  imports = [
    ../common
    ./git
    ./goose
    ./hermes
    ./mcp.nix
    ./pi
    ./pi-web
    ./tokenjuice
  ]
  ++ lib.optionals (desktop == "plasma") [
    ./plasma
  ];
  home.stateVersion = "26.05";
}
