---
name: ingest-session
description: Ingest the current session into the FeatIQ context store as review candidates
allowed-tools: Bash(ctx-loop *)
disable-model-invocation: true
---

Turn `/ctx-loop:ingest-session` into exactly one `ctx-loop` command.

1. Draft candidates as JSON from this live session: each candidate is one
   claim with verbatim excerpts pinned to spans of the session. Keep it to
   at most 5 candidates; propose only new material, not restatements of
   cards the store already holds. Write the JSON to a temp file:

   ```json
   {"candidates": [
     {"content": "one claim, stated plainly",
      "excerpts": [{"text": "verbatim substring of the session",
                    "locator": "session:<id> or session:<id>:turn:<n>"}],
      "suggested_ttl_days": 90, "owner": "", "tags": ["topic"]}
   ]}
   ```

   Every excerpt `text` must be a verbatim substring of a session turn —
   the binary rejects invented excerpts. `evidence_class` is re-derived by
   the binary (user turn → `user-stated`, assistant turn →
   `agent-inference`); any label you set is overridden.
2. Run `${CLAUDE_PLUGIN_ROOT}/bin/ctx-loop ingest --session "${CLAUDE_SESSION_ID}" --drafts <file>`.
   The binary resolves the transcript, validates every excerpt as a
   verbatim substring of a scanned segment, classifies evidence
   deterministically, and persists to `needs_review`.
   The raw transcript is never stored.
3. Relay the binary's reply: jobs, candidates, skipped segments with
   reasons, one link per candidate.
