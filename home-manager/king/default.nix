{
  desktop,
  lib,
  ...
}:
{
  imports = [
    ../common
    ./embedding-server.nix
    ./git
    ./hermes
    ./mcp.nix
  ]
  ++ lib.optionals (desktop == "plasma") [
    ./plasma
  ];
  home.stateVersion = "26.05";
}
