{pkgs, ...}: {
  programs = {
    nh.enable = true;
    nix-ld = {
      enable = true;
      libraries = with pkgs; [
        icu
      ];
    };
    kdeconnect.enable = true;
    xwayland.enable = true;
    gamemode.enable = true;
    nix-index-database.comma.enable = true;
    bash.enable = true;
    xonsh.enable = true;

    obs-studio = {
      enable = true;
      enableVirtualCamera = true;
      plugins = with pkgs; [
        obs-studio-plugins.obs-pipewire-audio-capture
      ];
    };

    gnupg.agent = {
      enable = true;
      enableSSHSupport = true;
    };

    appimage = {
      enable = true;
      binfmt = true;
    };
  };
}
