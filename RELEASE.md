# Release runbook

The plugins are generated in the engine repo. `ctx-loop` ships as one binary per platform
(`darwin-arm64`, `darwin-x64`, `linux-x64`, `linux-arm64`), attached to the GitHub release
`ctx-loop-v<version>` of this repo. Each plugin carries a launcher, `bin/ctx-loop`, with the version and the
four SHA-256 values baked in; `install.sh` carries the same values. `VERSION` holds the one version.

## Cut a release

Order rule: publish the release before `main` points at it. The launcher on `main` downloads from the release,
so its assets must exist first. Step 5 enforces this.

1. Engine: bump `featiq/packages/cli/package.json` `.version` (the only manual edit).
2. Engine, from `featiq/`: `pnpm release:build`. It builds the four binaries and
   `packages/cli/dist-bin/SHA256SUMS`, smoke-tests the host binary, and regenerates the plugin files with the
   new checksums. Commit, merge into `dev/mvp`, tag `ctx-loop-v<version>`.
3. Founder: publish the release on this repo:

   ```sh
   cd <engine-root>/featiq/packages/cli/dist-bin
   gh release create ctx-loop-v<version> --repo featiq/featiq-plugins \
     --title "ctx-loop <version>" --notes "ctx-loop <version>" \
     ctx-loop-darwin-arm64 ctx-loop-darwin-x64 ctx-loop-linux-x64 ctx-loop-linux-arm64 SHA256SUMS
   ```

4. Here, on a branch: `bash scripts/sync-from-engine.sh <engine-root>`. It refuses a stale engine render,
   replaces `ctx-loop/`, `plugins/ctx-loop/` and `install.sh`, keeps the launchers executable, and writes
   `VERSION`.
5. Here: `FEATIQ_CHECK_RELEASE=1 node scripts/check-pins.mjs`. It fails until every launcher checksum equals
   the release's `SHA256SUMS` and every asset URL answers 200 without authentication.
6. Here: `ENGINE_DIR=<engine-root> bash scripts/test-p3.sh`. Commit, then merge to `main`. Users get the update
   through their plugin marketplace.

To check a local build before the upload, serve `dist-bin/` over HTTP and point
`CTX_LOOP_DOWNLOAD_BASE=<url>` at it for step 5.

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
