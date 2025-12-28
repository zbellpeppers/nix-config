let
  pkgs = import <nixpkgs> { };
  myUnwrappedXonsh = pkgs.python3Packages.callPackage ./xonsh.nix { };
  wrapper =
    {
      lib,
      python3,
      runCommand,
      extraPackages ? (ps: [ ]),
    }:
    let
      # Use YOUR custom xonsh here, not ps.xonsh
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
        # We need the unwrapped binary path for the symlink loop
        src = myUnwrappedXonsh;
      }
      ''
        mkdir -p $out/bin
        # Link the binaries from the Python environment (which are wrapped)
        # to the output directory.
        for bin in $src/bin/*; do
          ln -s ${pythonEnv}/bin/$(basename "$bin") $out/bin/
        done
      '';

in
# 3. Call the wrapper
pkgs.callPackage wrapper {
  python3 = pkgs.python3;
}
