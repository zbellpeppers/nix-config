{ pkgs, lib, ... }:

# oc-rebuild: passwordless, *non-activating* rebuild entry point for the
# OpenClaw agent.
#
# The wrapper hard-rejects every subcommand except the build/dry-run set:
# test, build, dry-build, dry-activate. `switch`/`boot` remain human-only
# via ./rebuild.sh. A bare invocation also refuses, since rebuild.sh
# defaults a missing subcommand to `switch`.
#
# rebuild.sh invokes sudo internally (rsync backup/restore, nixos-rebuild,
# chown of flake.lock); the single NOPASSWD rule for this wrapper makes the
# allowed paths unattended. The wrapper runs the *live* repo script via
# bash (no shed dependency, no store hash-copy of an ever-changing file).
let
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
}
