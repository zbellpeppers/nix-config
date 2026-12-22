{
  pkgs,
  lib,
  osConfig,
  ...
}: {
  programs.helix = {
    enable = true;

    ignores = [
      ".build/"
      "!.gitignore"
    ];

    languages = {
      language = [
        {
          name = "nix";
          auto-format = true;
          file-types = ["nix"];
          formatter.command = lib.getExe pkgs.alejandra;
          language-servers = [
            "nixd"
            "harper-ls"
          ];
        }
        {
          name = "python";
          language-servers = ["pyright"];
          formatter = {
            command = "ruff";
            args = [
              "--quiet"
              "-"
            ];
          };
          file-types = [
            "py"
          ];
          auto-format = true;
        }
        {
          name = "yaml";
          formatter = {
            command = "prettier";
            args = [
              "--parser"
              "yaml"
            ];
          };
          auto-format = true;
        }
      ];

      language-server = {
        pyright = {
          command = "pyright-langserver";
          args = ["--stdio"];
        };
        toml = {
          command = "taplo";
          args = [
            "lsp"
            "stdio"
          ];
        };
        harper-ls = {
          command = "harper-ls";
          args = ["--stdio"];
        };
        nixd = {
          command = "nixd";
          args = ["--semantic-tokens=true"];
          config.nixd = let
            myFlake = ''(builtins.getFlake "/home/zachary/nix-config")'';
            nixosOpts = "${myFlake}.nixosConfigurations.${osConfig.networking.hostName}.options";
          in {
            nixpkgs.expr = "import ${myFlake}.inputs.nixpkgs { }";
            formatting.command = ["${lib.getExe pkgs.alejandra}"];
            options = {
              nixos.expr = nixosOpts;
              home-manager.expr = "${nixosOpts}.home-manager.users.type.getSubOptions []";
            };
          };
        };
      };
    };

    settings = {
      theme = "onedark";
      editor = {
        cursorline = true;
        auto-save = true;
        bufferline = "always";
        color-modes = true;
        completion-trigger-len = 1;
        line-number = "absolute";
        continue-comments = true;
        trim-trailing-whitespace = true;
        popup-border = "popup";
        auto-format = true;
        gutters = [
          "diagnostics"
          "line-numbers"
          "spacer"
          "diff"
        ];
        true-color = true;
        rulers = [120];
        soft-wrap = {
          enable = true;
          wrap-indicator = "";
        };
        cursor-shape = {
          insert = "bar";
          normal = "block";
          select = "underline";
        };
        whitespace = {
          render = {
            space = "none";
            tab = "all";
            nbsp = "none";
            nnbsp = "none";
            newline = "none";
          };
        };
        indent-guides = {
          render = true;
          character = "╎";
        };
        file-picker = {
          hidden = false;
        };
        statusline = {
          left = [
            "version-control"
            "spacer"
            "separator"
            "file-name"
            "file-modification-indicator"
          ];
          center = [];
          right = [
            "diagnostics"
            "position"
            "file-line-ending"
          ];
        };
        lsp = {
          display-messages = true;
        };
      };
      keys = {
        normal = {
          C-y = [
            ":sh rm -f /tmp/unique-file"
            ":insert-output yazi %{buffer_name} --chooser-file=/tmp/unique-file"
            ":insert-output echo \"\\x1b[?1049h\\x1b[?2004h\" > /dev/tty"
            ":open %sh{cat /tmp/unique-file}"
            ":redraw"
          ];
          h = "move_char_right";
          l = "move_char_left";
          C-s = ":write";
          C-w = {
            h = "jump_view_left";
            l = "jump_view_right";
          };
        };
      };
    };
  };
}
