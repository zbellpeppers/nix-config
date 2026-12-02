{
  pkgs,
  ...
}:
{
  programs = {
    kdeconnect.enable = true;
    xwayland.enable = true;
    bash.enable = true;

    obs-studio = {
      enable = true;
      enableVirtualCamera = true;
      plugins = with pkgs; [
        obs-studio-plugins.obs-pipewire-audio-capture
      ];
    };

    xonsh = {
      enable = true;
      extraPackages = import ../../modules/xonsh-xontribs.nix { inherit pkgs; };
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
    };
  };
}
