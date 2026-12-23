{...}: {
  imports = [
    ./hyprland.nix
    ./waybar.nix
    ./hyprlock.nix
    ./hypridle.nix
    ./gtk.nix
    ./apps.nix
    ./helpers/screenshot.nix
    ./configs.nix
    # Shared hardware helpers, still in the oxwm tree (dunst-based
    # OSDs/history work unchanged on Wayland). oxwm's lock-screen
    # helper is deliberately NOT imported: i3lock/xautolock/xset
    # are X11-only; hyprlock + hypridle replace them.
    ../../oxwm/home/helpers/volume-osd.nix
    ../../oxwm/home/helpers/brightness.nix
    ../../oxwm/home/helpers/vram-usage.nix
    ../../oxwm/home/helpers/notification-history.nix
    ../../oxwm/home/helpers/nixpkgs-update-check.nix
  ];
}
