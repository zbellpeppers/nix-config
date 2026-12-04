# shed — POSIX shell migration target from xonsh.
# Enabled via the upstream home-manager module (wired in hosts/default.nix
# overlays for pkgs.shed). Renders ~/.config/shed/shedrc from the options
# below. Login shell (users.users.zachary.shell) stays xonsh until the .xsh
# scripts are ported and tested; shed is available alongside it meanwhile.
{ inputs, ... }:
{
  imports = [ inputs.shed.homeModules.shed ];

  programs.shed = {
    enable = true;

    # Aliases/keymaps/autocmds get ported here as the xonsh rc.xsh and
    # aliases.xsh equivalents are rewritten.
  };
}
