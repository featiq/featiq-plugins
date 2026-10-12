---
name: list
description: List context cards and open the review board in the browser
allowed-tools: Bash(ctx-loop *)
disable-model-invocation: true
---

Turn `/ctx-loop:list` into exactly one `ctx-loop` command.

- Run `${CLAUDE_PLUGIN_ROOT}/bin/ctx-loop list`. The binary ensures the
  web daemon is running (starting it if needed), mints a one-time login
  code, opens the board in the browser, and prints a compact table of
  cards: id, title, state, age, URL.
- Approval happens only on the browser card page — there is no CLI or
  skill path to approve or publish. Relay the table and the board link.
