{pkgs, ...}: {
  imports = [
    ../common
    ./git
    ./desktop-entries
    ./plasma-manager
  ];
  home.stateVersion = "26.05";
  home.packages = with pkgs; [
  ];
  home.file.".local/share/dwarftherapist/memory_layouts/linux/therapist.ini".source =
    ./therapist.ini;
}
