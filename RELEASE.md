# RELEASE.md — from zero to a published ctx-loop release

This is the runbook for taking the `featiq-plugins` repo from this bundle
to a real, installable release. Estimated hands-on time: ~1 hour, plus
~20–40 min of CI on the first release.

## 0. Point the repo at your GitHub location

The shim downloads binaries from GitHub Releases. Two places assume the
repo lives at `github.com/featiq/featiq-plugins` — fix them if yours differs:

1. `ctx-loop/bin/ctx-loop`, top of file: `RELEASE_BASE_URL` default.
   (You can also override per-machine with `CTX_LOOP_RELEASE_BASE_URL`.)
2. `.claude-plugin/marketplace.json`: the `owner.name` field.

Everything else (asset names, pin format) is location-independent.

## 1. Create the repo (private first)

Create a **private** repository named `featiq-plugins` on GitHub — you'll
flip it public after self-testing (step 7). While private, `marketplace add`
works for you but needs GitHub auth in the environment where Claude Code
runs. Then:

```bash
cd featiq-plugins            # this directory
git init -b main
git add -A
git commit -m "chore: initial featiq-plugins marketplace (ctx-loop plugin + release pipeline)"
git remote add origin git@github.com:<you>/featiq-plugins.git
git push -u origin main
```

Check the Actions tab: `pr-checks` should run green on the push.

## 2. Create the source repo (private recommended)

The Rust workspace stays out of this public repo by design. Create a
second repo (private is fine — CI reads it with `GITHUB_TOKEN` only if
it's in the same org/user… **note:** `actions/checkout` with
`GITHUB_TOKEN` cannot read a *private* repo from a *public* workflow run
by default. Two options: make the source repo public, or add a fine-grained
PAT as a `SOURCE_REPO_TOKEN` secret and wire it into the checkout step.)

Copy from the local build tree into the source repo:

```
Cargo.toml
Cargo.lock            # required — the release build uses --locked
ctx-loop/             # the crate (src/, Cargo.toml)
ctx-loop-sources/     # the adapters crate
```

Do **not** copy `ctx-loop/ui/node_modules/` or `ctx-loop/ui/out/` —
CI builds the UI fresh (`npm ci && CTX_LOOP_MODE=local npm run build`).

Suggested `.gitignore` for the source repo: `/target`, `node_modules`,
`ctx-loop/ui/out`, `ctx-loop/ui/.next`.

```bash
# in the source repo
git add -A && git commit -m "chore: ctx-loop v0.1.0 source"
git tag v0.1.0 && git push origin main v0.1.0
```

The source tag **must** match the plugin release tag (`v0.1.0`); the
release workflow checks out the source at that ref.

## 3. Set the SOURCE_REPO variable

In the `featiq-plugins` repo: **Settings → Secrets and variables →
Actions → Variables → New repository variable**

- Name: `SOURCE_REPO`
- Value: `<owner>/<source-repo>` (e.g. `fairsplace/ai-labor`)

Without it the release workflow fails fast with a clear error.

## 4. Cut the first release

```bash
# in featiq-plugins
git tag v0.1.0 && git push origin v0.1.0
```

(or: Actions → `release` → Run workflow, with `version: 0.1.0`).

CI then:
1. Builds `ctx-loop` for 4 targets (Linux x64/arm64, macOS arm64 +
   x64 cross-built on the arm64 runner), each with the freshly built
   static UI embedded.
2. Creates the GitHub Release `v0.1.0` with assets named exactly
   `ctx-loop-<target>` (+ `.sha256` sidecars).
3. Runs `scripts/update-pins.sh 0.1.0 dist/` → writes the four sha256
   pins into `ctx-loop/bin/ctx-loop` (`PIN_TABLE`) and pushes the pin
   commit to `main`.

If `main` is branch-protected, the final push is rejected — replace that
step with a PR (e.g. `peter-evans/create-pull-request`) and merge it.

## 5. Verify while private (local binary, no download yet)

While the repo is private, release assets require GitHub auth to download,
so the shim's anonymous download path can't be exercised yet. Test with a
local binary instead — the shim's `CTX_LOOP_BIN` escape hatch execs it
directly and performs no network I/O:

```bash
export CTX_LOOP_BIN=/path/to/your/local/target/release/ctx-loop
```

```text
/plugin marketplace add <you>/featiq-plugins
/plugin install ctx-loop@featiq
```

First `/ctx-loop:list` should open the board and work offline afterwards.
The anonymous download path gets its real verification in step 7, after
you go public.

## 6. Cutting the next release

```bash
scripts/bump-version.sh 0.2.0 --source-dir /path/to/source-checkout
# commit + push in BOTH repos, tag v0.2.0 in BOTH repos, push the tags
```

Tagging the plugin repo triggers the pipeline; the pin commit it pushes
is what users' next plugin update picks up. The shim keeps the previous
version's binary cached under `~/.ctx-loop/bin/<old>/`, so upgrades are
non-destructive (`ctx-loop gc` prunes older ones — post-MVP helper).

## 7. Go public (after self-testing)

When you're happy with the private install: repo **Settings → General →
Danger Zone → Change visibility → Make public**. Then prove the public
install path with an unauthenticated download + pin check on a machine
with an empty `~/.ctx-loop`:

```bash
export CTX_LOOP_BIN=""   # make sure the dev escape hatch is unset
curl -fsSL -o /tmp/probe \
  https://github.com/<you>/featiq-plugins/releases/download/v0.1.0/ctx-loop-x86_64-unknown-linux-gnu
PIN=$(awk '/^PIN_TABLE=/{f=1; sub(/^PIN_TABLE="/,"")} f{print} /^"$/{if(f) exit}' \
  ctx-loop/bin/ctx-loop | sed 's/"$//' | awk '$1=="0.1.0" && $2=="x86_64-unknown-linux-gnu"{print $3}')
echo "$PIN  /tmp/probe" | sha256sum -c -
```

If the pin check passes, `/plugin marketplace add <you>/featiq-plugins`
followed by `/plugin install ctx-loop@featiq` gives any user the one-time
download ("downloading ctx-loop v0.1.0 …") and a fully offline setup after.

## Troubleshooting

- **Release workflow fails at "Check SOURCE_REPO is set"** → step 3.
- **Pin commit push rejected** → branch protection; switch to a PR flow.
- **macOS x86_64 build fails on the arm64 runner** → the cross-build
  assumes Apple Clang handles `-arch x86_64` (true on current Xcode);
  fallback: add a `macos-13`-class Intel runner to the matrix.
- **Shim says "no sha256 pin … no release published yet"** → expected
  before the first release completes (fail-closed by design); set
  `CTX_LOOP_BIN` to a local build for dev.
- **Plugin install shows old version** → the marketplace caches; the pin
  commit must be on `main` (step 4.3) before users update.
