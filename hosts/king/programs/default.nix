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

  # Stable wrapper at /etc/openclaw-rebuild. The sudoers rule matches this
  # literal path, not the store-path symlink, so the rule survives rebuilds
  # (the store path changes every rebuild). The wrapper resolves the live
  # current-system target via the standard /run/current-system symlink.
  openclawRebuildWrapper = pkgs.writeTextFile {
    name = "openclaw-rebuild-wrapper";
    destination = "/openclaw-rebuild";
    text = ''
      #!${pkgs.bash}/bin/bash
      # Stable sudoers-matched entry point. Resolves the live current-system
      # target — the store path changes every rebuild, so pinning it would
      # make the sudoers rule stale.
      exec /run/current-system/sw/bin/openclaw-rebuild "$@"
    '';
  };
in
{
  environment.systemPackages = [ openclawRebuildExe ];

  environment.etc."openclaw-rebuild" = {
    source = "${openclawRebuildWrapper}/openclaw-rebuild";
    mode = "0755";
  };

  security.sudo.extraRules = [
    {
      users = [ "zachary" ];
      commands = [
        {
          command = "/etc/openclaw-rebuild";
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
