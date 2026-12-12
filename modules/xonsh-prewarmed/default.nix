# xonsh-prewarmed (https://github.com/anki-code/xonsh-prewarmed) — three bash
# wrappers (screen / tmux / zellij) that keep a reserved xonsh session alive
# so launching xonsh lands in milliseconds. Static scripts, no build step; we
# install them and pin the tools they shell out to on PATH so they work
# hermetically from the store.

{
  lib,
  stdenv,
  fetchFromGitHub,
  makeWrapper,
  bash,
  coreutils,
  gawk,
  xonsh,
  zellij,
  tmux,
  screen,
}:
let
  rev = "f05f37609b240fa3ed28195277fb114996efc077"; # 2024-12-25, last commit
  version = "rolling-${rev}";
in
stdenv.mkDerivation {
  pname = "xonsh-prewarmed";
  inherit version;
  src = fetchFromGitHub {
    owner = "anki-code";
    repo = "xonsh-prewarmed";
    inherit rev;
    hash = "sha256-r3sXyGnhfcaevV92Cjd4cP+Sg4AdiwgfoBwyJsqdRNY=";
  };

  nativeBuildInputs = [ makeWrapper ];

  installPhase = ''
    mkdir -p $out/bin
    for s in xonsh-prewarmed-screen xonsh-prewarmed-tmux xonsh-prewarmed-zellij; do
      install -m 0755 "$src/$s" "$out/bin/$s"
      # Wrap so xonsh + session managers + the script's own utils
      # (bash/grep/awk) are hermetically on PATH. The caller-supplied xonsh
      # goes FIRST: the caller passes the same derivation `programs.xonsh`
      # installs (overridden with extraPackages), so the prewarmed shell sees
      # the same xontribs and moves with nixpkgs updates.
      wrapProgram "$out/bin/$s" \
        --prefix PATH : "${xonsh}/bin:${lib.makeBinPath [ bash coreutils gawk zellij tmux screen ]}"
    done
  '';

  meta = with lib; {
    description = "Launch interactive xonsh in milliseconds from a prewarmed background session";
    homepage = "https://github.com/anki-code/xonsh-prewarmed";
    license = licenses.apache20;
    platforms = platforms.linux;
  };
}
