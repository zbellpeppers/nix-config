{
  lib,
  pkgs,
  ...
}: let
  mod = "Mod4";
  homeBin = "/etc/profiles/per-user/zachary/bin";
  # Shared hardware helpers (volume/brightness/vram/notification
  # history) stay in the oxwm tree until a mako swap; dunst works on
  # Wayland, so their dunstify/dunstctl plumbing is unchanged.
  volumeOsd = "${homeBin}/volume-osd";
  brightness = "${homeBin}/brightness";
  lock = "exec swaylock -F -c 000000";

  wsKeybindings = lib.listToAttrs (lib.concatMap (n: let
    k = toString n;
  in [
    {
      name = "${mod}+${k}";
      value = "workspace ${k}";
    }
    {
      name = "${mod}+Shift+${k}";
      value = "move container to workspace ${k}";
    }
  ]) (lib.range 1 9));
in {
  wayland.windowManager.sway = {
    enable = true;
    checkConfig = true;
    config = {
      terminal = "foot";
      menu = "rofi -show drun";
      modifier = mod;
      # workspaceLayout "default" is splith (master-stack)
      focus.mouseWarping = true;
      fonts = {
        names = ["Iosevka Nerd Font"];
        size = 12.0;
      };
      window = {
        border = 2;
        titlebar = false;
      };
      gaps = {
        inner = 5;
        outer = 5;
        smartGaps = true;
      };
      colors = {
        focused = {
          border = "#c586c0";
          background = "#000000";
          text = "#d4d4d4";
          indicator = "#c586c0";
          childBorder = "#c586c0";
        };
        focusedInactive = {
          border = "#569cd6";
          background = "#000000";
          text = "#d4d4d4";
          indicator = "#569cd6";
          childBorder = "#569cd6";
        };
        unfocused = {
          border = "#808080";
          background = "#000000";
          text = "#808080";
          indicator = "#808080";
          childBorder = "#808080";
        };
        urgent = {
          border = "#f14c4c";
          background = "#000000";
          text = "#f14c4c";
          indicator = "#f14c4c";
          childBorder = "#f14c4c";
        };
      };

      keybindings =
        {
          "${mod}+Return" = "exec foot";
          "${mod}+D" = "exec rofi -show drun";
          "${mod}+E" = "exec thunar";
          "${mod}+Q" = "kill";
          "${mod}+Shift+Q" = "exit";
          "${mod}+Shift+R" = "reload";
          "${mod}+Shift+L" = lock; # XF86ScreenLock keysym is unknown to sway
          "${mod}+Shift+S" = "exec ${homeBin}/screenshot";
          "${mod}+V" = "exec ${homeBin}/notification-history";
          "${mod}+Shift+P" = "exec /run/current-system/sw/bin/system-config-printer";
          "${mod}+Shift+X" = "exec ${homeBin}/simple-scan";
          "${mod}+Shift+F" = "fullscreen";
          "${mod}+Shift+Space" = "floating toggle";
          "${mod}+A" = "gaps inner current toggle";
          "${mod}+B" = "exec sh -c 'pgrep -x waybar >/dev/null && pkill -x waybar || waybar'";
          "${mod}+N" = "layout toggle splith spliv tabbed stacking";
          "${mod}+C" = "layout splith";
          "${mod}+M" = "layout stacking";
          "${mod}+G" = "layout spliv";
          "${mod}+H" = "resize shrink width 50 px";
          "${mod}+L" = "resize grow width 50 px";
          "${mod}+J" = "focus next";
          "${mod}+K" = "focus previous";
          "${mod}+Shift+J" = "swap container with next";
          "${mod}+Shift+K" = "swap container with previous";
          "${mod}+Comma" = "focus output prev";
          "${mod}+Period" = "focus output next";
          "${mod}+Shift+Comma" = "move container to output prev";
          "${mod}+Shift+Period" = "move container to output next";
          "${mod}+Tab" = "workspace back_and_forth";
          "${mod}+Shift+Tab" = "workspace back_and_forth";
          "XF86AudioRaiseVolume" = "exec ${volumeOsd} up";
          "XF86AudioLowerVolume" = "exec ${volumeOsd} down";
          "XF86AudioMute" = "exec ${volumeOsd} mute";
          "XF86MonBrightnessUp" = "exec ${brightness} up";
          "XF86MonBrightnessDown" = "exec ${brightness} down";
        }
        // wsKeybindings;

      # Autostart placement (oxwm rules translated). Workspaces are
      # global in Sway (no per-monitor tags): 1,2 → DP-0; 3,4,5 → DP-1.
      window.commands = [
        {
          criteria.class = "org.garudalinux.firedragon";
          command = "move container to workspace 1";
        }
        {
          criteria.class = "steam";
          command = "move container to workspace 2";
        }
        {
          criteria.class = "vesktop";
          command = "move container to workspace 3";
        }
        {
          criteria.class = "kdeconnect.sms";
          command = "move container to workspace 3";
        }
        {
          criteria.class = "dev.zed.Zed";
          command = "move container to workspace 4";
        }
        {
          criteria.app_id = "dev.zed.Zed";
          command = "move container to workspace 4";
        }
        {
          criteria.class = "proton-mail";
          command = "move container to workspace 5";
        }
        {
          criteria.class = "gimp";
          command = "floating enable";
        }
        {
          criteria.class = "mpv";
          command = "floating enable";
        }
        {
          criteria.class = "simple-scan";
          command = "floating enable";
        }
        {
          criteria.class = "System-config-printer";
          command = "floating enable";
        }
        {
          criteria.title = "Picture-in-Picture";
          command = "floating enable";
        }
      ];

      startup = [
        {command = "waybar";}
        {command = "dunst";}
        {command = "nm-applet";}
        {command = "blueman-applet";}
        {command = "gammastep -O 2000";}
        {command = "firedragon";}
        {command = "steam";}
        {command = "vesktop";}
        {command = "kdeconnect-sms";}
        {command = "zeditor";}
        {command = "proton-mail";}
        # Idle: lock at 10 min, monitors off 60s later (swayidle;
        # no pre-lock warning — add a timeout 570 dunstify if wanted).
        {
          command = "swayidle -w timeout 600 'swaylock -F -c 000000' timeout 660 'swaymsg output * dpms off' resume 'swaymsg output * dpms on' before-sleep 'swaylock -F -c 000000'";
        }
      ];
    };

    # Outputs / workspace-output binding / pointer accel are raw
    # sway commands, kept out of the structured config.
    extraConfigEarly = ''
      output DisplayPort-0 mode 1920x1080@165Hz position 0 0
      output DisplayPort-1 mode 1920x1080@165Hz position 1920 0
      workspace 1 output DisplayPort-0
      workspace 2 output DisplayPort-0
      workspace 3 output DisplayPort-1
      workspace 4 output DisplayPort-1
      workspace 5 output DisplayPort-1
      input type:pointer {
        pointer_accel -0.1
      }
    '';
  };

  home.packages = with pkgs; [
    swaylock # Super+Shift+L / swayidle idle lock (PAM: host.nix)
    swayidle # idle lock + DPMS (startup)
  ];
}
