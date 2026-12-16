let
  zachary = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAiBbREJW37Mnp1bYUp1boVZYTVOTDQoI7t5gxsgEjlr";
  # users = [ zachary ];
  king = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIUy87A6QmiptExKjktLlsOiWcHTenkaiVcmHNn/UHCq";
  # systems = [ king ];
in {
  "github_access_token.age".publicKeys = [
    zachary
    king
  ];
  "trilium_api_key.age".publicKeys = [
    zachary
    king
  ];
  "opnsense_api.age".publicKeys = [
    zachary
    king
  ];
  "radiance_api_key.age".publicKeys = [
    zachary
    king
  ];
  "radiance_oci_env.age".publicKeys = [
    zachary
    king
  ];
  "radiance_api_env.age".publicKeys = [
    zachary
    king
  ];
  "lcm_api_env.age".publicKeys = [
    zachary
    king
  ];
  "mnemosyne_api_env.age".publicKeys = [
    zachary
    king
  ];
  "context7_api_env.age".publicKeys = [
    zachary
    king
  ];
  "restic_backup_password.age".publicKeys = [
    zachary
    king
  ];
  "anki_sync_password.age".publicKeys = [
    zachary
    king
  ];
  # ai-memory: env-format file for the service's EnvironmentFile (root
  # bearer, recovery token, pepper, secure cookie — sealed, root-only), plus
  # the user-scoped aim_ key the pi extension symlinks to
  # ~/.local/share/ai-memory/auth-token.
  "ai_memory_env.age".publicKeys = [
    zachary
    king
  ];
  "ai_memory_pi_key.age".publicKeys = [
    zachary
    king
  ];
  # hermes: env-format file for the gateway's environmentFiles — carries
  # AI_MEMORY_TOKEN, the bearer for hermes' ai-memory MCP connection.
  # Reuses the same user-scoped aim_ key as pi's extension, by design.
  "hermes_env.age".publicKeys = [
    zachary
    king
  ];
  # hermes trilium MCP: env-format file (TRILIUM_API_KEY) rendered into the
  # Authorization header at connect time; KEY=value mirror of the raw
  # trilium_api_key token pi consumes via !command.
  "hermes_trilium_env.age".publicKeys = [
    zachary
    king
  ];
}
