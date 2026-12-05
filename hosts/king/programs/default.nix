{
  options,
  pkgs,
  ...
}:
let
  # agent-nix-rebuild: the agent's rebuild entry point — build/dry-build only,
  # runs as root via the NOPASSWD rule below; switch/boot stay human-only
  # (./rebuild.sh), no git commit stage.
  # Thin bash wrapper (reliable $@ forwarding) around the shed script, so
  # edits to agent-nix-rebuild.sh land without a rebuild. shed is on the
  # system PATH via the shed NixOS module (pkgs.shed in environment.shells).
  agentNixRebuildExe = pkgs.writeShellScriptBin "agent-nix-rebuild" ''
    exec /run/current-system/sw/bin/shed /home/zachary/nix-config/agent-nix-rebuild.sh "$@"
  '';

  # Stable wrapper at /etc/agent-nix-rebuild (bash, same reason as above).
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

    # shed: POSIX shell for all repo scripting (see flake.nix input).
    # Enabled here, not in the hosts/default.nix registry — registry lists
    # modules, host policy lives here.
    shed.enable = true;

    # Precomputed /nix/store file DB so agents search via nix-index/nix-grep
    # instead of walking ~85k paths.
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
