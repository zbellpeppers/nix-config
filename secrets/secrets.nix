let
  zachary = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAiBbREJW37Mnp1bYUp1boVZYTVOTDQoI7t5gxsgEjlr";
  # users = [ zachary ];
  king = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOdxavG7+iTL/Zat1OXCSt4xgTPfeBBxKq+Nw79XmONG";
  # systems = [ king ];
in
{
  "github_access_token.age".publicKeys = [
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
  # ai-memory root bearer (LAN-exposed): env-format file for the service's
  # EnvironmentFile, plus the raw token the pi extension reads.
  "ai_memory_env.age".publicKeys = [
    zachary
    king
  ];
  "ai_memory_auth_token.age".publicKeys = [
    zachary
    king
  ];
}
