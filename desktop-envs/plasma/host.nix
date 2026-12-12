{ pkgs, ... }:
{
  qt.platformTheme = "kde";
  environment.plasma6.excludePackages = with pkgs.kdePackages; [
    oxygen
    elisa
    discover
    kmail
    ktnef
    merkuro
  ];
  services = {
    displayManager = {
      sddm = {
        enable = true;
        wayland.enable = true;
        wayland.compositor = "kwin";
      };
    };

    desktopManager.plasma6.enable = true;
    desktopManager.plasma6.enableQt5Integration = true;
  };
}
