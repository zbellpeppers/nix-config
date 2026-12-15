# helix-trainer — TUI drilling Helix keybindings (FSRS). Not in nixpkgs.
# Build quirks (edition 2024, helix-tag languages.toml, RUSTONIG_SYSTEM_LIBONIG,
# alsa/oniguruma belong in buildInputs): see `modules/README.md`.
# Update: bump version+rev, recompute hash+cargoHash; check if helix tag moved.
{
  lib,
  fetchFromGitHub,
  fetchurl,
  pkg-config,
  alsa-lib,
  makeWrapper,
  oniguruma,
  rustPlatform,
}: let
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

    # 2228/2229 tests pass in the sandbox; the live-PID lock test can't
    # (PID namespace). installCheck below verifies ELF deps instead.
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
    # src/ dir. Traps: cargoDepsCopy is unset post-patchPhase (re-derive from
    # $cargoDeps, absolute path); nullglob makes a non-matching glob expand to
    # nothing and cp silently miss — hence the explicit check.
    preBuild =
      # sh
      ''
        vendorDir="$NIX_BUILD_TOP/$(stripHash "$cargoDeps")"
        loaderCfg=$(find "$vendorDir" -maxdepth 6 -path '*/helix-loader-*/src/config.rs' -print -quit)
        if [ ! -f "$loaderCfg" ]; then
          echo "helix-trainer: helix-loader not found under $vendorDir" >&2
          exit 1
        fi
        # rustc resolves ../../ from <crate>/src → dir above the crate dir
        target="$(dirname "$loaderCfg")/../../languages.toml"
        cp ${helixLanguagesToml} "$target"
        test -f "$target"
      '';

    # no rpath for libasound.so.2 — wrap with LD_LIBRARY_PATH
    postFixup = ''
      wrapProgram $out/bin/helix-trainer \
        --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [alsa-lib]}
    '';

    # app inits audio before parsing args (no TTY/snd in sandbox → exits 1);
    # the check proves ELF dynamic deps resolve (libasound NEEDED, wrap provides).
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
      platforms = ["x86_64-linux"];
    };
  })
