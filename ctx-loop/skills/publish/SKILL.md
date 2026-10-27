---
name: publish
description: Get a card published: open the review page locally, or send it to the team in team mode
allowed-tools: Bash(npx -y @featiq/ctx-loop@0.3.0 *)
disable-model-invocation: true
---

Turn `/ctx-loop:publish` into the one path that fits where the card is. Nothing here approves or publishes: a card goes
live only when a person clicks in the browser, and there is no command or tool that does it for them, so never try.

Local card (the default; nothing is pushed anywhere): run

`npx -y @featiq/ctx-loop@0.3.0 web`

It opens a one-time review link. Relay the link and tell the user to approve and publish the card there.

Team mode (`team.json` exists, after the user ran the upgrade step from `/ctx-loop:login`):

- A relayed candidate that is not in the team yet: run
  `npx -y @featiq/ctx-loop@0.3.0 submit --relay --team --uri <url> --via <connector> --drafts - <staged-file>`
  with the drafts JSON on stdin, as the relay flow in `/ctx-loop:ingest` does. It lands in the team's review queue.
- A local card that is already published and should move to the team: run
  `npx -y @featiq/ctx-loop@0.3.0 upgrade`
  The browser asks the user to approve the move; re-run it to resume.
- To look at the team's queue: `npx -y @featiq/ctx-loop@0.3.0 web --team`

A local card still in `needs_review` never goes to the team queue: it is published locally in the browser first, and
only then moved with the upgrade step. Relay the result and the link the command prints.
