# xonsh-lsp (https://github.com/FoamScience/xonsh-language-server) — LSP for
# xonsh. Not in nixpkgs, so we build it from the PyPI sdist; the derivation
# lives in ./xonsh-lsp.nix (see its header for update steps).
#
# A plain "put the binary on PATH" module (goose style) — e.g. so Zed can
# launch it by name from its `lsp` config, like nixd and nil.

{ pkgs, ... }:
{
  environment.systemPackages = [
    (pkgs.callPackage ./xonsh-lsp.nix { })
  ];
}
