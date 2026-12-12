# xonsh-prewarmed (https://github.com/anki-code/xonsh-prewarmed) — three bash
# wrappers (screen / tmux / zellij) that keep a reserved xonsh session alive
# so launching xonsh lands in milliseconds. Static scripts, no build step; we
# install them and pin the tools they shell out to on PATH so they work
# hermetically from the store.
#
# The zellij wrapper is REWRITTEN here (upstream rev predates current zellij):
# upstream's reserve step `zellij -s NAME run -- CMD` cannot create a session
# (run requires an existing one — it errors "Session not found" and does
# nothing), so on zellij 0.46 the reserve never materialized and the fallback
# attach ran half-broken. zellij sessions persist while detached, so the
# reserve IS the session: attach-or-create covers cold start, warm re-attach,
# and self-healing after the session dies — no error paths, no stray panes.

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
    done
    # Replace the broken upstream zellij wrapper (see header comment).
    cat > $out/bin/xonsh-prewarmed-zellij <<'EOF'
    #!/bin/bash
    # Attach-or-create the reserved xonsh session. It persists while detached:
    # first launch creates it (pane runs default_shell = xonsh), later launches
    # attach instantly to the warm session; if it died, -c recreates it.
    exec zellij attach -c xonsh_sess_reserve
    EOF
    chmod +x $out/bin/xonsh-prewarmed-zellij
    # Wrap so xonsh + session managers + the script's own utils
    # (bash/grep/awk) are hermetically on PATH. The caller-supplied xonsh
    # goes FIRST: the caller passes the same derivation `programs.xonsh`
    # installs (overridden with extraPackages), so the prewarmed shell sees
    # the same xontribs and moves with nixpkgs updates.
    for s in xonsh-prewarmed-screen xonsh-prewarmed-tmux xonsh-prewarmed-zellij; do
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
