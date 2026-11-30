{ ... }:
{
  imports = [
    inputs.nix-zed-extensions.homeManagerModules.default
  ];

  programs.zed-editor = {
    defaultEditor = true;
    enable = true;

    enableMcpIntegration = true;

    extensions = [
      "nix"
      "dockerfile"
      "material-icon-theme"
      "one-dark-pro"
      "toml"
      "harper"
      "rainbow-csv"
      "ion"
    ];

    userSettings = {
      diff_view_style = "unified";
      agent = {
        auto_compact = {
          threshold = "80%";
        };
        dock = "left";
        favorite_models = [ ];
        model_parameters = [ ];
        play_sound_when_agent_done = "always";
        terminal_init_command = "";
        thinking_display = "preview";
        tool_permissions = {
          default = "confirm";
          tools = { };
        };
      };
      agent_servers = { };
      agent_ui_font_size = 16.0;
      auto_install_extensions = {
        dockerfile = true;
        "git-firefly" = true;
        "golangci-lint" = true;
        harper = true;
        "material-icon-theme" = true;
        nix = true;
        "one-dark-pro" = true;
        "rainbow-csv" = true;
        ion = true;
      };
      auto_update = false;
      base_keymap = "VSCode";
      buffer_font_family = "Iosevka Nerd Font";
      buffer_font_size = 14.0;
      cli_default_open_behavior = "new_window";
      collaboration_panel = {
        dock = "right";
      };
      colorize_brackets = true;
      completion_menu_item_kind = "symbol";
      cursor_shape = "bar";
      edit_predictions = {
        allow_data_collection = "no";
        open_ai_compatible_api = {
          api_url = "http://localhost:8000/v1/completions";
          model = "inkling";
        };
        provider = "open_ai_compatible_api";
      };
      format_on_save = "on";
      git_panel = {
        dock = "right";
      };
      icon_theme = {
        dark = "Material Icon Theme";
        light = "Colored Zed Icons Theme Light";
        mode = "system";
      };
      indent_guides = {
        background_coloring = "indent_aware";
        coloring = "indent_aware";
      };
      language_models = {
        "llama.cpp" = {
          api_url = "http://localhost:8000";
        };
      };
      languages = {
        Nix = {
          inlay_hints = {
            enabled = true;
          };
          show_completion_documentation = true;
        };
      };
      lsp = {
        nil = {
          settings = {
            nix = {
              maxMemoryMB = 3072;
              flake = {
                autoArchive = true;
              };
            };
            nil = {
              formatting = {
                command = [ "nixfmt" ];
              };
            };
          };
        };
        nixd = {
          settings = {
            nix = {
              formatting = {
                command = [ "nixfmt" ];
              };
              options = {
                "home-manager" = {
                  expr = "(builtins.getFlake \"/home/zachary/nix-config\").nixosConfigurations.king.options.home-manager.users.type.getSubOptions []";
                };
                nixos = {
                  expr = "(builtins.getFlake \"/home/zachary/nix-config\").nixosConfigurations.king.options";
                };
              };
            };
          };
        };
        xonsh-lsp = {
          enabled = true;
        };
      };
      minimap = {
        show = "always";
      };
      outline_panel = {
        dock = "right";
      };
      project_panel = {
        dock = "right";
      };
      proxy = "";
      session = { };
      show_whitespaces = "all";
      soft_wrap = "editor_width";
      telemetry = {
        anthropic_retention = false;
        diagnostics = true;
      };
      terminal = {
        blinking = "on";
        copy_on_select = true;
        cursor_shape = "bar";
        shell = null;
        working_directory = "current_file_directory";
      };
      theme = {
        dark = "One Dark Pro";
        light = "One Light";
        mode = "system";
      };
      # Per-theme syntax overrides (1.29 schema: keyed by exact theme name,
      # value is a style object). Brighter comments for readability.
      theme_overrides = {
        "One Dark Pro".syntax.comment.color = "#8b949e";
        "One Light".syntax.comment.color = "#6b7280";
      };
      ui_font_size = 16.0;
      use_smartcase_search = true;
      wrap_guides = [
        80
        120
      ];
    };
  };

  # nix-built extensions aren't in the Zed registry, so install them from the
  # store into Zed's installed-extensions dir (not the auto_install list above).
  programs.zed-editor-extensions = {
    enable = true;
    packages = [
      pkgs.xonsh
    ];
  };

  home.packages = [
    pkgs.xonsh-lsp # xonsh language server; must be on PATH for Zed to launch it
  ];
}
