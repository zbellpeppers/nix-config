# Single source of truth for model context lengths (omni max-model-len).
# Consumed by omni/default.nix (renders omni_fleet.yaml) and
# home-manager/king/pi/default.nix (contextWindow). Change a value here only.
{
  context = {
    # muse-glimmer-1.5-30b-ktq-m500-tp1-v1.omni: verified up to 128K ctx
    # (INSTALL_AMD_DOCKER.md); the radiance .rad entry ran 327680.
    muse = 131072;
    nemotron-35-embed-1b = 32768;
  };
}
