{ pkgs }:
let lib = pkgs.lib; in
pkgs.buildGoModule {
  pname = "json-to-nix";
  version = "1.0.0";
  src = ./.;

  # vendor/ is in-tree (stdlib-only, empty modules.txt); skip the proxy fetch
  vendorHash = null;

  env.GOPROXY = "off";

  meta = {
    description = "Convert JSON settings files (e.g. Zed's settings.json) to Nix syntax";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" "aarch64-linux" ];
    mainProgram = "json-to-nix";
  };
}
