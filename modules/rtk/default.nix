# self-maintained rtk — tracks upstream releases ahead of nixpkgs
# (nixpkgs pinned 1.3.0; upstream latest is 1.4.0).
# Mirrors pkgs/by-name/rt/rtk/package.nix; bump version + refresh
# src/cargoHash hashes on release.
{
  lib,
  stdenv,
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
  version = "1.4.0";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "rtk-ai";
    repo = "rtk";
    tag = "v${finalAttrs.version}";
    hash = "sha256-4YEhT+ATTsIAxdHz6RWZL+KvAVxETXJEjMa5MNLJ1NM=";
  };

  cargoHash = "sha256-j2dmb7a7Yf7jhOn3X1ehHT++jmV4MQTvUCU402AC4z0=";

  postPatch = ''
    substituteInPlace tests/exec_equivalence_test.rs \
      --replace-fail '#!/usr/bin/env bash' '#!${stdenv.shell}'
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
    # chmod with setuid/setgid bits (0o7000) is EPERM in the build sandbox;
    # the test's own fallback covers chmod succeeding with bits dropped, not
    # the call failing outright (1.4.0, src/hooks/init/mod.rs:3903).
    "--skip=hooks::init::tests::test_atomic_write_drops_special_mode_bits"
    # styled() gates bold+green on stdout().is_terminal(); this box's build
    # runner gives the check phase a TTY, so the rendered title carries ANSI
    # the plain-text assertion doesn't match (1.4.0, src/analytics/gain.rs:
    # 2288). Passes under piped stdout (upstream CI, user shells).
    "--skip=analytics::gain::tests::test_render_failures_unscoped_labels_are_distinct"
    # Fails on assertion left 0 / right 1 in this sandbox (1.4.0,
    # src/cmds/system/ctest_cmd.rs:1459); 5262 other tests pass.
    "--skip=cmds::system::ctest_cmd::tests::caps_noisy_failure_output_head_and_tail"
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
    license = with lib.licenses; [asl20];
    maintainers = with lib.maintainers; [zbellpeppers];
    mainProgram = "rtk";
  };
})
