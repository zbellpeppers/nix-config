{
  lib,
  pkgs,
  ...
}: let
  homeBin = "/etc/profiles/per-user/zachary/bin";
  # Shared hardware helpers (volume/brightness/vram/notification
  # history) stay in the oxwm tree — dunst-based plumbing is
  # unchanged on Wayland. Hyprland binds run via sh with a proper
  # PATH, so bare helper names work here (unlike oxwm's /bin/sh).
  volumeOsd = "${homeBin}/volume-osd";
  brightness = "${homeBin}/brightness";
  screenshot = "${homeBin}/screenshot";
  notificationHistory = "${homeBin}/notification-history";

  # Super+A: oxwm toggles gaps on/off; Hyprland has no toggle
  # dispatcher, so read the current value and flip 5 <-> 0.
  gapsToggle = pkgs.writeShellScriptBin "hypr-gaps-toggle" ''
    cur=$(hyprctl getoption general:gaps_in 2>/dev/null | awk 'NR==1 {print $2}')
    if [ "$cur" = "0" ]; then
      hyprctl keyword general:gaps_in 5
      hyprctl keyword general:gaps_out 5
    else
      hyprctl keyword general:gaps_in 0
      hyprctl keyword general:gaps_out 0
    fi
  '';

  # Super+N: cycle master <-> dwindle (oxwm's layout cycle; Hyprland
  # layouts are global, so this switches the whole session's layout).
  layoutCycle = pkgs.writeShellScriptBin "hypr-layout-cycle" ''
    cur=$(hyprctl getoption general:layout 2>/dev/null | awk 'NR==1 {print $2}')
    if [ "$cur" = "master" ]; then
      hyprctl keyword general:layout dwindle
    else
      hyprctl keyword general:layout master
    fi
  '';

  # Workspaces 1-9, same keys as oxwm tags. Move uses
  # movetoworkspacesilent so the current view stays put (oxwm
  # tag.move_to semantics). Super+Ctrl+1-9 (multi-tag view/toggle)
  # has no Hyprland equivalent — dropped.
  wsKeybindings = lib.listToAttrs (lib.concatMap (n: let
    k = toString n;
  in [
    {
      name = "SUPER, ${k}";
      value = "workspace, ${k}";
    }
    {
      name = "SUPER SHIFT, ${k}";
      value = "movetoworkspacesilent, ${k}";
    }
  ]) (lib.range 1 9));
  # Autostart placement: oxwm tags are per-monitor (tag 1 on each
  # monitor independent); Hyprland workspaces are global, so the
  # same apps land on distinct workspaces pinned to a monitor via
  # workspace rules: 1,2 -> DP-1 (left); 3,4,5 -> DP-2 (right).
  # Monitor names are DRM names — verify with `hyprctl monitors`
  # on first login (oxwm used xrandr's DisplayPort-0/1).
