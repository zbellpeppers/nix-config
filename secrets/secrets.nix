let
  zachary = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAiBbREJW37Mnp1bYUp1boVZYTVOTDQoI7t5gxsgEjlr";
  # users = [ zachary ];

  # king = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIG4fc2aQSV/Uwq1/cvswakzC/XZ03XXH6W8FXPTG2ckD";
  # systems = [ king ];
in
{
  "github_access_token.age".publicKeys = [ zachary ];
  "vllm_api_key.age".publicKeys = [ zachary ];
  "radiance_api_key.age".publicKeys = [ zachary ];
  "firecrawl_api_key.age".publicKeys = [ zachary ];
  "miniflux_admin.age".publicKeys = [ zachary ];
  "openclaw_gateway_token.age".publicKeys = [ zachary ];
  "openclaw_discord_bot_token.age".publicKeys = [ zachary ];
  "openclaw_radiance_api_key.age".publicKeys = [ zachary ];
  # "syncthing_pass.age".publicKeys = [ zachary ];
  # "secret2.age".publicKeys = users ++ systems;
}
