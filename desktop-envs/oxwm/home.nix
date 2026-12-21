{
  lib,
  pkgs,
  ...
}: let
  # Build-time validated: `oxwm --validate` fails the HM build on a Lua
  # error instead of leaving a broken session behind.
  validatedConfig =
    pkgs.runCommand "oxwm-config.lua" {
      nativeBuildInputs = [pkgs.oxwm];
      config = builtins.readFile ./config.lua;
      autostart = builtins.readFile ./autostart.lua;
      passAsFile = ["config" "autostart"];
    } ''
      mkdir -p $TMPDIR/oxwm
      cp $configPath $TMPDIR/oxwm/config.lua
      cp $autostartPath $TMPDIR/oxwm/autostart.lua
      XDG_CONFIG_HOME=$TMPDIR ${lib.getExe pkgs.oxwm} --validate
      cp $configPath $out
    '';

  # Screenshot: drag a box with maim, save to ~/Pictures/Screenshots/
  # and copy the PNG to the clipboard (xclip).
  screenshot = pkgs.writeShellScriptBin "screenshot" ''
    dir="$HOME/Pictures/Screenshots"
    mkdir -p "$dir"
    file="$dir/$(date +%Y-%m-%d_%H-%M-%S).png"
    /etc/profiles/per-user/zachary/bin/maim -s | tee "$file" | /etc/profiles/per-user/zachary/bin/xclip -selection clipboard -t image/png
  '';

  # Thunar scans only its own compiled-in lib/thunarx-3 for plugins, so
  # the archive plugin .so must be baked into thunar's output at build
  # time (the plugin builds against unpatched thunar; no cycle).
  thunarWithArchivePlugin = pkgs.thunar.overrideAttrs (old: {
    postInstall =
      (old.postInstall or "")
      + ''
        cp ${pkgs.thunar-archive-plugin}/lib/thunarx-3/*.so $out/lib/thunarx-3/
      '';
  });

  # VRAM usage for the bar: amdgpu sysfs, largest card wins (the R9700,
  # not the 512 MiB stub card0). Prints "used/total GB" for the shell block.
  vramUsage = pkgs.writeShellScriptBin "vram-usage" ''
    best_total=0; used=0; total=0
    for d in /sys/class/drm/card*/device; do
      [ -r "$d/mem_info_vram_total" ] || continue
      t=$(cat "$d/mem_info_vram_total")
      u=$(cat "$d/mem_info_vram_used" 2>/dev/null || echo 0)
      if [ "$t" -gt "$best_total" ]; then best_total=$t; used=$u; total=$t; fi
    done
    [ "$total" -gt 0 ] || exit 1
    awk -v u="$used" -v t="$total" 'BEGIN{printf "%.1f/%.1f GB", u/1073741824, t/1073741824}'
  '';

  # Brightness via DDC/CI (ddcutil VCP 10): real hardware backlight,
  # 0-100%, persists in the monitors, independent of the redshift
  # gamma ramp. (xrandr --brightness / redshift -b only dim via gamma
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
  # Restored from home-manager/common/configs/alacritty/default.nix
  # (pruned in 82e6e897); scoped to oxwm — foot covers Wayland desktops.
  programs.alacritty = {
    enable = true;
    settings = {
      general = {
        live_config_reload = false;
      };
      window = {
        opacity = 0.9;
        blur = true;
        startup_mode = "Maximized";
      };
      scrolling = {
        history = 25000;
      };
      font = {
        normal = {
          family = "IosevkaTerm Nerd Font Mono";
          style = "Regular";
        };
        size = 12;
      };
      cursor = {
        style = {
          shape = "Beam";
          blinking = "Always";
        };
        thickness = 0.2;
      };
      terminal = {
        shell = "${pkgs.zellij}/bin/zellij";
      };
    };
  };

  home.packages = with pkgs; [
    bottom # bar RAM/VRAM-block click target (binary: btm)
    rofi # Mod+D launcher (drun: history-sorted, fuzzy)
    picom # compositing (autostart)
    dunst # notifications (autostart)
    networkmanagerapplet # systray applet (autostart)
    redshift # constant 2000K via config.lua autostart
    pavucontrol # sink/source volume UI (dmenu)
    blueman # bluetooth manager + tray applet (autostart)
    xev # X11 keysym viewer (debug volume keys)
    thunarWithArchivePlugin # thunar + archive plugin baked in (right-click Extract/Compress)
    maim # screenshot capture (drag-select)
    xclip # clipboard for screenshot PNG
    screenshot # Super+Shift+S: save + clipboard
    volumeOsd # volume keys: wpctl + dunst OSD
    vramUsage # bar VRAM block (amdgpu sysfs)
    brightness # brightness keys: DDC/CI hardware backlight + dunst OSD
    ddcutil # DDC/CI monitor control (VCP 10 brightness)
  ];

  # picom 13 exits immediately without an explicit backend
  # ("Backend not specified" FATAL in the session journal).
  # vsync explicit: glx backend swaps on vblank (tearing fix).
  # bottom (btm): default layout minus the net widget — proc takes the
  # full bottom row instead of sharing it with net.
  xdg.configFile."bottom/bottom.toml".text = ''
    [processes]
    columns = ["PID", "Name", "CPU%", "Mem%", "User", "State", "Time"]
    default_sort = "CPU%"

    [[row]]
      ratio = 30
      [[row.child]]
        type = "cpu"
    [[row]]
      ratio = 40
      [[row.child]]
        ratio = 4
        type = "mem"
      [[row.child]]
        ratio = 3
        [[row.child.child]]
          type = "temp"
        [[row.child.child]]
          type = "disk"
    [[row]]
      ratio = 30
      [[row.child]]
        type = "proc"
        default = true
  '';

  xdg.configFile."picom/picom.conf".text = ''
    backend = "glx";
    vsync = true;
  '';

  # Show notifications on the monitor with keyboard focus (default: primary
  # only, so popups were invisible when working on the second monitor).
  # Centered, oversized popups: origin/width/height are global-only in dunst
  # 1.13 (not rule-settable), so every notification gets the OSD treatment.
  # File MUST be named dunstrc — dunst 1.13 searches ~/.config/dunst/dunstrc
  # and silently falls back to defaults for dunst.conf (the bug that made
  # every earlier restart look unchanged).
  xdg.configFile."dunst/dunstrc".text = ''
    [global]
        follow = keyboard
        origin = center
        offset = (0, 0)
        width = 420
        height = (90, 90)
        font = "Iosevka Nerd Font Mono 16"
        padding = 14
        horizontal_padding = 18
        frame_width = 2
  '';

  xdg.configFile."oxwm/config.lua".source = validatedConfig;
  xdg.configFile."oxwm/autostart.lua".source = ./autostart.lua;
}
