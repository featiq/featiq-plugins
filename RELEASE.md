# Release runbook

The plugins are generated in the engine repo and published as the npm package
`@featiq/ctx-loop`. This repo mirrors the generated packages and pins every
command to one version, kept in `VERSION`.

## Cut a release

1. Engine: bump `featiq/packages/cli/package.json` `.version`, run
   `node packages/cli/agent/generate.mjs` from `featiq/`, commit, merge.
2. Engine: tag `ctx-loop-v<version>` (it must equal the package version).
3. Publish `@featiq/ctx-loop` locally from the founder's machine (see the engine's
   `dod/migration/P3/README.md` §1). Wait until `npm view @featiq/ctx-loop@<version> version` prints the version.
4. Here: `bash scripts/sync-from-engine.sh <engine-root>`. It refuses a stale engine render, replaces
   `ctx-loop/` and `plugins/ctx-loop/`, and writes `VERSION`.
5. Update the version in the README install commands to match `VERSION`.
6. Here: `FEATIQ_CHECK_NPM=1 bash scripts/test-p3.sh`. It fails until the version is on npm.
7. Commit on a branch, merge to `main`. Users pick the update up through their plugin marketplace.

## Checks

- `bash scripts/test-p3.sh`: JSON parses, every pin equals `VERSION`, no retired binary references,
  sad-path self-tests. With `ENGINE_DIR=<engine-root>` it also runs `sync-from-engine.sh --check`.
- `node scripts/check-pins.mjs`: the pin check alone. `FEATIQ_CHECK_NPM=1` adds the npm lookup.

## Codex marketplace

`.agents/plugins/marketplace.json` follows https://developers.openai.com/codex/plugins/build/.
Unconfirmed until a live install: the enum values `policy.installation: "AVAILABLE"`,
`policy.authentication: "ON_INSTALL"` and `category: "Productivity"`. Confirm them with
`codex plugin marketplace add featiq/featiq-plugins` on a clean machine and fix them here if Codex rejects them.
No OpenAI directory submission is part of the release.
