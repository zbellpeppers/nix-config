{ ... }: {
  age = {
    identityPaths = [ "/home/zachary/.ssh/id_ed25519" ];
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
        owner = "root";
        mode = "0400";
      };
      firecrawl_api_key = {
        file = ../../../secrets/firecrawl_api_key.age;
        owner = "zachary";
        mode = "0400";
      };
      miniflux_admin = {
        file = ../../../secrets/miniflux_admin.age;
        owner = "root";
        mode = "0400";
      };
      openclaw_gateway_token = {
        file = ../../../secrets/openclaw_gateway_token.age;
        owner = "zachary";
        mode = "0400";
      };
      openclaw_discord_bot_token = {
        file = ../../../secrets/openclaw_discord_bot_token.age;
        owner = "zachary";
        mode = "0400";
      };
      openclaw_radiance_api_key = {
        file = ../../../secrets/openclaw_radiance_api_key.age;
        owner = "zachary";
        mode = "0400";
      };
    };
  };
}
