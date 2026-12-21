{...}: {
  imports = [
    ./oxwm.nix
    ./alacritty.nix
    ./apps.nix
    ./thunar.nix
    ./helpers/screenshot.nix
    ./helpers/volume-osd.nix
    ./helpers/brightness.nix
    ./helpers/vram-usage.nix
    ./helpers/nixpkgs-update-check.nix
    ./configs.nix
  ];
}
