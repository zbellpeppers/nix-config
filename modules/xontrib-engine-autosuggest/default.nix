# Self-maintained xontrib: fish-style gray autosuggestions (history first,
# xonsh completion-engine fallback). Loaded via rc.xsh; installed through
# modules/xonsh-xontribs.nix into the interactive xonsh env.
{
  lib,
  python3Packages,
}: let
  inherit (python3Packages) buildPythonPackage setuptools;
in
buildPythonPackage rec {
  pname = "xontrib-engine-autosuggest";
  version = "0.1.0";
  pyproject = true;

  src = ./.;

  build-system = [ setuptools ];

  meta = {
    description = "Fish-style autosuggestions for xonsh: history first, completion-engine fallback";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
  };
}