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
        # No live consumer since pi's 2026-12-08 retirement (radiance serves
        # loopback no-auth); mount kept — removal pending user decision.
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
      # ai-memory secrets. ai_memory_env is the EnvironmentFile the service
      # reads (systemd parses it as root before setuid): root bearer, recovery
      # token, token pepper, secure-cookie flag. Owner zachary (0400) so the
      # user shell can export AI_MEMORY_AUTH_TOKEN for root-tier CLI admin
      # calls (finalize-session etc.) — systemd reads it as root regardless.
      # ai_memory_pi_key is the user-scoped aim_ credential hermes' hook CLI
      # symlinks to ~/.local/share/ai-memory/auth-tokens/default (legacy name:
      # pi was the original consumer; hermes shares the key).
      ai_memory_env = {
        file = ../../../secrets/ai_memory_env.age;
        owner = "zachary";
        mode = "0400";
      };
      ai_memory_pi_key = {
        file = ../../../secrets/ai_memory_pi_key.age;
        owner = "zachary";
        mode = "0400";
      };
      # hermes gateway environmentFiles: AI_MEMORY_TOKEN bearer for the
      # ai-memory MCP connection (env format, read by the user service).
      hermes_env = {
        file = ../../../secrets/hermes_env.age;
        owner = "zachary";
        mode = "0400";
      };
    };
  };
}
