#!/usr/bin/env bash
# P3 done-check: the plugin repo is the engine's generated packages, every pin equals VERSION, no Rust binary remains.
# ENGINE_DIR=<engine repo root> additionally checks the trees against the engine.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

for f in $(git ls-files '*.json'); do
  node -e 'JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"))' "$f"
  echo "OK $f"
done

node -e '
const read = (p) => JSON.parse(require("fs").readFileSync(p, "utf8"));
const claude = read(".claude-plugin/marketplace.json");
const codex = read(".agents/plugins/marketplace.json");
for (const [label, m] of [["claude", claude], ["codex", codex]]) {
  if (m.name !== "featiq") throw new Error(label + " marketplace name must be featiq");
  if (!m.plugins.some((p) => p.name === "ctx-loop")) throw new Error(label + " marketplace lacks ctx-loop");
}
const cc = claude.plugins.find((p) => p.name === "ctx-loop");
if (cc.source !== "./ctx-loop") throw new Error("claude source must be ./ctx-loop");
const cx = codex.plugins.find((p) => p.name === "ctx-loop");
if (cx.source.path !== "./plugins/ctx-loop") throw new Error("codex source path must be ./plugins/ctx-loop");
console.log("marketplaces OK");
'

node scripts/check-pins.mjs

SCRATCH="$(mktemp -d)"
trap 'rm -rf "$SCRATCH"' EXIT
expect_fail() {
  if (cd "$1" && node scripts/check-pins.mjs > /dev/null 2>&1); then
    echo "sad path not caught: $2" >&2
    exit 1
  fi
  echo "sad path caught: $2"
}
copy_repo() {
  mkdir -p "$1"
  git ls-files -z | xargs -0 tar -cf - | tar -xf - -C "$1"
  git -C "$1" init -q
}

copy_repo "$SCRATCH/pin"
node -e '
const fs = require("fs");
const p = process.argv[1] + "/ctx-loop/.mcp.json";
fs.writeFileSync(p, fs.readFileSync(p, "utf8").replace(/ctx-loop@[0-9.]+/, "ctx-loop@0.0.0"));
' "$SCRATCH/pin"
git -C "$SCRATCH/pin" add -A
expect_fail "$SCRATCH/pin" "pin changed to 0.0.0"

copy_repo "$SCRATCH/latest"
node -e '
const fs = require("fs");
const p = process.argv[1] + "/ctx-loop/.mcp.json";
fs.writeFileSync(p, fs.readFileSync(p, "utf8").replace(/ctx-loop@[0-9.]+/, "ctx-loop@latest"));
' "$SCRATCH/latest"
git -C "$SCRATCH/latest" add -A
expect_fail "$SCRATCH/latest" "pin changed to @latest"

BIN=bin
copy_repo "$SCRATCH/shim"
mkdir -p "$SCRATCH/shim/ctx-loop/$BIN"
echo "#!/bin/sh" > "$SCRATCH/shim/ctx-loop/$BIN/ctx-loop"
git -C "$SCRATCH/shim" add -A
expect_fail "$SCRATCH/shim" "retired binary shim added"

if [ -n "${ENGINE_DIR:-}" ]; then
  bash scripts/sync-from-engine.sh "$ENGINE_DIR" --check
else
  echo "sync-from-engine check skipped (ENGINE_DIR not set)"
fi
echo "test-p3 OK"
