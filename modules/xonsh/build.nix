{ pkgs }:
let
  myUnwrappedXonsh = pkgs.python3Packages.callPackage ./xonsh.nix { };
  wrapper =
    {
      lib,
      python3,
      runCommand,
      extraPackages ? (ps: [ ]),
    }:
    let
      pythonEnv = python3.withPackages (ps: [ myUnwrappedXonsh ] ++ extraPackages ps);
    in
    runCommand "xonsh-${myUnwrappedXonsh.version}"
      {
        inherit (myUnwrappedXonsh)
          pname
          version
          meta
          passthru
          ;
        src = myUnwrappedXonsh;
      }
      ''
        mkdir -p $out/bin
        for bin in $src/bin/*; do
          ln -s ${pythonEnv}/bin/$(basename "$bin") $out/bin/
        done
      '';
in
pkgs.callPackage wrapper {
  python3 = pkgs.python3;
}
