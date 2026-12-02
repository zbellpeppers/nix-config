{
  options,
  pkgs,
  ...
}:
let
  # agent-nix-rebuild: the agent's rebuild entry point — build/dry-build only,
  # runs as root via the NOPASSWD rule below; switch/boot stay human-only
  # (./rebuild.xsh), no git commit stage.
  agentNixRebuildExe = pkgs.writeShellScriptBin "agent-nix-rebuild" ''
    exec ${pkgs.xonsh}/bin/xonsh /home/zachary/nix-config/agent-nix-rebuild.xsh "$@"
  '';

  # Stable wrapper at /etc/agent-nix-rebuild.
  agentNixRebuildWrapper = pkgs.writeTextFile {
    name = "agent-nix-rebuild-wrapper";
    destination = "/agent-nix-rebuild";
    text = ''
      #!${pkgs.xonsh}/bin/xonsh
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
    # Precomputed /nix/store file DB so agents search via nix-index/nix-grep
    # instead of walking ~85k paths.
    nix-index.enable = true;

    # Workaround: hermes agents using ssh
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
