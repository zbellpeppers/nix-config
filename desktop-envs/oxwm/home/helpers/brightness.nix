{pkgs, ...}: let
  # Brightness via DDC/CI (ddcutil VCP 10): real hardware backlight,
  # 0-100%, persists in the monitors, independent of the gammastep
  # gamma ramp. (xrandr --brightness / gammastep -b only dim via gamma
  # and would fight the 2000K temperature.) Both Acer ED270R Ms
  # answer on I2C; the monitor itself is the source of truth, so no
  # state file. ~1s per display per press.
  brightness = pkgs.writeShellScriptBin "brightness" ''
    export PATH=/run/current-system/sw/bin:/etc/profiles/per-user/zachary/bin:/usr/bin:/bin
    DDCUTIL=/etc/profiles/per-user/zachary/bin/ddcutil
    DUNSTIFY=/etc/profiles/per-user/zachary/bin/dunstify
    case "$1" in
      up|down) ;;
      *) exit 1 ;;
    esac
    new=""
    for d in 1 2; do
      cur=$("$DDCUTIL" getvcp 10 --display "$d" 2>/dev/null | awk -F'current value = ' '{print $2}' | awk '{print $1}' | tr -d ',')
      [ -n "$cur" ] || continue
      if [ "$1" = up ]; then n=$((cur + 5)); [ "$n" -gt 100 ] && n=100
      else n=$((cur - 5)); [ "$n" -lt 0 ] && n=0; fi
      "$DDCUTIL" setvcp 10 "$n" --display "$d" >/dev/null 2>&1 && new=$n
    done
    [ -n "$new" ] && "$DUNSTIFY" -u low -t 2500 -r 9998 "Brightness: $new%"
  '';
in {
  home.packages = with pkgs; [
    brightness # brightness keys: DDC/CI hardware backlight + dunst OSD
    ddcutil # DDC/CI monitor control (VCP 10 brightness)
  ];
}
