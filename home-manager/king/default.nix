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
  ]
  ++ lib.optionals (desktop == "plasma") [
    ./plasma-manager.nix
    ./kde-desktop-entries
  ]
  ++ lib.optionals (desktop == "cosmic") [
    ./cosmic.nix
  ];
  home.stateVersion = "26.05";
}
