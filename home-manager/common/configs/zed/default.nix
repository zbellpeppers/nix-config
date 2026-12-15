{pkgs, ...}: {
  programs.zed-editor = {
    defaultEditor = true;
    enable = true;
    mutableUserSettings = true;

    enableMcpIntegration = true;

    # Zed registry names; merged into settings.json as auto_install_extensions.
    extensions = [
      "nix"
      "dockerfile"
      "docker-compose"
      "material-icon-theme"
      "one-dark-pro"
      "toml"
      "harper"
      "markdownlint"
      "zed-rainbow-csv"
      "java"
      "sql"
      "powershell"
      "r"
      "nu"
    ];

    userSettings = {
      diff_view_style = "unified";
      agent = {
        auto_compact = {
          threshold = "80%";
        };
        dock = "left";
        favorite_models = [];
        model_parameters = [];
        play_sound_when_agent_done = "always";
        terminal_init_command = "";
        thinking_display = "preview";
        tool_permissions = {
          default = "confirm";
          tools = {};
        };
      };
      agent_servers = {};
      agent_ui_font_size = 16.0;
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
          # alejandra as an external formatter (buffer in via stdin, formatted
          # out via stdout). NOT via nixd: nixd only reads its config from an
          # LSP workspace/configuration pull (section "nixd") or --config
          # JSON; Zed answers neither (unhandled requests -> method-not-found,
          # initializationOptions: None, no didChangeConfiguration handler in
          # nixd), so lsp.<name>.settings never reaches nixd. Helix formats
          # via its own formatter.command for the same reason.
          formatter = {
            external = {
              command = "${pkgs.alejandra}/bin/alejandra";
            };
          };
          inlay_hints = {
            enabled = true;
          };
          show_completion_documentation = true;
        };
      };
      lsp = {
        # Zed auto-installs nil for Nix and built-in LSPs can't be disabled,
        # but lsp.<name>.binary overrides win — point the "nil" slot at
        # nixd (system package, same server helix uses). Verified live:
        # nixd spawns, nil never does. No settings block: see
        # languages.Nix.formatter for why LSP-delivered config is dead here.
        nil = {
          binary.path = "${pkgs.nixd}/bin/nixd";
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
      session = {};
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
      # Per-theme syntax overrides (1.29 schema: keyed by exact theme name) — brighter comments.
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
}
