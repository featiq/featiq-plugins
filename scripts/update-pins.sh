#!/usr/bin/env bash
# update-pins.sh <version> <dist-dir>
#
# Rewrites the PIN_TABLE (and VERSION) in ctx-loop/bin/ctx-loop from the
# per-target .sha256 files the release workflow produced:
#   <dist-dir>/ctx-loop-<target>.sha256   (format: "<sha256>  ctx-loop-<target>")
#
# The four targets are fixed — a missing or malformed entry is a hard
# error, never a silent partial pin.
set -euo pipefail

VERSION="${1:?usage: update-pins.sh <version> <dist-dir>}"
DIST="${2:?usage: update-pins.sh <version> <dist-dir>}"
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SHIM="$REPO_ROOT/ctx-loop/bin/ctx-loop"

case "$VERSION" in
    [0-9]*.[0-9]*.[0-9]*) ;;
    *) echo "update-pins: bad version '$VERSION'" >&2; exit 1 ;;
esac

TARGETS="x86_64-unknown-linux-gnu aarch64-unknown-linux-gnu x86_64-apple-darwin aarch64-apple-darwin"

PINS=""
for t in $TARGETS; do
    f="$DIST/ctx-loop-$t.sha256"
    [ -f "$f" ] || { echo "update-pins: missing $f" >&2; exit 1; }
    sum="$(awk '{print $1}' "$f")"
    case "$sum" in
        ''|*[!0-9a-f]*) { echo "update-pins: non-hex sha256 in $f" >&2; exit 1; } ;;
    esac
    [ "${#sum}" -eq 64 ] || { echo "update-pins: bad sha256 length in $f" >&2; exit 1; }
    PINS="$PINS$VERSION $t $sum
"
done
# Command substitution strips the trailing newline; PINS is now exactly
# four "<version> <target> <sha256>" lines.

awk -v version="$VERSION" -v pins="$PINS" '
    /^VERSION="/ { print "VERSION=\"" version "\""; next }
    /^PIN_TABLE="/ {
        print "PIN_TABLE=\"" pins "\""
        if ($0 ~ /"$/) next        # single-line form (PIN_TABLE="")
        skip = 1; next             # multi-line form: skip until closing quote
    }
    skip && /^"$/ { skip = 0; next }
    skip { next }
    { print }
' "$SHIM" > "$SHIM.new"
mv "$SHIM.new" "$SHIM"
chmod +x "$SHIM"

# Self-verify: the shim must still parse and must now yield all four pins.
sh -n "$SHIM"
for t in $TARGETS; do
    got="$(awk -v v="$VERSION" -v t="$t" '
        /^PIN_TABLE="/{flag=1; sub(/^PIN_TABLE="/,"")}
        flag{print}
        /^"$/{if(flag) exit}' "$SHIM" | sed 's/"$//' | awk -v v="$VERSION" -v t="$t" '$1==v && $2==t {print $3}')"
    [ -n "$got" ] || { echo "update-pins: self-verify failed for $t" >&2; exit 1; }
done
echo "update-pins: pinned ctx-loop v$VERSION for 4 targets"
