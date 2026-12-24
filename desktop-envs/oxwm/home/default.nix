{...}: {
  imports = [
    ./oxwm.nix
    ./gtk.nix
    ./alacritty.nix
    ./apps.nix
    ./helpers/screenshot.nix
    ./helpers/volume-osd.nix
    ./helpers/brightness.nix
    ./helpers/vram-usage.nix
    ./helpers/nixpkgs-update-check.nix
    ./helpers/notification-history.nix
    ./helpers/lock-screen.nix
    ./helpers/fullscreen-pause.nix
    ./configs.nix
  ];
}
