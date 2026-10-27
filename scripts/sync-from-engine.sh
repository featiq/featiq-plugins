#!/usr/bin/env bash
# Mirror the generated plugin packages from the engine repo into this repo.
#   scripts/sync-from-engine.sh <engine-root>           replace both trees and VERSION
#   scripts/sync-from-engine.sh <engine-root> --check   write nothing; exit 1 listing every differing path
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ENGINE="" CHECK=0
for arg in "$@"; do
  case "$arg" in
    --check) CHECK=1 ;;
    *) ENGINE="$arg" ;;
  esac
done
[ -n "$ENGINE" ] || { echo "usage: $0 <engine-root> [--check]" >&2; exit 2; }
ENGINE="$(cd "$ENGINE" && pwd)"
CLI="$ENGINE/featiq/packages/cli"
[ -f "$CLI/package.json" ] || { echo "not an engine root: $ENGINE" >&2; exit 2; }

node "$CLI/agent/generate.mjs" --check || { echo "engine agent output is stale; regenerate it in the engine first" >&2; exit 1; }

VERSION_NEW="$(node -p 'require(process.argv[1]).version' "$CLI/package.json")"
PAIRS=("$CLI/agent/claude-code:$ROOT/ctx-loop" "$CLI/agent/codex:$ROOT/plugins/ctx-loop")

if [ "$CHECK" = 1 ]; then
  STATUS=0
  differ() { echo "  $1"; STATUS=1; }
  for pair in "${PAIRS[@]}"; do
    src="${pair%%:*}" dst="${pair##*:}"
    rel="${dst#"$ROOT"/}"
    { (cd "$src" && find . -type f); [ -d "$dst" ] && (cd "$dst" && find . -type f); true; } | sort -u | while read -r f; do
      cmp -s "$src/$f" "$dst/$f" 2>/dev/null || echo "$rel/${f#./}"
    done > "${TMPDIR:-/tmp}/sync-check.$$" || true
    if [ -s "${TMPDIR:-/tmp}/sync-check.$$" ]; then
      while read -r p; do differ "$p"; done < "${TMPDIR:-/tmp}/sync-check.$$"
    fi
    rm -f "${TMPDIR:-/tmp}/sync-check.$$"
  done
  if [ ! -f "$ROOT/VERSION" ] || [ "$(cat "$ROOT/VERSION")" != "$VERSION_NEW" ]; then differ "VERSION"; fi
  [ "$STATUS" = 0 ] || echo "differs from engine (run scripts/sync-from-engine.sh <engine-root>)" >&2
  exit "$STATUS"
fi

for pair in "${PAIRS[@]}"; do
  src="${pair%%:*}" dst="${pair##*:}"
  rm -rf "$dst"
  mkdir -p "$dst"
  cp -R "$src/." "$dst/"
done
printf '%s\n' "$VERSION_NEW" > "$ROOT/VERSION"
echo "synced $VERSION_NEW"
