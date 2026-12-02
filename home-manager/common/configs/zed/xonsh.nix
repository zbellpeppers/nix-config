# Xonsh for Zed: tree-sitter grammar + extension.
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
in
{
  inherit xonshGrammar xonshExtension;
}
