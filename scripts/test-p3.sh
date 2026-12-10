#!/usr/bin/env bash
# P3 done-check: the plugin repo is the engine's generated packages, launchers and install script; every version
# and checksum pin agrees; no npx or npm package reference is left. Runs offline: the release-mode cases use a
# local HTTP server in place of GitHub Releases.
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

for f in install.sh ctx-loop/bin/ctx-loop plugins/ctx-loop/bin/ctx-loop; do
  sh -n "$f"
  echo "OK sh -n $f"
done

node scripts/check-pins.mjs

SCRATCH="$(mktemp -d)"
SERVER_PID=""
cleanup() {
  if [ -n "$SERVER_PID" ]; then
    kill "$SERVER_PID" 2>/dev/null || true
    wait "$SERVER_PID" 2>/dev/null || true
  fi
  rm -rf "$SCRATCH"
}
trap cleanup EXIT

# expect_fail <repo> <label> <stderr pattern> [env...]: check-pins must exit non-zero and say why.
expect_fail() {
  local dir="$1" label="$2" pattern="$3"
  shift 3
  if (cd "$dir" && env "$@" node scripts/check-pins.mjs > "$SCRATCH/out" 2>&1); then
    echo "sad path not caught: $label" >&2
    exit 1
  fi
  if ! grep -q -- "$pattern" "$SCRATCH/out"; then
    echo "sad path failed for another reason: $label (want \"$pattern\")" >&2
    cat "$SCRATCH/out" >&2
    exit 1
  fi
  echo "sad path caught: $label"
}
copy_repo() {
  mkdir -p "$1"
  git ls-files -z | xargs -0 tar -cf - | tar -xf - -C "$1"
  git -C "$1" init -q
  git -C "$1" add -A
}
# edit <file> <js expression over s>: rewrite a file in place, keeping its mode.
edit() {
  node -e '
const fs = require("fs");
const s = fs.readFileSync(process.argv[1], "utf8");
fs.writeFileSync(process.argv[1], eval(process.argv[2]));
' "$1" "$2"
}

copy_repo "$SCRATCH/version"
edit "$SCRATCH/version/ctx-loop/bin/ctx-loop" 's.replace(/^CTX_LOOP_VERSION=.*$/m, "CTX_LOOP_VERSION=0.0.0")'
expect_fail "$SCRATCH/version" "launcher pinned to another version" "CTX_LOOP_VERSION=0.0.0 != VERSION"

copy_repo "$SCRATCH/drift"
edit "$SCRATCH/drift/install.sh" 's.replace(/^CTX_LOOP_SHA256_linux_x64=.*$/m, "CTX_LOOP_SHA256_linux_x64=" + "a".repeat(64))'
expect_fail "$SCRATCH/drift" "install.sh checksum differs from the plugin launcher" "checksum for linux-x64 differs"

copy_repo "$SCRATCH/mode"
chmod 0644 "$SCRATCH/mode/plugins/ctx-loop/bin/ctx-loop"
expect_fail "$SCRATCH/mode" "launcher lost its executable bit" "launcher is not executable"

copy_repo "$SCRATCH/npx"
printf '\nRun `npx -y ctx-loop serve`.\n' >> "$SCRATCH/npx/ctx-loop/skills/save/SKILL.md"
expect_fail "$SCRATCH/npx" "npx left in a skill" "retired distribution reference"

copy_repo "$SCRATCH/npm"
edit "$SCRATCH/npm/plugins/ctx-loop/.mcp.json" 's.replace("serve", "serve @featiq/ctx-loop")'
expect_fail "$SCRATCH/npm" "npm package name left in an MCP config" "retired distribution reference"

copy_repo "$SCRATCH/asset"
edit "$SCRATCH/asset/install.sh" 's.replace(/^(\s*url=\S*\/ctx-loop-\$target)(\.gz)?$/m, (_, u, gz) => u + (gz ? "" : ".gz"))'
expect_fail "$SCRATCH/asset" "install.sh downloads another asset name than the plugin launchers" "install.sh: downloads ctx-loop-\$target"

