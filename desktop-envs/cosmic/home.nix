{ pkgs, ... }:
let
  cosmic-ext-quake-terminal = pkgs.callPackage ../../modules/cosmic-ext-quake-terminal/package.nix { };
in
{
  # Quake-style dropdown terminal for COSMIC. Runs as a background daemon
  # (started by D-Bus activation on first `cosmic-ext-quake-terminal toggle`)
  # and toggles visibility of your terminal emulator via COSMIC's Wayland
  # toplevel protocol. No autostart: the first toggle starts it.
  #
  # The dropdown terminal itself is NOT packaged here — the daemon spawns
  # whatever terminal you configure (see the TODO below).
  home.packages = with pkgs; [
    cosmic-wallpapers
    cosmic-ext-quake-terminal
  ];

  # TODO — do NOT write home.file entries for ~/.config/cosmic/
  # com.github.m0rf30.CosmicExtQuakeTerminal/v1/ yet. Run the daemon once
  # (via a toggle) so it auto-generates its config dir and files, then
  # capture the resulting state into home.file so it's fully declarative.
}
