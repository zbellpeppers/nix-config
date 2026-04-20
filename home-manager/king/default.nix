{pkgs, ...}: {
  imports = [
    ../common
    ./git
    ./desktop-entries
    ./plasma-manager
  ];
  home.stateVersion = "25.11";
  home.packages = with pkgs; [
    dwarf-therapist
  ];
}
