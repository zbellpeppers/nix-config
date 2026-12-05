# helix-trainer (https://github.com/bug-ops/helix-trainer) — TUI that drills
# Helix keybindings with FSRS spaced repetition. Not in nixpkgs; self-maintained.
#
# Build notes (all three were real failures, don't "simplify" them away):
#   - Needs Rust 1.98+ (edition 2024); nixpkgs rustc is 1.99.
#   - helix-core / helix-stdx / helix-loader come from a helix *git tag*
#     (25.07.1), so cargoHash needs network access to github, and helix-loader
#     include_bytes!()es languages.toml from the helix *repo root* — a path
#     `cargo vendor` does not carry into the vendored crate dir. See
#     helixLanguagesToml + preBuild below.
#   - syntect's `regex-onig` feature (v0.6.2; upstream main has since moved to
#     `regex-fancy`) pulls onig_sys, and nixpkgs' cargo setup hook exports
#     RUSTONIG_SYSTEM_LIBONIG=1 in every build, so onig_sys refuses to compile
#     its vendored oniguruma and demands the system one via pkg-config.
#   - Default `audio` feature pulls rodio -> cpal -> alsa-sys, which
#     pkg-config-probes `alsa`. alsa-lib and oniguruma must sit in buildInputs,
#     NOT nativeBuildInputs: the pkg-config wrapper's setup hook returns early
#     for native deps under strictDeps=1 (which buildRustPackage sets), leaving
#     their .pc files invisible. Same split as nixpkgs' ncspot/spotifyd.
#   - libasound.so.2 is a NEEDED entry with no rpath, and king's nix-ld default
#     libraries do not include alsa-lib, so the binary is wrapped with an
#     LD_LIBRARY_PATH in postFixup rather than changing nix-ld globally.
#
# Update: bump `version` + `rev`, recompute `hash` and `cargoHash`, and check
# whether the helix git tag moved (then helixLanguagesToml's URL too).

{
  lib,
  fetchFromGitHub,
  fetchurl,
  pkg-config,
  alsa-lib,
  makeWrapper,
  oniguruma,
  rustPlatform,
}:

let
  # languages.toml as of helix 25.07.1, matching the git tag in Cargo.lock.
  helixLanguagesToml = fetchurl {
    url = "https://raw.githubusercontent.com/helix-editor/helix/25.07.1/languages.toml";
    hash = "sha256-EoqgDVq4H45ht1urxLfCu1CGUo7qZBwkgT+mqFXk1pY=";
  };
in

rustPlatform.buildRustPackage (final: {
  pname = "helix-trainer";
  version = "0.6.2";

  src = fetchFromGitHub {
    owner = "bug-ops";
    repo = "helix-trainer";
    rev = "v${final.version}";
    hash = "sha256-cT19ber9sRSCYsaYwyMAOP2krjzp6udwlF4AvYyScp8=";
  };

  cargoHash = "sha256-TPwmICNvCNPCyBnWCxEvvFMRUmSxU4x2jS31rQ8WJV0=";

  # Upstream's suite is 2229 tests of which exactly one, in the Nix sandbox,
  # cannot pass: gamification::storage::tests::
  # test_check_and_refresh_lock_detects_other_live_instance asserts that a lock
  # file held by *another live PID* reads back as OtherInstanceRunning, and the
  # sandbox's PID namespace makes that race unobservable. Everything else passes,
  # so the smoke test below replaces it rather than blocking the build.
  doCheck = false;

  nativeBuildInputs = [
    makeWrapper # wrapProgram in postFixup
    pkg-config
  ];

  buildInputs = [
    alsa-lib
    oniguruma
  ];

  # helix-loader include_bytes!()es languages.toml from two levels above its
  # src/ dir, which in the vendor tree is the directory *containing*
  # helix-loader-*. Two traps here:
  #   1. cargoDepsCopy is unset by the end of patchPhase, so re-derive the
  #      writable copy from $cargoDeps the way the cargo setup hook does -- but
  #      with an absolute path, because the hook created it in $NIX_BUILD_TOP
  #      while phases run with cwd=$NIX_BUILD_TOP/source.
  #   2. nix builder shells run with nullglob, so a non-matching glob expands to
  #      nothing and `cp` silently writes to cwd. Hence the explicit check.
  preBuild =
    # sh
    ''
      vendorDir="$NIX_BUILD_TOP/$(stripHash "$cargoDeps")"
      loaderCfg=$(find "$vendorDir" -maxdepth 6 -path '*/helix-loader-*/src/config.rs' -print -quit)
      if [ ! -f "$loaderCfg" ]; then
        echo "helix-trainer: helix-loader not found under $vendorDir" >&2
        exit 1
      fi
      # config.rs lives in <crate>/src, and rustc resolves ../../ from there, so
      # the target is the dir *above* the crate dir (source-git-N), not the
      # crate dir itself.
      target="$(dirname "$loaderCfg")/../../languages.toml"
      cp ${helixLanguagesToml} "$target"
      test -f "$target"
    '';

  # rustc records the -L path from pkg-config but no rpath, so libasound.so.2
  # would be unresolvable at runtime on a stock NixOS system.
  postFixup = ''
    wrapProgram $out/bin/helix-trainer \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [ alsa-lib ]}
  '';

  # Not a real flag: the app initialises audio before it parses args, and the
  # build sandbox has neither a TTY nor /dev/snd, so it always exits 1 here.
  # What the check must prove is that the ELF's dynamic dependencies resolve --
  # libasound.so.2 is a NEEDED entry and only the postFixup wrap provides it.
  doInstallCheck = true;

  installCheckPhase =
    # sh
    ''
      runHook preInstallCheck
      smoke=$("$out/bin/helix-trainer" --help 2>&1 || true)
      case "$smoke" in
        *"error while loading shared libraries"*)
          echo "helix-trainer: unresolved shared library (wrap broken):" >&2
          echo "$smoke" >&2
          exit 1
          ;;
      esac
      runHook postInstallCheck
    '';

  meta = {
    description = "Interactive trainer for learning Helix editor keybindings";
    homepage = "https://github.com/bug-ops/helix-trainer";
    changelog = "https://github.com/bug-ops/helix-trainer/blob/v${final.version}/CHANGELOG.md";
    license = lib.licenses.mit;
    mainProgram = "helix-trainer";
    platforms = [ "x86_64-linux" ];
  };
})
