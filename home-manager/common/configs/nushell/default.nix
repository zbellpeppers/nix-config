{ pkgs, ... }:
let
  # zoxide's nushell init is static output and `source` can't take a pipe, so
  # bake it at build time (same approach as the HM zoxide module) and source
  # the store path from extraConfig.
  zoxideInitNu = pkgs.runCommand "zoxide-init-nushell" { } ''
    ${pkgs.zoxide}/bin/zoxide init nushell > "$out"
  '';
in
{
  programs.nushell = {
    enable = true;
    configFile.source = ./config.nu;
    envFile.source = ./env.nu;
    # zoxide hook + `z`, sourced after config.nu. types.lines merges this with
    # starship's enableNushellIntegration extraConfig (concatenated with \n).
    extraConfig = "source ${zoxideInitNu}";
  };
}
