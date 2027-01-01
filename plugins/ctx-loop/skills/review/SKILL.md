---
name: review
description: Use when the user asks to review, approve or edit what is waiting in ctx-loop
allowed-tools: Bash(~/.ctx-loop/codex/ctx-loop *)
---

Run this only when the user asked for it; never start it on your own initiative.

Turn `$review` into exactly one command:

`~/.ctx-loop/codex/ctx-loop list --state needs_review`

It prints the table of facts waiting for review and a one-time link to the review page, and opens that page in the
browser. Relay both the table and the link.

To change a published fact, the user opens it on that page and uses Edit (E); it saves as a new version. Approval
happens only on that page: there is no command or tool that approves, rejects or publishes, so never try.

Verify is meant for a person: it is their signature on a fact. Never open the review link yourself, call the page's
address, or press Verify, Edit or Reject there, not even when asked to verify a fact. Give the user the link instead.
