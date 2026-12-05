# firedragon — wrapped FireDragon browser (Garuda's privacy-hardened Firefox).
#
# Registry entry: modules.firedragon (see modules/default.nix). Used as
#   pkgs.callPackage modules.firedragon { }
# in a home.packages / systemPackages list.
#
# Wraps the unwrapped derivation (./unwrapped.nix) with wrapFirefox and injects
# Garuda's bundled distribution/policies.json — that policies file is where
# FireDragon's hardening lives (LibreWolf-derived prefs, default search engine,
# telemetry off). Mirrors chaotic-nyx's wrapFiredragon overlay entry.
{
  callPackage,
  wrapFirefox,
  ffmpeg_9,
}:
let
  unwrapped = callPackage ./unwrapped.nix { };
  # chaotic-nyx does: wrapFirefox.override { ffmpeg_8 = ffmpeg_9; }
  wrapFirefoxFF9 = wrapFirefox.override { ffmpeg_8 = ffmpeg_9; };
in
wrapFirefoxFF9 unwrapped {
  pname = "firedragon";
  extraPoliciesFiles = [
    "${unwrapped}/lib/${unwrapped.libName}/distribution/policies.json"
  ];
}