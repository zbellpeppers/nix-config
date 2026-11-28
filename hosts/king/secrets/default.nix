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
      # Postgres role password for the hindsight DB. Owned by postgres (not
      # zachary) so only the postgres user can read it; the
      # hindsight-pg-password oneshot applies it at activation.
      postgres_vector_password = {
        file = ../../../secrets/postgres_vector_password.age;
        owner = "postgres";
        mode = "0400";
      };
      hindsight_api_env = {
        file = ../../../secrets/hindsight_api_env.age;
        owner = "zachary";
        mode = "0400";
      };
    };
  };
}
