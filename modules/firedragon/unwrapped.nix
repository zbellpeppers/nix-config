# firedragon-bin-unwrapped — Garuda's FireDragon prebuilt browser tarball.
#
# Cherry-picked from chaotic-nyx (github:chaotic-cx/nyx/nyxpkgs-unstable,
# pkgs/firedragon-bin/default.nix) so we track Garuda releases without
# importing chaotic-nyx's rolling nixpkgs or its multi-flake overlay. Every
# dep it needs (wrapGAppsHook3, autoPatchelfHook, patchelfUnstable, gtk3,
# alsa-lib, dbus-glib, libxtst, libva, pciutils, pipewire, curl,
# adwaita-icon-theme) is already in our pinned nixpkgs.
#
# This is the UNWRAPPED derivation (just the fetched+patched browser tree).
# The wrapper that applies wrapFirefox + injects Garuda's bundled
# distribution/policies.json lives in ./default.nix — that policies file is
# where FireDragon's hardening actually lives.
#
# Update: bump `version` and the x86_64-linux `sha256` against
# https://gitlab.com/garuda-linux/firedragon/firedragon13/-/releases
{
  lib,
  stdenv,
  fetchurl,
  wrapGAppsHook3,
  autoPatchelfHook,
  patchelfUnstable,
  alsa-lib,
  curl,
  dbus-glib,
  gtk3,
  libxtst,
  libva,
  pciutils,
  pipewire,
  adwaita-icon-theme,
}:

let
  version = "13.14.1";
  src = fetchurl {
    url = "https://gitlab.com/api/v4/projects/75420733/packages/generic/firedragon/${version}/firedragon-v${version}.linux-x64.tar.xz";
    # SRI from chaotic-nyx's manifest.json:
    # 0qjn2sisg6w22r11xk5xh7w4vmsq7fps347bvjd5c3g392frvi41
    sha256 = "0qjn2sisg6w22r11xk5xh7w4vmsq7fps347bvjd5c3g392frvi41";
  };

  libName = "firedragon-bin-${version}";
in
stdenv.mkDerivation {
  pname = "firedragon-bin-unwrapped";
  inherit version src;

  nativeBuildInputs = [
    wrapGAppsHook3
    autoPatchelfHook
    patchelfUnstable
  ];

  buildInputs = [
    gtk3
    adwaita-icon-theme
    alsa-lib
    dbus-glib
    libxtst
  ];

  runtimeDependencies = [
    curl
    pciutils
    libva.out
  ];

  appendRunpaths = [ "${pipewire}/lib" ];

  # Firefox uses "relrhack" to process relocations from a fixed offset.
  patchelfFlags = [ "--no-clobber-old-sections" ];

  installPhase = ''
    runHook preInstall

    # Garuda ships an updater we don't want.
    rm -vf updater icons/updater.png updater.ini update-settings.ini

    mkdir -p "$prefix/lib" "$prefix/bin"
    cp -r . "$prefix/lib/${libName}"
    ln -s "$prefix/lib/${libName}/firedragon" "$out/bin/firedragon"

    runHook postInstall
  '';

  passthru = {
    inherit libName gtk3;
    binaryName = "firedragon";
    applicationName = "FireDragon";
  };

  meta = {
    changelog = "https://gitlab.com/garuda-linux/firedragon/firedragon13/-/blob/main/CHANGELOG.md";
    description = "FireDragon (unwrapped) — privacy-focused Firefox browser by Garuda Linux";
    homepage = "https://firedragon.garudalinux.org/";
    license = with lib.licenses; [
      mpl20
      mit
    ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "firedragon";
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
  };
}