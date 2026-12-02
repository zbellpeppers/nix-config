let
  zachary = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAiBbREJW37Mnp1bYUp1boVZYTVOTDQoI7t5gxsgEjlr";
  # users = [ zachary ];
  king = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOy3yImBLDVLmm8ht4Sq/nsFsONUM9ca5zKz8Jek/foj";
  # systems = [ king ];
in {
  "github_access_token.age".publicKeys = [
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
  "openclaw_gateway_token.age".publicKeys = [
    zachary
    king
  ];
  "hindsight_api_env.age".publicKeys = [
    zachary
    king
  ];
  "lcm_api_env.age".publicKeys = [ zachary king ];
  # Mnemosyne embedding endpoint (radiance vLLM) API key, env format:
  # MNEMOSYNE_EMBEDDING_API_KEY=<key>.
  "mnemosyne_api_env.age".publicKeys = [ zachary king ];
  # "syncthing_pass.age".publicKeys = [ zachary ];
  # "secret2.age".publicKeys = users ++ systems;
}
