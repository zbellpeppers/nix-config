{
  lib,
  appimageTools,
  fetchurl,
  libxkbfile,
}: let
  pname = "exiled-exchange-2";
  version = "0.15.8";

  src = fetchurl {
    url = "https://github.com/Kvan7/Exiled-Exchange-2/releases/download/v${version}/Exiled-Exchange-2-${version}.AppImage";
    hash = "sha256-xmEvKJkRFJokzOa/6qRqT4+QKfnfjIoAfqP+oDqyxH8=";
  };

  appimageContents = appimageTools.extractType2 {inherit pname version src;};
in
  appimageTools.wrapType2 {
    inherit pname version src;

    # Required for keyboard detection
    extraPkgs = pkgs: [libxkbfile];

    extraInstallCommands = ''
      # Install the desktop file and icon
      install -m 444 -D ${appimageContents}/${pname}.desktop $out/share/applications/${pname}.desktop
      install -m 444 -D ${appimageContents}/${pname}.png $out/share/icons/hicolor/512x512/apps/${pname}.png

      # 2. Fix the Desktop File Exec command
      # We replace 'Exec=AppRun' with our binary AND the mandatory flag.
      substituteInPlace $out/share/applications/${pname}.desktop \
        --replace 'Exec=AppRun' 'Exec=${pname} --ozone-platform=x11'
    '';

    meta = {
      description = "Path of Exile 2 trading app for price checking";
      homepage = "https://github.com/Kvan7/Exiled-Exchange-2";
      license = lib.licenses.gpl3;
      platforms = ["x86_64-linux"];
      mainProgram = "exiled-exchange-2";
    };
  }