# Release mode: a fixture release served over local HTTP stands in for GitHub Releases. Its assets carry the name the
# launchers download (ctx-loop-<os>-<arch>.gz since 0.4.0, no suffix before).
SUFFIX="$(sed -nE 's|^[[:space:]]*url=.*/ctx-loop-\$target(\.gz)?$|\1|p' ctx-loop/bin/ctx-loop)"
ASSETS="$SCRATCH/assets"
mkdir -p "$ASSETS"
: > "$ASSETS/SHA256SUMS"
for t in darwin-arm64 darwin-x64 linux-x64 linux-arm64; do
  printf 'fixture binary %s\n' "$t" > "$ASSETS/ctx-loop-$t$SUFFIX"
  node -e 'const c=require("crypto"),f=require("fs");console.log(c.createHash("sha256").update(f.readFileSync(process.argv[1])).digest("hex")+"  ctx-loop-"+process.argv[2])' \
    "$ASSETS/ctx-loop-$t$SUFFIX" "$t$SUFFIX" >> "$ASSETS/SHA256SUMS"
done
node -e '
const http = require("http"), fs = require("fs"), path = require("path");
const dir = process.argv[1];
const server = http.createServer((req, res) => {
  const file = path.join(dir, path.basename(decodeURIComponent(req.url)));
  if (!fs.existsSync(file)) { res.writeHead(404); return res.end(); }
  const body = fs.readFileSync(file);
  res.writeHead(200, { "content-length": body.length });
  res.end(req.method === "HEAD" ? undefined : body);
});
server.listen(0, "127.0.0.1", () => fs.writeFileSync(process.argv[2], String(server.address().port)));
' "$ASSETS" "$SCRATCH/port" &
SERVER_PID=$!
for _ in $(seq 50); do [ -s "$SCRATCH/port" ] && break; sleep 0.1; done
[ -s "$SCRATCH/port" ] || { echo "fixture release server did not start" >&2; exit 1; }
BASE="http://127.0.0.1:$(cat "$SCRATCH/port")"

copy_repo "$SCRATCH/released"
for f in install.sh ctx-loop/bin/ctx-loop plugins/ctx-loop/bin/ctx-loop; do
  SUMS="$ASSETS/SHA256SUMS" edit "$SCRATCH/released/$f" '
const sums = require("fs").readFileSync(process.env.SUMS, "utf8").trim().split("\n").map((l) => l.split(/\s+/));
const key = (name) => "CTX_LOOP_SHA256_" + name.slice(9).replace(/\.gz$/, "").replace("-", "_");
sums.reduce((out, [hash, name]) => out.replace(new RegExp("^" + key(name) + "=.*$", "m"), key(name) + "=" + hash), s)'
done
(cd "$SCRATCH/released" && FEATIQ_CHECK_RELEASE=1 CTX_LOOP_DOWNLOAD_BASE="$BASE" node scripts/check-pins.mjs)
echo "happy path: release mode accepts a matching fixture release"

copy_repo "$SCRATCH/unreleased"
for f in install.sh ctx-loop/bin/ctx-loop plugins/ctx-loop/bin/ctx-loop; do
  edit "$SCRATCH/unreleased/$f" 's.replace(/^(CTX_LOOP_SHA256_[a-z0-9_]+)=.*$/gm, "$1=unreleased")'
done
expect_fail "$SCRATCH/unreleased" "unreleased checksums in release mode" '"unreleased"' FEATIQ_CHECK_RELEASE=1 CTX_LOOP_DOWNLOAD_BASE="$BASE"

cp "$ASSETS/SHA256SUMS" "$SCRATCH/SHA256SUMS.good"
edit "$ASSETS/SHA256SUMS" 's.replace(/^[0-9a-f]{64}(?=  ctx-loop-darwin-arm64)/m, "b".repeat(64))'
expect_fail "$SCRATCH/released" "launcher checksum differs from the release SHA256SUMS" "!= release SHA256SUMS" \
  FEATIQ_CHECK_RELEASE=1 CTX_LOOP_DOWNLOAD_BASE="$BASE"
cp "$SCRATCH/SHA256SUMS.good" "$ASSETS/SHA256SUMS"

rm "$ASSETS/ctx-loop-linux-arm64$SUFFIX"
expect_fail "$SCRATCH/released" "release asset missing" "ctx-loop-linux-arm64$SUFFIX: HEAD answered HTTP 404" \
  FEATIQ_CHECK_RELEASE=1 CTX_LOOP_DOWNLOAD_BASE="$BASE"

if [ -n "${ENGINE_DIR:-}" ]; then
  bash scripts/sync-from-engine.sh "$ENGINE_DIR" --check
else
  echo "sync-from-engine check skipped (ENGINE_DIR not set)"
fi
echo "test-p3 OK"
