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
      opnsense_api = {
        file = ../../../secrets/opnsense_api.age;
        owner = "zachary";
        mode = "0400";
      };
      radiance_api_key = {
        file = ../../../secrets/radiance_api_key.age;
        # pi reads this via `!cat` in models.json; must be user-owned.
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
      context7_api_env = {
        file = ../../../secrets/context7_api_env.age;
        owner = "zachary";
        mode = "0400";
      };
    };
  };
}
