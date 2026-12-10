# self-maintained rtk — tracks upstream releases ahead of nixpkgs
# (nixpkgs master still pinned 1.2.1; upstream latest is 1.3.0).
# Mirrors pkgs/by-name/rt/rtk/package.nix; bump version + refresh
# src/cargoHash hashes on release.
{
  lib,
  rustPlatform,
  fetchFromGitHub,
  makeWrapper,
  pkg-config,
  sqlite,
  gitMinimal,
  curl,
  jq,
  coreutils,
  writableTmpDirAsHomeHook,
  versionCheckHook,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "rtk";
  version = "1.3.0";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "rtk-ai";
    repo = "rtk";
    tag = "v${finalAttrs.version}";
    hash = "sha256-xLHs8+kw9hSGbenKBryCSpkLsYB5LseqBpLV/XCyAd0=";
  };

  cargoHash = "sha256-rom7Axo1S0J8mqddO3K5qZdzlyBFKTVmkzXeZzLA1qU=";

  postPatch = ''
    substituteInPlace tests/run_shell_test.rs \
      --replace-fail /usr/bin/printf ${lib.getExe' coreutils "printf"} \
      --replace-fail /bin/echo ${lib.getExe' coreutils "echo"} \
      --replace-fail /bin/true ${lib.getExe' coreutils "true"} \
      --replace-fail /bin/false ${lib.getExe' coreutils "false"}
  '';

  nativeBuildInputs = [
    makeWrapper
    pkg-config
  ];

  buildInputs = [
    sqlite
  ];

  env.LIBSQLITE3_SYS_USE_PKG_CONFIG = "1";

  postInstall = ''
    wrapProgram $out/bin/rtk \
      --prefix PATH : ${
        lib.makeBinPath [
          gitMinimal
        ]
      }
  '';

  nativeCheckInputs = [
    curl
    gitMinimal
    jq
    writableTmpDirAsHomeHook
  ];

  checkFlags = [
    # Waits on a shim subprocess that never gets scheduled inside the build
    # sandbox, so it only ever fails on its own 60s timeout.
    "--skip=signalled_run_still_prints_captured_output"
    # NixOS has no /usr/bin/env: the recording stubs in exec_equivalence_test
    # use "#!/usr/bin/env bash" and can never execute, so their traces are
    # empty and the equivalence assertions panic. These pass on FHS Linux.
    "--skip=a_rewrite_runs_the_same_programs"
    "--skip=the_oracle_objects_to_a_rewrite_that_changes_what_runs"
  ];

  __darwinAllowLocalNetworking = true;

  nativeInstallCheckInputs = [
    versionCheckHook
  ];
  doInstallCheck = true;

  meta = {
    description = "CLI proxy that reduces LLM token consumption by 60-90% on common dev commands";
    homepage = "https://github.com/rtk-ai/rtk";
    changelog = "https://github.com/rtk-ai/rtk/blob/${finalAttrs.src.tag}/CHANGELOG.md";
    license = with lib.licenses; [ asl20 ];
    maintainers = with lib.maintainers; [ zbellpeppers ];
    mainProgram = "rtk";
  };
})
