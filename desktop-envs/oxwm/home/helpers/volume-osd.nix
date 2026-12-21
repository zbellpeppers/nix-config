{pkgs, ...}: let
  # Volume OSD: adjust via wpctl, pop a dunst notification with the new level.
  # (dunstify ships with dunst; -r replaces the previous popup instead of stacking.)
  # Absolute paths + runtime-dir exports: belt-and-braces (oxwm inherits the
  # full pam_env session env, but this keeps the OSD working regardless).
  volumeOsd = pkgs.writeShellScriptBin "volume-osd" ''
    export PATH=/run/current-system/sw/bin:/etc/profiles/per-user/zachary/bin:/usr/bin:/bin
    export XDG_RUNTIME_DIR="/run/user/$(id -u)"
    export DBUS_SESSION_BUS_ADDRESS="unix:path=$XDG_RUNTIME_DIR/bus"
    WPCTL=/run/current-system/sw/bin/wpctl
    DUNSTIFY=/etc/profiles/per-user/zachary/bin/dunstify
    case "$1" in
      up) "$WPCTL" set-volume @DEFAULT_AUDIO_SINK@ 3%+ ;;
      down) "$WPCTL" set-volume @DEFAULT_AUDIO_SINK@ 3%- ;;
      mute) "$WPCTL" set-mute @DEFAULT_AUDIO_SINK@ toggle ;;
      *) exit 1 ;;
    esac
    out=$("$WPCTL" get-volume @DEFAULT_AUDIO_SINK@)
    pct=$(printf '%.0f' "$(printf '%s' "$out" | awk '{print $2 * 100}')")
    if [ "$1" = mute ]; then
      case "$out" in
        *MUTED*) msg="Muted" ;;
        *) msg="Unmuted: $pct%" ;;
      esac
    else
      msg="Volume: $pct%"
    fi
    "$DUNSTIFY" -u low -t 2500 -r 9999 "$msg"
  '';
in {
  home.packages = [volumeOsd]; # volume keys: wpctl + dunst OSD
}
