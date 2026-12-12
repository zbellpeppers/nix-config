# Self-maintained: arxiv-mcp-server (blazickjp/arxiv-mcp-server) — local MCP
# server for arXiv literature work: search, download, original-LaTeX section
# reads, BibTeX from arXiv metadata, topic watches. Not in nixpkgs.
#
# Deps: nixpkgs' `mcp` is 2.x but this server pins mcp<2.0.0 — use `mcp_1`
# (same `mcp` pname, 1.29.0). Optional extras (pdf/pro) deliberately omitted.
#
# Call with the PYTHON scope (explicit-arg nixpkgs style):
#   pkgs.python3Packages.callPackage modules.arxiv-mcp-server { }
#
# Update: bump `version`, then re-hash the PyPI sdist:
#   nix store prefetch-file --json <sdist url>   (PyPI JSON: /pypi/arxiv-mcp-server/<ver>/json)
{
  lib,
  buildPythonPackage,
  fetchPypi,
  # build-system
  hatchling,
  # runtime deps (pyproject [project].dependencies)
  aiofiles,
  aiohttp,
  anyio,
  arxiv,
  httpx,
  lxml,
  mcp_1,
  pydantic,
  pydantic-settings,
  python-dateutil,
  python-dotenv,
  requests,
  sse-starlette,
  starlette,
  uvicorn,
}:

buildPythonPackage (finalAttrs: {
  pname = "arxiv-mcp-server";
  version = "0.8.2";
  pyproject = true;

  src = fetchPypi {
    pname = "arxiv_mcp_server";
    inherit (finalAttrs) version;
    hash = "sha256-4nuzQgmh1yUwW3LzhaT3q/J+QE7vgp4ma98ztntBhyI=";
  };

  # --no-isolation builds: the backend must be an explicit nix dep
  build-system = [ hatchling ];

  dependencies = [
    aiofiles
    aiohttp
    anyio
    arxiv
    httpx
    lxml
    mcp_1
    pydantic
    pydantic-settings
    python-dateutil
    python-dotenv
    requests
    sse-starlette
    starlette
    uvicorn
  ];

  # upstream tests need pytest-asyncio/aioresponses and hit the network; import-smoke instead
  doCheck = false;
  pythonImportsCheck = [ "arxiv_mcp_server" ];

  meta = {
    description = "Local MCP server for arXiv literature work: search, downloads, LaTeX section reads, BibTeX";
    homepage = "https://github.com/blazickjp/arxiv-mcp-server";
    license = lib.licenses.asl20;
    mainProgram = "arxiv-mcp-server";
    platforms = lib.platforms.all;
  };
})
