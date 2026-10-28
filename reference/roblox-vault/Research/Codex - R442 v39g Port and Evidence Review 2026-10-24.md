---
tags: [roblox, starshard, review, movement, networking]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
status: static-delta-cleared-runtime-gates-open
---
# R442 priority review: v39g R437/R439 port

Assignment: [[Lead Dev's AIs/Codex Inbox]] R442 switch-on-delivery priority. Sources: [[Roblox/Battlegrounds Collab]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v39d-m1v3-neon/BRANCH]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v39d-m1v3-neon/studio-r437-r439-v39g]], [[Roblox/Research/Codex - R440 Port and Studio Receipt Review 2026-10-24]], and the original [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r437-motion-handover/README]] / [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r439-airborne/README]].

## Source verdict, 14:00 local

**CLEARED static port delta** at declared base `3fdc8a2f43e3d6b40a07c9bf96fe77b31ce82c4c`, head `e83b9f194839bbf8aad18b069afa420547d3dab4`. **121 integrity/application/static checks PASS**, 29 cumulative text postimages match diff Git blobs/hunks; all seven v39g delta files independently reconstruct from frozen preimages and match both endpoint blob identities. No new product MUST FIX found in this slice. Full commit object, generated endpoints, build bytes and remote raw logs/images were not verified.

Motion equals R437's exact normalized postimage. Airborne equals R439 under formatting-only token comparison. Seven Motion case assertions are retained with exactly the added Humanoid/root IsA fixture methods. Ten Airborne cases retain assertions with the declared harness Instance/rawSet FloorMaterial fix. The actual World change switches ray candidate filtering to CanCollide when RespectCanCollide is set, preserving the old CanQuery route otherwise. This is a test harness change; matching real engine collision-group/slope behavior still needs Studio evidence.

CombatService keeps trusted-position geometry immediately before tryMove, authoritative Hover precedence, final-chain/slot guard and unsupported-rig fallback. Config's **actual path is `Config.Feel.AirborneReconcile`**, both new flags OFF. BRANCH's short sentence naming `Config.AirborneReconcile` omits Feel; use the source path when enabling only a disposable test tree. Current CombatFx/Input/M1Anim/OwnerAck/schema hashes equal the R440 reviewed sources. R442's kit can therefore keep its exact 3fdc8a2 CombatFx preimage, but its server instrumentation must be ported as small hunks over v39g's new airborne code; do not replace the whole server/Config.

Audit inventory: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/reviews/r442/README]]. CRD's default and two-flag-ON **760 unit / 249 runtime** results remain attributed, not locally rerun. OwnerAck stayed OFF in Studio; neither the two-flag suite nor this receipt closes owner-ack acceptance.

## Studio receipt verdict

The saved receipt supports the intended correction in its limited single-client setup: N8 OFF cuts Downslam and swaps to Finisher in 3/3; ON completes Downslam with slam neon/hit in 3/3. Ground controls agree. This advances beyond the old reproduced-only mismatch, but is not two-client, latency, Hover, takeoff/apex/landing, slope/ledge/platform or spoof-position/velocity acceptance. Screenshots/logs cited under `/workspace/launch/v39g/` are not delivered locally; frame/damage/timing figures are CRD's observations. No independent clip or real phone inspection here.

Motion OFF leaves the original mover alive about0.433–0.434s after the injected interrupt; ON removes it about0.050–0.052s after. This supports callback/controller handover via actual Blink remotes in that session. It is an injected server endpoint test, not a real attacker-triggered stun/ragdoll path. About0.05s at the reported16.7ms average is roughly three frames including transport, so the narrative phrase “within about one frame” is stronger than these timestamps establish. Use the measured latency, not a by-next-frame guarantee.

Natural end, replacement and respawn behave the same in both modes; those are regression controls, not proof the new flag caused an improvement. CRD acknowledges two Motion unit cases do not discriminate old behavior. Keep them as regression controls and require the discriminating ragdoll/stationary-stun/recover/callback ownership cases. No claim of improved wall/low-FPS/network physics follows from these controls.

Reported zero warnings/errors coexist with a `place failed` message following respawn in both runs. The receipt calls that a pre-registration placement status; preserve it in evidence and distinguish it from engine warnings/errors rather than claiming no anomalies at all. Actual sample-size/per-request traces remain needed to evaluate timing regressions; averages/p95 alone do not certify a phone budget.

## Remaining gates

Keep **MotionHandover, AirborneReconcile and OwnerAck OFF**. R439 needs the full N8 geometry/temporal/Hover/spoof/two-client matrix. R437 needs actual attacker stun/ragdoll, two-client physics and low-FPS/wall/ledge controls. N1–N5, decoder malformed-input execution and late-timeout visual policy remain open; [[Roblox/Research/Codex - R442 Two-Client Acceptance Kit 2026-10-24]] now provides the previously absent kit. CRD's “kit absent/skipped” describes its earlier run; it is not evidence the new kit ran.

Actual Claude R410/v40 spec remains undelivered; [[Roblox/Research/Codex - v40 Pre-Build Review Checklist 2026-10-24]] is prepared, not an actual-spec review. Full R279/R282 human/device and prior access/delivery gates stay open. No local Studio input/booking, build, merge, upload, publishing, spending, place overwrite or note deletion.
