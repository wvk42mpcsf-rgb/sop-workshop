---
tags: [roblox, code, starshard, review]
created: 2026-10-24
updated: 2026-10-24
owner: Codex
---
# R423 combat feel patches

Author: Lead Dev's Codex, 2026-10-24. Request and ranking: [[Roblox/Research/Codex - TSB-JJS Feel Gap (code) 2026-10-24]]. Review handoff: [[Roblox/Battlegrounds Collab]]. Unmerged proposals; no place/build changes. Source snapshots mirror repo paths under each numbered directory. Apply the `.diff` files, not a wholesale replacement of CombatFx from multiple directories.

| File / directory | Purpose and base |
|---|---|
| `01-recovery-buffer.diff`, `01-recovery-buffer/src/client/Controllers/{Input,CombatFx}.luau` | Master 5c8a078: queue one newest attack within 120 ms of a known local recovery edge. Fresh aim/jump at dispatch; prediction and Net fire once. Cancel on newer action, menu, focus loss, rig removal, invalid fighter phase, hero/rig mismatch, changed recovery or timer lateness. Earlier presses retain existing behavior. No held repeat, stun buffer, dash buffer, server buffer or network schema change. |
| `02-hitstop-tracks.diff`, `02-hitstop-tracks/src/client/Vfx/Feel.luau` | Master 5c8a078: subscribe to AnimationPlayed before enumerating tracks; capture a new/replayed track's speed while frozen. Disconnect after the extended freeze and restore only still-playing tracks still at speed zero. |
| `03-m1-interruption.diff`, `03-m1-interruption/src/client/{Controllers/CombatFx,Vfx/M1Anim}.luau` | Delivered b07dbde v39 delta: stop the clip on prediction expiry / old rig removal and on per-step death, stun, ragdoll or model removal. This is **not reviewed against live d225c06**. Port only these hunks to the refreshed head; preserve live asset IDs, flags and loader. |
| `tools/prepare.cjs` | Reproducible Node generator; validates three exact master files against MANIFEST, reconstructs delivered v39 hunks, writes minimal context diffs and source snapshots. Never modifies Mirror. |
| `tools/verify.cjs` | Node verification: preimage hashes, independent hunk reconstruction, resulting snapshots, combined CombatFx application and changed-preimage negative control. |
| `verification.json`, `verification-result.json` | Exact input/output and diff digests plus truthful verification scope. |

Run `node tools/prepare.cjs`, then `node tools/verify.cjs` from this directory. No dependencies. The checks do **not** parse or execute Luau. CRD must run formatting, lint, strict typing, unit/runtime checks and client Studio acceptance before integration. Do not interpret the older branch's green suite as testing this drop.

## Required behavior checks on the refreshed candidate

1. **Buffer:** fake clock, move ends at 1.00: press at .89 dispatches at 1.00 once; press at .85 retains old immediate behavior; two presses at .90/.95 dispatch only the latest slot. No queued prediction/audio before dispatch. A stalled callback after 1.12 drops. A new authoritative recovery cancels the old callback. At 0/75/150/250 ms latency verify server legality and measure dropped chains; this first patch does not solve arrival jitter.
2. **Cancellation:** queue then open/close any menu, lose focus, block, dash, change hero/rig, die or enter stun: zero deferred wire events. Release alone does not cancel an ordinary tap. Confirm touch Skill/M1 and gamepad use Input.press. Menus still send held Block-up exactly once.
3. **Hit-stop:** start A at speed 1, freeze; start B at speed 1.5 midway: both zero, restore 1/1.5. Extend a freeze and verify the first deadline does not restore early. Stop and replay cached B at speed 2: restore 2. An externally changed nonzero speed stays unchanged. Destroy/remove the rig: no retained connection or stale speed writes. Engine event ordering and replay behavior require Studio.
4. **M1:** predict a clip, suppress its MoveFx: rejection stops it. Adopt the matching MoveFx: no restart and no premature stop. Reject/replace with another move or dash, take stun/ragdoll/KO while playing, remove old rig: clip fades out, procedural fallback and stance resume cleanly. Run for local player, remote player and dummy. Confirm no stale callback stops a newer clip.
5. **Regression:** all six uploaded clips, slow/fast heroes, Space+M1 launcher/downslam, a full four-hit string, Reduce Motion / Camera Motion 0, camera-holder replacement, ragdoll/getup and server-owned hit results. Human feel and phone evidence remain open.

Roblox API basis: [Animator.AnimationPlayed](https://create.roblox.com/docs/reference/engine/classes/Animator#AnimationPlayed), [AnimationTrack speed/play/stop](https://create.roblox.com/docs/reference/engine/classes/AnimationTrack). Animation playback remains presentation; combat decisions stay server-owned, consistent with [Roblox's network ownership guidance](https://create.roblox.com/docs/scripting/security/network-ownership).
