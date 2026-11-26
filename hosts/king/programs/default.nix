{
  options,
  pkgs,
  lib,
  ...
}:
let
  # oc-rebuild: passwordless, *non-activating* rebuild entry point for the
  # OpenClaw agent. Only the build/dry-run subcommands are allowed;
  # switch/boot stay human-only via ./rebuild.sh. A bare invocation also
  # refuses (rebuild.sh defaults a missing subcommand to switch).
  rebuildExe = pkgs.writeShellScriptBin "oc-rebuild" ''
    case "$1" in
      test|build|dry-build|dry-activate) : ;;
      *)
        echo "oc-rebuild: only test/build/dry-build/dry-activate are allowed (switch/boot are human-only)." >&2
        exit 2
        ;;
    esac
    exec ${pkgs.bash}/bin/bash /home/zachary/nix-config/rebuild.sh "$@"
  '';
in
{
  environment.systemPackages = [ rebuildExe ];

  security.sudo.extraRules = [
    {
      users = [ "zachary" ];
      commands = [
        {
          command = lib.getExe rebuildExe;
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
          glib # libglib-2.0.so.0, libgthread-2.0.so.0
          libGL # libGL.so.1
          mesa # additional GL libs
          python313Packages.numpy
        ]);
    };
  };
}
