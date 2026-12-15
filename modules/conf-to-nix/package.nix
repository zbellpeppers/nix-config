{pkgs}: let
  lib = pkgs.lib;
in
  pkgs.python3Packages.buildPythonApplication {
    pname = "conf-to-nix";
    version = "1.0.0";
    src = ./.;
    format = "python";

    # source build: produce the wheel that pypa-install-hook expects in dist/
    buildPhase = "python3 setup.py bdist_wheel";
    nativeBuildInputs = with pkgs.python3Packages; [
      setuptools
      wheel
    ];
    meta = {
      description = "Convert JSON or TOML settings files to Nix syntax";
      license = lib.licenses.mit;
      platforms = lib.platforms.linux;
      mainProgram = "conf-to-nix";
    };
  }
