#!/usr/bin/env bash
# Mirror the generated plugin packages, launchers and install script from the engine repo into this repo.
#   scripts/sync-from-engine.sh <engine-root>           replace both trees, install.sh and VERSION
#   scripts/sync-from-engine.sh <engine-root> --check   write nothing; exit 1 listing every differing path
# A path differs if its bytes or its executable bit differ (the launchers must stay executable).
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

# The engine renders its checked-in launchers from its checked-in agent/SHA256SUMS (written by `pnpm release:build`).
node "$CLI/agent/generate.mjs" --check || { echo "engine agent output is stale; regenerate it in the engine first" >&2; exit 1; }

VERSION_NEW="$(node -p 'require(process.argv[1]).version' "$CLI/package.json")"
PAIRS=("$CLI/agent/claude-code:$ROOT/ctx-loop" "$CLI/agent/codex:$ROOT/plugins/ctx-loop")
INSTALL_SRC="$CLI/agent/install.sh"
[ -f "$INSTALL_SRC" ] || { echo "engine has no agent/install.sh: $INSTALL_SRC" >&2; exit 1; }

same_file() {
  cmp -s "$1" "$2" 2>/dev/null || return 1
  if [ -x "$1" ]; then [ -x "$2" ]; else [ ! -x "$2" ]; fi
}

if [ "$CHECK" = 1 ]; then
  STATUS=0
  LIST="$(mktemp)"
  trap 'rm -f "$LIST"' EXIT
  for pair in "${PAIRS[@]}"; do
    src="${pair%%:*}" dst="${pair##*:}"
    rel="${dst#"$ROOT"/}"
    { (cd "$src" && find . -type f); [ -d "$dst" ] && (cd "$dst" && find . -type f); true; } | sort -u | while read -r f; do
      same_file "$src/$f" "$dst/$f" || echo "$rel/${f#./}"
    done >> "$LIST"
  done
  same_file "$INSTALL_SRC" "$ROOT/install.sh" || echo "install.sh" >> "$LIST"
  if [ ! -f "$ROOT/VERSION" ] || [ "$(cat "$ROOT/VERSION")" != "$VERSION_NEW" ]; then echo "VERSION" >> "$LIST"; fi
  if [ -s "$LIST" ]; then
    STATUS=1
    sed 's/^/  /' "$LIST"
    echo "differs from engine (run scripts/sync-from-engine.sh <engine-root>)" >&2
  fi
  exit "$STATUS"
fi

for pair in "${PAIRS[@]}"; do
  src="${pair%%:*}" dst="${pair##*:}"
  rm -rf "$dst"
  mkdir -p "$dst"
  cp -Rp "$src/." "$dst/"
done
cp -p "$INSTALL_SRC" "$ROOT/install.sh"
chmod 0755 "$ROOT/install.sh" "$ROOT/ctx-loop/bin/ctx-loop" "$ROOT/plugins/ctx-loop/bin/ctx-loop"
printf '%s\n' "$VERSION_NEW" > "$ROOT/VERSION"
echo "synced $VERSION_NEW"