in {
  home.packages = [
    gapsToggle # Super+A
    layoutCycle # Super+N
  ];

  wayland.windowManager.hyprland = {
    enable = true;
    # Hyprlang (hyprland.conf) is deprecated since 0.55 in favour of
    # Lua, but still supported through 0.57. Pinned explicitly so
    # this draft stays readable side-by-side with oxwm's config.lua;
    # migrate to configType = "lua" before the hyprlang removal.
    configType = "hyprlang";
    systemd.enable = true;

    settings = {
      # 165 Hz on both panels (oxwm set this via xrandr autostart).
      monitor = [
        "DP-1, 1920x1080@165, 0x0, 1"
        "DP-2, 1920x1080@165, 1920x0, 1"
      ];

      # exec-once: oxwm autostart.lua minus xrandr/picom/redshift/
      # xautolock (monitor config, compositing, gamma and idle are
      # Hyprland-native now: monitor=, decoration, gammastep, hypridle).
      "exec-once" = [
        "waybar"
        "dunst"
        "nm-applet"
        "blueman-applet"
        "gammastep -O 2000" # constant 2000K (redshift's Wayland fork)
        "firedragon" # workspace 1 by the window rules below
        "steam" # workspace 2
        "vesktop" # workspace 3
        "kdeconnect-sms" # workspace 3
        "zeditor" # workspace 4
        "proton-mail" # workspace 5
      ];

      general = {
        # master layout: Super+H/L master factor, Super+I/P num-master
        # (see layoutmsg binds) — oxwm's default tiling layout.
        layout = "master";
        gaps_in = 5;
        gaps_out = 5;
        border_size = 2;
        # oxwm: focused purple #c586c0, unfocused grey #808080
        "col.active_border" = "rgba(c586c0ff)";
        "col.inactive_border" = "rgba(808080ff)";
      };

      master = {
        mfact = 0.5;
      };

      # oxwm had no animations (picom only composited); keep it flat.
      decoration = {
        rounding = 0;
        blur.enabled = false;
        shadow.enabled = false;
      };

      animations.enabled = false;

      input = {
        follow_mouse = 1;
        # oxwm warp_cursor(true): focus follows the pointer.
        focus_on_close = 1;
      };

      misc.disable_hyprland_logo = true;

      # Workspace -> monitor pinning (persistent so empty workspaces
      # still show in waybar, like oxwm's hide_vacant_tags = false).
      workspace = [
        "1, monitor:DP-1, persistent:true"
        "2, monitor:DP-1, persistent:true"
        "3, monitor:DP-2, persistent:true"
        "4, monitor:DP-2, persistent:true"
        "5, monitor:DP-2, persistent:true"
      ];

      # Autostart placement + floating, from oxwm's rule.add list.
      # class matches are the same verified strings (oxwm res_class);
      # re-verify with `hyprctl clients` on first login — Wayland
      # apps report their app_id here, XWayland apps their WM_CLASS.
      windowrule = [
        "workspace 1, match:class:org.garudalinux.firedragon"
        "workspace 2, match:class:steam"
        "workspace 3, match:class:vesktop"
        "workspace 3, match:class:kdeconnect.sms"
        "workspace 4, match:class:dev.zed.Zed"
        "workspace 5, match:class:proton-mail"
        "float, match:class:gimp"
        "float, match:class:mpv"
        "float, match:class:simple-scan"
        "float, match:class:System-config-printer"
        "float, match:title:Picture-in-Picture"
        # oxwm floating_position = "center"
        "center, match:float:true"
      ];

      bind =
        [
          "SUPER, Return, exec, foot" # terminal (foot: Wayland, zellij shell)
          "SUPER, D, exec, rofi -show drun" # history-sorted launcher (rofi 2.x is Wayland-native)
          "SUPER, E, exec, thunar"
          "SUPER, Q, killactive"
          "SUPER, V, exec, ${notificationHistory}" # dunst history in rofi
          "SUPER SHIFT, P, exec, /run/current-system/sw/bin/system-config-printer"
          "SUPER SHIFT, X, exec, ${homeBin}/simple-scan"
          "SUPER SHIFT, S, exec, ${screenshot}" # grim + slurp, save + clipboard
          "SUPER SHIFT, F, fullscreen" # toggle fullscreen
          "SUPER SHIFT, Space, togglefloating"
          "SUPER SHIFT, Q, exit"
          "SUPER SHIFT, R, exec, hyprctl reload" # reloads config; does not re-run exec-once
          "SUPER SHIFT, L, exec, hyprlock"
          # Super+Shift+Slash keybind overlay: no Hyprland equivalent — dropped.

          # Focus / movement (master layoutmsg; falls back to
          # cyclenext semantics in dwindle after Super+N).
          "SUPER, J, layoutmsg, cyclenext"
          "SUPER, K, layoutmsg, cycleprev"
          "SUPER SHIFT, J, layoutmsg, swapnext"
          "SUPER SHIFT, K, layoutmsg, swapprev"
          "SUPER, Tab, workspace, back_and_forth"
          "SUPER SHIFT, Tab, workspace, back_and_forth"
          "SUPER, comma, focusmonitor, -1"
          "SUPER, period, focusmonitor, +1"
          "SUPER SHIFT, comma, movetoworkspace, -1"
          "SUPER SHIFT, period, movetoworkspace, +1"

          # Layout: master (Super+C) / dwindle (Super+G, grid approx)
          # via hyprctl keyword; Super+N cycles; Super+M maximizes
          # (fullscreen 1: monocle approximation, keeps gaps).
          "SUPER, C, exec, hyprctl keyword general:layout master"
          "SUPER, G, exec, hyprctl keyword general:layout dwindle"
          "SUPER, N, exec, ${homeBin}/hypr-layout-cycle"
          "SUPER, M, fullscreen, 1"
          # Master factor / num-master (oxwm H/L/I/P).
          "SUPER, I, layoutmsg, addmaster"
          "SUPER, P, layoutmsg, removemaster"
          "SUPER, A, exec, ${homeBin}/hypr-gaps-toggle"
          "SUPER, B, exec, sh -c 'pgrep -x waybar >/dev/null && pkill -x waybar || waybar'"

          # Media keys, no modifier (volume-osd 3% steps, brightness
          # DDC/CI 5% steps — same helpers as oxwm). Raise/lower and
          # brightness are in `binde` below so they step while held.
          ", XF86AudioMute, exec, ${volumeOsd} mute"
        ]
        ++ lib.mapAttrsToList (k: v: "${k}, ${v}") wsKeybindings;

      # Repeating variants: H/L master factor and media keys should
      # step while held (oxwm's resize mode / key repeat).
      binde = [
        "SUPER, H, layoutmsg, m_fact -0.05"
        "SUPER, L, layoutmsg, m_fact +0.05"
        ", XF86AudioRaiseVolume, exec, ${volumeOsd} up"
        ", XF86AudioLowerVolume, exec, ${volumeOsd} down"
        ", XF86MonBrightnessUp, exec, ${brightness} up"
        ", XF86MonBrightnessDown, exec, ${brightness} down"
      ];

      bindl = [
        ", XF86ScreenLock, exec, hyprlock"
      ];

      bindm = [
        "SUPER, mouse:272, movewindow"
        "SUPER, mouse:273, resizewindow"
      ];
    };
  };
}
