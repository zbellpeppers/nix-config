#!/usr/bin/env shed
# update-hashes.sh — recompute the fixed-output src hash for the version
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
# Usage: modules/dropshade/update-hashes.sh
set -uo pipefail

repo="$(cd "$(dirname "$0")/../.." && pwd)"
nix_file="modules/dropshade/package.nix"
lock_file="modules/dropshade/Cargo.lock"

# Back up the original files up-front so any failure can restore them.
tmp_dir="$(mktemp -d)"
cp "$repo/$nix_file" "$tmp_dir/package.nix"
cp "$repo/$lock_file" "$tmp_dir/Cargo.lock"

success=0
cleanup() {
    if [ "$success" != "1" ]; then
        cp "$tmp_dir/package.nix" "$repo/$nix_file"
        cp "$tmp_dir/Cargo.lock" "$repo/$lock_file"
        echo "❌ Update aborted — original files restored." >&2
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
echo "⏳ dropshade version in $nix_file: $version"

owner="$(sed -n 's/^[[:space:]]*owner = "\([^"]*\)";/\1/p' "$nix_file" | head -n1)"
repo_name="$(sed -n 's/^[[:space:]]*repo = "\([^"]*\)";/\1/p' "$nix_file" | head -n1)"
if [ -z "$owner" ] || [ -z "$repo_name" ]; then
    echo "❌ Could not read owner/repo from $nix_file" >&2
    exit 1
fi
url="https://github.com/${owner}/${repo_name}/archive/refs/tags/v${version}.tar.gz"

echo "1/2 Fetching src hash for v$version (nix-prefetch-url --unpack)…"
url_out="$(nix-prefetch-url --unpack --print-path "$url" 2>&1)"
src_path="$(echo "$url_out" | tail -n1)"
if [ -z "$src_path" ] || [ ! -e "$src_path" ]; then
    echo "❌ nix-prefetch-url failed for $url" >&2
    echo "$url_out" >&2
    exit 1
fi
src_hash="$(nix hash path --type sha256 "$src_path")"
if [ -z "$src_hash" ]; then
    echo "❌ 'nix hash path --type sha256' failed for $src_path" >&2
    exit 1
fi
sed -i -E "s|^([[:space:]]*)hash = \"[^\"]*\";|\1hash = \"$src_hash\";|" "$nix_file"

echo "2/2 Refreshing Cargo.lock from v$version…"
if [ -f "$src_path/Cargo.lock" ]; then
    cp "$src_path/Cargo.lock" "$lock_file"
    echo "✓ Copied Cargo.lock from the v$version tag"
else
    echo "❌ No Cargo.lock found at the root of $url — aborting (left files restored)" >&2
    exit 1
fi

success=1

echo
echo "✅ Wrote the following hash for v$version:"
grep -n -E 'hash *= *"' "$nix_file"
echo
echo "ℹ️  Validate with: /run/wrappers/bin/sudo /etc/agent-nix-rebuild dry-activate"
