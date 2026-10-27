---
name: context
description: Pull approved context cards into this session by id or search words
allowed-tools: Bash(npx -y @featiq/ctx-loop@0.3.0 *)
disable-model-invocation: true
---

Turn `/ctx-loop:context <arg>` into exactly one command:

`npx -y @featiq/ctx-loop@0.3.0 context <arg>`

`<arg>` is the card id the user gave, or their search words. The reply holds at most 5 published, unexpired cards,
each with its verbatim quotes, source, dates and a `Citation:` line; or the reason a card is withheld (`UNAPPROVED`,
`EXPIRED`, `REPLACED`, `WRONG_SCOPE`, `QUALITY_HOLD`); or "No matching context." Use only what it returns, end answers
with the citation line of each card used, and report an `open` card as undecided.
