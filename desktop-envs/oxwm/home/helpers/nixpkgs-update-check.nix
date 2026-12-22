{pkgs, ...}: let
  # Nixpkgs update check (systemd user timer, every 6h): copy flake.nix +
  # flake.lock to a scratch dir, run `nix flake update nixpkgs` there,
  # and notify (dunst + bell) if the nixpkgs rev moved. Never touches
  # the real repo; silent on any failure. Skips when no graphical
  # session is up (linger keeps the user manager running logged-out).
  nixpkgsUpdateCheck = pkgs.writeScriptBin "nixpkgs-update-check" ''
    #!${pkgs.nushell}/bin/nu
    $env.PATH = ["/run/current-system/sw/bin" "/etc/profiles/per-user/zachary/bin" "/usr/bin" "/bin"]
    if not ($env | has DBUS_SESSION_BUS_ADDRESS) {
        $env.DBUS_SESSION_BUS_ADDRESS = $"unix:path=($env.XDG_RUNTIME_DIR)/bus"
    }
    let gated = do { ^systemctl --user is-active --quiet graphical-session.target } | complete
    if $gated.exit_code != 0 { exit 0 }
    let repo = $env | get -o FLAKE_CHECK_REPO | default ($env.HOME | path join "nix-config")
    let nix = "/run/current-system/sw/bin/nix"
    let dunstify = "/etc/profiles/per-user/zachary/bin/dunstify"
    let pw_play = "/run/current-system/sw/bin/pw-play"
    let tmp = (mktemp -d)
    try {
        ^cp ($repo | path join "flake.nix") ($repo | path join "flake.lock") $tmp
    } catch {
        ^rm -r $tmp
        exit 0
    }
    let old = (
        try {
            open --raw ($tmp | path join "flake.lock") | from json | get nodes.nixpkgs.locked.rev
        } catch {
            ""
        }
    )
    let res = do { ^$nix flake update nixpkgs --flake $tmp --refresh } | complete
    if $res.exit_code != 0 {
        ^rm -r $tmp
        exit 0
    }
    let new = (
        try {
            open --raw ($tmp | path join "flake.lock") | from json | get nodes.nixpkgs.locked.rev
        } catch {
            ""
        }
    )
    ^rm -r $tmp
    if $old == "" or $new == "" or $old == $new { exit 0 }

    # dunst may still be coming up; retry briefly
    mut notified = false
    for _ in 1..5 {
        let r = do { ^$dunstify -u normal -t 15000 "NIXPKGS UPDATE AVAILABLE" $"nixpkgs ($old | str substring 0..7) -> ($new | str substring 0..7). Run ./rebuild.nu to update." } | complete
        if $r.exit_code == 0 {
            $notified = true
            break
        }
        sleep 2sec
    }
    ^$pw_play /run/current-system/sw/share/sounds/freedesktop/stereo/bell.oga
  '';
in {
  home.packages = [nixpkgsUpdateCheck]; # timer: nixpkgs update → dunst + bell

  systemd.user = {
    enable = true;

    services.nixpkgs-update-check = {
      Unit.Description = "Check nixpkgs for updates";
      Unit.After = ["graphical-session.target"];
      Service.Type = "oneshot";
      Service.ExecStart = "${nixpkgsUpdateCheck}/bin/nixpkgs-update-check";
    };

    timers.nixpkgs-update-check = {
      Unit.Description = "Run nixpkgs update check every 6 hours";
      Timer = {
        OnCalendar = "*-*-* 00,06,12,18:00:00";
        Persistent = true;
        Unit = "nixpkgs-update-check.service";
      };
      Install.WantedBy = ["timers.target"];
    };
  };
}
