---
name: list
description: List context facts and open the review page in the browser
allowed-tools: Bash(ctx-loop *)
disable-model-invocation: true
---

Turn `/ctx-loop:list` into exactly one command:

`ctx-loop list`

It starts the local daemon if needed, mints a one-time review link, opens it in the browser and prints a table of
facts (id, title, state, age, URL) plus the link. Relay the table and the link. Approval happens only on the browser
page: there is no command or tool that approves or publishes, so never try.
