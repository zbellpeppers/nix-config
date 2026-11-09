final: prev:
let
  override =
    pkg:
    pkg.overrideAttrs (old: {
      buildInputs = (old.buildInputs or [ ]) ++ [
        prev.sqlite
        prev.zstd
        prev.oniguruma
        prev.aws-lc
      ];
    });
in
{
  goose-cli = override prev.goose-cli;
  goose-desktop = override prev.goose-desktop;
}
