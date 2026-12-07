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
      lcm_api_env = {
        file = ../../../secrets/lcm_api_env.age;
        owner = "zachary";
        mode = "0400";
      };
      # Mnemosyne embeddings: MNEMOSYNE_EMBEDDING_API_KEY (env format); same
      # radiance endpoint/key as lcm_api_env.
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
      # restic repo password; read by restic-backups-king.service (runs as root).
      restic_backup_password = {
        file = ../../../secrets/restic_backup_password.age;
        owner = "root";
        mode = "0400";
      };
    };
  };
}
