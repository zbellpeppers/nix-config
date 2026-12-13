# Project exposure overrides for pi sessions launched in ~/nix-config —
# rendered to ~/nix-config/.pi/mcp.json by mcp/default.nix. Entries override
# enabled/exposure/toolExposure only; command/env are inherited from the
# same-named user-level server.
{
  # The rebuild loop tools stay direct: no tool_search round-trips mid-loop.
  # check is ladder step 2 (eval_config → check → diff → switch).
  "nix-agent" = {
    toolExposure = {
      eval_config = "direct";
      check = "direct";
      diff = "direct";
      switch = "direct";
    };
  };
  # `nix` (packages/options/flakes/cache/store queries) direct — it's the
  # daily data tool here; `nix_versions` (NixHub history) stays deferred.
  "mcp-nixos" = {
    toolExposure = {
      nix = "direct";
    };
  };
}
