# Self-maintained override of nixpkgs' mcp-nixos: swaps the `nix` tool's
# upstream docstring (~920 tok — the fleet's largest single direct-tool
# cost) for the condensed description.txt (~440 tok). Anchor-asserted
# patch (pattern: pi/ai-memory/ai-memory-patch-bridge.py) — an mcp-nixos
# bump that moves the docstring boundaries fails the build loudly.
#
# Call: pkgs.callPackage modules.mcp-nixos { }
{
  pkgs,
  python3,
}:
pkgs.mcp-nixos.overrideAttrs (
  finalAttrs: prevAttrs: {
    nativeBuildInputs = (prevAttrs.nativeBuildInputs or []) ++ [python3];
    postPatch =
      (prevAttrs.postPatch or "")
      + ''
        python3 ${./patch-description.py} ${./description.txt}
      '';
  }
)
