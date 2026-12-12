{ pkgs, ... }:
let
  # zoxide's nushell init is static output and `source` can't take a pipe, so
  # bake it at build time (same approach as the HM zoxide module) and source
  # the store path from extraConfig.
  zoxideInitNu = pkgs.runCommand "zoxide-init-nushell" { } ''
    ${pkgs.zoxide}/bin/zoxide init nushell > "$out"
  '';
  # atuin ships no .nu file in the package; `atuin init nu` generates the
  # integration (recording hooks + ctrl-r/up-arrow keybindings). It loads
  # client settings at generation time and needs a writable HOME (sandbox:
  # mktemp). Keys are baked from atuin's defaults — bind_* in
  # ~/.atuin/config.toml won't affect the baked script (re-bake with a
  # config to change them).
  atuinInitNu = pkgs.runCommand "atuin-init-nu" { } ''
    HOME=$(mktemp -d) ${pkgs.atuin}/bin/atuin init nu > "$out"
  '';
  # One Dark Pro highlighting (vendored nu_scripts theme; auto-activate tail
  # stripped so it never touches terminal colors — see file header). `use`
  # names a module after the file's basename, so a bare store copy would
  # inherit the /nix/store hash prefix — re-emit under the stable name.
  onedarkTheme = pkgs.runCommand "onedark-theme" { } ''
    mkdir -p "$out"
    cp ${./themes/onedark.nu} "$out/onedark.nu"
  '';
in
{
  programs.nushell = {
    enable = true;
    configFile.source = ./config.nu;
    envFile.source = ./env.nu;
    # zoxide hook + `z`, atuin history search; sourced after config.nu.
    # types.lines merges this with starship's enableNushellIntegration
    # extraConfig (concatenated with \n).
    extraConfig = ''
      source ${zoxideInitNu}
      source ${atuinInitNu}
      use ${onedarkTheme}/onedark.nu
      $env.config.color_config = (onedark)
    '';
  };
}
