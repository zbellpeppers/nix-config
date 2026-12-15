# Self-maintained: kitsune-browser-mcp (junyeong-nero/kitsune) — MCP server
# that lets AI agents drive a Firefox-based browser (Firefox/Zen/LibreWolf/
# FireDragon) the user already has open, via the Kitsune WebExtension + a
# local bridge. Not in nixpkgs.
#
# The PyPI wrapper `kitsune-browser-mcp` has no modules of its own (a
# bypass-selection wheel over kitsune-browser's src/kitsune); this derivation
# builds the kitsune-browser PyPI sdist and postPatch-adds the wrapper's
# [project.scripts] entries. The `mcp` extra resolves to nixpkgs mcp_1
# (server requires mcp <2; nixpkgs `mcp` is 2.x). questionary/tomlkit serve
# the `setup` subcommand only; kept for parity with the wrapper's dep set.
#
# Runtime prerequisite: the Kitsune WebExtension installed in a Gecko 142+
# browser (FireDragon 162 qualifies). The MCP server spawns the bridge via
# `sys.executable -m kitsune.bridge` — no PATH dependency, no separate
# binary to locate.
#
# Call with the PYTHON scope (explicit-arg nixpkgs style):
#   pkgs.python3Packages.callPackage modules.kitsune-mcp { }
#
# Update: bump `version` (kitsune-browser and the wrapper release in
# lockstep), then re-hash the sdist:
#   nix store prefetch-file --json <sdist url>   (PyPI JSON: /pypi/kitsune-browser/<ver>/json)
{
  lib,
  buildPythonPackage,
  fetchPypi,
  # build-system
  hatchling,
  # runtime deps (kitsune-browser [project].dependencies + mcp extra +
  # kitsune-browser-mcp wrapper deps)
  httpx,
  mcp_1,
  pydantic,
  questionary,
  tomlkit,
  websockets,
}:
buildPythonPackage (finalAttrs: {
  pname = "kitsune-browser-mcp";
  version = "0.9.1";
  pyproject = true;

  src = fetchPypi {
    pname = "kitsune_browser";
    inherit (finalAttrs) version;
    hash = "sha256-vcKWfs5YP1E16R1pi88DnH5HoQkdAYM6pT7Vx4Bm8Jg=";
  };

  # Rename to the wrapper package (this derivation installs ITS commands; the
  # code is kitsune-browser's) and add the wrapper's entry points; the sdist's
  # own pyproject only defines kitsune-bridge. `kitsune` and
  # `kitsune-browser-mcp` both run kitsune.cli:main (no args = MCP server over
  # stdio).
  postPatch = ''
        substituteInPlace pyproject.toml \
          --replace-fail 'name = "kitsune-browser"' 'name = "kitsune-browser-mcp"' \
          --replace-fail 'kitsune-bridge = "kitsune.bridge:run"' 'kitsune = "kitsune.cli:main"
    kitsune-browser-mcp = "kitsune.cli:main"
    kitsune-bridge = "kitsune.bridge:run"'
  '';

  # --no-isolation builds: the backend must be an explicit nix dep
  build-system = [hatchling];

  # The server spawns the bridge and script worker as `sys.executable -m
  # kitsune.<mod>` — sys.executable is the bare nixpkgs interpreter, and the
  # wrapper's in-process site.addsitedir injection does NOT reach children;
  # the spawns pass os.environ through. Export the full site-packages closure
  # as PYTHONPATH from the two server wrappers, derived from the generated
  # .-wrapped (follows dep changes across rebuilds; fails loudly if the
  # wrapper format ever changes). kitsune-bridge needs no export: it IS the
  # bridge, its own addsitedir wrapper covers it.
  postFixup = ''
    wrapped=$out/bin/.kitsune-browser-mcp-wrapped
    spaths=$(grep -o "'[^']*site-packages'" "$wrapped" | tr -d "'" | paste -sd: -)
    test -n "$spaths"
    for prog in kitsune kitsune-browser-mcp; do
      sed -i "1a export PYTHONPATH='$spaths'" "$out/bin/$prog"
    done
  '';

  dependencies = [
    httpx
    mcp_1
    pydantic
    questionary
    tomlkit
    websockets
  ];

  meta = {
    description = "MCP server letting AI agents browse through the user's open Firefox-based browser (Kitsune extension + local bridge)";
    homepage = "https://github.com/junyeong-nero/kitsune";
    changelog = "https://github.com/junyeong-nero/kitsune/releases";
    license = lib.licenses.mit;
    mainProgram = "kitsune-browser-mcp";
    platforms = lib.platforms.all;
  };
})
