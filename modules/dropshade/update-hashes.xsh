#!/usr/bin/env xonsh
# update-hashes.xsh — recompute the fixed-output src hash for the version
# pinned in modules/dropshade/package.nix, write it back, and refresh the
# vendored Cargo.lock (copied from the new tag):
#
#   package.nix  hash — fetchFromGitHub, recursive hash of the unpacked
#                     tree (via nix-prefetch-url, no build)
#   Cargo.lock          — re-copied from the new tag root (in-tree lockfile;
#                         the tarball ships it at the root)
#
# This does NOT bump versions — edit `version` in package.nix first and then
# run this script. It never compiles the crate: the hash is fetched directly.
#
# If anything goes wrong, the original files are restored.
#
# Usage: modules/dropshade/update-hashes.xsh
$XONSH_SUBPROC_RAISE_ERROR = False

import atexit, os, shutil, sys, tempfile

repo = os.path.realpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
nix_file = "modules/dropshade/package.nix"
lock_file = "modules/dropshade/Cargo.lock"

# Back up the original files up-front so any failure can restore them.
tmp_dir = tempfile.mkdtemp()
shutil.copy(os.path.join(repo, nix_file), os.path.join(tmp_dir, 'package.nix'))
shutil.copy(os.path.join(repo, lock_file), os.path.join(tmp_dir, 'Cargo.lock'))

success = False
def cleanup():
    if not success:
        shutil.copy(os.path.join(tmp_dir, 'package.nix'), os.path.join(repo, nix_file))
        shutil.copyfile(os.path.join(tmp_dir, 'Cargo.lock'), os.path.join(repo, lock_file))
        print('❌ Update aborted — original files restored.', file=sys.stderr)
    shutil.rmtree(tmp_dir, ignore_errors=True)
atexit.register(cleanup)

os.chdir(repo)

version = $(sed -n 's/^[[:space:]]*version = "\\([^"]*\\)";/\\1/p' @([nix_file]) | head -n1).strip()
if not version:
    print(f'❌ Could not read \'version\' from {nix_file}', file=sys.stderr)
    sys.exit(1)
print(f'⏳ dropshade version in {nix_file}: {version}')

owner = $(sed -n 's/^[[:space:]]*owner = "\\([^"]*\\)";/\\1/p' @([nix_file]) | head -n1).strip()
repo_name = $(sed -n 's/^[[:space:]]*repo = "\\([^"]*\\)";/\\1/p' @([nix_file]) | head -n1).strip()
if not owner or not repo_name:
    print(f'❌ Could not read owner/repo from {nix_file}', file=sys.stderr)
    sys.exit(1)
url = f"https://github.com/{owner}/{repo_name}/archive/refs/tags/v{version}.tar.gz"

print(f'1/2 Fetching src hash for v{version} (nix-prefetch-url --unpack)…')
url_out = $(nix-prefetch-url --unpack --print-path @(url) 2>&1)
src_path = url_out.splitlines()[-1] if url_out.splitlines() else ''
if not src_path or not os.path.exists(src_path):
    print(f'❌ nix-prefetch-url failed for {url}', file=sys.stderr)
    print(url_out, file=sys.stderr)
    sys.exit(1)
src_hash = $(nix hash path --type sha256 @(src_path)).strip()
if not src_hash:
    print(f'❌ \'nix hash path --type sha256\' failed for {src_path}', file=sys.stderr)
    sys.exit(1)

sed_script = r'''s|^([[:space:]]*)hash = "[^"]*";|\1hash = "%s";|''' % src_hash
$(sed -i -E @(sed_script) @([nix_file]))

print(f'2/2 Refreshing Cargo.lock from v{version}…')
lock_src = os.path.join(src_path, 'Cargo.lock')
if os.path.isfile(lock_src):
    shutil.copyfile(lock_src, os.path.join(repo, lock_file))
    print(f'✓ Copied Cargo.lock from the v{version} tag')
else:
    print(f'❌ No Cargo.lock found at the root of {url} — aborting (left files restored)', file=sys.stderr)
    sys.exit(1)

success = True

print()
print(f'✅ Wrote the following hash for v{version}:')
_hits = $(grep -n -E '(sha256|hash) *= *"' @([nix_file]))
print(_hits.rstrip())
print()
print('ℹ️  Validate with: /run/wrappers/bin/sudo /etc/agent-nix-rebuild dry-activate')
