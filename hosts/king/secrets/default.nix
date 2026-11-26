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
      vllm_api_key = {
        file = ../../../secrets/vllm_api_key.age;
        owner = "root";
        mode = "0400";
      };
      radiance_api_key = {
        file = ../../../secrets/radiance_api_key.age;
        # pi (running as zachary) reads this via `!cat` in models.json,
        # so it must be owned by the user.
        owner = "zachary";
        mode = "0400";
      };
      firecrawl_api_key = {
        file = ../../../secrets/firecrawl_api_key.age;
        owner = "zachary";
        mode = "0400";
      };
      openclaw_gateway_token = {
        file = ../../../secrets/openclaw_gateway_token.age;
        owner = "zachary";
        mode = "0400";
      };
    };
  };
}
