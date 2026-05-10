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
    nix-index-database.comma.enable = true;
    bash.enable = true;

    xonsh = {
      enable = true;
      bashCompletion.enable = true;
      extraPackages = with pkgs; [
        xonsh.xontribs.xontrib-vox
      ];
    };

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

    direnv = {
      enable = true;
      nix-direnv.enable = true;
      enableXonshIntegration = true;
    };

    ccache = {
      enable = true;
    };
  };
}
