{
  inputs,
  lib,
  pkgs,
  ...
}:
let
  aiMemory = inputs.ai-memory.packages.${pkgs.system}.default;
  # Generated like pi's extension (home-manager/king/pi/default.nix):
  # install-hooks writes the OpenClaw plugin package; the runtime
  # `openclaw plugins install --link` step is skipped (no CLI in the
  # sandbox) and replaced by config.plugins.load.paths below.
  aiMemoryOpenclawPlugin = pkgs.runCommand "ai-memory-openclaw-plugin" { } ''
    mkdir -p $TMP/home $TMP/plugin
    HOME=$TMP/home ${lib.getExe aiMemory} \
      install-hooks --agent openclaw --apply \
      --server-url http://127.0.0.1:49374 \
      --config-file $TMP/plugin
    mkdir -p $out
    cp $TMP/plugin/package.json $TMP/plugin/openclaw.plugin.json $TMP/plugin/index.ts $out/
  '';

  # Skills tree baked into one store path; OpenClaw discovers SKILL.md at
  # any depth under an extraDirs root (<=6 levels), so the pi-style
  # category layout works as-is. Adding a skill = adding a directory.
  skillsBundle = pkgs.runCommand "openclaw-skills" { } ''
    cp -r ${./skills}/. $out/
  '';
in
{
  imports = [
    inputs.nix-openclaw.homeManagerModules.openclaw
    ./mcp.nix
  ];

  # Nothing else references the generated plugin derivation (raw load.paths
  # are plain strings), so pin it here or it never gets built.
  home.packages = [ aiMemoryOpenclawPlugin ];

  # Home-scope ai-memory marker: the OpenClaw plugin's hook ctx carries only
  # workspaceDir (~/.openclaw/workspace), so its marker walk never reaches
  # ~/nix-config and captures would land in default/workspace. The
  # [routes.path] entry pins the monorepo to zbellpeppers-nix-config, the
  # same project pi uses. pi reads this file only as a fallback (its repo
  # marker wins), so pi behavior is unchanged.
  home.file.".ai-memory.toml".source = ./ai-memory-home-marker.toml;

  # Upstream renders the unit without an [Install] section, so nothing enables
  # it; wire the boot target ourselves. HM turns Install.WantedBy into the
  # default.target.wants symlink at activation (the old Unit.WantedBy override
  # landed in [Unit], where systemd ignores it).
  systemd.user.services.openclaw-gateway.Install.WantedBy = [ "default.target" ];

  programs.openclaw = {
    enable = true;

    # The generated plugin's lifecycle hooks run `ai-memory` for capture;
    # runtimePackages makes it visible to the gateway without touching PATH.
    runtimePackages = [ aiMemory ];

    # The gateway wrapper reads these at runtime: values that look like file
    # paths are read unless the variable name ends in _FILE.
    environment = {
      VLLM_API_KEY = "/run/agenix/radiance_api_key";
      OPENCLAW_GATEWAY_TOKEN = "/run/agenix/openclaw_gateway_token";
    };

    workspace.bootstrapFiles = {
      agents = ./workspace/AGENTS.md;
      soul = ./workspace/SOUL.md;
      tools = ./workspace/TOOLS.md;
      identity = ./workspace/IDENTITY.md;
      user = ./workspace/USER.md;
    };

    config = {
      gateway = {
        mode = "local"; # control plane; no channels enabled
        # OPNsense reverse proxy (openclaw.bpf.onl) reaches it on the LAN;
        # token auth (agenix) is the only gate — LAN-visible by explicit
        # choice (amended 2026-12-09; originally loopback-only). bind is an
        # enum; "custom" + customBindHost is the exact-address form.
        bind = "custom";
        customBindHost = "0.0.0.0";
        # Public HTTPS origin (OPNsense vhost). Doubles as the Control UI
        # browser-origin allowlist when controlUi.allowedOrigins is omitted;
        # bpf.onl is a public hostname, so the private/LAN auto-allow does not
        # apply and the gateway otherwise rejects the browser origin.
        publicOrigin = "https://openclaw.bpf.onl";
        # The OPNsense vhost forwards X-Forwarded-For (append semantics: the
        # router's real client IP lands rightmost); trust only the router so
        # the gateway attributes proxied clients instead of rejecting them
        # (proxy_attribution_required).
        trustedProxies = [ "192.168.5.1" ];
        # HSTS rides the proxy's HTTPS through to browsers; all *.bpf.onl
        # vhosts are https_only, so includeSubDomains is safe.
        http.securityHeaders.strictTransportSecurity =
          "max-age=31536000; includeSubDomains";
        auth = {
          mode = "token";
          token = {
            source = "env";
            provider = "default";
            id = "OPENCLAW_GATEWAY_TOKEN";
          };
        };
      };

      agents.defaults = {
        # Set qwen as default and specify its reasoning default
        model.primary = "vllm/qwen";
        models."vllm/qwen".params.thinking = "xhigh";

        # Session working directory = the monorepo;
        cwd = "~/nix-config";

        # Disabling of default memory system
        compaction.memoryFlush.enabled = false;
      };

      # Provider id must be `vllm`: OpenClaw's chat-template thinking ladder
      # (compat.thinkingFormat = "qwen-chat-template") is wired into the
      # bundled vllm provider extension only. A custom provider gets binary
      # thinking at best, and `off` omits the field entirely (template then
      # keeps its own default).
      models.providers.vllm = {
        baseUrl = "http://127.0.0.1:8000/v1";
        api = "openai-completions";
        apiKey = {
          source = "env";
          provider = "default";
          id = "VLLM_API_KEY";
        };
        models = [
          {
            id = "qwen";
            name = "qwen";
            reasoning = true;
            contextWindow = 327680; # matches radiance max-model-len (pi parity)
            maxTokens = 65536; # per-turn output cap (pi parity)
            input = [
              "text"
              "image"
            ]; # fleet carries a vision tower (pi parity)
            compat = {
              thinkingFormat = "qwen-chat-template";
              # Declared wire values the template resolves to distinct rungs
              # (medium collapses to high, minimal to low — don't declare).
              supportedReasoningEfforts = [
                "none"
                "low"
                "high"
                "xhigh"
              ];
              reasoningEffortMap = {
                off = "none";
              };
            };
          }
        ];
      };

      # Declarative skills: lowest-precedence load tier; workspace /
      # managed / workshop skills shadow same names. The standard
      # ~/.agents/skills dir (tier 3) stays empty — pi's tree lives in
      # ~/.pi/agent/skills — so this bundle is the sole source.
      skills.load.extraDirs = [ "${skillsBundle}" ];

      # Built-in memory system off (ai-memory is the memory system):
      # the session-memory hook writes workspace memory/ daily notes on
      # /new//reset/auto-reset. memory-core itself is disabled in
      # plugins/default.nix. Option tree: docs/openclaw-config-reference.md.
      hooks.internal.entries.session-memory.enabled = false;

      # Lifecycle capture + handoff injection (session start/end, tool calls,
      # compaction). Declarative stand-in for `openclaw plugins install --link`.
      plugins = import ./plugins { inherit aiMemoryOpenclawPlugin pkgs; };
    };
  };
}
