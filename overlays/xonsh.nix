# Xonsh language support for Zed, built with the SwornSystems/nix-zed-extensions
# builder functions (buildZedExtension / buildZedGrammar). Exposes:
#   pkgs.xonsh          — the Zed extension (grammar + xonsh-lsp declaration)
#   pkgs.xonsh-grammar  — the compiled tree-sitter-xonsh wasm parser
#   pkgs.tree-sitter-xonsh — the Python binding the LSP depends on
#   pkgs.xonsh-lsp      — the xonsh-language-server binary
final: prev: let
  grammarCommit = "956a48a6c2a5644ccdb274d918355718b1ea41b5";
  lspCommit = "6afdb3ed77afa875a0f2833718da2a4634d14dc5";

  grammarSrc = final.fetchgit {
    url = "https://github.com/FoamScience/tree-sitter-xonsh";
    rev = grammarCommit;
    hash = "sha256-Wb/kTKRD/pU0KbjsMbdjFZtKwwCfxjDe1VhsQFMqc58=";
  };

  xonshGrammar = final.buildZedGrammar {
    name = "xonsh";
    src = grammarSrc;
    version = "0.2.3";
  };

  # Extension source: extension.toml + languages/xonsh/{config.toml, *.scm}.
  # Tree-sitter query files live next to config.toml (Zed reads them from there).
  extensionSrc = final.stdenv.mkDerivation {
    name = "xonsh-extension-src";
    phases = ["installPhase"];
    installPhase = ''
      mkdir -p $out/languages/xonsh
      cp ${grammarSrc}/queries/*.scm $out/languages/xonsh/

      cat > $out/extension.toml <<'TOML'
      id = "xonsh"
      name = "Xonsh"
      description = "Xonsh language support: tree-sitter grammar and xonsh-lsp."
      version = "0.1.0"
      schema_version = 1

      [grammars.xonsh]
      repository = "https://github.com/FoamScience/tree-sitter-xonsh"
      commit = "956a48a6c2a5644ccdb274d918355718b1ea41b5"

      [language_servers.xonsh-lsp]
      name = "xonsh-lsp"
      language = "Xonsh"
      TOML

      cat > $out/languages/xonsh/config.toml <<'TOML'
      name = "Xonsh"
      grammar = "xonsh"
      path_suffixes = ["xsh", "xonsh", "xonshrc"]
      line_comments = ["#"]
      TOML
    '';
  };

  xonsh-extension = final.buildZedExtension {
    name = "xonsh";
    version = "0.1.0";
    src = extensionSrc;
    grammars = [ xonshGrammar ];
  };

  tree-sitter-xonsh = final.python3Packages.buildPythonPackage {
    name = "tree-sitter-xonsh";
    version = "0.2.3";
    src = grammarSrc;
    format = "pyproject";
    build-system = [ final.python3Packages.setuptools ];
    propagatedBuildInputs = [ final.python3Packages.tree-sitter ];
    doCheck = false;
  };

  xonsh-lsp = final.python3Packages.buildPythonApplication {
    name = "xonsh-lsp";
    version = "0.2.3";
    src = final.fetchgit {
      url = "https://github.com/FoamScience/xonsh-language-server";
      rev = lspCommit;
      hash = "sha256-57jVMDFwtbfcfk1VaLqHra2zkjHfbvLvh5led9fa1f4=";
    };
    format = "pyproject";
    build-system = [ final.python3Packages.hatchling ];
    propagatedBuildInputs =
      (with final.python3Packages; [ pygls lsprotocol tree-sitter cattrs jedi ])
      ++ [ tree-sitter-xonsh ];
    doCheck = false;
  };
in
{
  inherit xonshGrammar xonsh-extension tree-sitter-xonsh xonsh-lsp;
}
