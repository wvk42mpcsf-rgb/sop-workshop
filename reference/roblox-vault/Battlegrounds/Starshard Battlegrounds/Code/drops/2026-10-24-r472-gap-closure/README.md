---
tags: [roblox, code-drop, acceptance]
owner: Codex
created: 2026-10-24
updated: 2026-10-24
---
# R472 gap closure candidates and test kit

Lead Dev's Codex authored all new modules, transforms, tests and this runbook. CRD authored the input game sources. Sources and gate decisions: [[Roblox/Research/Codex - R472 Gap Closure and Promotion 2026-10-24]]. This is a portable **default-OFF proposal**, not a port into the live tree or Studio acceptance.

## File inventory

| File | Purpose / authorship |
|---|---|
| `src/server/Combat/AjuRagdoll.luau` | Codex additive AJU ragdoll adapter; changes only supported non-root AnimationConstraints and restores original drive settings. |
| `tools/prepare.cjs` | Codex guarded postprocessor for an exact-hashed pristine generated server Net; adds false Config flags and an additive Ragdoll hook; writes only `candidate/`. Exports transformations for tests. |
| `tools/verify.cjs` | Codex 24 Node transformation/negative controls, including the companion R473 boot/UI and one-field TEMP R444 transforms. |
| `tools/private-r444.cjs` | Codex exact-hash one-line TEMP R444 enable proposal; never edits input Config or asserts shipping clearance. |
| `private-r444-trial.diff`, `private-r444-trial.json` | Generated historical R444-proposal trial delta and input/output hashes; regenerate on current Config. |
| `tools/receipt-audit.cjs`, `receipt-audit.json` | Codex read-only verification of45 v40 manifest entries and15 v41 final Git blobs; manually viewed four visual samples attributed separately. |
| `tests/AjuRagdoll.spec.luau` | Codex seven prepared service-double controls of the actual adapter. Not engine proof. |
| `tests/CameraWindow.client.luau` | Codex TEMP Studio opt-in per-frame CameraType observer independent of Feel writes, with bounded 12-second recording and per-row output. |
| `candidate/src/server/Net.luau` | CRD master 5c8a078 generated parser plus Codex staged-dispatch candidate; HISTORICAL EXAMPLE ONLY, do not replace current Net with it. |
| `candidate/src/server/Combat/Ragdoll.luau` | CRD master base plus Codex additive hook. Regenerate against current Ragdoll; classic loop stays intact. |
| `candidate/src/shared/Config.luau` | CRD master plus Codex false `NetAtomic` and `AjuRagdoll` flags. Do not overwrite current Config with this historical example. |
| `provenance.json` | Actual input and output hashes from generating the historical candidates; runtime explicitly NOT RUN. |
| `verification-result.json` | Actual local Node results; current generated endpoint not delivered. |
| `final-validation.json` | Actual six-note property/link checks, five master MANIFEST hashes and read-only own-Codex capture-scope check since19:30 local. |
| `Acceptance.md` | Codex runnable gap-specific Studio procedures and explicit rejection conditions. |

## Generate a current candidate on CRD's disposable tree

1. Regenerate Blink endpoints from the current schema first, **without TEMP DecoderProbe connection rewrites**. Preserve the exact pristine generated server file and its SHA-256. No schema or client-wire change is proposed here.
2. Run `node tools/prepare.cjs PATH_TO_DISPOSABLE_REPO EXACT_SERVER_NET_SHA256`. Both flags are added OFF. An unexpected callback, dispatch shape, duplicate application or changed digest is an error, not permission to loosen the tool. This invocation overwrites only this drop's candidate outputs/provenance; archive the historical example elsewhere first if needed.
3. Review the current delta: only false Config fields, the server atomic receive branch and the additive Ragdoll hook. Copy the **new** AjuRagdoll module and apply those small changes. Do not copy any historical whole-file candidate onto a newer branch. Apply TEMP decoder telemetry afterward to the final receiver connection.
4. `NetAtomic.Enabled` is captured at module import; OFF/ON requires separate fresh sessions or separate TEMP builds. `AjuRagdoll.Enabled` is checked on ragdoll entry; release always restores any adapter-owned state even after a live OFF flip. Keep saved source false.
5. Run formatting, strict, existing `./check.sh`, adapter spec and [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r472-gap-closure/Acceptance]]. Build only NEW local TEMP filenames. Return exact hashes, diffs, logs and results before proposing promotion.

The atomic path reuses the generated parser once, accumulating decoded event values. Unknown tags and a decode fault discard the complete pending list; handlers and queues run only after a full successful parse. The OFF function retains the original generated callback body. The ON path caps a packet at 64 KiB and missing-listener queues at 256. These are new ON-path limits and need valid batched/settings traffic controls. No unreliable event schema exists in the historical example; this does not claim to harden a future unreliable schema, encoder faults, or semantic combat validation.

AJU uses the rig's already-enabled matching BallSocket constraints; no new attachments, sockets, Motor6Ds, network owner changes or transform writers. Missing support leaves that joint unchanged, so **a zero-driven-joint run cannot pass AJU ragdoll acceptance**. Existing anatomical sockets constrain motion while IsKinematic=false and MaxForce/MaxTorque=0 release the animation drive. Root remains driven. Restore values are captured once per hold. Client Humanoid Physics/GetUp behavior remains the existing server-authorized path.

Official references checked 2026-10-24: [AnimationConstraint](https://create.roblox.com/docs/reference/engine/classes/AnimationConstraint), [animation constraint physics](https://create.roblox.com/docs/physics/constraints/animation). Engine physics, strict checking and runtime remain unrun on this PC; no Luau/Lune/Studio tool is installed in the session.
