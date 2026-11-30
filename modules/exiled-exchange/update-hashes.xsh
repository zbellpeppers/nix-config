#!/usr/bin/env xonsh
# update-hashes.xsh — recompute the fixed-output AppImage hash for the
# version pinned in modules/exiled-exchange/default.nix and write it back:
#
#   default.nix  hash — fetchurl, flat hash of the AppImage file
#                      (via nix-prefetch-url, no build)
#
# This does NOT bump versions — edit `version` in default.nix first and
# then run this script. It never compiles anything: the hash is fetched
# directly.
#
# If anything goes wrong, the original .nix file is restored.
#
# Usage: modules/exiled-exchange/update-hashes.xsh
$XONSH_SUBPROC_RAISE_ERROR = False

import atexit, os, re, shutil, sys, tempfile

repo = os.path.realpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
nix_file = "modules/exiled-exchange/default.nix"

# Back up the original file up-front so any failure can restore it.
tmp_dir = tempfile.mkdtemp()
shutil.copy(os.path.join(repo, nix_file), os.path.join(tmp_dir, 'default.nix'))

success = False
def cleanup():
    if not success:
        shutil.copy(os.path.join(tmp_dir, 'default.nix'), os.path.join(repo, nix_file))
        print('❌ Update aborted — original .nix file restored.', file=sys.stderr)
    shutil.rmtree(tmp_dir, ignore_errors=True)
atexit.register(cleanup)

os.chdir(repo)

version = $(sed -n 's/^[[:space:]]*version = "\\([^"]*\\)";/\\1/p' @([nix_file]) | head -n1).strip()
if not version:
    print(f'❌ Could not read \'version\' from {nix_file}', file=sys.stderr)
    sys.exit(1)
print(f'⏳ exiled-exchange version in {nix_file}: {version}')

raw_url = $(sed -n 's/^[[:space:]]*url = "\\([^"]*\\)";/\\1/p' @([nix_file]) | head -n1).strip()
if not raw_url:
    print(f'❌ Could not read \'url\' from {nix_file}', file=sys.stderr)
    sys.exit(1)
# Replace every ${version} placeholder in the URL with the pinned version.
url = re.sub(r'\$\{[^}]*\}', version, raw_url)

print(f'1/1 Fetching src hash for v{version} (nix-prefetch-url)…')
url_out = $(nix-prefetch-url --print-path @(url) 2>&1)
src_path = url_out.splitlines()[-1] if url_out.splitlines() else ''
if not src_path or not os.path.exists(src_path):
    print(f'❌ nix-prefetch-url failed for {url}', file=sys.stderr)
    print(url_out, file=sys.stderr)
    sys.exit(1)
src_hash = $(nix hash file --type sha256 @(src_path)).strip()
if not src_hash:
    print(f'❌ \'nix hash file --type sha256\' failed for {src_path}', file=sys.stderr)
    sys.exit(1)

sed_script = r'''s|^([[:space:]]*)hash = "[^"]*";|\1hash = "%s";|''' % src_hash
$(sed -i -E @(sed_script) @([nix_file]))

success = True

print()
print(f'✅ Wrote the following hash for v{version}:')
_hits = $(grep -n -E '(sha256|hash) *= *"' @([nix_file]))
print(_hits.rstrip())
print()
print('ℹ️  Validate with: /run/wrappers/bin/sudo /etc/agent-nix-rebuild dry-activate')
