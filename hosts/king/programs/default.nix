{
  options,
  pkgs,
  ...
}:
let
  # agent-nix-rebuild: NOPASSWD rebuild entry point — build/dry-build only;
  # activation stays human (./rebuild.sh). Bash wrapper over the shed script
  # so script edits land without a rebuild.
  agentNixRebuildExe = pkgs.writeShellScriptBin "agent-nix-rebuild" ''
    exec /run/current-system/sw/bin/shed /home/zachary/nix-config/agent-nix-rebuild.sh "$@"
  '';

  # /etc wrapper, same reason
  agentNixRebuildWrapper = pkgs.writeTextFile {
    name = "agent-nix-rebuild-wrapper";
    destination = "/agent-nix-rebuild";
    text = ''
      #!/usr/bin/env bash
      exec /run/current-system/sw/bin/agent-nix-rebuild "$@"
    '';
  };
in
{
  environment.systemPackages = [ agentNixRebuildExe ];

  environment.etc."agent-nix-rebuild" = {
    source = "${agentNixRebuildWrapper}/agent-nix-rebuild";
    mode = "0755";
  };

  security.sudo.extraRules = [
    {
      users = [ "zachary" ];
      commands = [
        {
          command = "/etc/agent-nix-rebuild";
          options = [ "NOPASSWD" ];
        }
      ];
    }
  ];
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

    # unified shell — host policy lives here, not in the registry
    shed.enable = true;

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
