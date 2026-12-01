{
  options,
  pkgs,
  ...
}:
let
  # agent-nix-rebuild: the pi agent's rebuild entry point.
  #
  # shed port of the human-only rebuild driver with the same contract: only
  # test/build/dry-build/dry-activate, runs as ROOT via the NOPASSWD rule
  # below; switch/boot stay human-only via ./rebuild.sh, no git commit stage.
  agentNixRebuildExe = pkgs.writeShellScriptBin "agent-nix-rebuild" ''
    exec ${pkgs.shed}/bin/shed /home/zachary/nix-config/agent-nix-rebuild.sh "$@"
  '';

  # Stable wrapper at /etc/agent-nix-rebuild.
  agentNixRebuildWrapper = pkgs.writeTextFile {
    name = "agent-nix-rebuild-wrapper";
    destination = "/agent-nix-rebuild";
    text = ''
      #!${pkgs.shed}/bin/shed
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
    # Fix for hermes agents using ssh
    ssh.systemd-ssh-proxy.enable = false;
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
