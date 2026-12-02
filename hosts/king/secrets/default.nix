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
      lcm_api_env = {
        file = ../../../secrets/lcm_api_env.age;
        owner = "zachary";
        mode = "0400";
      };
      # Mnemosyne semantic embeddings: MNEMOSYNE_EMBEDDING_API_KEY in env
      # format. Same radiance vLLM endpoint/key as lcm_api_env.
      mnemosyne_api_env = {
        file = ../../../secrets/mnemosyne_api_env.age;
        owner = "zachary";
        mode = "0400";
      };
      context7_api_env = {
        file = ../../../secrets/context7_api_env.age;
        owner = "zachary";
        mode = "0400";
      };
    };
  };
}
