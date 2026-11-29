{ ... }: {
  age = {
    identityPaths = [
      "/home/zachary/.ssh/id_ed25519"
      "/etc/ssh/ssh_host_ed25519_key"
    ];
    secrets = {
      github_access_token = {
        file = ../../../secrets/github_access_token.age;
        owner = "zachary";
        mode = "0400";
      };
      radiance_api_key = {
        file = ../../../secrets/radiance_api_key.age;
        # pi (running as zachary) reads this via `!cat` in models.json,
        # so it must be owned by the user.
        owner = "zachary";
        mode = "0400";
      };
      radiance_oci_env = {
        file = ../../../secrets/radiance_oci_env.age;
        owner = "zachary";
        mode = "0400";
      };
      radiance_api_env = {
        file = ../../../secrets/radiance_api_env.age;
        owner = "zachary";
        mode = "0400";
      };
      openclaw_gateway_token = {
        file = ../../../secrets/openclaw_gateway_token.age;
        owner = "zachary";
        mode = "0400";
      };
      # Env file for the hindsight plugin: HINDSIGHT_LLM_API_KEY=<radiance key>.
      # Encrypted with ragenix for zachary + king (see secrets/secrets.nix).
      hindsight_api_env = {
        file = ../../../secrets/hindsight_api_env.age;
        owner = "zachary";
        mode = "0400";
      };
    };
  };
}
