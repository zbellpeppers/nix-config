{...}: {
  xonsh = final: prev: {
    xonsh = let
      myPython = prev.python3.override {
        packageOverrides = pyFinal: pyPrev: {
          xonsh = pyFinal.callPackage ../modules/xonsh/unwrapped.nix {};
        };
      };
    in
      prev.callPackage ../modules/xonsh/package.nix {
        python3 = myPython;
      };
  };
}
