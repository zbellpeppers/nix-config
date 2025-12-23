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
        serif = [ "Roboto Serif" ];
        sansSerif = [ "Roboto" ];
        monospace = [ "Roboto Mono" ];
      };
    };
  };
}
