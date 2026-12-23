{pkgs, ...}: let
  # Lock screen + turn monitors off while locked. Upstream i3lock
  # removed its own DPMS handling (2.8), so this wrapper sets DPMS
  # (60s) before locking and restores `dpms 0 0 0` on exit — monitors
  # only blank while locked, never unlocked. Driven by xautolock
  # (autostart.lua) and the Super+Shift+L keybind (config.lua).
  lockScreen = pkgs.writeShellScriptBin "lock-screen" ''
    export PATH=/run/current-system/sw/bin:/etc/profiles/per-user/zachary/bin:/usr/bin:/bin
    XSET=/etc/profiles/per-user/zachary/bin/xset
    I3LOCK=/etc/profiles/per-user/zachary/bin/i3lock
    revert() { "$XSET" dpms 0 0 0; }
    trap revert HUP INT TERM
    "$XSET" +dpms
    "$XSET" dpms 60 60 60
    "$I3LOCK" -n -c 000000
    revert
  '';
  # xautolock only sees X input events, so a playing video/tab is
  # invisible to it. Gate its locker/notifier on MPRIS playback:
  # while any player reports Playing, exit without locking —
  # xautolock restarts its 10-min countdown when the locker exits.
  # Paused/Stopped (or no players, or playerctl failure) → lock.
  # Manual Super+Shift+L calls lock-screen directly, ungated.
  mediaPlaying = "timeout 5 playerctl -a status 2>/dev/null | grep -qx Playing";
  maybeLock = pkgs.writeShellScriptBin "maybe-lock" ''
    export PATH=/run/current-system/sw/bin:/etc/profiles/per-user/zachary/bin:/usr/bin:/bin
    if ${mediaPlaying}; then exit 0; fi
    exec /etc/profiles/per-user/zachary/bin/lock-screen
  '';
  maybeNotifyLock = pkgs.writeShellScriptBin "maybe-notify-lock" ''
    export PATH=/run/current-system/sw/bin:/etc/profiles/per-user/zachary/bin:/usr/bin:/bin
    if ${mediaPlaying}; then exit 0; fi
    exec dunstify "Locking in 30s"
  '';
in {
  home.packages = with pkgs; [
    lockScreen # Super+Shift+L / xautolock idle lock (DPMS while locked)
    maybeLock # xautolock locker: defer while MPRIS media is Playing
    maybeNotifyLock # xautolock notifier: silent while media is Playing
    i3lock # PAM locker (black screen, -n: no fork)
    xset # DPMS control for lock-screen
    xautolock # idle timer → maybe-lock (autostart)
    playerctl # MPRIS playback status for the media gates
  ];
}
