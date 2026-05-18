{
  lib,
  stdenv,
  fetchFromGitHub,
  python3,
  bluez,
}: let
  pythonWithDeps = python3.withPackages (ps:
    with ps; [
      python-prctl
      dbus-python
      pygobject3
    ]);
in
  stdenv.mkDerivation {
    pname = "bluetooth-autoconnect";
    version = "1.0.0";

    src = fetchFromGitHub {
      owner = "jrouleau";
      repo = "bluetooth-autoconnect";
      rev = "master";
      sha256 = "sha256-qfU7fNPNRQxIxxfKZkGAM6Wd3NMuNI+8DqeUW+LYRUw="; # Replace after first build attempt
    };

    buildInputs = [pythonWithDeps bluez];

    installPhase = ''
      mkdir -p $out/bin
      cp bluetooth-autoconnect $out/bin/bluetooth-autoconnect
      chmod +x $out/bin/bluetooth-autoconnect
      patchShebangs $out/bin/bluetooth-autoconnect
    '';

    meta = with lib; {
      description = "Automatically connect bluetooth devices when they become available";
      homepage = "https://github.com/jrouleau/bluetooth-autoconnect";
      license = licenses.mit;
      platforms = platforms.linux;
    };
  }
