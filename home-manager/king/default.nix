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
  ]
  ++ lib.optionals (desktop == "plasma") [
    ./plasma
  ];
  home.stateVersion = "26.05";
}
