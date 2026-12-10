# Self-maintained: opnsense-mcp-server (lucamarien/opnsense-mcp-server) —
# secure stdio MCP server for the OPNsense firewall REST API (read-only by
# default, dangerous endpoints hard-blocked). Not in nixpkgs.
#
# Deps: the sibling fastmcp-slim.nix shim (nixpkgs' fastmcp/fastmcp-slim are
# `broken` against nixpkgs' mcp 2.x; fastmcp 3.x requires mcp <2 — see that
# file's header) + httpx (the server's api_client imports it directly).
#
# Call with the PYTHON scope (explicit-arg nixpkgs style):
#   pkgs.python3Packages.callPackage modules.opnsense-mcp-server { }
#
# Update: bump `version`, then re-hash the PyPI sdist:
#   nix-prefetch-url --type sha256 <sdist url>   (PyPI JSON: /pypi/opnsense-mcp-server/<ver>/json)
#   nix hash convert --to sri --hash-algo sha256 <hash>
{
  lib,
  buildPythonPackage,
  fetchPypi,
  callPackage,
  # build-system
  hatchling,
  httpx,
}:

buildPythonPackage (finalAttrs: {
  pname = "opnsense-mcp-server";
  version = "0.4.2";
  pyproject = true;

  src = fetchPypi {
    pname = "opnsense_mcp_server";
    inherit (finalAttrs) version;
    hash = "sha256-J6iDnqmcDxEVlXlV2+3qfkKs/np63adDtCiwVXe4wfc=";
  };

  # --no-isolation builds: the backend must be an explicit nix dep
  build-system = [ hatchling ];

  dependencies = [
    (callPackage ./fastmcp-slim.nix { })
    httpx
  ];

  # upstream tests need pytest-asyncio (not in nixpkgs); import-smoke instead
  doCheck = false;
  pythonImportsCheck = [ "opnsense_mcp" ];

  # upstream declares a runtime dep on the `fastmcp` distribution, but we
  # supply the `fastmcp-slim` distribution (same `fastmcp` module, see the
  # mcp 2.x breakage in fastmcp-slim.nix) — the name check would false-fail.
  # pythonImportsCheck above proves the module resolves.
  dontCheckRuntimeDeps = true;

  meta = {
    description = "Secure MCP server for managing OPNsense firewalls through AI assistants";
    homepage = "https://github.com/lucamarien/opnsense-mcp-server";
    changelog = "https://github.com/lucamarien/opnsense-mcp-server/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = lib.licenses.mit;
    mainProgram = "opnsense-mcp";
    platforms = lib.platforms.all;
  };
})
