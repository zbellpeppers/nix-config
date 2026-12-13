# Project exposure overrides for pi sessions launched in ~/nix-config —
# rendered to ~/nix-config/.pi/mcp.json by mcp/default.nix. Entries override
# enabled/exposure/toolExposure only; command/env are inherited from the
# same-named user-level server.
{
  # The NixOS rebuild loop is this project's mandatory workflow — pin its
  # tools direct so they never pay tool_search round-trips (pi-tools rule:
  # the loop must not sit fully deferred). Rest of nix-agent + all other
  # servers keep their user-level deferred defaults.
  "nix-agent" = {
    toolExposure = {
      eval_config = "direct";
      diff = "direct";
      switch = "direct";
    };
  };
}