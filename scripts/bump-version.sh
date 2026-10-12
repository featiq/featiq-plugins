#!/usr/bin/env bash
# bump-version.sh <new-version> [--source-dir <path>]
#
# Bumps the release version across the plugin repo (shim VERSION +
# plugin.json) and, when --source-dir points at the Rust workspace
# checkout, across the source repo too (both Cargo.tomls + ui/package.json).
# Commit each repo separately, then tag v<version> in BOTH repos and push
# the plugin-repo tag to trigger .github/workflows/release.yml.
set -euo pipefail

VERSION="${1:?usage: bump-version.sh <new-version> [--source-dir <path>]}"
SOURCE_DIR=""
if [ "${2:-}" = "--source-dir" ]; then
    SOURCE_DIR="${3:?missing --source-dir path}"
fi

case "$VERSION" in
    [0-9]*.[0-9]*.[0-9]*) ;;
    *) echo "bump-version: bad version '$VERSION'" >&2; exit 1 ;;
esac

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"

# --- plugin repo ---
SHIM="$REPO_ROOT/ctx-loop/bin/ctx-loop"
PLUGIN_JSON="$REPO_ROOT/ctx-loop/.claude-plugin/plugin.json"

sed -i "s/^VERSION=\"[^\"]*\"/VERSION=\"$VERSION\"/" "$SHIM"
sed -i "s/\"version\": *\"[^\"]*\"/\"version\": \"$VERSION\"/" "$PLUGIN_JSON"
sh -n "$SHIM"
python3 -m json.tool "$PLUGIN_JSON" > /dev/null
echo "bumped: $SHIM, $PLUGIN_JSON -> $VERSION"

# --- source repo (optional) ---
if [ -n "$SOURCE_DIR" ]; then
    for f in "$SOURCE_DIR/ctx-loop/Cargo.toml" "$SOURCE_DIR/ctx-loop-sources/Cargo.toml"; do
        [ -f "$f" ] || { echo "bump-version: missing $f" >&2; exit 1; }
        sed -i "0,/^version = \"[^\"]*\"/s//version = \"$VERSION\"/" "$f"
        echo "bumped: $f -> $VERSION"
    done
    UJ="$SOURCE_DIR/ctx-loop/ui/package.json"
    [ -f "$UJ" ] || { echo "bump-version: missing $UJ" >&2; exit 1; }
    sed -i "s/\"version\": *\"[^\"]*\"/\"version\": \"$VERSION\"/" "$UJ"
    python3 -m json.tool "$UJ" > /dev/null
    echo "bumped: $UJ -> $VERSION"
    echo "REMINDER: also update Cargo.lock in the source repo (cargo check will do it), then commit + tag v$VERSION there."
fi

echo "done. Next: commit, tag v$VERSION in the plugin repo, push the tag."
