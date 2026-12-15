final: prev: let
  override = pkg:
    pkg.overrideAttrs (old: {
      buildInputs =
        (old.buildInputs or [])
        ++ [
          prev.sqlite
          prev.zstd
          prev.oniguruma
          prev.aws-lc
        ];
    });
in {
  cosmic-ext-applet-weather = override prev.cosmic-ext-applet-weather;
  cosmic-ext-applet-minimon = override prev.cosmic-ext-applet-minimon;
  rusty-path-of-building = override prev.rusty-path-of-building;
}
