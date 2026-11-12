{ ... }: {
  imports = [
    ../common
    ./git
    ./desktop-entries
    ./plasma-manager
    ./plasma-panel-fix
  ];
  home.stateVersion = "26.05";
}
