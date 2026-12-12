# Self-maintained: anki-mcp-server (ankimcp/anki-mcp-server) — stdio MCP
# server bridging AI clients to Anki through AnkiConnect (default
# http://localhost:8765). Not in nixpkgs. Runtime prerequisite: Anki running
# with the Anki-Connect add-on (AnkiWeb code 2055492159).
#
# Call with: pkgs.callPackage modules.anki-mcp-server { }
#
# Update: bump `version` + the pinned commit, then re-hash both:
#   nix-prefetch-url --type sha256 <codeload url>   (nix hash convert --to sri)
#   nix shell nixpkgs#prefetch-npm-deps -c prefetch-npm-deps <archive>/package-lock.json
{
  lib,
  buildNpmPackage,
  fetchurl,
}:

buildNpmPackage (finalAttrs: {
  pname = "anki-mcp-server";
  version = "0.28.0";

  src = fetchurl {
    # v0.28.0 (dereferenced tag commit); explicit name — the codeload URL
    # ends in a bare SHA and the unpacker needs the .tar.gz extension
    name = "anki-mcp-server-${finalAttrs.version}.tar.gz";
    url = "https://codeload.github.com/ankimcp/anki-mcp-server/tar.gz/cba16a6dccbc31647d21f765d7da4480be242f32";
    hash = "sha256-p0ifMkGrjAOkcoRvNSp72taJzgo/shYb6cusAXIo92U=";
  };

  npmDepsHash = "sha256-C/p8dzOzFD7lg1KtircvgcJD+TQ84odXOEaNznW0NXc=";

  meta = {
    description = "MCP server for Anki via AnkiConnect: reviews, decks, notes and card creation";
    homepage = "https://github.com/ankimcp/anki-mcp-server";
    changelog = "https://github.com/ankimcp/anki-mcp-server/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = lib.licenses.mit;
    mainProgram = "anki-mcp-server";
    platforms = lib.platforms.all;
  };
})
