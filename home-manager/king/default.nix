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
    ./openclaw
  ]
  ++ lib.optionals (desktop == "plasma") [
    ./plasma
  ];
  home.stateVersion = "26.05";
}
