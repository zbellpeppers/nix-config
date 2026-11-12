{ desktop, ... }: {
  imports = [
    ../common
    ./git
  ]
  ++ (
    if desktop == "plasma" then
      [
        ./plasma-manager.nix
        ./kde-desktop-entries
      ]
    else
      [ ]
  );

  home.stateVersion = "26.05";
}
