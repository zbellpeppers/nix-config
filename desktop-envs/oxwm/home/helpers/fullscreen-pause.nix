{pkgs, ...}: let
  # Pause dunst while the focused window is fullscreen, so no
  # notification (Discord, KDE Connect, OSDs, pi, ...) pops over a
  # fullscreen window. Paused notifications queue in dunst and flush
  # when focus leaves fullscreen. Polls _NET_WM_STATE via xprop;
  # DISPLAY is recovered from oxwm's environ when the user manager
  # lacks it (same trick as the pi desktop-notify extension).
  fullscreenPause = pkgs.writeShellScriptBin "fullscreen-pause" ''
    export PATH=/run/current-system/sw/bin:/etc/profiles/per-user/zachary/bin:/usr/bin:/bin
    export XDG_RUNTIME_DIR="/run/user/$(id -u)"
    export DBUS_SESSION_BUS_ADDRESS="unix:path=$XDG_RUNTIME_DIR/bus"
    XPROP=/run/current-system/sw/bin/xprop
    DUNSTCTL=/etc/profiles/per-user/zachary/bin/dunstctl
    paused=0
    resolve_x() {
      if [ -n "$DISPLAY" ] && "$XPROP" -root _NET_ACTIVE_WINDOW >/dev/null 2>&1; then return 0; fi
      pid=$(pgrep -x oxwm | head -1)
      [ -n "$pid" ] || return 1
      env=$(tr '\0' '\n' < "/proc/$pid/environ")
      DISPLAY=$(printf '%s\n' "$env" | sed -n 's/^DISPLAY=//p' | head -1)
      XAUTHORITY=$(printf '%s\n' "$env" | sed -n 's/^XAUTHORITY=//p' | head -1)
      export DISPLAY XAUTHORITY
      [ -n "$DISPLAY" ]
    }
    while true; do
      fs=0
      if resolve_x; then
        id=$("$XPROP" -root _NET_ACTIVE_WINDOW 2>/dev/null | grep -o '0x[0-9a-f]*' | head -1)
        if [ -n "$id" ] && "$XPROP" -id "$id" _NET_WM_STATE 2>/dev/null | grep -q _NET_WM_STATE_FULLSCREEN; then fs=1; fi
      fi
      if [ "$fs" != "$paused" ]; then
        "$DUNSTCTL" set-pause-level "$fs" 2>/dev/null || true
        paused=$fs
      fi
      sleep 1
    done
  '';
in {
  home.packages = [fullscreenPause];

  systemd.user = {
    enable = true;

    services.fullscreen-pause = {
      Unit.Description = "Pause dunst while a window is fullscreen";
      Unit.After = ["graphical-session.target"];
      Service = {
        ExecStart = "${fullscreenPause}/bin/fullscreen-pause";
        ExecStopPost = "/etc/profiles/per-user/zachary/bin/dunstctl set-pause-level 0";
        Restart = "always";
        RestartSec = 5;
      };
      Install.WantedBy = ["graphical-session.target"];
    };
  };
}
