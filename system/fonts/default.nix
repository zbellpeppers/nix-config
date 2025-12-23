{
  pkgs,
  ...
}:
{
  fonts = {
    enableDefaultPackages = true;
    packages = with pkgs; [
      nerd-fonts.roboto-mono
      roboto
      roboto-serif
      nerd-fonts.iosevka
      nerd-fonts.iosevka-term
    ];
    fontconfig = {
      enable = true;
      defaultFonts = {
        serif = [ "Iosevka Nerd Font" ];
        sansSerif = [ "Iosevka Nerd Font" ];
        monospace = [ "Iosevka Nerd Font Mono" ];
      };
    };
  };
}
