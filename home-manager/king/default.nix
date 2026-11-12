{ ... }: {
  imports = [
    ../common
    ./git
    ./desktop-entries
    ./plasma-manager
  ];
  home.stateVersion = "26.05";
}
