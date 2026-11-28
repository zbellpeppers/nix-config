{
  options,
  pkgs,
  lib,
  ...
}:
let
  # pi-rebuild: the pi agent's rebuild entry point.
  #
  # Port of the human-only rebuild driver with the same contract: only
  # test/build/dry-build/dry-activate, runs as ROOT via the NOPASSWD rule
  # below, no git commit stage.
  piRebuildExe = pkgs.writeShellScriptBin "pi-rebuild" ''
    exec ${pkgs.fish}/bin/fish /home/zachary/nix-config/pi-rebuild.fish "$@"
  '';

  # Stable wrapper at /etc/pi-rebuild.
  piRebuildWrapper = pkgs.writeTextFile {
    name = "pi-rebuild-wrapper";
    destination = "/pi-rebuild";
    text = ''
      #!${pkgs.fish}/bin/fish
      exec /run/current-system/sw/bin/pi-rebuild $argv
    '';
  };
in
{
  environment.systemPackages = [ piRebuildExe ];

  environment.etc."pi-rebuild" = {
    source = "${piRebuildWrapper}/pi-rebuild";
    mode = "0755";
  };

  security.sudo.extraRules = [
    {
      users = [ "zachary" ];
      commands = [
        {
          command = "/etc/pi-rebuild";
          options = [ "NOPASSWD" ];
        }
      ];
    }
  ];
  programs = {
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
