{ ... }:
{
  programs.zed-editor = {
    defaultEditor = true;
    enable = true;
    extensions = [
      "nix"
      "dockerfile"
      "material-icon-theme"
      "one-dark-pro"
      "docker-compose"
      "harper"
      "colored-zed-icons-theme"
      "rainbow-csv"
      "colorizer"
      "golangci-lint"
      "ansible"
      "r"
      "mcp-server-github"
      "mojo"
    ];
    mutableUserSettings = true;
    userSettings = {
      use_smartcase_search = true;
      agent_ui_font_size = 16.0;
      ui_font_size = 16.0;
      auto_update = false;
      completion_menu_item_kind = "symbol";
      cli_default_open_behavior = "new_window";
      terminal = {
        working_directory = "current_file_directory";
        copy_on_select = true;
        blinking = "on";
        cursor_shape = "bar";
        shell = null;
      };
      proxy = "";
      project_panel = {
        dock = "right";
      };
      outline_panel = {
        dock = "right";
      };
      collaboration_panel = {
        dock = "right";
      };
      agent = {
        tool_permissions = {
          default = "confirm";
          tools = { };
        };
        terminal_init_command = "";
        auto_compact = {
          threshold = "80%";
        };
        thinking_display = "preview";
        play_sound_when_agent_done = "always";
        dock = "left";
        favorite_models = [ ];
        model_parameters = [ ];
      };
      git_panel = {
        dock = "right";
      };
      context_servers = {
        "mcp-server-filesystem" = {
          enabled = true;
          remote = false;
          command = "mcp-server-filesystem";
          args = [ ];
          timeout = 60;
        };
        Fetch = {
          enabled = true;
          remote = false;
          command = "mcp-server-fetch";
          args = [ ];
          timeout = 300;
        };
        "mcp-searxng" = {
          enabled = true;
          remote = false;
          command = "mcp-searxng";
          args = [ ];
          env = {
            SEARXNG_URL = "https://searxng.bpf.onl";
          };
        };
        "mcp-nixos" = {
          enabled = true;
          remote = false;
          command = "mcp-nixos";
          args = [ ];
        };
      };
      language_models = {
        "llama.cpp" = {
          api_url = "http://localhost:9931";
        };
      };
      colorize_brackets = true;
      indent_guides = {
        background_coloring = "indent_aware";
        coloring = "indent_aware";
      };
      edit_predictions = {
        allow_data_collection = "no";
        open_ai_compatible_api = {
          api_url = "http://localhost:9931/v1/completions";
          model = "Ornith";
        };
        provider = "open_ai_compatible_api";
      };
      lsp = {
        nixd = {
          settings = {
            formatting = {
              command = [ "nixfmt" ];
            };
            options = {
              nixos = {
                expr = "(builtins.getFlake \"/home/zachary/nix-config\").nixosConfigurations.king.options";
              };
              "home-manager" = {
                expr = "(builtins.getFlake \"/home/zachary/nix-config\").nixosConfigurations.king.options.home-manager.users.type.getSubOptions []";
              };
            };
          };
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
      agent_servers = {
        goose = {
          favorite_config_option_values = {
            provider = [ "llama_swap" ];
          };
          default_config_options = {
            model = "Ornith";
            mode = "smart_approve";
            provider = "llama_swap";
            thinking_effort = "off";
          };
          type = "registry";
        };
      };
      telemetry = {
        diagnostics = true;
        anthropic_retention = false;
      };
      session = { };
      minimap = {
        show = "always";
      };
      cursor_shape = "bar";
      buffer_font_size = 14.0;
      buffer_font_family = "Iosevka Nerd Font";
      show_whitespaces = "all";
      format_on_save = "on";
      wrap_guides = [
        80
        120
      ];
      soft_wrap = "editor_width";
      base_keymap = "VSCode";
      icon_theme = {
        mode = "system";
        light = "Colored Zed Icons Theme Light";
        dark = "Material Icon Theme";
      };
      theme = {
        mode = "system";
        light = "One Light";
        dark = "One Dark Pro";
      };
      auto_install_extensions = {
        "docker-compose" = true;
        dockerfile = true;
        "material-icon-theme" = true;
        nix = true;
        "one-dark-pro" = true;
        ansible = true;
        "colored-zed-icons-theme" = true;
        colorizer = true;
        "golangci-lint" = true;
        harper = true;
        r = true;
        "rainbow-csv" = true;
        "mcp-server-github" = true;
        mojo = true;
      };
    };
  };
}
