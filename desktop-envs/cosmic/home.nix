{ pkgs, ... }:
let
  dropshade = pkgs.callPackage ../../modules/dropshade/package.nix { };
in
{
  home.packages = with pkgs; [
    cosmic-wallpapers
    dropshade # Dropdown terminal specifically for cosmic
  ];

  # Config files generated for dropshade
  # NB: home.file keys are relative to $HOME — the leading dot matters
  home.file.".config/dropshade/config.toml".source = ./dropshade/config.toml;
  home.file.".config/dropshade/themes/gruvbox_dark.toml".source = ./dropshade/themes/gruvbox_dark.toml;
}
