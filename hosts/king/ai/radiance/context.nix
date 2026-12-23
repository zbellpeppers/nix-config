# Single source of truth for model context lengths (radiance max-model-len).
# Consumed by radiance/default.nix (renders rad_fleet.yaml) and
# home-manager/king/pi/default.nix (contextWindow). Change a value here only.
{
  context = {
    muse = 327680;
    qwen = 262144;
    nemotron-35-embed-1b = 32768;
  };
}
