{ pkgs, lib, ... }:

# oc-rebuild: passwordless rebuild entry point for the OpenClaw agent.
#
# rebuild.sh uses the `shed` shebang and invokes sudo internally (rsync
# backup/restore, nixos-rebuild, chown of flake.lock). The single NOPASSWD
# rule for this wrapper makes the whole script unattended; the boundary is
# "whatever rebuild.sh does". The wrapper runs the *live* repo script via
# bash (no shed dependency, no store hash-copy of an ever-changing file).
let
  rebuildExe = pkgs.writeShellScriptBin "oc-rebuild" ''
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
