{
  options,
  pkgs,
  ...
}:
let
  # agent-nix-rebuild: the pi agent's rebuild entry point.
  #
  # xonsh port of the human-only rebuild driver with the same contract: only
  # build/dry-build, runs as ROOT via the NOPASSWD rule below; switch/boot
  # stay human-only via ./rebuild.xsh, no git commit stage.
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
    # Precomputed file database for /nix/store. Lets agents search the store
    # (nix-index / nix-grep) against a DB instead of walking ~85k paths every time.
    nix-index.enable = true;

    # Fix for hermes agents using ssh
    ssh.systemd-ssh-proxy.enable = false;

    # For scripting control of pc
    ydotool.enable = true;

    # Library linker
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
