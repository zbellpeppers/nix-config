#!/usr/bin/env shed
# update-hashes.sh — recompute the fixed-output AppImage hash for the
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
# Usage: modules/exiled-exchange/update-hashes.sh
set -uo pipefail

repo="$(cd "$(dirname "$0")/../.." && pwd)"
nix_file="modules/exiled-exchange/default.nix"

# Back up the original file up-front so any failure can restore it.
tmp_dir="$(mktemp -d)"
cp "$repo/$nix_file" "$tmp_dir/default.nix"

success=0
cleanup() {
    if [ "$success" != "1" ]; then
        cp "$tmp_dir/default.nix" "$repo/$nix_file"
        echo "❌ Update aborted — original .nix file restored." >&2
    fi
    rm -rf "$tmp_dir"
}
defer cleanup

cd "$repo" || exit 1

version="$(sed -n 's/^[[:space:]]*version = "\([^"]*\)";/\1/p' "$nix_file" | head -n1)"
if [ -z "$version" ]; then
    echo "❌ Could not read 'version' from $nix_file" >&2
    exit 1
fi
echo "⏳ exiled-exchange version in $nix_file: $version"

raw_url="$(sed -n 's/^[[:space:]]*url = "\([^"]*\)";/\1/p' "$nix_file" | head -n1)"
if [ -z "$raw_url" ]; then
    echo "❌ Could not read 'url' from $nix_file" >&2
    exit 1
fi
url="$(printf '%s' "$raw_url" | sed -E "s|\\\$\{[^}]*\}|$version|g")"

echo "1/1 Fetching src hash for v$version (nix-prefetch-url)…"
url_out="$(nix-prefetch-url --print-path "$url" 2>&1)"
src_path="$(echo "$url_out" | tail -n1)"
if [ -z "$src_path" ] || [ ! -e "$src_path" ]; then
    echo "❌ nix-prefetch-url failed for $url" >&2
    echo "$url_out" >&2
    exit 1
fi
src_hash="$(nix hash file --type sha256 "$src_path")"
if [ -z "$src_hash" ]; then
    echo "❌ 'nix hash file --type sha256' failed for $src_path" >&2
    exit 1
fi
sed -i -E "s|^([[:space:]]*)hash = \"[^\"]*\";|\1hash = \"$src_hash\";|" "$nix_file"

success=1

echo
echo "✅ Wrote the following hash for v$version:"
grep -n -E 'hash *= *"' "$nix_file"
echo
echo "ℹ️  Validate with: /run/wrappers/bin/sudo /etc/agent-nix-rebuild dry-activate"
