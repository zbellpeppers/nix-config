# Xonsh for Zed: tree-sitter grammar + extension + xonsh-lsp.
# Full documentation (pins, update procedure, verification): the
# xonsh-zed-extensions skill (home-manager/king/hermes/skills/nix/).
{ pkgs }:
let
  xonshGrammarSrc = pkgs.fetchFromGitHub {
    owner = "FoamScience";
    repo = "tree-sitter-xonsh";
    rev = "956a48a6c2a5644ccdb274d918355718b1ea41b5"; # v0.2.3
    hash = "sha256-Wb/kTKRD/pU0KbjsMbdjFZtKwwCfxjDe1VhsQFMqc58=";
  };

  xonshGrammar = pkgs.buildZedGrammar {
    name = "xonsh";
    version = "0.2.3";
    src = xonshGrammarSrc;
  };

  # Extension source: manifest + language config live in-repo; the query
  # files come from the pinned grammar rev so they cannot drift.
  xonshExtensionSrc = pkgs.runCommand "xonsh-extension-src" { } ''
    mkdir -p $out/languages/xonsh
    cp ${./xonsh-extension/extension.toml} $out/extension.toml
    cp ${./xonsh-extension/languages/xonsh/config.toml} $out/languages/xonsh/config.toml
    cp ${xonshGrammarSrc}/queries/{highlights,injections,locals,folds}.scm $out/languages/xonsh/
  '';

  xonshExtension = pkgs.buildZedExtension {
    name = "xonsh";
    version = "0.2.3";
    src = xonshExtensionSrc;
    grammars = [ xonshGrammar ];
  };

  # Python binding of the grammar (not in nixpkgs); needed by the LSP.
  treeSitterXonsh = pkgs.python3Packages.buildPythonApplication {
    pname = "tree-sitter-xonsh";
    version = "0.2.3";
    src = xonshGrammarSrc;
    format = "pyproject";
    build-system = [
      pkgs.python3Packages.setuptools
      pkgs.python3Packages.wheel
      pkgs.python3Packages.tree-sitter
    ];
    doCheck = false;
  };

  xonshLsp = pkgs.python3Packages.buildPythonApplication {
    pname = "xonsh-lsp";
    version = "0.2.3";
    src = pkgs.fetchFromGitHub {
      owner = "FoamScience";
      repo = "xonsh-language-server";
      rev = "6afdb3ed77afa875a0f2833718da2a4634d14dc5"; # v0.2.3
      hash = "sha256-57jVMDFwtbfcfk1VaLqHra2zkjHfbvLvh5led9fa1f4=";
    };
    format = "pyproject";
    build-system = [ pkgs.python3Packages.hatchling ];
    propagatedBuildInputs = [
      pkgs.python3Packages.pygls
      pkgs.python3Packages.lsprotocol
      pkgs.python3Packages.tree-sitter
      treeSitterXonsh
      pkgs.python3Packages.cattrs
      pkgs.python3Packages.jedi
    ];
    doCheck = false;
  };
in
{
  inherit xonshGrammar xonshExtension xonshLsp;
}
