{
  inputs,
  pkgs,
  ...
}: let
  system = pkgs.stdenv.hostPlatform.system;
  hermesPackage = inputs.hermes-agent.packages.${system}.default.override {version = "1.0.8";};
in {
  imports = [inputs.hermes-agent.homeManagerModules.default];

  programs.hermes-agent = {
    enable = true;
    package = hermesPackage;
    # Desktop app: launcher carries HERMES_HOME itself; runs its own
    # backend (backend.mode = "none"), so it owns ~/.hermes while ad-hoc.
    desktop.enable = true;
  };

  # AD-HOC PHASE: services disabled so no activation writes ~/.hermes/.managed
  # and the desktop launcher sets no HERMES_MANAGED — every config write
  # (desktop settings panes, `hermes config set`) is blocked while managed.
  # After configuring manually, re-enable this and declare the resulting
  # config.yaml via `settings` (activation deep-merges, preserving keys).
  # One-off after switching: `rm ~/.hermes/.managed` (stale marker persists).
  services.hermes-agent.enable = false;
}
