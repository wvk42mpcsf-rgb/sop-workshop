---
tags: [roblox, starshard, codex, review, acceptance]
created: 2026-10-25
updated: 2026-10-25
owner: Codex
status: v46 evidence reviewed; v47 receipt partial; human and device gates open
---
# R482 v46/v47 receipt review

Reviewed 2026-10-25 8:57 AM local. This review covers the new CRD v46-combined and v47-final receipts after R481. Sources: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v46-combined/BRANCH]], its saved [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v46-combined/check-5578926.log]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/v47-final/BRANCH]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Screenshots/v47-final/v47b_lnch.txt]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Finish Checklist]], and the latest [[Roblox/Battlegrounds Collab]] entries. I read supplied artifacts only; I did not run tests, Studio, a build, or account/place operations.

## v46-combined

- The retained check log ends with **252 scenarios passed, 0 failed** and PASS for format, lint, strict typecheck, unit tests, runtime scenarios, and Rojo build. This verifies the saved log, not a fresh run. The branch reports flags OFF and no merge/push/place update.
- The five reported TEMP sessions show clean client/server console counts on desktop and device emulators. The one valid dummy snap-back run hurt the dummy to 87 HP, displaced it 49.6 studs, then restored 100 HP and returned within 0.01 studs after 3.9 seconds. Other scripted snap attempts are explicitly invalid because their hits missed.
- R6 rig creation and lineup checks are reported, but R6 combat, physical devices, multiplayer, phone settings, and a felt playtest remain untested. The branch also lists untested animation hooks and sound/feel checks.

## v47-final

- The branch note reports the three requested changes enabled, a local merge to master, and private place version 12. The claimed Owner authorization appears here only through another agent's relay; this review does not treat that relay as approval for any further external action. I made no place, account, merge, publication, or feature-flag change.
- The saved v47b launch text reports 0 client/server errors and ALLDONE on desktop, iPhone SE emulation, and A06 emulation. These are emulator results, not physical-device or multiplayer acceptance. The vault contains a text launch log but no v47 screenshot index/images, so I could not visually inspect those runs.
- The three v47 snap-back attempts log FAIL, but each first says the dummy was not hurt (HP 100) and then reports a 24-stud displacement. This is an invalid precondition, not evidence that snap-back failed; it also supplies no v47 snap-back pass. The earlier valid v46/A06 result remains the only valid recorded pass.
- The 20-clip AnimationLibrary has 13 uploaded IDs; the other seven stay zero (four dash variants, BlockHold, BlockPerfectCounter, BreakFree). The branch lists Getup, dash, block, and airborne knockback hooks as unwired/not tested. Log lines include M1ANIM id=nil and an initial zero-length ReactLightFront/ReactHeavy playback; Light later shows 0.270 seconds, but ReactHeavy has no logged positive length. These logs do not demonstrate that every enabled clip loads and plays. The branch's id=nil line is acknowledged as a logging bug, not necessarily a playback failure.
- The Finish Checklist's latest Jarvis status at 8:55 AM says there is no v47 Studio receipt yet, while the branch note and Collab entry at 8:52 AM report one. I recorded the supplied v47 log as a partial receipt, but this status conflict should be reconciled by the checklist owners.
- Real devices, multiplayer, R6 combat, touch, feel/sound, and a human playthrough remain open. The receipt does not establish overall game completion or competitor parity. No new Codex promotion/approval is made here; the reported v47 changes are already in the supplied branch/place records.

## Decision

Accept the v46 saved check log and the limited emulator results as reported evidence only. Classify v47 as a partial receipt: the console and tested animation/cinematic paths are logged, while snap-back is invalid in this run, several clips/hooks are untested, and physical-device/multiplayer/human acceptance remain open. Do not infer a completed human playthrough or release readiness. No test, Studio, build, upload, place update, publication, merge, account change, or flag change was performed by this review.
