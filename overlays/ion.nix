# Updated Ion shell — replaces nixpkgs' outdated 1.0.5-unstable-2024-09-20.
#
# Pinned to 1440704f (2026-02-16): the master HEAD (e9b3ca4, 2026-09-07) bumps
# buf_read_splitter to ^1.1.0 in Cargo.toml but leaves Cargo.lock at 0.4.1, so
# it can't be built reproducibly/offline. 1440704f is the commit just before
# that break and has a consistent lockfile.
final: prev:
{
  ion = final.rustPlatform.buildRustPackage {
    pname = "ion";
    version = "1.0.5-unstable-2026-02-16";

    __structuredAttrs = true;

    src = final.fetchFromGitLab {
      domain = "gitlab.redox-os.org";
      owner = "redox-os";
      repo = "ion";
      rev = "1440704f7456fa4c9f873b7b17dd4f0369b0c4ab";
      hash = "sha256-mgdCntKuhMoEL+TAejB0sQnVtQycY0jomiogj0GMseQ=";
    };

    cargoHash = "sha256-PAi0x6MB0hVqUD1v1Z/PN7bWeAAKLxgcBNnS2p6InXs=";

    patches = [
      # build.rs calls `git rev-parse` with no fallback; a nix fetch has no .git
      # dir, so drop the rev output (and the git call) instead of failing the build.
      ./build-script.patch
    ];

    passthru = {
      shellPath = "/bin/ion";
    };

    meta = {
      description = "Modern system shell with simple (and powerful) syntax";
      homepage = "https://gitlab.redox-os.org/redox-os/ion";
      license = final.lib.licenses.mit;
      maintainers = with final.lib.maintainers; [ dywedir ];
      mainProgram = "ion";
      platforms = final.lib.platforms.unix;
    };
  };
}
