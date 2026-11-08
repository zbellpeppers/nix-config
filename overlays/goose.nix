final: prev: {
  goose-cli = prev.goose-cli.overrideAttrs (old: {
    nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [
      prev.zstd.dev
      prev.oniguruma.dev
    ];
    buildInputs = (old.buildInputs or [ ]) ++ [ prev.sqlite ];
    env = (old.env or { }) // {
      AWS_LC_SYS_USE_SYSTEM = "0";
      AWS_LC_FIPS_SYS_USE_SYSTEM = "0";
      PKG_CONFIG_PATH = "${prev.zstd.dev}/lib/pkgconfig:${prev.oniguruma.dev}/lib/pkgconfig:${old.env.PKG_CONFIG_PATH or ""}";
    };
    preBuild =
      (old.preBuild or "")
      + "\n"
      + "export AWS_LC_SYS_USE_SYSTEM=0\nexport AWS_LC_FIPS_SYS_USE_SYSTEM=0\n";
    doCheck = false;
  });

  goose-desktop = prev.goose-desktop.overrideAttrs (old: {
    nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [
      prev.zstd.dev
      prev.oniguruma.dev
    ];
    buildInputs = (old.buildInputs or [ ]) ++ [ prev.sqlite ];
    env = (old.env or { }) // {
      AWS_LC_SYS_USE_SYSTEM = "0";
      AWS_LC_FIPS_SYS_USE_SYSTEM = "0";
      PKG_CONFIG_PATH = "${prev.zstd.dev}/lib/pkgconfig:${prev.oniguruma.dev}/lib/pkgconfig:${old.env.PKG_CONFIG_PATH or ""}";
    };
    preBuild =
      (old.preBuild or "")
      + "\n"
      + "export AWS_LC_SYS_USE_SYSTEM=0\nexport AWS_LC_FIPS_SYS_USE_SYSTEM=0\n";
    doCheck = false;
  });
}
