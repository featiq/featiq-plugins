---
name: context
description: Pull served context cards into this session by id or search
allowed-tools: Bash(ctx-loop *)
disable-model-invocation: true
---

Turn `/ctx-loop:context` into exactly one `ctx-loop` command.

- Run `${CLAUDE_PLUGIN_ROOT}/bin/ctx-loop context <arg>` where `<arg>` is
  the card id the user gave, or their search words. The binary fetches one
  card or searches published, in-scope cards (relevance floor applied).
- Served cards arrive as markdown (at most 5), each with its source, age,
  expiry, warnings, and URL. A withheld card reports exactly why
  (`UNAPPROVED`, `EXPIRED`, `SUPERSEDED`, `WRONG_SCOPE`, `QUALITY_HOLD`)
  plus its URL; a query with no match returns "no matching context".
- Inject what the binary returns. Never invent card content the binary
  did not serve.
