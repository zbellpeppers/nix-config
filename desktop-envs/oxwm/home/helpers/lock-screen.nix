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
in {
  home.packages = with pkgs; [
    lockScreen # Super+Shift+L / xautolock idle lock (DPMS while locked)
    i3lock # PAM locker (black screen, -n: no fork)
    xset # DPMS control for lock-screen
    xautolock # idle timer → lock-screen (autostart)
  ];
}
