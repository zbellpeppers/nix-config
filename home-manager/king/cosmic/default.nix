{ pkgs, ... }: {
  home.packages = with pkgs; [
    cosmic-wallpapers
    cosmic-ext-tweaks
  ];
}
