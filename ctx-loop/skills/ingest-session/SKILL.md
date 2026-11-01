---
name: ingest-session
description: Turn decisions made in this session into review candidates
allowed-tools: Bash(npx -y @featiq/ctx-loop@0.3.0 *)
disable-model-invocation: true
---

Turn `/ctx-loop:ingest-session` into exactly one command.

1. Draft at most 5 candidates from this session: one claim each, with excerpts that are verbatim substrings of single
   turns of the transcript. Each claim must read alone, without the session: name its subject, and never open it with a
   bare "We", "It" or "This" (the validator refuses that with `NOT_A_CLAIM`). Propose only new material. Write them with your file-writing tool to a temp file:

   ```json
   {"candidates": [{"content": "...", "excerpts": [{"text": "verbatim text of one turn", "locator": "session:<session id>"}],
     "type": "decision", "resolution": "decided", "tags": []}]}
   ```

   The evidence class is derived by ctx-loop (a user turn is user-stated, an assistant turn agent-inference).
2. Run `npx -y @featiq/ctx-loop@0.3.0 submit --session "${CLAUDE_SESSION_ID}" --drafts <drafts-file>`.
   ctx-loop reads the transcript through the path the SessionStart hook registered, keeps only the quoted excerpts
   (never the transcript), and only turns that are new since the last submit count.
3. Relay the reply: counts, `rejected:` lines with reasons, fact links and the one-time review link.
