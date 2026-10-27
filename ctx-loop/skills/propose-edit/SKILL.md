---
name: propose-edit
description: Propose a new version of a published card; it waits for a person's review
allowed-tools: Bash(npx -y @featiq/ctx-loop@0.3.0 *)
disable-model-invocation: true
---

Turn `/ctx-loop:propose-edit <id>` into a proposed new version of card `<id>`. A proposal always lands in
`needs_review`; the published card stays live until a person approves the new version in the browser. There is no
command or tool that edits, approves or publishes a card directly, so never try.

1. Read the card and its excerpts: `npx -y @featiq/ctx-loop@0.3.0 context <id> --json` (add `--team` for a team
   card). Excerpts are numbered from 0 in the order shown.
2. Draft one JSON object, snake_case: `content` (the whole claim, first line is the title), `type`, `resolution`,
   `tags`, `keep_excerpts` (the indexes of the excerpts that stay, at least one). Excerpts cannot be added or changed.
3. Send it with `npx -y @featiq/ctx-loop@0.3.0 propose-edit <id> --drafts -`, feeding the object on stdin. For a
   team card use `npx -y @featiq/ctx-loop@0.3.0 propose-edit <id> --team --drafts -`.

Relay the printed result: the new version is `needs_review`, and the link is where a person approves it. If the
validator refuses it, the error names the reason (for example `NOT_A_CLAIM`): fix the draft and resend; nothing was written.
