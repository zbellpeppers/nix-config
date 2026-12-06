#!/usr/bin/env python3
"""modules/update.py — recompute fixed-output hashes for the versions pinned
in this repo's module nix files. Maintainer tool: does NOT bump versions —
edit `version` in the module's nix file first, then run this.

Usage:
  modules/update.py <module> [<module> ...]
  modules/update.py --all

Never compiles anything: hashes are fetched directly via nix-prefetch-url.
On any failure the original files are restored.

Modules:
  tokenjuice        url     fetchurl sha256 of the npm tarball
  exiled-exchange   url     fetchurl hash of the AppImage
  scalpel           url     fetchurl hash of the AppImage
  drm-colortemp     github  fetchFromGitHub hash (cargoLock rides the tarball)
  dropshade         github  fetchFromGitHub hash + refresh vendored Cargo.lock
"""

import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent

# module -> (nix file, kind, hash field)
MODULES = {
    "exiled-exchange": ("modules/exiled-exchange/default.nix",     "url",    "hash"),
    "scalpel":         ("modules/scalpel/default.nix",             "url",    "hash"),
    "drm-colortemp":   ("modules/drm-colortemp/drm-colortemp.nix", "github", "hash"),
    "dropshade":       ("modules/dropshade/package.nix",           "github", "hash"),
    "tokenjuice":      ("modules/tokenjuice/default.nix",          "url",    "sha256"),
}
# modules whose vendored Cargo.lock is refreshed from the new tag
LOCK_FILES = {"dropshade": "modules/dropshade/Cargo.lock"}

VALIDATE_HINT = "/run/wrappers/bin/sudo /etc/agent-nix-rebuild dry-activate"


def run(cmd, timeout=120, merge=False):
    """Run cmd; return stdout. Raises on non-zero exit or timeout.

    merge=True folds stderr into stdout in real time (matches the shell
    `2>&1` the old scripts used for nix-prefetch-url progress output).
    """
    try:
        proc = subprocess.run(
            cmd, timeout=timeout, text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT if merge else subprocess.PIPE,
        )
    except subprocess.TimeoutExpired:
        raise RuntimeError(f"timed out after {timeout}s: {' '.join(cmd)}")
    out = proc.stdout or ""
    if proc.returncode != 0:
        raise RuntimeError(
            f"{' '.join(cmd)} failed (exit {proc.returncode}):\n{proc.stderr or out}"
        )
    return out


def read_field(text, field):
    m = re.search(rf'^\s*{field} = "([^"]*)";', text, re.M)
    if not m:
        raise RuntimeError(f"could not read '{field}' from the nix file")
    return m.group(1)


def prefetch(url, unpack):
    # nix-prefetch-url has no timeout of its own; run() enforces one
    args = ["nix-prefetch-url"] + (["--unpack"] if unpack else []) + ["--print-path", url]
    lines = run(args, merge=True).strip().splitlines()
    src_path = lines[-1] if lines else ""
    if not src_path or not Path(src_path).exists():
        raise RuntimeError(f"nix-prefetch-url failed for {url}")
    return src_path


def write_hash(text, field, new_hash, nix_rel):
    new_text = re.sub(rf'^(\s*){field} = "[^"]*";',
                      rf'\1{field} = "{new_hash}";', text, flags=re.M)
    # verify the substitution actually landed: a changed hash-line format
    # would otherwise let this claim success while leaving the old hash
    if f'{field} = "{new_hash}";' not in new_text:
        raise RuntimeError(f"could not update {field} in {nix_rel} (format changed?)")
    return new_text


def update_module(name):
    nix_rel, kind, field = MODULES[name]
    nix_file = REPO / nix_rel
    text = nix_file.read_text()

    version = read_field(text, "version")
    print(f"⏳ {name} version in {nix_rel}: {version}")

    unpack = kind == "github"
    if kind == "url":
        url = re.sub(r"\$\{[^}]*\}", version, read_field(text, "url"))
        step = "1/1"
    else:
        owner = read_field(text, "owner")
        repo_name = read_field(text, "repo")
        url = f"https://github.com/{owner}/{repo_name}/archive/refs/tags/v{version}.tar.gz"
        step = "1/2" if name in LOCK_FILES else "1/1"

    print(f"{step} Fetching src hash for v{version} "
          f"(nix-prefetch-url{' --unpack' if unpack else ''})…")
    src_path = prefetch(url, unpack)
    hash_kind = "path" if unpack else "file"
    src_hash = run(["nix", "hash", hash_kind, "--type", "sha256", src_path]).strip()
    if not src_hash:
        raise RuntimeError(f"nix hash {hash_kind} failed for {src_path}")

    nix_file.write_text(write_hash(text, field, src_hash, nix_rel))
    print(f"✓ Wrote {field} = {src_hash}")

    if name in LOCK_FILES:
        lock_src = Path(src_path) / "Cargo.lock"
        if not lock_src.exists():
            raise RuntimeError(f"no Cargo.lock at the root of {url} — aborting")
        shutil.copy2(lock_src, REPO / LOCK_FILES[name])
        print(f"✓ Refreshed {LOCK_FILES[name]} from the v{version} tag")

    print(f"\n✅ {name}: {field} updated for v{version}")
    print(f"ℹ️  Validate with: {VALIDATE_HINT}")


def main(argv):
    if not argv or argv[0] in ("-h", "--help"):
        print(__doc__.strip())
        print(f"\nKnown modules: {', '.join(MODULES)}")
        return 0 if argv else 2

    names = list(MODULES) if argv[0] == "--all" else argv
    unknown = [n for n in names if n not in MODULES]
    if unknown:
        print(f"❌ unknown module(s): {', '.join(unknown)}", file=sys.stderr)
        print(f"Known modules: {', '.join(MODULES)}", file=sys.stderr)
        return 2

    failed = False
    for name in names:
        # back up every file this module touches before changing anything;
        # restore on failure (per-module, so --all failures don't roll back
        # modules that already succeeded)
        targets = [REPO / MODULES[name][0]]
        if name in LOCK_FILES:
            targets.append(REPO / LOCK_FILES[name])
        backup = {t: t.read_bytes() for t in targets}
        try:
            update_module(name)
        except BaseException as e:
            # restore on ANY failure (mirrors the old scripts' trap EXIT),
            # including Ctrl-C; re-raise so the interrupt still propagates
            for t, data in backup.items():
                t.write_bytes(data)
            if isinstance(e, KeyboardInterrupt):
                print(f"\n❌ {name} interrupted — original files restored",
                      file=sys.stderr)
                raise
            print(f"\n❌ {name} aborted — original files restored:\n{e}",
                  file=sys.stderr)
            failed = True
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))