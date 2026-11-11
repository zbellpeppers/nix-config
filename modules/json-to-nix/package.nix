{ pkgs }:
let
  lib = pkgs.lib;
in
pkgs.python3Packages.buildPythonApplication {
  pname = "json-to-nix";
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
    description = "Convert JSON settings files (e.g. Zed's settings.json) to Nix syntax";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "json-to-nix";
  };
}
