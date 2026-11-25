---
name: propose-edit
description: Propose a new version of a published fact; it waits for a person's review
allowed-tools: Bash(~/.ctx-loop/codex/ctx-loop *)
---

Turn `$propose-edit <id>` into a proposed new version of fact `<id>`. A proposal always lands in
`needs_review`; the published fact stays live until a person approves the new version in the browser. There is no
command or tool that edits, approves or publishes a fact directly, so never try.

1. Read the fact and its excerpts: `~/.ctx-loop/codex/ctx-loop context <id> --json` (add `--team` for a team
   fact). Excerpts are numbered from 0 in the order shown.
2. Draft one JSON object, snake_case: `content` (the whole claim, first line is the title), `type`, `resolution`,
   `tags`, `keep_excerpts` (the indexes of the excerpts that stay, at least one). Excerpts cannot be added or changed.
   The claim must read alone: name its subject, and never open it with a bare "We", "It" or "This".
3. Send it with `~/.ctx-loop/codex/ctx-loop propose-edit <id> --drafts -`, feeding the object on stdin. For a
   team fact use `~/.ctx-loop/codex/ctx-loop propose-edit <id> --team --drafts -`.

Relay the printed result: the new version is `needs_review`, and the link is where a person approves it. If the
validator refuses it, the error names the reason (for example `NOT_A_CLAIM`): fix the draft and resend; nothing was written.
