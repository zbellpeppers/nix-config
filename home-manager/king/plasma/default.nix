{ pkgs, ... }: {
  imports = [
    ./desktop-entries
    ./plasma-manager.nix
  ];

  # Plasma-specific home-manager packages.
  # Move the packages you want here (from home-manager/common/default.nix) — leave the list empty until then.
  home.packages = with pkgs; [
    kdePackages.skanpage
    kdePackages.filelight
    kdePackages.kate
    kdePackages.partitionmanager
    kdePackages.kjournald
    kdePackages.kclock
    kdePackages.kdialog
    kdePackages.kompare
  ];
}
