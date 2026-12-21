{pkgs, ...}: let
  # Nixpkgs update check (autostart, after dunst): copy flake.nix +
  # flake.lock to a scratch dir, run `nix flake update nixpkgs`
  # there, and notify (dunst + bell) if the nixpkgs rev moved.
  # Never touches the real repo; silent on any failure.
  nixpkgsUpdateCheck = pkgs.writeScriptBin "nixpkgs-update-check" ''
    #!${pkgs.nushell}/bin/nu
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
  home.packages = [nixpkgsUpdateCheck]; # autostart: nixpkgs update → dunst + bell
}
