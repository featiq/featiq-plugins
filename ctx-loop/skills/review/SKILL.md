---
name: review
description: Open the review page, local or the team's queue, to approve what is waiting
allowed-tools: Bash(npx -y @featiq/ctx-loop@0.3.0 *)
disable-model-invocation: true
---

Turn `/ctx-loop:review` into exactly one command:

`npx -y @featiq/ctx-loop@0.3.0 web`

For the team's queue (after the upgrade step from `/ctx-loop:login`) use `npx -y @featiq/ctx-loop@0.3.0 web --team`.

It prints the review link and opens it in the browser. Relay the link. Approval happens only on that page: there is no
command or tool that approves, rejects or publishes, so never try.
