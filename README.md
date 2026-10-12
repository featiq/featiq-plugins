# FeatIQ Context Engine

A team context store that runs the maintenance loop a forward-deployed
engineer would run — capture, draft, decay-flag, retire — with a human
approving every judgment call in seconds, serving fine-grained,
provenance-tagged context into AI sessions on demand.

This repo is the plugin marketplace home (`featiq`) for the
**ctx-loop** Claude Code plugin. It ships the plugin surface — skills,
hooks, MCP config, and a POSIX shim — plus the release pipeline that
builds and sha256-pins the native binary.

## Install

```
/plugin marketplace add <owner>/featiq-plugins
/plugin install ctx-loop@featiq
```

On first run the shim downloads the pinned `ctx-loop` binary for your
OS/CPU, verifies its sha256 before executing, and caches it under
`~/.ctx-loop/bin/<version>/`. Afterwards it works fully offline.
Uninstalling the plugin leaves `~/.ctx-loop/` (config, cards) intact.

## Use

| Command | What it does |
|---|---|
| `/ctx-loop:ingest @docs/…` | Ingest files/dirs into review candidates |
| `/ctx-loop:ingest-session` | Draft candidates from the current session |
| `/ctx-loop:list` | Open the card board in your browser |
| `/ctx-loop:context <id\|words>` | Pull approved cards into the session |

Every candidate lands in **Needs Review**. Approve on the card page in the
browser — approval is human-only and one click. Only `published` cards are
ever served to agents; a query with no match returns "no matching context",
never unrelated cards.

## Security model

- Binaries are **sha256-pinned in the shipped shim**; a mismatch refuses to run.
- Secrets fail closed per segment, before anything is stored or sent to a model.
- Approval lives only behind the cookie-authed browser card page — no skill,
  MCP tool, or CLI path can approve or publish.
- Serve events store query hashes, never query text.

## Repo layout

```
.claude-plugin/marketplace.json   marketplace "featiq"
ctx-loop/                         the plugin: skills, hooks, .mcp.json, bin/
.github/workflows/release.yml    4-target release pipeline → GitHub Release → pin update
.github/workflows/pr-checks.yml   plugin-surface validation
scripts/                          update-pins.sh, bump-version.sh
pins/                             why the pin table starts empty
RELEASE.md                        runbook: from zero to a published release
```

The Rust source lives in a separate repo (see `RELEASE.md`); this repo holds
only the plugin surface and the release artifacts.

## License

TBD — choose one before the first public release.
