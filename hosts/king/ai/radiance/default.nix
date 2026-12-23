{
  pkgs,
  lib,
  config,
  ...
}: let
  inherit ((import ./context.nix)) context;
  # Rendered from rad_fleet.yaml.in; @CONTEXT_*@ come from context.nix.
  fleet = pkgs.writeText "rad_fleet.yaml" (
    lib.replaceStrings
    [
      "@CONTEXT_MUSE@"
      "@CONTEXT_QWEN@"
      "@CONTEXT_NEMOTRON_35_EMBED_1B@"
    ]
    [
      (toString context.muse)
      (toString context.qwen)
      (toString context."nemotron-35-embed-1b")
    ]
    (builtins.readFile ./rad_fleet.yaml.in)
  );
in {
  # radiance vLLM engine: https://codeberg.org/StillDeadcode/radiance
  virtualisation.oci-containers.backend = "docker";
  virtualisation.oci-containers.containers.radiance = {
    image = "stilldeadcode/radiance:2.12.1"; # Track radiance releases per ktq plugin support
    user = "1000:100";
    cmd = [
      "--config"
      "/etc/radiance/rad_fleet.yaml"
    ];
    ports = ["0.0.0.0:8000:8000"];
    # Not secret (matches the compose file).
    environment = {
      ROCR_VISIBLE_DEVICES = "0";
      RADIANCE_HOME = "/plugins:/opt/radiance/share/radiance";
    };
    devices = [
      "/dev/kfd:/dev/kfd"
      "/dev/dri:/dev/dri"
    ];
    environmentFiles = [config.age.secrets.radiance_oci_env.path];
    log-driver = "json-file";
    volumes = [
      "/var/lib/ai-models:/models:ro"
      "${fleet}:/etc/radiance/rad_fleet.yaml:ro"
      "/home/zachary/nix-config/hosts/king/ai/radiance/templates:/chat-templates:ro"
      "/var/cache/radiance:/var/cache/radiance"
      "/var/lib/radiance/tier:/var/lib/radiance/tier"
      "/home/zachary/Downloads/oot-plugins:/plugins:ro"
    ];
    # Parity with the compose file (init, ulimits, logging, healthcheck).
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
