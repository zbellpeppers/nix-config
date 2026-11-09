final: prev:
let
  override =
    pkg:
    pkg.overrideAttrs (old: {
      buildInputs = (old.buildInputs or [ ]) ++ [
        prev.aws-lc
        prev.zstd
      ];
    });
in
{
  rusty-path-of-building = override prev.rusty-path-of-building;
}
