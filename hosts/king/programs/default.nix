{
  options,
  pkgs,
  ...
}:
let
  # agent-nix-rebuild: the agent's rebuild entry point — build/dry-build only,
  # runs as root via the NOPASSWD rule below; switch/boot stay human-only
  # (./rebuild.xsh), no git commit stage.
  # Thin bash wrappers (reliable $@ forwarding; xonsh's $@ is a syntax
  # error and list expansion proved unreliable for this). The logic stays
  # in the repo's xonsh script, so edits land without a rebuild.
  agentNixRebuildExe = pkgs.writeShellScriptBin "agent-nix-rebuild" ''
    exec xonsh /home/zachary/nix-config/agent-nix-rebuild.xsh "$@"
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
    # shed: POSIX shell migration target from xonsh (see flake.nix input).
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
