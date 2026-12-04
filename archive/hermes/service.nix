# How hermes RUNS on this box: the gateway unit (services.hermes-agent),
# the CLI/desktop program (programs.hermes-agent), and the bits that wire
# them to the rest of the system — packages on the unit's PATH, ragenix env
# files, the mutable workspace, and the rtk-rewrite desktop plugin link.
#
# The app's own config lives in settings.nix; MCP servers in mcp.nix.
{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  # The sealed-venv package: base hermes (full variant) + the mnemosyne
  # packages, which must be built against the venv's locked interpreter
  # (see python.nix for why). Shared by the gateway unit and the
  # mnemosyne-dashboard service below — both need the same interpreter.
  python = import ./python.nix { inherit inputs pkgs; };
  hermesPackage = python.hermesBase.override {
    version = "0.23.6";
    extraPythonPackages = python.extraPythonPackages;
  };

  # The plugin registry (see plugins/default.nix).
  pluginDefs = import ./plugins { inherit lib pkgs; };
in
{
  services.hermes-agent = {
    enable = true;
    gateway.enable = true;
    # `full` variant stamped with the real release version (upstream: 0.0.0);
    # the mnemosyne packages enter via extraPythonPackages (see python.nix).
    package = hermesPackage;

    # extraPackages is the one channel reaching BOTH the user profile
    # (home.packages) and the gateway unit's curated PATH.
    extraPackages = with pkgs; [
      rtk
      ripgrep
      fd
      gnumake
    ];

    environmentFiles = [
      "/run/agenix/radiance_api_env" # RADIANCE_API_KEY=
      "/run/agenix/lcm_api_env" # LCM_EMBEDDING_API_KEY=
      "/run/agenix/mnemosyne_api_env" # MNEMOSYNE_EMBEDDING_API_KEY=
      "/run/agenix/context7_api_env" # CONTEXT7_API_KEY=
    ];

    # Mutable agent workspace — deliberately NOT in this repo; documents/ is
    # the source of truth, copied into the workspace on activation.
    workingDirectory = "${config.home.homeDirectory}/.hermes/workspace";
    hermesHomeFiles."SOUL.md" = ./docs/SOUL.md;

    # Non-secret env vars, written to $HERMES_HOME/.env on activation.
    environment = {
      # LCM-X: durable redaction of the default sensitive-pattern catalog
      # (api keys, bearer tokens, private keys, ...) before storage/indexing.
      LCM_SENSITIVE_PATTERNS_ENABLED = "true";
      # LCM-X embeddings: standalone llama.cpp sidecar (qwen3-embedding 0.6B,
      # 1024-dim), kept off the radiance fleet so it never fights the primary
      # model for VRAM. HTTP counts as "non-local" to lcm-x, so this explicit
      # enable is the required consent; key via /run/agenix/lcm_api_env.
      LCM_EMBEDDINGS_ENABLED = "true";
      LCM_EMBEDDING_PROVIDER = "openai-compatible";
      LCM_EMBEDDING_MODEL = "qwen3-embedding";
      LCM_EMBEDDING_BASE_URL = "https://embed.bpf.onl/v1";
      # Mnemosyne embeddings: the same sidecar, through the TLS reverse proxy
      # — the plugin refuses credentialed calls over non-HTTPS (and redirects),
      # so a loopback URL is unusable while a key is set. Key via
      # /run/agenix/mnemosyne_api_env.
      MNEMOSYNE_EMBEDDING_API_URL = "https://embed.bpf.onl/v1";
      MNEMOSYNE_EMBEDDING_MODEL = "qwen3-embedding";
      MNEMOSYNE_EMBEDDING_DIM = "1024";
      # Mnemosyne write classifier in canary mode: noisy writes (empty,
      # secrets, noise patterns, dump-shaped) are ALLOWED but logged with
      # their reject reason, so we can measure the false-positive rate on
      # real traffic before flipping to 'strict' (which drops them).
      MNEMOSYNE_WRITE_CLASSIFIER = "warn";
      # Registers the /lcm slash commands (needed for the one-time
      # /lcm embed warmup).
      LCM_ENABLE_SLASH_COMMAND = "1";
    };

    # External plugins via the declarative path: each is a source tree
    # (plugin.yaml + __init__.py at root) symlinked into
    # $HERMES_HOME/plugins. One file each: ./plugins/<name>/default.nix
    # (see plugins/default.nix for the registry).
    extraPlugins = lib.attrValues (lib.mapAttrs (_: pluginDef: pluginDef.plugin) pluginDefs);
  };

  # Hermes CLI on the user PATH, sharing state (~/.hermes) with the gateway
  # user service.
  programs.hermes-agent = {
    enable = true;
    desktop.enable = true;
  };

  # rtk-rewrite desktop UI (optional pane + status chip). Symlinked under the
  # bare plugin name — activation prunes only nix-managed-* under plugins/,
  # so this survives switches (Pattern A').
  home.activation.zzLinkRtkRewriteDesktop = ''
    run mkdir -p ${config.home.homeDirectory}/.hermes/desktop-plugins
    run ln -sfn ${pluginDefs."rtk-rewrite".src}/desktop ${config.home.homeDirectory}/.hermes/desktop-plugins/rtk-rewrite
  '';

  # Mnemosyne dashboard as a proper user service. It used to be started as
  # a coprocess of the gateway (the plugin's mnemosyne_dashboard_start tool),
  # so it died every time the gateway restarted — i.e. after every rebuild.
  # systemd now owns it: starts at session start, respawns on crash, and
  # activation restarts it whenever the plugin or interpreter changes
  # (X-Restart-Triggers). The plugin's start/stop tools keep working: they
  # probe the port first and adopt an already-running server.
  systemd.user.services."mnemosyne-dashboard" = {
    Unit.Description = "Mnemosyne memory dashboard";
    Service = {
      # The sealed venv's python (same package as the gateway); server.py is
      # stdlib-only and ships at the plugin tree's root.
      ExecStart = "${hermesPackage}/bin/python3 ${pluginDefs."mnemosyne-dashboard".plugin}/server.py --host 0.0.0.0 --port 8765 --db ${config.home.homeDirectory}/.hermes/mnemosyne/data/mnemosyne.db";
      Environment = [ "HERMES_HOME=${config.home.homeDirectory}/.hermes" ];
      # Respawn on crash.
      Restart = "on-failure";
      RestartSec = "2";
    };
    Install.WantedBy = [ "default.target" ];
    # Restart the unit on activation when either of these changes.
    Unit."X-Restart-Triggers" = [
      hermesPackage
      pluginDefs."mnemosyne-dashboard".plugin
    ];
  };
}
