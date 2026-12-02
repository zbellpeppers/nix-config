# Python packages for the hermes venv, as a plain function (not a module):
#
#   import ./python { inherit inputs pkgs; }
#
# returns { hermesBase; extraPythonPackages; } for service.nix to use.
#
# Why a plain function and not a module: these values feed exactly one
# option (services.hermes-agent.package). There is no option of their own
# to declare, so a let-block in a file is the smallest container.
{ inputs, pkgs, ... }:
let
  # Mnemosyne — local-first memory provider (marketplace id: mnemosyne,
  # pinned to the marketplace commit). Repo root = `mnemosyne-memory` core;
  # integrations/hermes = the `mnemosyne-hermes` provider plugin.
  #
  # Both are pip-style packages with entry points, so they go into the sealed
  # venv via extraPythonPackages — not extraPlugins: entry points
  # self-register, and a memory provider is `kind: exclusive`, activated
  # solely by memory.provider.
  mnemosyneFetch = pkgs.fetchFromGitHub {
    owner = "mnemosyne-oss";
    repo = "mnemosyne";
    name = "mnemosyne";
    rev = "7106311a95683cbb908b1f4f0f9f4df034aad50b";
    hash = "sha256-MPcFeiYgBgDiw8R9OGvVtkR06ZhqGB1oRYayVILIdPY=";
  };

  # Base hermes package, `full` variant (upstream's complete optional dep
  # groups); also the source of the interpreter the venv is locked to.
  hermesBase = inputs.hermes-agent.packages."x86_64-linux".default;

  # Interpreter the hermes venv is locked to. The venv builder
  # (nix/python.nix) SILENTLY drops any extraPythonPackages built for a
  # different interpreter — injected packages must use THIS one, and must be
  # buildPythonPackage (buildPythonApplication sets pythonModule = false and
  # is dropped too).
  hermesPython = hermesBase.passthru.python;
  hermesPythonPackages = hermesPython.pkgs;

  # PyYAML is deliberately kept OUT of propagatedBuildInputs: the sealed venv
  # already ships it, and checkPackageCollisions fails the build on any
  # overlap. dontCheckRuntimeDeps silences the hook that would demand it.
  mnemosyneMemory = hermesPythonPackages.buildPythonPackage {
    pname = "mnemosyne-memory";
    version = "4.0.0";
    src = mnemosyneFetch;
    format = "pyproject";
    # Build backend (setuptools.build_meta); without it pypaBuildPhase fails
    # with "Backend not available".
    nativeBuildInputs = [ hermesPythonPackages.setuptools ];
    dontCheckRuntimeDeps = true;
    # [embeddings] extra omitted: embeddings go through the radiance vLLM
    # API (MNEMOSYNE_EMBEDDING_API_URL in service.nix), not local ONNX models.
    propagatedBuildInputs = [ hermesPythonPackages."sqlite-vec" ];
  };

  mnemosyneHermes = hermesPythonPackages.buildPythonPackage {
    pname = "mnemosyne-hermes";
    version = "0.7.7";
    src = "${mnemosyneFetch}/integrations/hermes";
    format = "pyproject";
    # Build backend, as above.
    nativeBuildInputs = [ hermesPythonPackages.setuptools ];
    dontCheckRuntimeDeps = true;
    propagatedBuildInputs = [ mnemosyneMemory ];
  };
in
{
  hermesBase = hermesBase;
  extraPythonPackages = [
    mnemosyneMemory
    mnemosyneHermes
  ];
}
