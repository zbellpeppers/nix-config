{
  pkgs,
  ...
}:
{
  programs = {
    nh.enable = true;
    kdeconnect.enable = true;
    xwayland.enable = true;
    bash.enable = true;
    zsh.enable = true;

    xonsh = {
      enable = true;
      extraPackages = with pkgs; [
        xonsh.xontribs.xontrib-vox
        xonsh.xontribs.xontrib-jedi
        xonsh.xontribs.xonsh-direnv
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
      enableZshIntegration = true;
      enableXonshIntegration = true;
    };
  };
}
