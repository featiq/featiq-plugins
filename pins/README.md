# pins/

Per-target sha256 pins used to live here as documentation; the pins that
matter are embedded in `ctx-loop/bin/ctx-loop` (`PIN_TABLE`), because the
shim must verify a downloaded binary **before** it can trust the network.

## Why this directory is empty

No release has been published yet. With an empty `PIN_TABLE` the shim
refuses loudly:

```
ctx-loop: error: no sha256 pin for ctx-loop v0.1.0 on x86_64-unknown-linux-gnu:
no release published yet; set CTX_LOOP_BIN to a locally built binary
```

That is the intended fail-closed state, not a bug.

## How pins get populated

`.github/workflows/release.yml` builds the four targets, publishes the
GitHub Release, then runs `scripts/update-pins.sh <version> dist/` which
rewrites `PIN_TABLE` in the shim and commits it. You never edit pins by hand.
