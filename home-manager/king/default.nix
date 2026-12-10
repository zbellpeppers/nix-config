{
  desktop,
  lib,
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
  home.stateVersion = "27.05";
}
