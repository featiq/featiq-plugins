---
name: login
description: Connect this machine to a team so the other skills can use --team
allowed-tools: Bash(npx -y @featiq/ctx-loop@0.3.0 *)
disable-model-invocation: true
---

Turn `/ctx-loop:login` into exactly one command:

`npx -y @featiq/ctx-loop@0.3.0 upgrade`

Add `--origin <url>` when the user names the team service. It opens the browser, where the user approves connecting
this machine to a team and moving their published facts into it; re-run it to resume an interrupted move. Facts
waiting for review and drafts stay local. Relay what it prints.

Once connected, a team token is stored on this machine and `--team` works on `context`, `propose-edit`, `web` and
the relay flow of `submit`, for example `npx -y @featiq/ctx-loop@0.3.0 context --team <id>`. Without that step a `--team`
command fails and says to run the upgrade first. The token reads, relays and proposes; it can never approve or publish.
