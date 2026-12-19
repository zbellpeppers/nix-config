{
  inputs,
  pkgs,
  ...
}: {
  imports = [inputs.nix-hermes.homeManagerModules.default];

  programs.hermes-agent = {
    enable = true;
    desktop.enable = true;
  };

  services.hermes-agent = {
    enable = true;
    package = inputs.nix-hermes.lib.mkHermesAgent {
      inherit pkgs;
      # Only groups not already in the Nix venv's [all] extra (mcp, uvloop,
      # web, acp, google, ... ship unconditionally). documents* are the
      # only path to the docx/xlsx/pptx/pdf skills in a sealed venv.
      dependencyGroups = [
        "documents"
        "documents-pdf"
      ];
      ffmpeg = pkgs.ffmpeg;
      git = pkgs.git;
      openssh = pkgs.openssh;
    };
    # Radiance (local vLLM) as a named custom provider. No context_length /
    # reasoning declarations: Hermes discovers both from radiance's
    # /v1/models catalog. Key via key_cmd reusing the existing user-owned
    # agenix secret (same source pi's models.json uses) — no key value
    # ever lands in the Nix store or config.yaml.
    settings = {
      model = {
        provider = "radiance";
        default = "muse";
      };
      providers.radiance = {
        api = "http://127.0.0.1:8000/v1";
        transport = "chat_completions";
        key_cmd = "cat /run/agenix/radiance_api_key";
        default_model = "muse";
      };
    };
    # Gateway stays off: no messaging dependency group yet (it is not in
    # [all] and a sealed venv cannot lazy-install it). Re-add "messaging"
    # above and flip this on when a platform is wanted.
    gateway.enable = false;
  };
}
