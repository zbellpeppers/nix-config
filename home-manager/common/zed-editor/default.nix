{ pkgs, ... }:
let
  launchZed = pkgs.writeShellScript "launch-zed" ''
    if [ -f /run/agenix/github_access_token ]; then
      export GITHUB_PERSONAL_ACCESS_TOKEN="$(tr -d '\n' < /run/agenix/github_access_token)"
    fi
    exec zeditor "$@"
  '';
in
{
  xdg.desktopEntries."dev.zed.Zed" = {
    name = "Zed";
    genericName = "Text Editor";
    comment = "A high-performance, multiplayer code editor.";
    exec = "${launchZed} %U";
    icon = "zed";
    categories = [
      "Utility"
      "TextEditor"
      "Development"
      "IDE"
    ];
    mimeType = [
      "text/plain"
      "application/x-zerosize"
      "x-scheme-handler/zed"
    ];
    actions.NewWorkspace = {
      name = "Open a new workspace";
      exec = "${launchZed} --new %U";
    };
  };
  programs.zed-editor = {
    defaultEditor = true;
    enable = true;
    extensions = [
      "nix"
      "dockerfile"
      "material-icon-theme"
      "one-dark-pro"
      "harper"
      "colored-zed-icons-theme"
      "rainbow-csv"
      "golangci-lint"
      "ansible"
      "r"
      "mojo"
      "git-firefly"
    ];
    mutableUserSettings = true;
    userSettings = {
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
      agent_servers = {
        goose = {
          default_config_options = {
            mode = "smart_approve";
            model = "Ornith";
            provider = "llama_swap";
            thinking_effort = "off";
          };
          favorite_config_option_values = {
            provider = [ "llama_swap" ];
          };
          type = "registry";
        };
      };
      agent_ui_font_size = 16.0;
      auto_install_extensions = {
        ansible = true;
        "colored-zed-icons-theme" = true;
        colorizer = true;
        "docker-compose" = true;
        dockerfile = true;
        "golangci-lint" = true;
        harper = true;
        "material-icon-theme" = true;
        "mcp-server-github" = true;
        mojo = true;
        nix = true;
        "one-dark-pro" = true;
        r = true;
        "rainbow-csv" = true;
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
      context_servers = {
        "mcp-server-github" = {
          enabled = true;
          remote = false;
        };
        "mcp-nixos" = {
          args = [ ];
          command = "mcp-nixos";
          enabled = true;
          remote = false;
        };
        "mcp-searxng" = {
          args = [ ];
          command = "mcp-searxng";
          enabled = true;
          env = {
            SEARXNG_URL = "https://searxng.bpf.onl";
          };
          remote = false;
        };
        "mcp-server-filesystem" = {
          args = [ ];
          command = "mcp-server-filesystem";
          enabled = true;
          remote = false;
          timeout = 60;
        };
      };
      cursor_shape = "bar";
      edit_predictions = {
        allow_data_collection = "no";
        open_ai_compatible_api = {
          api_url = "http://localhost:9931/v1/completions";
          model = "Ornith";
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
          api_url = "http://localhost:9931";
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
        nixd = {
          settings = {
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
      ui_font_size = 16.0;
      use_smartcase_search = true;
      wrap_guides = [
        80
        120
      ];
    };
  };
}
