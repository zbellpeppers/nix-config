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

  # pi-rebuild: the pi agent's rebuild entry point.
  #
  # Fish port of openclaw-rebuild.sh with the same contract: only
  # test/build/dry-build/dry-activate, runs as ROOT via the NOPASSWD rule
  # below, no git commit stage.
  piRebuildExe = pkgs.writeShellScriptBin "pi-rebuild" ''
    exec ${pkgs.fish}/bin/fish /home/zachary/nix-config/pi-rebuild.fish "$@"
  '';

  # Stable wrapper at /etc/pi-rebuild (same rationale as /etc/openclaw-rebuild).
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
  environment.systemPackages = [ openclawRebuildExe piRebuildExe ];

  environment.etc."openclaw-rebuild" = {
    source = "${openclawRebuildWrapper}/openclaw-rebuild";
    mode = "0755";
  };

  environment.etc."pi-rebuild" = {
    source = "${piRebuildWrapper}/pi-rebuild";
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
