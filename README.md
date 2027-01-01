<div align="center">

# FeatIQ Context Engine

**Keep your decisions and subagent findings across compaction and new sessions**

<a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT license" /></a>
<a href="#how-it-works"><img src="https://img.shields.io/badge/platforms-macOS%20%7C%20Linux-lightgrey" alt="Supported platforms: macOS arm64, macOS x64, Linux arm64, Linux x64" /></a>

[featiq.dev](https://featiq.dev) | [Install](#install) | [Security](SECURITY.md)

</div>

FeatIQ Context Engine is a free local plugin for Claude Code and Codex that runs on your machine with no account. In Claude Code, it saves facts from your answers, subagent reports, and what was said before the conversation compacts, each with a source quote, grouped by task for the next session. Codex reads the same local store, and you can verify facts in a local browser page. Learn more at [featiq.dev](https://featiq.dev) or jump to [Install](#install).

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

Open `/plugins` in Codex, install `ctx-loop`, restart Codex into a new session, and review the hooks in `/hooks`. Codex skips a plugin's hooks until you trust them. `SessionStart` connects the plugin and copies the launcher to `~/.ctx-loop/codex/ctx-loop`, which the Codex MCP config runs. The other hooks (`UserPromptSubmit`, `SubagentStop`, `Stop`, `PreCompact`, `SessionEnd`) save facts: once you trust them, FeatIQ runs your own Codex to pick facts, and that model reads your session text on your own Codex plan. Automatic saving is tested in Claude Code and has not been tested in a real Codex session yet. To check that the install worked, open `/plugins` and confirm `ctx-loop` shows as installed.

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

The `ctx-loop` plugin bundles hooks, skills, and an MCP config that run a small launcher, `bin/ctx-loop`.

In Claude Code, eight hooks run across a session: `SessionStart`, `UserPromptSubmit`, `PostToolUse` (for the question tool and an approved plan), `SubagentStop`, `TaskCompleted`, `Stop`, `PreCompact`, and `SessionEnd`. In Codex, the plugin ships `SessionStart` plus five saving hooks (`UserPromptSubmit`, `SubagentStop`, `Stop`, `PreCompact`, `SessionEnd`), which Codex skips until you trust them in `/hooks` (not yet tested in a real Codex session).

What gets saved in Claude Code and when:

- Your first message opens a fact set named after the task, with nothing to fill in. A deadline in that message becomes the set's end date; without one, the set lasts this week.
- When the agent asks you a question with its question tool, your answer saves word for word with no model call.
- When a subagent finishes, its last report is read in the background for up to 5 facts per reading, keeping source links when present.
- Before Claude Code compacts, unread turns are read for up to 5 facts, or up to 15 in a long session.
- A plain message where you state or change a rule can be saved as your exact sentence.
- Every saved fact requires an exact quote from its source, or it is refused.

Settings on FeatIQ's own local page has four capture levels:

| Level | What it saves |
| --- | --- |
| Off | Pins nothing and shows nothing on its own; saved facts can still be read |
| Your decisions only | Pins your answers and decisions with no model calls |
| Standard (default) | Your decisions, finished subagent reports, and unread turns before compaction |
| Every checkpoint | Standard, plus a read after each finished sub-task |

Type `ctx-loop pause` as the whole message to stop saving for the rest of that session. There is no resume; a new session starts normally.

FeatIQ has no model of its own. To pick facts in Claude Code, it runs your own Claude Code with Haiku (without tools) on your own Claude plan, and that model reads your session text. In Codex, once you trust the saving hooks in `/hooks`, FeatIQ runs your own Codex on your own Codex plan to read your session text (not yet tested in a real Codex session).

Launcher and local files:

- On first use, the launcher downloads the `ctx-loop` binary for your platform from this repository's [GitHub Releases](https://github.com/featiq/featiq-plugins/releases), checks its SHA-256 digest against the checksum recorded in the plugin, and stores it in `~/.ctx-loop/bin`. Node is not needed.
- Configuration and your local fact store live under `~/.ctx-loop`. Your existing source documents stay where they already live.
- Supported platforms: macOS arm64, macOS x64, Linux arm64, and Linux x64. There is no Windows build.
- Removing the plugin leaves `~/.ctx-loop` (your configuration and stored facts) in place and leaves your source files untouched.

## Skills

In Claude Code, saving runs through the hooks above and no longer depends on calling these skills. The skills stay available when you want to draft from files, open review, warm a set, or pull facts directly.

Invoke skills as `/ctx-loop:<skill>` in Claude Code or `$<skill>` in Codex.

| Skill | What it does |
| --- | --- |
| `save` | Draft source-quoted fact candidates from files, folders, a pasted Slack, Notion or Drive link (read through your own signed-in connector), a saved source (`--source <name>`) or this session (`--session`) |
| `review` | Open the local browser review page to verify, edit, or reject waiting facts |
| `now` | Pull the facts for the task or meeting in front of you into the session, grouped as a time-bounded warmed set |
| `ask` | Pull matching facts into the session by ID or search words, with verification marks and source quotes |

## Trust and security

FeatIQ Context Engine runs on your machine with no account and stores facts under `~/.ctx-loop`.

- FeatIQ has no model of its own. To pick facts, it runs the model of the coding agent you already use on your own plan (Claude Code with Haiku and no tools on your Claude plan; Codex on your Codex plan if you trust its saving hooks), and that model reads your session text.
- There is no background scan of your disk. FeatIQ reads the session you are working in, plus any sessions and files you name.
- Text that looks like a secret is refused before storage.
- Facts extracted from AI output stay marked "Not checked" and work right away while the agent states that nobody has checked them yet.
- Clicking Verify on the local browser review page (`127.0.0.1`) is meant as a person's signature on a fact. No plugin skill, MCP tool, or CLI command can verify or approve a fact. Because the review page runs locally, an agent that can run terminal commands can still get the review link, open the page, and click Verify; FeatIQ Context Engine cannot tell that click from a person's and does not prevent it.
- A query with no match returns `No matching context.` instead of unrelated facts, and serve events store only query hashes.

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
