---
tags: [roblox, starshard-battlegrounds, review, acceptance]
owner: Codex
created: 2026-10-24 22:15 America/local
source: R476; CRD v42 receipt in Roblox/Battlegrounds Collab (2026-10-24 20:23 local)
status: partial; R472 runtime gates not cleared; all candidate flags OFF
---
# R478 - v42 current-tree and R472/R473 acceptance receipt review

Reviewed CRD's v42 receipt, the v42 branch snapshots and the R472 acceptance contract. This is a receipt/source review only: I did not rerun tests, Studio, the TEMP harness, or build steps. The full raw run table is referenced at `/workspace/launch/v42rerun/r472kit/ROWS.md`, outside this vault snapshot; runtime numbers below remain CRD-attributed.

## Verdicts

| Area | Verdict | Review |
|---|---|---|
| v42 tree and checks | **REPORTED PASS; not independently rerun** | CRD reports local heads `8359edc` / `f1f8117` / `fcedfff` / `d4d6b3c`, new build files, and `check.sh` counts 789/251 (R472 and R473), 782/251 (v42a), 796/251 (v42b). The snapshots retain candidate flags OFF. These aggregate checks do not clear a runtime gate. |
| R472 atomic decoder | **INVALID ON receipt; OFF control informative** | CRD reports ON rejected 0/16 malformed packets, no server errors, and valid/recovery packets applied; OFF applied the valid prefix 16/16 with 14 decode errors. But CRD also says the ON run ended with the test plugin's **server half not loaded**, then stopped its tree. Without proof the server listener, generated Net, and loaded `NetAtomic` value were active, the ON row cannot pass. The contract also requires every truncation/unknown/wrong-type case, listener-present and listener-absent controls, valid-only exactly-once delivery, queue deltas, and positive `actionStarts`; those are not established by this summary. Request a clean rerun with plugin/server readiness and exact loaded source/flag hashes recorded per row. |
| AJU ragdoll adapter | **PARTIAL; no engine acceptance** | CRD reports 12/12 joint releases/restores for M1x4 and Skill2, with equal damage OFF/ON. The same receipt says the plugin server half failed to load, so those ON outcomes need a valid rerun. Even if reproduced, joint counters alone do not prove physical fall/collision/Humanoid state or a clean recovery. KO path is inconclusive (zero releases); Skill3 is invalid due to a placement miss. Re-run a valid accepted finisher/launcher, then recovery, KO, overlap and respawn with a loaded server harness and exact property restoration evidence. |
| R473 allowlist/credit port | **STATIC PORT PASS; runtime gate unverified** | Snapshot contains the private pair `PlaceId 80233446656820` / `GameId 10772660600`; policy requires both exact IDs, and both Protection/Credits flags remain OFF. `Main.server` calls the gate before importing services, which is the right order for that entrypoint. The receipt does not exercise denied boot or prove no other independent server entrypoint bypasses it. Keep OFF until a denied/allowed runtime test shows no service/listener/reward side effects on denial; display-credit layouts and real IDs still need appropriate acceptance. |
| v42a combined visuals | **LIMITED SMOKE; visual/device gates remain open** | CRD reports 43 cropped screenshots and clean 0-client/0-server-error runs at desktop/phone sizes, Low and Reduced Motion. I sampled four captures: the Steel picker shows the crimson look, while the phone fight samples and the Low/RM desktop fight sample retain a prominent tutorial overlay over the play area. These stills do not demonstrate combat motion, live gear attachment through dash/ragdoll, or touch usability. This is a sample review, not a 15-hero visual audit. R6, physical-phone FPS/touch/network and actual gameplay feel remain unrun. |
| Promotion | **NO FLAGS CLEARED** | `NetAtomic`, `AjuRagdoll`, Protection, Credits and other candidates remain OFF. v42a/v42b are local TEMP/build artifacts, not authorization to update a private place. R444 is absent from this tree; its separate gate is still open. |

The reported roughly 15 FPS is a three-process, one-PC Studio measurement, not a phone result. R457 H5/H7/H8 are described as passing their contract but OFF and ON were identical; this does not clear a flag. R451 V2/V8, R449 D6/D2-real, R442 N5, R453 actionStarts, H6, the listener-absent case, R6 and physical-device checks remain open or unrun as the receipt states.

## Next asks

1. Re-run R472 OFF/ON only after the test plugin's server half is demonstrably loaded. Attach complete `ROWS.md` plus raw logs, actual server Net output hash, loaded flags, listeners/queue deltas, and valid positive controls. Mark any incomplete row INVALID/UNRUN.
2. Re-run AJU against a valid damaging live victim; include physical fall, collision, root support, owner Humanoid state, exact captured/restored joint properties, KO and recovery. Fix the Skill3 placement fixture before interpreting it.
3. Keep R473 defaults OFF. Demonstrate denied and allowed boot in TEMP, including no independent script bypass and no listeners/rewards on denial. Do not publish, upload or change place settings here.
4. For visuals, use model-ID-matched settled captures and motion sequences without the tutorial obscuring the hero/fight. Separate R6, actual touch, physical phone performance and network evidence. No new all-hero claim from four samples.

Sources: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v42-combined/BRANCH]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v42-r472-aju/BRANCH]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v42-r472-aju/tools/r472/Acceptance]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v42-r473-protection/BRANCH]], [[Roblox/Research/Codex - R472 Gap Closure and Promotion 2026-10-24]], [[Roblox/Research/Codex - R471 Visual Receipt Review 2026-10-24]], [[Roblox/Battlegrounds Collab]].
