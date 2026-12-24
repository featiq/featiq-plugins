<div align="center">

# FeatIQ Context Engine

**Your attention decides. Keep AI agents on verified facts.**

<a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT license" /></a>
<a href="#how-it-works"><img src="https://img.shields.io/badge/platforms-macOS%20%7C%20Linux-lightgrey" alt="Supported platforms: macOS arm64, macOS x64, Linux arm64, Linux x64" /></a>

[featiq.dev](https://featiq.dev) | [Install](#install) | [Security](SECURITY.md)

</div>

FeatIQ Context Engine is a free local agent context engine and plugin for Claude Code and Codex that runs on your machine with no account. It keeps your agent on short, source-quoted facts you verify in the browser, with re-check dates and warmed sets for today's task. Learn more at [featiq.dev](https://featiq.dev) or jump to [Install](#install).

## Install

Names used in this repository:

- FeatIQ (FeatIQ Context Engine): the product.
- `featiq`: the plugin marketplace this repository hosts.
- `ctx-loop`: the FeatIQ plugin.

### Claude Code

Inside Claude Code, add the marketplace and install the plugin, then restart your session:

```text
/plugin marketplace add featiq/featiq-plugins
/plugin install ctx-loop@featiq
```

To check that the install worked, run `claude plugin list` from your terminal; it should list `ctx-loop@featiq` as enabled.

### Codex

Add the marketplace from your terminal:

```sh
codex plugin marketplace add featiq/featiq-plugins
```

Open `/plugins` in Codex, install `ctx-loop`, restart Codex into a new session, then review and trust the `SessionStart` hook in `/hooks`. The hook copies the launcher to `~/.ctx-loop/codex/ctx-loop`, which the Codex MCP config runs. To check that the install worked, open `/plugins` and confirm `ctx-loop` shows as installed.

If the MCP server does not connect, start one session so the hook runs, then register it directly:

```sh
codex mcp add ctx-loop -- ~/.ctx-loop/codex/ctx-loop serve
```

### Other agents (MCP without a FeatIQ plugin)

Use this route only for agents that can run an MCP server but have no FeatIQ plugin. If you use Claude Code or Codex, use the plugin install above instead.

Install the standalone `ctx-loop` binary:

```sh
curl -fsSL https://raw.githubusercontent.com/featiq/featiq-plugins/main/install.sh | sh
```

To connect it, add an MCP server named `ctx-loop` in your agent's own settings with command `~/.ctx-loop/bin/ctx-loop` and argument `serve`. Write the full path to the binary if your agent does not expand `~`. This route includes no skills and no session hook.

## Upgrading

Claude Code does not update plugins from third-party marketplaces by default. From your terminal, refresh the marketplace and update the plugin:

```sh
claude plugin marketplace update featiq
claude plugin update ctx-loop@featiq
```

Or open `/plugin`, go to Installed, and choose Update now. Then run `/reload-plugins` or start a new session. To get updates automatically, open `/plugin`, go to Marketplaces, select `featiq`, and turn on auto-update.

For Codex, refresh the marketplace, then open `/plugins` and update `ctx-loop`. See the [Codex plugin docs](https://developers.openai.com/codex/plugins/build).

The new version stops an older `ctx-loop` background service the first time it starts, so you need no manual step. Your stored facts under `~/.ctx-loop` are kept.

## How it works

The `ctx-loop` plugin bundles skills, a `SessionStart` hook, and an MCP config that run a small launcher, `bin/ctx-loop`.

- **First-run download and checksum check**: On first use, the launcher downloads the `ctx-loop` binary for your platform from this repository's [GitHub Releases](https://github.com/featiq/featiq-plugins/releases), checks its SHA-256 digest against the checksum recorded in the plugin, and stores it in `~/.ctx-loop/bin`. Node is not needed.
- **Local files**: Configuration and your local fact store live under `~/.ctx-loop`. Your existing source documents stay where they already live.
- **Supported platforms**: macOS arm64, macOS x64, Linux arm64, and Linux x64. There is no Windows build.
- **Uninstalling**: Removing the plugin leaves `~/.ctx-loop` (your configuration and stored facts) in place and leaves your source files untouched.

## Skills

Invoke skills as `/ctx-loop:<skill>` in Claude Code or `$<skill>` in Codex.

| Skill | What it does |
| --- | --- |
| `save` | Draft source-quoted fact candidates from files, folders, a pasted Slack, Notion or Drive link (read through your own signed-in connector), a saved source (`--source <name>`) or this session (`--session`) |
| `review` | Open the local browser review page to verify, edit, or reject waiting facts |
| `now` | Pull the facts for the task or meeting in front of you into the session, grouped as a time-bounded warmed set |
| `ask` | Pull matching facts into the session by ID or search words, with verification marks and source quotes |

## Trust and security

FeatIQ Context Engine runs on your machine with no account.

- **Unchecked facts work right away**: Drafted facts can be read immediately marked "Not checked", so your agent states when context has not been verified yet.
- **Verify is meant for a person**: Clicking Verify on the local browser review page (`127.0.0.1`) is meant as a person's signature on a fact. No plugin skill, MCP tool, or CLI path can verify or approve a fact. Because the review page runs locally, an agent that can run terminal commands can still get the review link, open the page, and click Verify; FeatIQ Context Engine cannot tell that click from a person's and does not prevent it.
- **No guessing on misses**: A query with no match returns "no matching context" instead of unrelated facts.
- **Secrets refused**: Secret-shaped strings are refused before storage.
- **Query hashes only**: Serve events store query hashes, never query text.

See [SECURITY.md](SECURITY.md) for vulnerability reporting and security scope.

## Repo layout

```text
.claude-plugin/marketplace.json   Claude Code marketplace "featiq"
.agents/plugins/marketplace.json  Codex marketplace "featiq"
ctx-loop/                         Claude Code plugin and launcher in bin/ (generated)
plugins/ctx-loop/                 Codex plugin and launcher in bin/ (generated)
install.sh                        Terminal install script (generated)
VERSION                           Version every launcher and manifest must match
scripts/                          sync-from-engine.sh, check-pins.mjs, test-p3.sh
RELEASE.md                        Release runbook
```

`ctx-loop/`, `plugins/ctx-loop/`, and `install.sh` are generated by the engine and copied here by `scripts/sync-from-engine.sh`. Never edit generated files by hand. `scripts/check-pins.mjs` checks that launcher checksums and `VERSION` match across the generated files.

## License

This repository is licensed under the [MIT License](LICENSE). Copyright FeatIQ.
