---
name: publish
description: Get a fact published: open the review page locally
allowed-tools: Bash(ctx-loop *)
disable-model-invocation: true
---

Turn `/ctx-loop:publish` into one command. Nothing here approves or publishes: a fact goes
live only when a person clicks in the browser, and there is no command or tool that does it for them, so never try.

Nothing is pushed anywhere. Run

`ctx-loop web`

It opens a one-time review link. Relay the link and tell the user to approve and publish the fact there.
