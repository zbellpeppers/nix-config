{pkgs, ...}: let
  # Thunar scans only its own compiled-in lib/thunarx-3 for plugins, so
  # the archive plugin .so must be baked into thunar's output at build
  # time (the plugin builds against unpatched thunar; no cycle).
  thunarWithArchivePlugin = pkgs.thunar.overrideAttrs (old: {
    postInstall =
      (old.postInstall or "")
      + ''
        cp ${pkgs.thunar-archive-plugin}/lib/thunarx-3/*.so $out/lib/thunarx-3/
      '';
  });
in {
  home.packages = [thunarWithArchivePlugin]; # thunar + archive plugin baked in (right-click Extract/Compress)
}
