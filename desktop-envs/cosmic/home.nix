{ pkgs, ... }: {
  home.packages = with pkgs; [
    cosmic-wallpapers
    cosmic-ext-applet-weather
    cosmic-ext-applet-minimon
    simple-scan
  ];
}
