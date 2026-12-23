{...}: {
  # Waybar replaces oxwm's built-in bar: workspaces + clock + VRAM +
  # RAM + systray, same palette, formats and click targets (foot -e btm).
  programs.waybar = {
    enable = true;
    settings = [
      {
        layer = "top";
        position = "top";
        modules-left = ["hyprland/workspaces"];
        modules-center = ["clock"];
        modules-right = ["custom/vram" "memory" "tray"];
        "hyprland/workspaces" = {
          format = "{name}";
          all-outputs = true;
          sort-by-number = true;
        };
        clock = {
          format = "󰸘 {:%a, %b %d - %-I:%M %P}";
          interval = 1;
          tooltip = false;
        };
        "custom/vram" = {
          exec = "/etc/profiles/per-user/zachary/bin/vram-usage";
          interval = 5;
          format = " Vram: {}";
          on-click = "foot -e btm";
        };
        memory = {
          format = "󰍛 Ram: {used}/{total} GiB";
          interval = 5;
          on-click = "foot -e btm";
        };
        tray = {
          icon-size = 16;
          spacing = 10;
        };
      }
    ];
    style = ''
      * {
        font-family: "Iosevka Nerd Font";
        font-size: 12px;
      }
      window#waybar {
        background: #000000;
        color: #d4d4d4;
      }
      #workspaces button {
        color: #569cd6;
        padding: 0 8px;
      }
      #workspaces button.focused {
        color: #c586c0;
        border-bottom: 2px solid #c586c0;
      }
      #workspaces button.urgent {
        color: #f14c4c;
      }
      #clock {
        color: #9cdcfe;
        border-bottom: 2px solid #9cdcfe;
      }
      #custom-vram {
        color: #ce9178;
        border-bottom: 2px solid #ce9178;
      }
      #memory {
        color: #4ec9b0;
        border-bottom: 2px solid #4ec9b0;
      }
      #tray {
        padding: 0 8px;
      }
    '';
  };
}
