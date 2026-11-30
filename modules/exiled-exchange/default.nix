# exiled-exchange (https://github.com/Kvan7/Exiled-Exchange-2) — Path of Exile
# 2 trading app for price checking.
#
# How to update:
#   1. Bump `version`.
#   2. Run modules/exiled-exchange/update-hashes.xsh — fetches the AppImage
#      hash (nix-prefetch-url, no build) and writes it back.
#   3. Watch for: desktop file / icon paths in extraInstallCommands and the
#      AppImage layout.

{
  lib,
  appimageTools,
  fetchurl,
}:
let
  pname = "exiled-exchange-2";
  version = "0.16.3";

  src = fetchurl {
    url = "https://github.com/Kvan7/Exiled-Exchange-2/releases/download/v${version}/Exiled-Exchange-2-${version}.AppImage";
    hash = "sha256-aAHFELdlL7cccpzAW9ROHF1hZDAnQGTLLtDonS0CT2Q=";
  };

  appimageContents = appimageTools.extract { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  # Required for keyboard detection and Electron dependencies
  extraPkgs = pkgs: [
    pkgs.libxkbfile
    pkgs.glib
    pkgs.gtk3
    pkgs.nss
    pkgs.nspr
    pkgs.alsa-lib
    pkgs.at-spi2-atk
    pkgs.at-spi2-core
    pkgs.atk
    pkgs.cairo
    pkgs.pango
    pkgs.cups
    pkgs.dbus
    pkgs.expat
    pkgs.libdrm
    pkgs.libxkbcommon
    pkgs.mesa # libgbm
    pkgs.libX11
    pkgs.libXcomposite
    pkgs.libXdamage
    pkgs.libXext
    pkgs.libXfixes
    pkgs.libXrandr
    pkgs.libxcb
    pkgs.systemd # libudev
  ];

  extraInstallCommands = ''
    # Install the desktop file and icon
    install -m 444 -D ${appimageContents}/${pname}.desktop $out/share/applications/${pname}.desktop
    install -m 444 -D ${appimageContents}/${pname}.png $out/share/icons/hicolor/512x512/apps/${pname}.png

    # 2. Fix the Desktop File Exec command
    # We replace 'Exec=AppRun' with our binary AND the mandatory flag.
    substituteInPlace $out/share/applications/${pname}.desktop \
      --replace-fail 'Exec=AppRun' 'Exec=${pname} --ozone-platform=x11'
  '';

  meta = {
    description = "Path of Exile 2 trading app for price checking";
    homepage = "https://github.com/Kvan7/Exiled-Exchange-2";
    license = lib.licenses.gpl3;
    platforms = [ "x86_64-linux" ];
    mainProgram = "exiled-exchange-2";
  };
}
