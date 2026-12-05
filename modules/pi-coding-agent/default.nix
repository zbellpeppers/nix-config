# pi-coding-agent — the Pi coding agent CLI (npm: @earendil-works/pi-coding-agent);
# self-maintained to track upstream ahead of nixpkgs. Adapted from nixpkgs
# pkgs/by-name/pi/pi-coding-agent.
# Update: bump version → hashes to "" + build via callPackage against the
# flake's nixpkgs (pattern: skill modules-registry) → copy got: values back
# (src, modelData, npmDepsHash). Watch: npmWorkspace layout, build:offline
# renames, jiti postPatch target, postInstall workspace-dep list.

{
  lib,
  buildNpmPackage,
  fetchFromGitHub,
  fetchurl,
  nix-update-script,
  versionCheckHook,
  writableTmpDirAsHomeHook,
  ripgrep,
  fd,
  makeBinaryWrapper,
}:
buildNpmPackage (finalAttrs: {
  pname = "pi-coding-agent";
  version = "1.8.0";

  src = fetchFromGitHub {
    owner = "earendil-works";
    repo = "pi";
    tag = "v${finalAttrs.version}";
    hash = "sha256-2ED0qTKjbaIRfHq5Y8Rj72gGQHsTWwtDz3/cT5MwHc0=";
  };

  npmDepsHash = "sha256-Sl3iRL7kaEJZ7zOJV1iZarUYyw0wqAD+VrmXWK0mmC8=";

  # provider model catalog is gitignored upstream (network-generated) — restore
  # from the matching @earendil-works/pi-ai tarball. Bump hash with version.
  modelData = fetchurl {
    url = "https://registry.npmjs.org/@earendil-works/pi-ai/-/pi-ai-${finalAttrs.version}.tgz";
    hash = "sha256-X4sAL/Djj9e21GN8S8BmC6XQuDNQIBMmOCf9n0COvLw=";
  };

  preConfigure = ''
    mkdir -p packages/ai/src/providers/data
    tar --extract --gzip --file=${finalAttrs.modelData} \
      --directory=packages/ai/src/providers/data \
      --strip-components=4 \
      package/dist/providers/data
  '';

  npmWorkspace = "packages/coding-agent";

  # Skip native module rebuild for unneeded workspaces (e.g. canvas from web-ui)
  npmRebuildFlags = [ "--ignore-scripts" ];

  nativeBuildInputs = [
    makeBinaryWrapper
  ];

  # jiti's default tmpdir cache is wiped per session — pin to a persistent dir
  postPatch = ''
    substituteInPlace packages/coding-agent/src/core/extensions/loader.ts \
      --replace-fail 'moduleCache: false,' 'moduleCache: false, fsCache: process.env.JITI_FS_CACHE !== "false" && path.join(process.env.XDG_CACHE_HOME || path.join(require("node:os").homedir(), ".cache"), "pi", "jiti"),'
  '';

  # build:offline uses the modelData catalog instead of a network fetch
  buildPhase = ''
    runHook preBuild

    npm run build:offline

    runHook postBuild
  '';

  dontNpmPrune = true;

  preInstall = ''
    npm prune --omit=dev --no-save
  '';

  # workspace symlinks dangle in the output — replace runtime deps with real
  # copies, delete the rest
  postInstall = ''
    local nm="$out/lib/node_modules/pi-monorepo/node_modules"

    # Replace workspace deps needed at runtime with real copies
    for ws in @earendil-works/chord:packages/chord \
              @earendil-works/pi-ai:packages/ai \
              @earendil-works/pi-agent-core:packages/agent \
              @earendil-works/pi-codemode:packages/codemode \
              @earendil-works/pi-durable:packages/durable \
              @earendil-works/pi-env:packages/env \
              @earendil-works/pi-mcp:packages/mcp \
              @earendil-works/pi-schema:packages/schema \
              @earendil-works/pi-telemetry:packages/telemetry \
              @earendil-works/pi-tui:packages/tui; do
      IFS=: read -r pkg src <<< "$ws"
      rm "$nm/$pkg"
      cp -r "$src" "$nm/$pkg"
    done

    # Delete remaining workspace symlinks
    find "$nm" -type l \( -lname '*/packages/*' -o -lname '*/apps/*' \) -delete

    # Clean up now-dangling .bin symlinks
    find "$nm/.bin" -xtype l -delete
  '';

  postFixup = ''
    wrapProgram $out/bin/pi --prefix PATH : ${
      lib.makeBinPath [
        ripgrep
        fd
      ]
    } \
      --set-default PI_SKIP_VERSION_CHECK 1
  '';

  doInstallCheck = true;
  nativeInstallCheckInputs = [
    writableTmpDirAsHomeHook
    versionCheckHook
  ];
  versionCheckKeepEnvironment = [ "HOME" ];
  versionCheckProgram = "${placeholder "out"}/bin/pi";
  versionCheckProgramArg = "--version";

  passthru.updateScript = nix-update-script {
    extraArgs = [
      "--custom-dep"
      "modelData"
    ];
  };

  meta = {
    description = "Coding agent CLI with read, bash, edit, write tools and session management";
    homepage = "https://pi.dev/";
    downloadPage = "https://www.npmjs.com/package/@earendil-works/pi-coding-agent";
    changelog = "https://github.com/earendil-works/pi/blob/v${finalAttrs.version}/packages/coding-agent/CHANGELOG.md";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "pi";
  };
})