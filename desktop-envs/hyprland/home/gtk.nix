{pkgs, ...}: let
  # Shared by gtk-3.0 and gtk-4.0; prefer-dark is the dark-mode
  # broadcast GTK/libadwaita apps read (no Settings portal here).
  settings = ''
    [Settings]
    gtk-application-prefer-dark-theme=true
    gtk-cursor-theme-name=Simp1e-Breeze
    gtk-cursor-theme-size=24
    gtk-font-name=Iosevka Nerd Font 10
    gtk-icon-theme-name=Papirus-Dark
  '';
in {
  # Same as oxwm's gtk.nix: plain xdg.configFile, not HM's gtk
  # module (its dconf activation needs a D-Bus session the
  # NixOS-integrated home-manager-zachary.service lacks).
  home.packages = [pkgs.papirus-icon-theme];
  xdg.configFile."gtk-3.0/settings.ini".text = settings;
  xdg.configFile."gtk-4.0/settings.ini".text = settings;
}
