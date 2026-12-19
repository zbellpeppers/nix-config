{
  inputs,
  pkgs,
  ...
}: {
  imports = [inputs.nix-hermes.homeManagerModules.default];

  programs.hermes-agent.enable = true;

  services.hermes-agent = {
    enable = true;
    # Slim baseline: messaging-only venv (Telegram/Discord/Slack) on
    # nix-hermes-agent's minimal build; ffmpeg/git/openssh shared from
    # nixpkgs. Version pinned explicitly — the wrapper stamps it from its
    # release.nix, and .override preserves that stamp + its patches.
    package = (inputs.nix-hermes.lib.mkHermesAgent {
      inherit pkgs;
      dependencyGroups = ["messaging"];
    }).override {version = "1.0.7";};
    # No provider secret yet: gateway off (Restart=always would flap
    # without a key). Next step: agenix hermes-env + settings.model.default,
    # then gateway.enable = true.
    gateway.enable = false;
  };
}
