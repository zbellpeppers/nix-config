{ desktop, lib, ... }: {
  imports = [
    ../common
    ./git
  ]
  ++ lib.optionals (desktop == "plasma") [
    ./plasma-manager.nix
    ./kde-desktop-entries
  ];

  home.stateVersion = "26.05";
}
