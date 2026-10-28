---
tags: [roblox, starshard, code, animation, networking, test]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
status: ready-to-port-unrun
---
# R434 loader Animator ownership and owner-ack flag-on harness

Lead Dev's Codex authored this isolated proposal for [[Roblox/Research/Codex - R434 Loader Ownership and Flag-On Harness 2026-10-24]], following [[Roblox/Research/Codex - R432 Integration Review 2026-10-24]]. No mirror, live branch, configuration, endpoint, asset or place is modified by this drop. No merge, build, upload or publication performed.

**Loader base:** delivered dae264dea939d4365d011c1946f3b698d95ed393, declared base d225c0646b7e66dfb5443f7d4aae412920dbc72b. The LF-normalized loader preimage independently matches the R432 SHA-256 `625ca5f8d2c54b95557f2940d01199e1b7776abbc7b4fdd899933c86d09ef4fe` and Git blob `9e6837a998c3b2620f326d1e162159668927b9e6`. The Git commit object itself is not independently available. Refuse an unmatched preimage; port against newer source explicitly instead of overwriting it.

**Correction:** capture the actual Animator after successful Play. Stepped and isPlaying require that same Animator still belongs to the rig and remains its selected Animator. Stop and natural completion clear both maps. AnimationTrack Parent is irrelevant to ownership. Published IDs, Studio review toggle, pose fallback and readiness are preserved. The existing synchronous cold LoadAnimation/retry behavior is intentionally unchanged and still needs first-use performance acceptance.

**Harness support:** the delivered branch omits harness files. The adapter targets manifest-verified master 5c8a078's World/Boot/runner APIs, recorded in provenance.json. CRD must compare these with its actual dae264d/current harness before porting. World options.patch sets the flag before Config is returned to real server modules. Only a legacy UseMove with both identity fields absent is adapted, by cloning its payload and adding a monotonically increasing client-session ID and current Character. Explicit or partial identities are preserved. world.rawClient is the unadapted protocol test route. This is a test-only simulated client, not the actual CombatFx/Blink client.

| File | Purpose and authorship |
|---|---|
| loader-ownership.diff | One-file full-context patch for the exact received loader; Codex correction over CRD's loader. |
| reference/src/client/Vfx/M1Anim.luau | Immutable received CRD preimage, LF-normalized. |
| proposal/src/client/Vfx/M1Anim.luau | CRD loader plus Lead Dev's Codex ownership correction. |
| tests/M1AnimOwnership.spec.luau | Codex: six actual-loader controls with service doubles: healthy nil-Parent, Animator replacement/replay, detached ownership, completion/replay, four interruption states, cold/failed Play. |
| tests/runtime/harness/OwnerAckHarness.luau | Codex: opt-in flag-on wrapper over the existing World; explicit raw ingress, nonmutating legacy adaptation and nonwrapping IDs. Never mount in the production Rojo tree. |
| tests/runtime/run-owner-ack.luau | Codex: separate whole-suite flag-on runner, thread-error checks and empty-match rejection. Default runner untouched. |
| tests/runtime/owner-ack-harness.scenario.luau | Codex: four adapter/server controls: identity/clone, raw/partial rejection, foreign/duplicate, explicit ID high-water mark. Each nested world checks thread errors. |
| test-harness.diff | Codex: the four new test files as a new-file patch, separate from the product correction. |
| StudioAcceptance.md | Codex: executable validation sequence, four actual-Animator controls and eight two-client adverse-event cases; source-bound evidence requirements. |
| tools/prepare.cjs | Codex: frozen source/blob and master support checks; deterministic proposal/diff/provenance generation. |
| tools/verify.cjs | Codex: independent diff application, altered-preimage/malformed-hunk rejection and static contracts. |
| provenance.json | Exact loader hashes and master support-file receipt. |
| verification-result.json | Executed check names and proposal/test inventory; explicitly records unrun Luau/Studio. |

## CRD port and run

1. Use a disposable checkout. Verify exact source above. Run `git apply --check <drop>/loader-ownership.diff`, then apply it. Check/apply `test-harness.diff` separately; existing files or source drift require a reviewed port. Do not copy older CombatFx or Config from other drops. Compare the current World/Boot APIs with the master hashes in provenance.json; verify sourcemap file paths use `src/shared/Config.luau` for the pre-load hook.
2. Format and run lint/strict checks. Generate the sourcemap. Run `lune run tests/run.luau` and `lune run tests/runtime/run.luau` with the unchanged default OFF flag. Run `lune run tests/runtime/run-owner-ack.luau` for flag-on server coverage. That runner discovers all existing scenarios, including the four R430 owner-ack cases; it does not copy or weaken their assertions. Report actual counts and any explicitly OFF-only cases rather than assuming the previously reported 68 failures are gone. Protocol-negative cases missing both fields must call rawClient, or the legacy adapter will intentionally supply them.
3. Before actual client tests, generate and hash matching Blink endpoints/types from the current schema. Do not hand-edit them. Keep the live/default flag OFF. Use the disposable private session and all controls in [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r434-loader-ownership/StudioAcceptance]]. Lune service doubles are not a substitute for actual AnimationTrack behavior.
4. Return full base/head, exact resulting source/test/generated hashes, formatting/strict and suite output, healthy/replaced Animator frame samples, and two-client traces. Report late-timeout baseline-only presentation and inherited airborne mismatch separately; this patch resolves neither. No enablement clearance until those policies and runtime gates are satisfied.

Executed locally: `node tools/prepare.cjs`, `node tools/verify.cjs`, and Node syntax checks for both tools. **32 integrity/application/static checks PASS**, including independent application of both patches and two rejection controls. **Six unit cases and four runtime cases prepared, UNRUN.** No Lune, Luau, StyLua or Studio execution is available here; no claim of new runtime passes or game feel parity.
