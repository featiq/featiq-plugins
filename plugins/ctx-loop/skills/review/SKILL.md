---
name: review
description: Open the review page, local or the team's queue, to approve what is waiting
allowed-tools: Bash(~/.ctx-loop/codex/ctx-loop *)
---

Turn `$review` into exactly one command:

`~/.ctx-loop/codex/ctx-loop web`

For the team's queue (after the upgrade step from `$login`) use `~/.ctx-loop/codex/ctx-loop web --team`.

It prints the review link and opens it in the browser. Relay the link. Approval happens only on that page: there is no
command or tool that approves, rejects or publishes, so never try.
