{
  options,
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
      # gnome3 pinentry prompts over DBus — no GPG_TTY needed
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

    # shell policy lives here, not in the registry — formerly unified
    # under shed, transitioning to unified under xonsh
    shed.enable = true;

    xonsh = {
      enable = true;
      # See modules/xonsh-xontribs.nix to adjust installed xontribs
      extraPackages = import ../../../modules/xonsh-xontribs.nix { inherit pkgs; };
    };

    # nix-index/nix-locate binaries; the database itself comes from the
    # nix-index-database flake input (hosts/default.nix), which overrides
    # programs.nix-index.package with a prebuilt weekly DB wrapper.
    nix-index.enable = true;

    # Workaround: coding agents using ssh
    ssh.systemd-ssh-proxy.enable = false;

    # PC control scripting
    ydotool.enable = true;

    nix-ld = {
      enable = true;
      libraries =
        options.programs.nix-ld.libraries.default
        ++ (with pkgs; [
          glib
          libGL
          mesa
          python313Packages.numpy
        ]);
    };
  };
}
