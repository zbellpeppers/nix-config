# Nix-managed skills for the gateway, ported from pi's skill tree
# (home-manager/king/pi/skills/) — the pi-specific category is excluded and
# the rest generalized for openclaw: openclaw tool names, registered MCP tool
# names (<server>__<tool>), ai-memory wiki pointers neutralized to
# "pi-side memory wiki", descriptions trimmed to openclaw's ~160-char prompt
# budget. mode = symlink (default): each source dir (must contain SKILL.md)
# is imported into the store and materialized into the instance's runtime
# skill dir (~/.local/share/nix-openclaw/skills/) at activation.
_: {
  programs.openclaw.skills = [
    {
      name = "brainstorming";
      source = toString ./skills/brainstorming;
    }
    {
      name = "coding";
      source = toString ./skills/coding;
    }
    {
      name = "fleet";
      source = toString ./skills/fleet;
    }
    {
      name = "kitsune-browser";
      source = toString ./skills/kitsune-browser;
    }
    {
      name = "mcp-nixos";
      source = toString ./skills/mcp-nixos;
    }
    {
      name = "nginx-vhosts";
      source = toString ./skills/nginx-vhosts;
    }
    {
      name = "nix-agent";
      source = toString ./skills/nix-agent;
    }
    {
      name = "nix-agent-init";
      source = toString ./skills/nix-agent-init;
    }
    {
      name = "nix-config";
      source = toString ./skills/nix-config;
    }
    {
      name = "opnsense";
      source = toString ./skills/opnsense;
    }
    {
      name = "oss-health";
      source = toString ./skills/oss-health;
    }
    {
      name = "shell-scripting";
      source = toString ./skills/shell-scripting;
    }
    {
      name = "ssh";
      source = toString ./skills/ssh;
    }
  ];
}
