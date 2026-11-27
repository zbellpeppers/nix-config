{
  desktop,
  lib,
  ...
}:
{
  imports = [
    ../common
    ./git
    ./hermes
    ./mcp.nix
    ./openclaw
    ./pi
    ./pi-web
  ]
  ++ lib.optionals (desktop == "plasma") [
    ./plasma
  ];
  home.stateVersion = "26.05";
}
