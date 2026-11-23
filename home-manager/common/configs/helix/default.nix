{
  pkgs,
  lib,
  ...
}:
let
  # Xonsh isn't in this nixpkgs' grammar set, so build it with the generic
  # tree-sitter grammar builder (compiles the pre-generated src/parser.c).
  tree-sitter-xonsh = pkgs.tree-sitter.buildGrammar {
    language = "xonsh";
    version = "0.2.3";
    src = pkgs.fetchFromGitHub {
      owner = "FoamScience";
      repo = "tree-sitter-xonsh";
      rev = "956a48a6c2a5644ccdb274d918355718b1ea41b5";
      hash = "sha256-Wb/kTKRD/pU0KbjsMbdjFZtKwwCfxjDe1VhsQFMqc58=";
    };
  };

  # Helix resolves grammars/queries via a priority list of runtime dirs
  # (helix-loader::prioritize_runtime_dirs). ~/.config/helix/runtime is
  # searched BEFORE the package's HELIX_RUNTIME, so only the xonsh files come
  # from here; every other grammar falls through to the package. The layout is
  # grammars/<name>.so + queries/<name>/*.scm.
  #
  # The queries come from the vendored xonsh-queries/ dir, NOT straight from
  # the grammar source: upstream targets Neovim and uses predicates Helix
  # rejects (#lua-match?, and its `(#set! "priority" N))` wrapper form). Helix
  # fails to compile the WHOLE query file on any unknown predicate, which
  # silently kills all highlighting, so the vendored copies have those
  # stripped (see the `)\)` -> `)` unwrapping; Helix keeps its own
  # `#set! injection.language` predicates intact).
  xonsh-runtime = pkgs.runCommand "helix-xonsh-runtime" { } ''
    mkdir -p $out/grammars $out/queries/xonsh
    install -D ${tree-sitter-xonsh}/parser $out/grammars/xonsh.so
    cp ${./xonsh-queries}/*.scm $out/queries/xonsh/
  '';
in
{
  # Xonsh grammar + queries, injected ahead of the package runtime (see
  # xonsh-runtime above). recursive=false -> a symlink, so the whole dir is
  # one store path and the package's other grammars/queries are untouched.
  home.file.".config/helix/runtime" = {
    source = xonsh-runtime;
    recursive = false;
  };

  programs.helix = {
    enable = true;

    extraPackages = with pkgs; [
      rust-analyzer
      ruff
      lua-language-server
      jdt-language-server
      gopls
      ansible-lint
      taplo
      docker-compose-language-service
    ];

    ignores = [
      ".build/"
      "!.gitignore"
    ];

    languages = {
      use-grammars = {
        only = [
          "rust"
          "python"
          "lua"
          "yaml"
          "bash"
          "caddyfile"
          "comment"
          "csv"
          "debian"
          "docker-compose"
          "dockerfile"
          "go"
          "html"
          "java"
          "javascript"
          "jq"
          "json"
          "json-ld"
          "mojo"
          "nix"
          "r"
          "systemd"
          "toml"
          "xml"
          "xonsh"
        ];
      };
      language = [
        {
          name = "nix";
          auto-format = true;
          file-types = [ "nix" ];
          formatter.command = lib.getExe pkgs.alejandra;
          language-servers = [
            "nixd"
            "harper-ls"
          ];
        }
        {
          name = "python";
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
          name = "xonsh";
          scope = "source.xonsh";
          file-types = [
            "xsh"
            "xonsh"
            "xonshrc"
          ];
          # No .xsh formatter in nixpkgs; leave formatting to manual runs.
          auto-format = false;
          # Helix >= 25.11: renamed from root-markers to roots
          roots = [
            ".git"
            "pyproject.toml"
          ];
          language-servers = [
            "xonsh-lsp"
          ];
        }
        {
          name = "toml";
          formatter = {
            command = "taplo";
            args = [
              "format"
              "-"
            ];
          };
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
        {
          name = "go";
          auto-format = true;
        }
      ];

      language-server = {
        toml = {
          command = "taplo";
          args = [
            "lsp"
            "stdio"
          ];
        };
        gopls = {
          config = {
            gofumpt = true;
          };
        };
        harper-ls = {
          command = "harper-ls";
          args = [ "--stdio" ];
        };
        nixd = {
          command = "nixd";
        };
        # xonsh-lsp (PyPI, run via uvx) —
        # https://github.com/FoamScience/xonsh-language-server
        xonsh-lsp = {
          command = "${pkgs.uv}/bin/uvx";
          args = [ "xonsh-lsp" ];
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
        rulers = [ 120 ];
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
          center = [ ];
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

    themes = {
      tag = {
        fg = "red";
      };
      attribute = {
        fg = "yellow";
      };
      comment = {
        fg = "light-gray";
        modifiers = [ "italic" ];
      };
      constant = {
        fg = "cyan";
      };
      constant.numeric = {
        fg = "gold";
      };
      constant.builtin = {
        fg = "gold";
      };
      constant.character.escape = {
        fg = "gold";
      };
      constructor = {
        fg = "blue";
      };
      function = {
        fg = "blue";
      };
      function.builtin = {
        fg = "blue";
      };
      function.macro = {
        fg = "purple";
      };
      keyword = {
        fg = "red";
      };
      keyword.control = {
        fg = "purple";
      };
      keyword.control.import = {
        fg = "red";
      };
      keyword.directive = {
        fg = "purple";
      };
      keyword.storage = {
        fg = "purple";
      };
      label = {
        fg = "purple";
      };
      namespace = {
        fg = "blue";
      };
      operator = {
        fg = "purple";
      };
      keyword.operator = {
        fg = "purple";
      };
      special = {
        fg = "blue";
      };
      string = {
        fg = "green";
      };
      type = {
        fg = "yellow";
      };
      variable.builtin = {
        fg = "blue";
      };
      variable.parameter = {
        fg = "red";
      };
      variable.other.member = {
        fg = "red";
      };
      markup.heading = {
        fg = "red";
      };
      markup.raw.inline = {
        fg = "green";
      };
      markup.bold = {
        fg = "gold";
        modifiers = [ "bold" ];
      };
      markup.italic = {
        fg = "purple";
        modifiers = [ "italic" ];
      };
      markup.strikethrough = {
        modifiers = [ "crossed_out" ];
      };
      markup.list = {
        fg = "red";
      };
      markup.quote = {
        fg = "yellow";
      };
      markup.link.url = {
        fg = "cyan";
        modifiers = [ "underlined" ];
      };
      markup.link.text = {
        fg = "purple";
      };
      diff.plus = "green";
      diff.delta = "gold";
      diff.minus = "red";
      diagnostic.info = {
        underline = {
          color = "blue";
          style = "curl";
        };
      };
      diagnostic.hint = {
        underline = {
          color = "green";
          style = "curl";
        };
      };
      diagnostic.warning = {
        underline = {
          color = "yellow";
          style = "curl";
        };
      };
      diagnostic.error = {
        underline = {
          color = "red";
          style = "curl";
        };
      };
      diagnostic.unnecessary = {
        modifiers = [ "dim" ];
      };
      diagnostic.deprecated = {
        modifiers = [ "crossed_out" ];
      };
      info = {
        fg = "blue";
        modifiers = [ "bold" ];
      };
      hint = {
        fg = "green";
        modifiers = [ "bold" ];
      };
      warning = {
        fg = "yellow";
        modifiers = [ "bold" ];
      };
      error = {
        fg = "red";
        modifiers = [ "bold" ];
      };
      ui.background = {
        bg = "black";
      };
      ui.virtual = {
        fg = "faint-gray";
      };
      ui.virtual.indent-guide = {
        fg = "faint-gray";
      };
      ui.virtual.whitespace = {
        fg = "light-gray";
      };
      ui.virtual.ruler = {
        bg = "gray";
      };
      ui.virtual.inlay-hint = {
        fg = "light-gray";
      };
      ui.virtual.jump-label = {
        fg = "light-gray";
        modifiers = [ "bold" ];
      };
      ui.cursor = {
        fg = "white";
        modifiers = [ "reversed" ];
      };
      ui.cursor.primary = {
        fg = "white";
        modifiers = [ "reversed" ];
      };
      ui.cursor.match = {
        fg = "blue";
        modifiers = [ "underlined" ];
      };
      ui.selection = {
        bg = "faint-gray";
      };
      ui.selection.primary = {
        bg = "gray";
      };
      ui.cursorline.primary = {
        bg = "light-black";
      };
      ui.highlight = {
        bg = "gray";
      };
      ui.highlight.frameline = {
        bg = "#97202a";
      };
      ui.linenr = {
        fg = "linenr";
      };
      ui.linenr.selected = {
        fg = "white";
      };
      ui.statusline = {
        fg = "white";
        bg = "light-black";
      };
      ui.statusline.inactive = {
        fg = "light-gray";
        bg = "light-black";
      };
      ui.statusline.normal = {
        fg = "light-black";
        bg = "blue";
        modifiers = [ "bold" ];
      };
      ui.statusline.insert = {
        fg = "light-black";
        bg = "green";
        modifiers = [ "bold" ];
      };
      ui.statusline.select = {
        fg = "light-black";
        bg = "purple";
        modifiers = [ "bold" ];
      };
      ui.bufferline = {
        fg = "light-gray";
        bg = "light-black";
      };
      ui.bufferline.active = {
        fg = "light-black";
        bg = "blue";
        underline = {
          color = "light-black";
          style = "line";
        };
      };
      ui.bufferline.background = {
        bg = "light-black";
      };
      ui.text = {
        fg = "white";
      };
      ui.text.directory = {
        fg = "blue";
      };
      ui.text.focus = {
        fg = "white";
        bg = "light-black";
        modifiers = [ "bold" ];
      };
      ui.help = {
        fg = "white";
        bg = "gray";
      };
      ui.popup = {
        bg = "gray";
      };
      ui.window = {
        fg = "gray";
      };
      ui.menu = {
        fg = "white";
        bg = "gray";
      };
      ui.menu.selected = {
        fg = "black";
        bg = "blue";
      };
      ui.menu.scroll = {
        fg = "white";
        bg = "light-gray";
      };
      ui.debug = {
        fg = "red";
      };
      palette = {
        yellow = "#E5C07B";
        blue = "#61AFEF";
        red = "#E06C75";
        purple = "#C678DD";
        green = "#98C379";
        gold = "#D19A66";
        cyan = "#56B6C2";
        white = "#ABB2BF";
        black = "#282C34";
        light-black = "#2C323C";
        gray = "#3E4452";
        faint-gray = "#3B4048";
        light-gray = "#cccccc";
        linenr = "#4B5263";
      };
    };
  };
}
