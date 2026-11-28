{
  buildZedRustExtension,
  buildZedGrammar,
  fetchFromGitHub,
}:

buildZedRustExtension {
  name = "xonsh";
  version = "0.2.0";
  src = ./extensions/xonsh;

  cargoHash = "sha256-04EMIT1z8AQhmwTAJD/mQBTJbZgLQ2giCKINxKTDb1A=";

  grammars = [
    (buildZedGrammar (finalAttrs: {
      name = "xonsh";
      version = "956a48a6c2a5644ccdb274d918355718b1ea41b5";

      src = fetchFromGitHub {
        owner = "FoamScience";
        repo = "tree-sitter-xonsh";
        rev = finalAttrs.version;
        hash = "sha256-Wb/kTKRD/pU0KbjsMbdjFZtKwwCfxjDe1VhsQFMqc58=";
      };
    }))
  ];
}
