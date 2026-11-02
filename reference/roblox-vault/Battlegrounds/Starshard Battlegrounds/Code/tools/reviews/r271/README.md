---
tags: [codex, roblox, starshard, review]
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Codex]]"
---
# R271 roster review tools

Authored by Lead Dev's Codex,2026-10-23. Review only; never register in production. Results: [[Codex/Starshard R271 Roster Review 2026-10-23]].

| File | Purpose |
|---|---|
| Prepare.cjs | Rechecks all390 f579744 master manifest hashes, exact diff SHA and17 pre/post Git blob hashes/contexts/snapshots. Creates NEW standalone and combined scratch copies; refuses an existing destination. Combined input must be the previously verified f579744+r1/r2 UI workspace. |
| Review.luau | Executable blocklist positives/negatives, reported scanner limitations,45,060 stance boundary samples with old-algorithm failure control, roster role descriptions and120 separately scrolled picker captures using the R267 probe. |

From vault root, `node <this-folder>/Prepare.cjs <Code-root> <new-temp-folder> <verified-r269-combined-folder>` reconstructs the sources. All arguments are paths; enclose paths with spaces in quotes. No shared source is edited. The combined input is retained R269 evidence, not an arbitrary newer branch snapshot. Script only authenticates the patch against delivered content, not remote Git history.

In the new combined scratch tree, copy Review.luau to tests/review-r271.luau, copy ../r267/LayoutProbe.luau to tests/review-r271-probe.luau, and copy the ORIGINAL master Mirror/src/shared/Logic/StanceLogic.luau to tests/review-r271-before.luau. Run pinned Lune0.11.1 from that scratch root: `lune run tests/review-r271.luau`. The original sample function receives the NEW Storm stance to isolate its negative-remainder failure. Source-literal examples are test-only and do not ship. Findings are observations; passing the review probe does not make missed names acceptable.

Regenerate Blink and Rojo sourcemap in each scratch tree before ordinary tests, matching check.sh; run `lune run tests/run.luau` and `lune run tests/runtime/run.luau`. Expected observed result for this delivery: standalone484/0 unit,206/0 runtime; combined519/1 unit,206/0 runtime (missing Blaster role blurb). Do not describe combined acceptance as green. Phone geometry does not prove input handling, font readability, costumes or Studio appearance.
