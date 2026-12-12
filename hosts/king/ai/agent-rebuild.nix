# agent-rebuild — the agent's privileged rebuild path.
#
# The repo-side entrypoint (agent-rebuild.sh) runs the rootless half itself
# (build + nvd diff); dry-activate/test/rollback need root, so they go
# through this wrapper via sudo. The sudoers rules pin the wrapper's
# executable store path — <drv>/bin/agent-rebuild-priv, NOT the bare drv
# directory (writeShellScriptBin interpolates to the dir; sudo matches the
# resolved command path, so a dir-path rule never matches and sudo falls
# back to password auth) — with exact arguments; the wrapper hardcodes the
# flake, so no caller-injectable --flake can redirect what gets built or
# activated. NOTE: sudo 1.9.17 does NOT canonicalize symlinks for command
# matching — the rules pin the store path, so callers must invoke the
# resolved path (agent-rebuild.sh does readlink -f on the wrapper first).
#
# Chicken-and-egg: the NOPASSWD rules only exist on the running system
# after the first ./rebuild.sh (sudoers renders at activation).
{ pkgs, ... }:

let
  # writeShellScriptBin, not writeShellScript: buildEnv (systemPackages)
  # needs a directory derivation with bin/, not a bare file.
  privWrapper = pkgs.writeShellScriptBin "agent-rebuild-priv" ''
    set -eu
    sub="''${1:-}"
    case "$sub" in
      dry-activate|test)
        cd /home/zachary/nix-config
        exec nixos-rebuild "$sub" --flake /home/zachary/nix-config --log-format bar-with-logs
        ;;
      rollback)
        cd /home/zachary/nix-config
        exec nixos-rebuild switch --flake /home/zachary/nix-config --rollback --log-format bar-with-logs
        ;;
      *)
        echo "usage: agent-rebuild-priv (dry-activate|test|rollback)" >&2
        exit 2
        ;;
    esac
  '';
in
{
  environment.systemPackages = [ privWrapper ];

  security.sudo.extraRules = [
    {
      users = [ "zachary" ];
      commands =
        map
          (sub: {
            command = "${privWrapper}/bin/agent-rebuild-priv ${sub}";
            options = [ "NOPASSWD" ];
          })
          [
            "dry-activate"
            "test"
            "rollback"
          ];
    }
  ];
}
