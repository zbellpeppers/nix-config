# Self-maintained fastmcp-slim 3.4.13.
#
# Why not python3Packages.fastmcp / fastmcp-slim: upstream fastmcp 3.x
# requires mcp>=1.24,<2.0, but nixpkgs' `mcp` is 2.3.0 — nixpkgs marks
# fastmcp-slim `broken` under mcp 2.x, and the constraint is real (fastmcp
# 4.x is the mcp-2 line; consumers pinned to <4 cannot move). nixpkgs keeps
# `mcp_1` (1.29.0) precisely for this, so we build against that.
#
# Lives next to its only consumer (opnsense-mcp-server); promote to the
# registry if a second consumer appears. Call with the PYTHON scope:
#   pkgs.python3Packages.callPackage ./fastmcp-slim.nix { }
#
# Update: bump `version`, re-hash the PyPI sdist (see sibling default.nix).
{
  lib,
  buildPythonPackage,
  fetchPypi,
  # build-system
  hatchling,
  uv-dynamic-versioning,
  # base deps + the "mcp" + "server" extras from upstream
  # fastmcp_slim/pyproject.toml. The server extra is required at import time:
  # fastmcp.server.context imports uncalled_for, etc. (the lean base+mcp set
  # fails with ModuleNotFoundError on first run). The client extra (OAuth)
  # stays out — the consumer is stdio-only.
  platformdirs,
  pydantic,
  pydantic-settings,
  python-dotenv,
  rich,
  typing-extensions,
  # mcp extra — mcp_1 because upstream requires mcp>=1.24,<2.0
  certifi,
  exceptiongroup,
  httpx,
  mcp_1,
  opentelemetry-api,
  starlette,
  # server extra
  authlib,
  cyclopts,
  griffelib,
  joserfc,
  jsonref,
  jsonschema-path,
  openapi-pydantic,
  packaging,
  py-key-value-aio,
  pyperclip,
  python-multipart,
  pyyaml,
  uncalled-for,
  uvicorn,
  watchfiles,
  websockets,
}:

buildPythonPackage (finalAttrs: {
  pname = "fastmcp-slim";
  version = "3.4.13";
  pyproject = true;

  src = fetchPypi {
    pname = "fastmcp_slim";
    inherit (finalAttrs) version;
    hash = "sha256-F4ATMYrBylNpc7/x2eVWQ6Z6MQyU4J7ekaU7yqmHvqg=";
  };

  # --no-isolation builds: the backend must be an explicit nix dep
  build-system = [
    hatchling
    uv-dynamic-versioning
  ];

  # lib.flatten: the py-key-value-aio extras are nested lists; an unflattened
  # nested list breaks propagatedBuildInputs (runtime-deps check then sees
  # nothing installed)
  dependencies = lib.flatten [
    platformdirs
    pydantic
    pydantic-settings
    python-dotenv
    rich
    typing-extensions
    certifi
    exceptiongroup
    httpx
    mcp_1
    opentelemetry-api
    starlette
    authlib
    cyclopts
    griffelib
    joserfc
    jsonref
    jsonschema-path
    openapi-pydantic
    packaging
    py-key-value-aio
    # upstream's client/server extras pull these key-value stores; the
    # memory store needs cachetools, the filetree/keyring stores their own
    # transitives — the nixpkgs extras lists carry them all
    py-key-value-aio.optional-dependencies.filetree
    py-key-value-aio.optional-dependencies.keyring
    py-key-value-aio.optional-dependencies.memory
    pyperclip
    python-multipart
    pyyaml
    uncalled-for
    uvicorn
    watchfiles
    websockets
  ];

  doCheck = false;
  pythonImportsCheck = [ "fastmcp" ];

  meta = {
    description = "Dependency-slim FastMCP package (pinned to mcp 1.x for fastmcp 3.x consumers)";
    homepage = "https://github.com/PrefectHQ/fastmcp/tree/main/fastmcp_slim";
    license = lib.licenses.asl20;
    mainProgram = "fastmcp";
    platforms = lib.platforms.all;
  };
})
