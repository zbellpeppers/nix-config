{pkgs, ...}: {
  imports = [
  ];
  programs.vscode = {
    enable = true;
    package = pkgs.vscodium;
    profiles.default = {
      extensions = with pkgs.nix-vscode-extensions.open-vsx; [
        # Nix
        jnoortheen.nix-ide
        jeff-hykin.better-nix-syntax
        arrterian.nix-env-selector
        kamadorueda.alejandra
        coopmoney.nix-embedded-languages
        # General
        bierner.emojisense
        aaron-bond.better-comments
        alefragnani.bookmarks
        christian-kohler.path-intellisense
        # Colorizers / Highlights
        naumovs.color-highlight
        oderwat.indent-rainbow
        ibm.output-colorizer
        mechatroner.rainbow-csv
        # Git
        mhutchie.git-graph
        donjayamanne.githistory
        codezombiech.gitignore
        gruntfuggly.todo-tree
        # Themes
        pkief.material-icon-theme
        aleksa-codes.one-dark-modern-pro
        # Language support
        redhat.vscode-yaml
        foxundermoon.shell-format
        thenuprojectcontributors.vscode-nushell-lang
        jnoortheen.xonsh
        tamasfe.even-better-toml
        # Markdown support
        zaaack.markdown-editor
        # Rust
        rust-lang.rust-analyzer
        fill-labs.dependi
      ];
      userSettings = {
        # Editor
        "[nix]" = {
          "editor.tabSize" = 2;
          "editor.insertSpaces" = true;
        };
        "nix-embedded-languages.include" = {
          "xonsh" = {
            "name" = "Xonsh";
            "scopeName" = "source.xonsh";
          };
        };
        "nix.enableLanguageServer" = true;
        "nix.serverPath" = "nixd";
        "nix.serverSettings" = {
          "nixd" = {
            "formatting" = {
              "command" = ["nixfmt"];
            };
            "options" = {
              "nixos" = {
                "expr" = "(builtins.getFlake (builtins.toString ./.)).nixosConfigurations.king.options";
              };
              "home-manager" = {
                "expr" = "(builtins.getFlake (builtins.toString ./.)).nixosConfigurations.king.options.home-manager.users.type.getSubOptions []";
              };
            };
          };
        };
        "editor.fontFamily" = "Iosevka Nerd Font";
        "editor.fontWeight" = "600";
        "editor.wordWrap" = "on";
        "editor.formatOnSave" = true;
        "editor.fontLigatures" = true;
        "editor.fontSize" = 15;
        "editor.quickSuggestions" = {
          "comments" = "on";
          "strings" = "on";
        };
        "editor.snippetSuggestions" = "top";
        "editor.tokenColorCustomizations" = {
          textMateRules = [
            {
              scope = "comment";
              settings = {
                foreground = "#a0a0a0";
              };
            }
          ];
        };
        "editor.cursorStyle" = "line";
        "editor.overviewRulerBorder" = false;
        "editor.renderWhitespace" = "all";
        "editor.rulers" = [
          80
          120
        ];
        # Extensions
        "extensions.autoCheckUpdates" = true;
        "extensions.autoUpdate" = true;
        # Themes
        "workbench.colorTheme" = "One Dark Modern Pro";
        "workbench.iconTheme" = "material-icon-theme";
        # Git
        "git.enableSmartCommit" = true;
        "git.autofetch" = true;
        # Security
        "security.workspace.trust.untrustedFiles" = "open";
        # Telemetry
        "redhat.telemetry.enabled" = false;
      };
    };
  };
}
