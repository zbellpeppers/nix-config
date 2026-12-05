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

    gnupg.agent = {
      enable = true;
      enableSSHSupport = true;
      # git signs commits by default (home-manager/king/git); without a
      # reachable pinentry gpg blocks forever on the passphrase prompt.
      # gnome3 variant prompts over DBus — no GPG_TTY needed.
      pinentryPackage = pkgs.pinentry-gnome3;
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
