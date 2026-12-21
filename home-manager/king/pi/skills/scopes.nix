# Per-skill scope+policy — single source for the INDEX.md generator
# (programs.pi-coding-agent.context), the skill-scope pruning extension, and
# the eval-time drift lint in default.nix. scope: universal | machine |
# project:<abs-path>; direct: keep the full description in the prompt
# (deferred = one-line index entry, found via skill_search).
{
  automation = {
    kitsune-browser = {
      scope = "machine";
      direct = false;
      blurb = "drive the open Firefox-based browser";
    };
  };
  code = {
    coding = {
      scope = "universal";
      direct = false;
      blurb = "smallest complete change; anti-over-engineering";
    };
    shell-scripting = {
      scope = "universal";
      direct = false;
      blurb = "write/debug/port nushell .nu scripts";
    };
  };
  college-research = {};
  homelab = {
    ssh = {
      scope = "machine";
      direct = false;
      blurb = "ssh from king to pve/opnsense/NAS; key/auth failures";
    };
    opnsense = {
      scope = "machine";
      direct = false;
      blurb = "router config: ACME, nginx app, squid, gateway pinning";
    };
    nginx-vhosts = {
      scope = "machine";
      direct = false;
      blurb = "reverse-proxy vhosts via os-nginx REST API";
    };
  };
  mcp = {
    ai-memory = {
      scope = "machine";
      direct = true;
      blurb = "memory server ops: consolidation, embeddings, sessions";
    };
    clean-aimem-trash-sessions = {
      scope = "machine";
      direct = false;
      blurb = "census + purge trash ai-memory sessions (keep-list gated)";
    };
  };
  nixos = {
    nix-agent = {
      scope = "machine";
      direct = true;
      blurb = "rebuild/switch/rollback/diff this config via nix-agent MCP";
    };
    nix-config = {
      scope = "machine";
      direct = true;
      blurb = "flake surgery: inputs, hosts, refactor, archive";
    };
    nix-agent-init = {
      scope = "machine";
      direct = false;
      blurb = "onboard an unfamiliar flake repo";
    };
    mcp-nixos = {
      scope = "machine";
      direct = false;
      blurb = "nixpkgs/NixOS package+option data queries";
    };
    oxwm = {
      scope = "machine";
      direct = false;
      blurb = "oxwm Lua bar blocks, sysfs VRAM, config validation";
    };
  };
  pi = {
    pi-config = {
      scope = "project:/home/zachary/nix-config";
      direct = true;
      blurb = "pi settings/extensions/skills; why a change didn't take";
    };
    pi-mcp = {
      scope = "project:/home/zachary/nix-config";
      direct = false;
      blurb = "MCP fleet + tool catalog: exposure, deferral, overrides";
    };
    pi-extension-dev = {
      scope = "project:/home/zachary/nix-config";
      direct = false;
      blurb = "author/verify in-repo TS pi extensions";
    };
    pi-auto-recall = {
      scope = "project:/home/zachary/nix-config";
      direct = false;
      blurb = "auto-recall preflight: features, knobs, band calibration, smoke harness";
    };
    pi-config-testing = {
      scope = "project:/home/zachary/nix-config";
      direct = false;
      blurb = "behavioral config tests: fresh headless pi sessions + prompt battery";
    };
    create-skills = {
      scope = "project:/home/zachary/nix-config";
      direct = false;
      blurb = "write a new SKILL.md; fix loading/routing";
    };
    install-pi-extension = {
      scope = "project:/home/zachary/nix-config";
      direct = false;
      blurb = "install/remove third-party pi extensions";
    };
  };
  planning = {
    brainstorming = {
      scope = "universal";
      direct = false;
      blurb = "shape unsettled? design before building";
    };
    oss-health = {
      scope = "universal";
      direct = false;
      blurb = "OSS project maintained? feature exists? port to new language?";
    };
  };
  radiance = {
    fleet = {
      scope = "machine";
      direct = false;
      blurb = "vLLM fleet YAML, chat templates, rad-convert";
    };
  };
  web = {};
}
