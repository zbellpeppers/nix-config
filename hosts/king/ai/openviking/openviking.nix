{
  config,
  ...
}:

{
  # OpenViking context-database server — self-hosted memory backend for the
  # Hermes openviking memory provider (see
  # home-manager/king/hermes/default.nix).
  #
  # Tracked here: the container definition and ov.conf (no secrets — the
  # api_key inside ov.conf is ${RADIANCE_API_KEY}, injected from the ragenix
  # secret via environmentFiles). The database, workspace data and CLI config
  # are runtime data in /home/zachary/.openviking and are deliberately NOT in
  # this repo.
  virtualisation.oci-containers.containers.openviking = {
    image = "ghcr.io/volcengine/openviking:latest";

    # Host networking: ov.conf points its embedding/VLM calls at
    # http://127.0.0.1:8000/v1 (radiance), which is unreachable from a
    # bridge-networked container. Same approach as the radiance container.
    # With --network=host the `ports` mapping is ignored; the server binds
    # the host's own 127.0.0.1:1933 via OPENVIKING_SERVER_HOST, so exposure
    # stays loopback-only.

    # The image bundles VikingBot and starts it by default; a memory backend
    # needs neither. OPENVIKING_SERVER_HOST is load-bearing: the entrypoint
    # passes it as --host, which overrides server.host in ov.conf; without it
    # the server binds 0.0.0.0 and the dev-auth security check kills it before
    # it becomes healthy (crash-loop).
    environment = {
      OPENVIKING_WITH_BOT = "0";
      OPENVIKING_SERVER_HOST = "127.0.0.1";
    };

    # The same radiance key serves chat and embeddings. ov.conf references it
    # via ${RADIANCE_API_KEY}; it is never baked into the image or the repo.
    environmentFiles = [ config.age.secrets.radiance_api_env.path ];

    volumes = [
      # Persistent data (database, workspace, CLI config) — deliberately NOT
      # in this repo.
      "/home/zachary/.openviking:/app/.openviking"
      # Tracked config, no secrets.
      "/home/zachary/nix-config/hosts/king/ai/openviking/ov.conf:/app/.openviking/ov.conf:ro"
    ];

    log-driver = "json-file";
    extraOptions = [
      # See the comment at the top of this definition.
      "--network=host"
      # Parity with the radiance container's logging/usage settings.
      "--log-opt"
      "max-size=100m"
      "--log-opt"
      "max-file=5"
    ];
  };
}
