{
  pkgs,
  lib,
  config,
  ...
}: let
  inherit ((import ./context.nix)) context;
  # Rendered from omni_fleet.yaml.in; @CONTEXT_*@ come from context.nix.
  fleet = pkgs.writeText "omni_fleet.yaml" (
    lib.replaceStrings
    [
      "@CONTEXT_MUSE@"
      "@CONTEXT_NEMOTRON_35_EMBED_1B@"
    ]
    [
      (toString context.muse)
      (toString context."nemotron-35-embed-1b")
    ]
    (builtins.readFile ./omni_fleet.yaml.in)
  );
in {
  # radiance-omni vLLM engine: https://github.com/rkcth/radiance-omni
  # (fork of StillDeadcode/radiance; .omni multimodal bundles, HATS profiles).
  # Replaces the radiance/ fleet (retained, unimported). Pinned to the
  # release the local .omni was built for; do not float to :latest.
  virtualisation.oci-containers.backend = "docker";
  virtualisation.oci-containers.containers.omni = {
    image = "ghcr.io/rkcth/radiance-omni:v3.1.1";
    user = "1000:100";
    cmd = [
      "--config"
      "/etc/radiance/omni_fleet.yaml"
    ];
    ports = ["0.0.0.0:8000:8000"];
    # Not secret (matches the compose file).
    environment = {
      ROCR_VISIBLE_DEVICES = "0";
      # Image bundles its own architectures/kernels/quantizers (incl.
      # museglimmer_ktq + nemotron35_embed); no host /plugins mount —
      # a stale host plugin dir searched first would shadow them.
      RADIANCE_HOME = "/opt/radiance/share/radiance";
      HSA_ENABLE_COREDUMP = "0";
    };
    devices = [
      "/dev/kfd:/dev/kfd"
      "/dev/dri:/dev/dri"
    ];
    environmentFiles = [config.age.secrets.radiance_oci_env.path];
    log-driver = "json-file";
    volumes = [
      "/var/lib/ai-models:/models:ro"
      "${fleet}:/etc/radiance/omni_fleet.yaml:ro"
      "/var/cache/radiance:/var/cache/radiance"
      "/var/lib/radiance/tier:/var/lib/radiance/tier"
    ];
    # Parity with INSTALL_AMD_DOCKER.md / the compose file.
    extraOptions = [
      # host networking, no NAT
      "--network=host"
      # render (303) and video (26) groups
      "--group-add"
      "303"
      "--group-add"
      "26"
      # Image rootfs may not grant memlock; unlimited, as in compose's ulimits
      "--ulimit"
      "memlock=-1"
      # No ROCm core dumps on abort (INSTALL_AMD_DOCKER.md)
      "--ulimit"
      "core=0:0"
      "--security-opt"
      "seccomp=unconfined"
      "--init"
      "--stop-timeout"
      "60"
      "--log-opt"
      "max-size=100m"
      "--log-opt"
      "max-file=5"
      "--health-cmd"
      "busybox wget -q -O /dev/null http://127.0.0.1:8000/health"
      "--health-interval"
      "30s"
      "--health-timeout"
      "5s"
      "--health-retries"
      "3"
      "--health-start-period"
      "15m"
    ];
  };
}
