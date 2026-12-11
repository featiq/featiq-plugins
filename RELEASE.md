# Release runbook

The plugins are generated in the engine repo. `ctx-loop` ships as one gzipped binary per platform
(`ctx-loop-<os>-<arch>.gz` for `darwin-arm64`, `darwin-x64`, `linux-x64`, `linux-arm64`; raw binaries before 0.4.0),
attached to the GitHub release `ctx-loop-v<version>` of this repo. The launcher downloads the `.gz`, checks its
SHA-256, then decompresses it. Each plugin carries a launcher, `bin/ctx-loop`, with the version and the
four SHA-256 values baked in; `install.sh` carries the same values. `VERSION` holds the one version.

## Cut a release

Order rule: publish the release before `main` points at it. The launcher on `main` downloads from the release,
so its assets must exist first. Step 5 enforces this.

1. Engine, on a release branch: bump `featiq/packages/cli/package.json` `.version` and the matching `version` and
   `releaseTag` in `featiq/apps/site/src/facts.ts` (a site test ties them together). Commit before step 2:
   `release:build` refuses uncommitted changes outside the agent files.
2. Engine, from `featiq/`: `pnpm release:build`. It builds the four binaries, their `.gz` files and
   `packages/cli/dist-bin/SHA256SUMS` (sums of the `.gz` files), smoke-tests the host binary, and regenerates the
   plugin files with the new checksums. Commit, run `pnpm test:release-candidate`, open a PR against `main`.
   Merge it only after step 3: the site names the release tag.
3. Founder: publish the release on this repo from the build of step 2:

   ```sh
   cd <engine-root>/featiq/packages/cli/dist-bin
   gh release create ctx-loop-v<version> --repo featiq/featiq-plugins \
     --title "ctx-loop <version>" --notes-file <release-notes.md> \
     ctx-loop-darwin-arm64.gz ctx-loop-darwin-x64.gz ctx-loop-linux-x64.gz ctx-loop-linux-arm64.gz SHA256SUMS
   ```

   Then tag the engine release commit `ctx-loop-v<version>`.

4. Here, on a branch: `bash scripts/sync-from-engine.sh <engine-root>`. It refuses a stale engine render,
   replaces `ctx-loop/`, `plugins/ctx-loop/` and `install.sh`, keeps the launchers executable, and writes
   `VERSION`.
5. Here: `FEATIQ_CHECK_RELEASE=1 node scripts/check-pins.mjs`. It fails until every launcher checksum equals
   the release's `SHA256SUMS` and every asset URL answers 200 without authentication.
6. Here: `ENGINE_DIR=<engine-root> bash scripts/test-p3.sh`. Commit, then merge to `main`. Users get the update
   through their plugin marketplace.

To check a local build before the upload, sync on a scratch branch, serve `dist-bin/` over HTTP
(`python3 -m http.server --directory <engine-root>/featiq/packages/cli/dist-bin`) and point
`CTX_LOOP_DOWNLOAD_BASE=<url>` at it for step 5. With the same variable and a fresh `CTX_LOOP_HOME`,
`sh ctx-loop/bin/ctx-loop --version` downloads, verifies and runs the build the way a user's first run does.

## Checks

- `bash scripts/test-p3.sh`: JSON parses, launchers pass `sh -n`, the offline pin check, and its sad paths
  (wrong launcher version, checksum drift between launchers, lost executable bit, `npx` or the npm package
  name in plugin files), plus the release-mode cases against a local fixture release. With
  `ENGINE_DIR=<engine-root>` it also runs `sync-from-engine.sh --check`. Runs offline.
- `node scripts/check-pins.mjs`: the pin check alone, offline. `FEATIQ_CHECK_RELEASE=1` adds the release check.

## One-time setup

- Branch protection on `main`: require a pull request; no force pushes; no deletion.
- 2FA on the founder's GitHub account. Release uploads and `main` merges need that account.
- The repo must be public before the first release is useful: the launcher and `install.sh` download
  without authentication, so a private repo's assets answer 404.

## Codex marketplace

`.agents/plugins/marketplace.json` follows https://developers.openai.com/codex/plugins/build/.
Unconfirmed until a live install: the enum values `policy.installation: "AVAILABLE"`,
`policy.authentication: "ON_INSTALL"` and `category: "Productivity"`. Confirm them with
`codex plugin marketplace add featiq/featiq-plugins` on a clean machine and fix them here if Codex rejects them.
No OpenAI directory submission is part of the release.
