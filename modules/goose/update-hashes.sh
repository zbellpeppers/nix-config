#!/usr/bin/env shed
# update-hashes.sh — recompute the three fixed-output hashes for the goose
# version pinned in modules/goose/goose-cli.nix and write them back:
#
#   goose-cli.nix      src hash   — fetchFromGitHub, recursive hash of the
#                                  unpacked tree (via nix-prefetch-url, no build)
#   goose-cli.nix      cargoHash  — vendored Rust crates (fetch-cargo-vendor)
#   goose-desktop.nix  pnpmDeps hash — vendored pnpm store for ui/ (fetchPnpmDeps)
#
# This does NOT bump versions — edit `version` in goose-cli.nix first
# (goose-desktop inherits it) and then run this script. It also never
# compiles goose: the src hash is fetched directly, and the other two
# fetchers only download dependency trees before failing the hash check.
#
# If anything goes wrong, the original .nix files are restored.
#
# Usage: modules/goose/update-hashes.sh
set -uo pipefail

repo="$(cd "$(dirname "$0")/../.." && pwd)"
cli_file="modules/goose/goose-cli.nix"
desktop_file="modules/goose/goose-desktop.nix"

# Back up the original files up-front so any failure can restore them.
tmp_dir="$(mktemp -d)"
cp "$repo/$cli_file" "$tmp_dir/goose-cli.nix"
cp "$repo/$desktop_file" "$tmp_dir/goose-desktop.nix"

success=0
cleanup() {
    if [ "$success" != "1" ]; then
        cp "$tmp_dir/goose-cli.nix" "$repo/$cli_file"
        cp "$tmp_dir/goose-desktop.nix" "$repo/$desktop_file"
        echo "❌ Update aborted — original .nix files restored." >&2
    fi
    rm -rf "$tmp_dir"
}
trap cleanup EXIT

cd "$repo"

version="$(sed -n 's/^[[:space:]]*version = "\([^"]*\)";/\1/p' "$cli_file" | head -n1)"
if [ -z "$version" ]; then
    echo "❌ Could not read 'version' from $cli_file" >&2
    exit 1
fi
echo "⏳ Goose version in $cli_file: $version"

cli_expr='let l = builtins.getFlake "path:'"$repo"'"; pkgs = l.inputs.nixpkgs.legacyPackages.x86_64-linux; in pkgs.callPackage ./modules/goose/goose-cli.nix { }'
desktop_expr='let l = builtins.getFlake "path:'"$repo"'"; pkgs = l.inputs.nixpkgs.legacyPackages.x86_64-linux; goose-cli = pkgs.callPackage ./modules/goose/goose-cli.nix { }; in (pkgs.callPackage ./modules/goose/goose-desktop.nix { inherit goose-cli; }).pnpmDeps'

# $1 = nix expr (fetcher), $2 = label. Prints the "got:" sha256 on stdout.
fetch_hash() {
    local expr="$1" label="$2" out hash
    out="$(nix build --no-link --impure --expr "$expr" 2>&1)"
    hash="$(echo "$out" | grep -oE "got:[[:space:]]*sha256-[A-Za-z0-9+/]+={0,2}" | head -n1 | grep -oE "sha256-[A-Za-z0-9+/]+={0,2}")"
    if [ -z "$hash" ]; then
        echo "❌ $label: could not read 'got:' hash — build output was:" >&2
        echo "$out" >&2
        return 1
    fi
    echo "$hash"
}

# --- phase 1: src hash (direct, no build) -----------------------------------
echo "1/3 Fetching src hash for v$version (nix-prefetch-url --unpack)…"
url="https://github.com/aaif-goose/goose/archive/refs/tags/v${version}.tar.gz"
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
sed -i -E "s|^([[:space:]]*)hash = \"[^\"]*\";|\1hash = \"$src_hash\";|" "$cli_file"

# --- phase 2: cargoHash (vendor fetcher — no compile) ------------------------
echo "2/3 Fetching cargoHash for v$version (vendor fetcher, no compile)…"
sed -i -E "s|^([[:space:]]*)cargoHash = \"[^\"]*\";|\1cargoHash = \"\";|" "$cli_file"
cargo_hash="$(fetch_hash "$cli_expr" "cargoHash")" || exit 1
sed -i -E "s|^([[:space:]]*)cargoHash = \"\";|\1cargoHash = \"$cargo_hash\";|" "$cli_file"

# --- phase 3: pnpmDeps hash (pnpm fetcher — no compile) -----------------------
echo "3/3 Fetching pnpmDeps hash for v$version (pnpm fetcher, no compile)…"
sed -i -E "s|^([[:space:]]*)hash = \"[^\"]*\";|\1hash = \"\";|" "$desktop_file"
pnpm_hash="$(fetch_hash "$desktop_expr" "pnpmDeps")" || exit 1
sed -i -E "s|^([[:space:]]*)hash = \"\";|\1hash = \"$pnpm_hash\";|" "$desktop_file"

success=1

echo
echo "✅ Wrote the following hashes for v$version:"
grep -n -E 'hash *= *"' "$cli_file"
grep -n -E 'hash *= *"' "$desktop_file"
echo
echo "ℹ️  Validate with: /run/wrappers/bin/sudo /etc/agent-nix-rebuild dry-activate"
