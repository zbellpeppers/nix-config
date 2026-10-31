# configuration.nix
{ ... }:
{
  services.openclaw = {
    enable = true;
    domain = "openclaw.bpf.onl";

    # Model provider
    modelProvider = "anthropic";

    # Tool security (defaults shown — you don't need to set these)
    toolSecurity = "allowlist";
    toolAllowlist = [
      "read"
      "write"
      "edit"
      "web_search"
      "web_fetch"
      "message"
      "tts"
    ];
  };
}
