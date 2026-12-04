{ ... }:

# The hermes section, as a map. Each file below is one concern, small
# enough to read in one sitting:
#
#   service.nix   how hermes runs: the gateway unit, the CLI/desktop
#                 program, packages on the unit's PATH, ragenix env files,
#                 the mutable workspace, the mnemosyne-dashboard service
#   settings.nix  services.hermes-agent.settings — the app config hermes
#                 renders to config.yaml (model, memory, plugins, context)
#   mcp.nix       services.hermes-agent.mcpServers
#   skills/       home.file for skills + skins + the lcm-x bundled skill,
#                 and the skills-wipe activation
#   python.nix    (plain function, not a module) the sealed-venv extras:
#                 the mnemosyne packages, built against the venv's locked
#                 interpreter
#   plugins/      (plain function in plugins/default.nix) the registry:
#                 one dir per external plugin, each { name; src; plugin }
#   tokenjuice/   the tokenjuice CLI wrapper module
#
# Nix merges the pieces: service.nix / settings.nix / mcp.nix each set a
# different sub-attribute of services.hermes-agent, and skills/ is the only
# module that touches home.file.
{
  imports = [
    ./tokenjuice
    ./service.nix
    ./settings.nix
    ./mcp.nix
    ./skills
  ];
}
