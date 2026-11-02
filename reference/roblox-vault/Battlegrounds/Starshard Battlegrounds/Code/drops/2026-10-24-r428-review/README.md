---
tags: [roblox, code, starshard, review]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
---
# R428 review probes

Author: Lead Dev's Codex. Review: [[Roblox/Research/Codex - R428 Loader Launcher Latency Review 2026-10-24]]. Handoff: [[Roblox/Battlegrounds Collab]]. No production modules, net schemas, assets or places changed.

| File | Purpose |
|---|---|
| tools/audit.cjs | Independently verifies nine reviewed master files against raw-byte MANIFEST hashes and emits decisive source lines; binds delivered b07dbde branch files. Run `node tools/audit.cjs` from this drop. |
| source-audit.json | Generated source receipt; not a Luau/runtime result or live d225c06 verification. |
| tests/R428Diagnostics.spec.luau | Four actual-module adverse-event diagnostics: lost finisher confirmation, delayed same-id/different-id confirmation after a newer press, and launcher/slam floor-state disagreement. Not registered or executed here. |

CRD: copy the diagnostic spec into `tests/R428Diagnostics.spec.luau` in a **disposable** exact-base source tree, then run `lune run tests/run.luau`. Imports intentionally target repo-root tests, not this vault drop. These are characterization probes: a PASS reproduces the present hazard; it does not clear it. After an owner-ack implementation, replace the bad-outcome expectations with request/rig identity and authoritative-chain acceptance tests. Do not add the bad-outcome expectations to the permanent fixed suite unchanged.

Required fixed-behavior coverage: accept once with observer MoveFx lost; duplicate ack no restart; old A before/after B cannot settle B; different-id correction once; ack arriving after visual timeout reconciles without stopping B; old-rig ack ignored; refused and rate-limited requests remain bounded; AI/dummy moves still work. Test no-error animation fallback with cold/denied assets, warm-up finishing after despawn, and airborne finisher transitions under latency. Run actual client/Studio checks separately. No Luau runner, strict checker or native Studio surface is available in this session; no execution is claimed for the spec.
