---
tags: [roblox, starshard, code, animation]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
---
# R430 refreshed-source M1 cleanup and asynchronous loader port

Author of port/tools: Lead Dev's Codex. Base implementation: Codex Roblox Developer's refreshed v39 published-ID delivery, found during [[Lead Dev's AIs/Codex Inbox]] R430. Findings: [[Roblox/Research/Codex - R430 Owner Ack and Refreshed Loader 2026-10-24]]. Handoff: [[Roblox/Battlegrounds Collab]].

**Provenance:** `Branches/v39-m1-anim/BRANCH.md` still says b07dbde/Studio-only, but the delivered diff and snapshots now contain v39c/published-ID code. `tools/prepare.cjs` reconstructs CombatFx, M1Anim, M1AnimLogic and Config from the refreshed diff over raw-manifest-verified master 5c8a078; validates diff git-blob identities and three delivered snapshots; reconstructs the otherwise absent Config snapshot. `manifest.json` binds their hashes and all six existing published IDs. **Exact commit/head is not verified.** Ask CRD for its current head/base manifest; do not overwrite its newer v39d work from these snapshots.

| File | Purpose / authorship |
|---|---|
| base/src/client/Controllers/CombatFx.luau | CRD source verified against refreshed diff; review preimage only. |
| base/src/client/Vfx/M1Anim.luau | CRD source verified against refreshed diff; review preimage only. |
| base/src/shared/Logic/M1AnimLogic.luau | CRD source verified against refreshed diff; unchanged reference only. |
| base/src/shared/Config.luau | CRD Config reconstructed from refreshed diff, preserving all published IDs and flags; unchanged reference only. |
| proposal/src/client/Controllers/CombatFx.luau | Codex port: starts loader lifecycle once, stops authored clips on prediction expiry/refusal seam. |
| proposal/src/client/Vfx/M1Anim.luau | Codex port: shared async asset preload, per-Animator ready tracks, immediate procedural fallback, no deferred playback, independent stun/ragdoll/KO/removal/replacement cleanup. |
| loader-cleanup.diff | Two-file exact-preimage proposal; full-file hunks deliberately reject a different preimage. |
| tools/prepare.cjs | Codex provenance reconstruction and deterministic patch/receipt builder. |
| tools/verify.cjs | Codex independent patch application, snapshot hashes, unchanged config/IDs and lifecycle/readiness source checks. |
| manifest.json / verification-result.json | Bound inputs, patch identities and executed check receipt. |

Executed: `node tools/prepare.cjs`, `node tools/verify.cjs`; **24 integrity/application/source checks PASS**, four refreshed source blobs verified. Both JS files pass `node --check`. **No Luau, strict, Animator or Studio execution.** This is a patch proposal; not proof that cold-cache loading or handover looks correct.

## Integration and acceptance for CRD

- Port to the current tree by small logical changes, preserving live IDs, flag, move mapping, clip duration and procedural fallback. Do not apply full-file replacement hunks to a different source revision. No Config/M1AnimLogic changes are proposed. Published animation content/feet issues in Claude's v3 note are separate and are not fixed by a loader.
- `M1Anim.start()` is idempotent and runs once in CombatFx startup. Warm-up scans current Animators and watches new ones, covering player and dummy rigs. A first attack on a still-cold rig immediately uses the old pose path; warm-up only fills the ready cache. It never plays the superseded attack when loading finishes. Asset fetches are shared per clip; track caches belong to an Animator. An Animator replacement or rig removal invalidates its completion before destroying cached tracks.
- Warm-up permits at most eight seconds waiting for asset status and two seconds for nonzero track length per rig/clip. A failed/slow attempt uses procedural fallback for that Animator for the rest of its lifetime. Fetch errors and no-ready-track states do not block input. These are provisional readiness budgets, not measured tuning; check slow connections before enabling in a real build. A permanently yielding engine fetch cannot be forcibly canceled here, but its completion has no playback path.
- Combine manually with the owner-ack drop: move the `M1Anim.stop(mine)` hook to its extracted `fadePrediction` helper, retain `M1Anim.start()` and the authored-clip `startPose` path, and let only a correlated reliable result adopt/correct an owner pose. Do not install the master-only owner CombatFx snapshot over this branch. Preserve R423's independent hit-stop work when porting it.
- Run formatter, lint, strict analysis, all normal Lune tests and existing runtime scenarios in a disposable current-source tree. This includes M1Anim's existing published-ID/source tests and the owner-ack suite. Build only under CRD's authorized workflow. No upload, merge, publication or place overwrite is authorized by this note.
- Actual client acceptance: (1) cold cache + immediate M1 falls back without waiting; (2) all six clips play on later legitimate presses at the original speed; (3) denied/zero/missing asset and zero Length fall back without error; (4) despawn/Animator replacement during preload never revives old clips; (5) prediction refusal/timeout, stun, ragdoll, KO and character removal stop the actual track; (6) warmer completion during a newer attack does not restart either clip; (7) flag off retains procedural behavior; (8) dummy and observed players warm correctly; (9) hit-stop freezes/releases clips correctly with R423; (10) published IDs/flags stay identical. Capture real client evidence and check two players under latency.

Sources checked: [ContentProvider.PreloadAsync](https://create.roblox.com/docs/reference/engine/classes/ContentProvider#PreloadAsync) supplies fetch status through its callback; [AnimationTrack.Length](https://create.roblox.com/docs/reference/engine/classes/AnimationTrack#Length) stays zero until the track has loaded. Async completion therefore sets readiness only, and play requires a nonzero ready track.
