{pkgs ? import <nixpkgs> {}}: let
  # 1. Create a custom Python version where 'xonsh' is your new local file
  myPython = pkgs.python3.override {
    packageOverrides = self: super: {
      xonsh = self.callPackage ./unwrapped.nix {};
    };
  };
in
  # 2. Call your wrapper using this custom Python
  pkgs.callPackage ./package.nix {
    python3 = myPython;
  }
