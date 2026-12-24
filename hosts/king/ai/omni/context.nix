# Single source of truth for model context lengths (omni max-model-len).
# Consumed by omni/default.nix (renders omni_fleet.yaml) and
# home-manager/king/pi/default.nix (contextWindow). Change a value here only.
{
  context = {
    muse = 262144;
    nemotron-35-embed-1b = 32768;
  };
}
