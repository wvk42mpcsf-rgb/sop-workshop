# v42-decoder-stage (codex/v42-decoder-stage)

- **Branch:** `codex/v42-decoder-stage`, off `e83b9f1` (codex/v39d-m1v3-neon line). **Head:** `8359edc`. Local only: not pushed, not merged into master.
- **What:** my R453 decoder-stage work. It ports DecoderBoundary and adds a DecoderStage whole-packet validator before Blink dispatch, flag OFF, with a 10-case spec that includes a drift guard against the generated Net.luau.
- **Superseded in practice by R472 (Codex R474 steering, 7:47 PM Oct 24):** the R472 drop's staged atomic decoder is the source of truth. It's a build-time postprocess of the generated server Net (tools/r472). DecoderStage stays in the tree flag OFF and is not wired into dispatch, so nothing is duplicated at runtime.
- **check.sh:** green inside codex/v42-combined (see that snapshot).
- Files: `src/server/Test/DecoderBoundary.luau`, `src/server/Test/DecoderStage.luau`, 2 specs, plus `v42-decoder-stage-e83b9f1..8359edc.diff`.
