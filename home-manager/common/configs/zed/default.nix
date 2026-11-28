{
  pkgs,
  ...
}:
let
  # Self-maintained Zed packages (see modules/).
  zed-xonsh = pkgs.callPackage ../../../../modules/zed-xonsh/zed-xonsh.nix { };
in
{
  programs.zed-editor = {
    defaultEditor = true;
    enable = true;
    # extensions = [
    #   "nix"
    #   "dockerfile"
    #   "material-icon-theme"
    #   "one-dark-pro"
    #   "harper"
    #   "colored-zed-icons-theme"
    #   "rainbow-csv"
    #   "golangci-lint"
    #   "ansible"
    #   "r"
    #   "git-firefly"
    #   "nu"
    #   "jinja2"
    #   "fish"
    # ];
    mutableUserSettings = true;
    enableMcpIntegration = true;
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
        ansible = true;
        "colored-zed-icons-theme" = true;
        dockerfile = true;
        "git-firefly" = true;
        "golangci-lint" = true;
        harper = true;
        "material-icon-theme" = true;
        mojo = true;
        nix = true;
        "one-dark-pro" = true;
        r = true;
        "rainbow-csv" = true;
        nu = true;
        fish = true;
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
        Xonsh = {
          language_servers = [ "xonsh-lsp" ];
        };
      };
      lsp = {
        "xonsh-lsp" = {
          command = [ "xonsh-lsp" ];
        };
        nil = {
          flake = {
            autoArchive = true;
          };
        };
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

  # Local (non-marketplace) extension: xonsh language support, installed
  # declaratively via nix-zed-extensions. Zed only loads extensions found in
  # $XDG_DATA_HOME/zed/extensions/installed/ (it scans that directory and
  # maintains index.json itself); buildZedExtension compiles the pinned
  # tree-sitter grammar to wasm, bundles it, and links the result there.
  programs.zed-editor-extensions = {
    enable = true;
    packages = with pkgs.zed-extensions; [
      zed-xonsh
      nix
      material-icon-theme
      one-dark-pro
      toml
    ];
  };
}
