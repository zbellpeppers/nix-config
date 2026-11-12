{ pkgs, ... }: {
  imports = [
    ./desktop-entries
    ./plasma-manager.nix
  ];

  # Plasma-specific home-manager packages.
  # Move the packages you want here (from home-manager/common/default.nix) — leave the list empty until then.
  home.packages = with pkgs; [
  ];
}
