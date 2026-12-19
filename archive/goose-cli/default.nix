# Self-maintained goose-cli — tracks upstream ahead of nixpkgs
# (nixpkgs 1.60.2; upstream v1.64.0). Mirrors
# pkgs/by-name/go/goose-cli/package.nix.
#
# Update: bump `version`, refresh `src.hash` (nix-prefetch-url on the
# v<version> tarball) and `cargoHash` (a build failure prints the
# expected value). modules/goose-desktop inherits version + src from
# this derivation via a sibling callPackage — never via pkgs.goose-cli,
# which would silently inject nixpkgs' older version.
{
  lib,
  stdenv,
  fetchFromGitHub,
  rustPlatform,
  aws-lc,
  cmake,
  dbus,
  libxcb,
  oniguruma,
  pkg-config,
  protobuf,
  openssl,
  sqlite,
  zstd,
  versionCheckHook,
  llvmPackages,
  makeWrapper,

  # Extension(s) Dependencies
  python3,
  bash,
  # X11
  xdotool,
  wmctrl,
  xclip,
  xwininfo,
  # Wayland
  wtype,
  wl-clipboard,
}:
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "goose-cli";
  version = "1.64.0";

  src = fetchFromGitHub {
    owner = "aaif-goose";
    repo = "goose";
    tag = "v${finalAttrs.version}";
    hash = "sha256-RtiWnPWGbE/TXfwsmwBxwtDZ/yjjxCfcGXimizB14gQ=";
  };

  cargoHash = "sha256-K/YHkectbQyEDfo+GszVf3YvUN+v13nSKTR2PD5aOo8=";

  cargoBuildFlags = [
    "--bin"
    "goose"
  ];

  nativeBuildInputs = [
    cmake
    pkg-config
    protobuf
    rustPlatform.bindgenHook
    makeWrapper
  ];

  buildInputs =
    [
      aws-lc
      dbus
      oniguruma
      openssl
      sqlite
      zstd
    ]
    ++ lib.optionals stdenv.hostPlatform.isLinux [libxcb];

  env.LIBCLANG_PATH = "${lib.getLib llvmPackages.libclang}/lib";

  postFixup = ''
    wrapProgram $out/bin/goose \
      --prefix PATH : ${
      lib.makeBinPath (
        [
          bash
          python3
        ]
        ++ lib.optionals stdenv.hostPlatform.isLinux [
          # X11
          xdotool
          wmctrl
          xclip
          xwininfo
          # Wayland
          wtype
          wl-clipboard
        ]
      )
    }
  '';

  # Upstream does not gate releases on this test suite, and keeping it running
  # here means maintaining a long list of per-test skips on every release: the
  # tests race on process-global state, need dbus/keychain, network or loopback
  # access, and several are flaky on aarch64-darwin. Skipping the check phase
  # on all platforms makes tracking upstream releases feasible; the version
  # install check below still exercises the binary.
  # https://github.com/NixOS/nixpkgs/pull/569940
  doCheck = false;

  nativeInstallCheckInputs = [versionCheckHook];
  versionCheckProgramArg = "--version";
  doInstallCheck = true;

  meta = {
    description = "Open-source, extensible AI agent that goes beyond code suggestions - install, execute, edit, and test with any LLM";
    homepage = "https://github.com/aaif-goose/goose";
    changelog = "https://github.com/aaif-goose/goose/releases/tag/${finalAttrs.src.tag}";
    mainProgram = "goose";
    license = lib.licenses.asl20;
    maintainers = with lib.maintainers; [
      asiantuntija
      cloudripper
      thardin
      brittonr
      miniharinn
      caniko
    ];
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
      "aarch64-darwin"
    ];
  };
})
