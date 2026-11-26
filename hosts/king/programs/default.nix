{
  options,
  pkgs,
  lib,
  ...
}:
let
  # openclaw-rebuild: the OpenClaw agent's rebuild entry point.
  #
  # Near carbon-copy of rebuild.sh (backup/restore, heartbeat, nvd diff,
  # flake.lock sync) with three deltas, enforced by the script itself:
  #   * only test/build/dry-build/dry-activate are accepted — switch/boot
  #     stay human-only via ./rebuild.sh
  #   * runs as ROOT via the single NOPASSWD rule below, so it makes no
  #     nested sudo calls (rsync/nixos-rebuild/chown just run as root)
  #   * no git add/commit/push stage (that belongs to switch/boot)
  openclawRebuildExe = pkgs.writeShellScriptBin "openclaw-rebuild" ''
    exec ${pkgs.bash}/bin/bash /home/zachary/nix-config/openclaw-rebuild.sh "$@"
  '';
in
{
  environment.systemPackages = [ openclawRebuildExe ];

  security.sudo.extraRules = [
    {
      users = [ "zachary" ];
      commands = [
        {
          command = lib.getExe openclawRebuildExe;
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
