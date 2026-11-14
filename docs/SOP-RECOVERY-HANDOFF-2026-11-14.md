# SOP recovery and next-developer handoff

**Review draft | November 14, 2026 | Documentation only**

Survive On Pillars (SOP) is a last-player-standing Roblox game on pillars over water. Items, blessing abilities, the readable fight, and the reason to play another round need to work as one experience. This handoff collects the recoverable project decisions, reference sources, attempted solutions, retained candidate state, and specific next work. It is not a claim that the game is finished or that a new developer can guarantee success.

## Read this first

- Game execution is paused. The latest request reopens documentation, not edits, asset uploads, publishing, paid services, ads, or release. The Leaf Blower repair proposal was declined. Nothing in this document reauthorizes it.
- This is a PR for review, not a merge, a new game build, or an invitation to anyone. No repo visibility or collaborator change is included.
- Personal/emotional context is deliberately kept in a separate private review note. This repository handoff contains practical project constraints and working preferences, not the owner's life history.
- Treat every version number below as a dated artifact label. The actual current game was not fetched for this documentation task. Before any future authorized edit, get the newest whole-place backup and reconcile it with newer work.
- Separate **implemented in a candidate**, **tested in an offline fixture**, **seen in native Roblox**, and **accepted by the owner**. These are four different claims. Most recent candidate work does not pass the last two.

## Contents

1. [Current state and baseline](#1-current-state-and-baseline)
2. [Project history and decision changes](#2-project-history-and-decision-changes)
3. [Quality target and working method](#3-quality-target-and-working-method)
4. [Item-by-item recovery ledger](#4-item-by-item-recovery-ledger)
5. [GUI-by-GUI recovery ledger](#5-gui-by-gui-recovery-ledger)
6. [All 17 blessing avatars](#6-all-17-blessing-avatars)
7. [References and study register](#7-references-and-study-register)
8. [Approaches tried, rejected, or parked](#8-approaches-tried-rejected-or-parked)
9. [Candidate provenance and source map](#9-candidate-provenance-and-source-map)
10. [Native acceptance and recovery plan](#10-native-acceptance-and-recovery-plan)
11. [Release decision, open questions, and handover](#11-release-decision-open-questions-and-handover)
12. [Evidence notes and limits](#12-evidence-notes-and-limits)

# 1. Current state and baseline

## Repository versus game

The private workshop is https://github.com/wvk42mpcsf-rgb/sop-workshop . Its root README/BOTS still mention older v508/v635-era material. Those labels are stale as a guide to the newest export. The observed main commit is:

https://github.com/wvk42mpcsf-rgb/sop-workshop/commit/b7559c8f5ba9820494362699067b955745d8bad6

Its title describes a November 12 pack with all 517 live scripts of SOP Test v1109. The actual root has `live-v1109/` and `places/v1109/`:

- https://github.com/wvk42mpcsf-rgb/sop-workshop/tree/main/live-v1109
- https://github.com/wvk42mpcsf-rgb/sop-workshop/tree/main/places/v1109

That is a repo snapshot, not proof of the latest game state. A guessed `live-v1109/README.md` path did not resolve; that says nothing about whether the actual directory contains the export. Older `live-v508/`, `scripts/`, and `INSTINCT/` material must not silently become the current source of truth.

## What exists but is not accepted as finished

- A retained 54-source overnight candidate with dark non-Shop GUI work, Battle Pass/Spin/Invite restructuring, results deduplication, Index preview work, normal-avatar setting, and limited item-effect fixes.
- A retained 57-source successor adding Hover Board rider/lifecycle handling and Leaf Blower end-cue cleanup. It is not a complete item overhaul, a native-tested build, or a release candidate approved by the owner.
- Separate partial avatar artwork for Keyboard Warrior, Flash, and Builderman. Chronos remains unresolved. None of these partial repairs should be described as all 17 avatars repaired.
- Several Blessings menu presentation experiments. Recent variants were rejected for appearance, satisfaction, layout, or fidelity to the video. Preserve them for comparison, not as the chosen direction.
- A controlled-clock Leaf Blower inconsistency reproduction. It establishes a source-level lead, not a native gameplay fix; the proposed fix was not selected.

## Inventory-count warning

The retained candidate has **22 Tools in `ServerStorage.Items`**, with definitions recovered for those 22. This is the scope of the item ledger below. It is not a claim that the entire current game, every archive, every shelved Tool, every definition, or every historical build has only 22 items. Historical counts are not comparable without defining the counted set. Do not restore archived tools or inflate completion counts by renaming items.

## Other open PRs

These were open when checked, not merged:

- PR 3: unpublished older trials, https://github.com/wvk42mpcsf-rgb/sop-workshop/pull/3
- PR 4: free-model/resource library, https://github.com/wvk42mpcsf-rgb/sop-workshop/pull/4
- PR 5: v1004 analysis, https://github.com/wvk42mpcsf-rgb/sop-workshop/pull/5
- PR 6: v1004 rotation/handler work, https://github.com/wvk42mpcsf-rgb/sop-workshop/pull/6

Do not merge these as a batch or assume they are newer than main's v1109 export. Review their exact diffs and baseline conflicts separately if the owner later chooses them.

# 2. Project history and decision changes

## Earlier foundation, October to early November

The game already had 17 authored blessing characters, signature abilities, rarity rolls, round systems, item systems, spectating, rewards, and monetization work. The standing goal was a readable, fun, repeatable round game, not a larger pile of disconnected features. The art direction centered on chunky low-poly R6 characters, consistent materials and proportions, and the quality of the existing blessing-avatar production method.

Earlier workshop reviews used v508, and later handbook material reached v635. Those were useful historical exports, not perpetual baselines. Native playtest attempts through alternative Linux/emulator setups did not produce a reliable supported test workflow and were parked. Do not report fixture renders or a successful install as a Roblox playtest.

Early November work included Closing Pillars and water presentation, Shop cash/roll presentation, aiming/crosshair discussion, spin rewards, Battle Pass/reward presentation, and item-feel trials. The owner wanted references studied and the real result inspected. Existing scripts frequently share responsibility for the same visible surface, so a one-script change can be overwritten later by another controller.

## November 11: quality and the OG Shield

The owner's overnight brief emphasized the OG Shield and coordinated model, animation, VFX, and SFX quality. Inspiration included Reinhardt's barrier feel, Fortnite rockets and fishing, R6 Nitro Cell, and Minecraft Ender Pearl. The explicit aim was original SOP designs and mechanics inspired by those ideas, not copied branded assets.

The owner referred to a previous KEEP list and options 1, 2, and 3 in a message originally intended for Tab. The available exchange explicitly said that earlier list was not present here. **The exact historical KEEP list remains unresolved.** Do not reconstruct it from the current roster.

## November 12: explicit three-item brief, then broader art direction

A later original brief explicitly named **Banana Peel, Bubble Wand, and Trampoline**, with `Opt123Nov12` and `Options123Nov12` identifiers. That is solid evidence for the three-item task on that date. It does not retroactively prove every meaning of the previous conversation's option numbers.

That brief specified chunky mesh quality, unchanged hold size/grip, R6 windup/release/follow-through, server-confirmed hit feedback, existing protection/knockback logic, and bot support. Broader overnight instructions later stressed Blender-first production, one coherent game style, actual source/reference study, and quality over quantity. The owner then clarified the long reused prompt could be outdated and that the reference videos were the main point. Newer specific instructions take precedence over stale details.

The item problem was described as an unnatural overall feel: other games' items seem to work together, while SOP's actions do not yet feel convincing. This is not solved by merely adding a flash, more particles, or more Tools.

## November 13 to early November 14: non-Shop midnight direction

The owner asked for a midnight-black treatment across non-Shop GUIs, less cramped Battle Pass, a Spin overhaul, better Invite/Group presentation, combined results, missing Index previews, avatar repairs, and broad item polish. Shop was to stay unchanged. Useful rarity, warning, action, and original-art colors were not an instruction to make every pixel black.

The owner requested default-on **Use Blessing Avatar**. Turning it off should keep the chosen blessing's abilities but use the player's normal Roblox body. The retained candidate implements a global next-round latch; the owner explicitly confirmed one saved setting for all blessings on November 13. Global scope and persistence are settled requirements, not open design questions. Native next-round timing, save/load behavior and compatibility still need verification.

The 54-source candidate records partial implementation, not completion. It retained stronger existing motion when three proposed Boomerang sidearm drafts were weaker. New Pearl artwork and audio concepts remained offline. No new repaired avatar meshes were installed in that candidate.

## November 14 daytime: Blessings presentation was still not solved

The scope expanded beyond a tiny internal preview change: the owner wanted better presentation/structure/design. However, later feedback imposed clear practical constraints:

- Preserve the liked original Seraph motion and VFX.
- Keep a visible, easy-to-click collection roster. Do not hide selection behind an elaborate browsing system.
- Do not make Blessings fullscreen.
- Do not add extra rarity words as clutter; convey rarity through card design.
- A later cohesive coded version was described as better but still ugly and unsatisfying. It is not the accepted answer.
- Repeatedly adjusting an angled frame or thumbnail flight does not satisfy the reference's richer physical-wrapper/poster/card-turn experience.

The later poster/source feasibility experiment also failed the quality check. It is parked. Do not spin another unsolicited variant out of the same failed approach.

## Latest state, November 14 afternoon

The owner paused the work after rejecting the Leaf Blower fix proposal. Tab was reported to be down for maintenance, with no ETA given in the available exchange. This is a report about availability, not independent evidence of Tab's technical abilities or a promise of its return.

The owner's biggest stated game concerns are items and the core loop, alongside GUI quality. A tentative small-ad test and moving on to a later game were discussed as possibilities, not chosen commitments or permission to spend. A new bot named Sundae was mentioned with cautious hope, not verified access, an invitation, or evidence of its capabilities.

The latest request asks for this detailed recovery/handoff. It does not restart game execution.

# 3. Quality target and working method

## What 'feels good' needs to mean here

For an item to pass, its intention should be clear before the user clicks, its motion should explain what it is doing, the server's actual action should match the visible hit/miss, and the opponent should understand the counterplay. The player should be able to recover into movement and another decision without stuck poses or lingering effects. A beautiful standalone render is not enough.

Use this sequence for every action:

1. **Equip and aim:** correct grip, recognizable silhouette, readable target/range, no accidental obstruction of the character or touch controls.
2. **Anticipation:** a short intentional windup with a pose, shape, and sound that agree. No fake hit confirmation before authority confirms the hit.
3. **Release and travel:** correct origin, direction, speed, arc, rotation, and attachment. A projectile should not look unrelated to the held object.
4. **Contact or miss:** directionally meaningful impact, clear block/protection response, responsive but proportionate audio/camera feedback. Misses should not look like hits.
5. **Recovery and cleanup:** return to locomotion; stop loops, disconnect update callbacks, remove temporary instances, and respect death, unequip, round end, interruption, and time effects.

## Art production standard

Blender-first means authored modeling, rigging, UV/material, animation, and suitable effect assets where those improve quality. It does not mean every Blender simulation or shader will import directly into Roblox. Plan the supported runtime representation: mesh, texture, rig/animation, particles, beams, trails, and sound. Preserve the source asset and compare the imported result under gameplay lighting.

Use the blessing-avatar production method as a style reference: chunky readable forms, deliberate proportions, coherent colors/materials, and no placeholder geometry claimed as final. Do not replace original art merely because a simpler reconstruction is easier to script. Preserve rig names, pivots, attachment contracts, grips, textures, silhouette, and identity unless an explicitly approved repair requires a change.

## Working expectations

- Inspect the actual rendered result and motion, not just code or a single flattering angle.
- Fix causes and ownership conflicts rather than stacking universal centering scripts or global overrides.
- Keep review batches small and reversible. Preserve untouched originals and state which candidate is being compared.
- Do not make the owner discover each clipping issue, mismatch, or missing test one at a time.
- Be direct about limits. 'Compiled', 'source-tested', 'rendered in a mock', 'played in Roblox', and 'owner-approved' must remain distinct.
- Do not re-pitch explicitly rejected layouts, weaker animations, or frozen proposals without a new request.
- Quality over quantity applies to item count, visual effects, menus, and new features.

# 4. Item-by-item recovery ledger

**Source scope:** descriptions and parameters below are from `ReplicatedStorage/ItemSystem/ItemDefs` evaluated from the retained 57-source candidate, matched to its 22 `ServerStorage.Items` Tools by `ItemId`. They describe that candidate's design contract, not a fresh native verification of behavior or balance. The follow-up checks are proposed acceptance work, not authorization to edit.

### Shared technical inspection route

Start with `ItemDefs`, then follow the actual item's server/client dispatcher and effect/animation descriptors. Important families include `ItemHandler`, `MovementItemsServer/Client`, `PillarItems11AServer/Client`, `PillarItems11C*`, `PillarItems11D*`, `PillarItemsB1*`, `PillarItemsNov12*`, `LabItems*`, `ItemClient`, `ItemFXNov12`, `ItemAnims`, and `CombatUtil`. Confirm exact active paths and dispatch references in the chosen baseline; archived modules with similar names are not automatically active.

## 4.1 Hover Board

- **ItemId:** `HoverBoard`
- **Role:** Movement and recovery.
- **Candidate description:** Hop on: for 6 s you surf a hover board. It holds you up at your height (sinking slowly over the gap), goes where you steer, fast, and rides up small ledges. Jump to ollie. Surf across gaps and around the arena. A hit knocks you off. 1 ride.
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `accel=70`, `cooldown=1`, `decel=22`, `grav=110`, `hop=36`, `hover=3.3`, `mech=mv_board`, `sink=2.5`, `speed=38`, `stepUp=4`, `time=6`, `turn=4`.

**Specific acceptance / unresolved work:** Test ground/ledge/gap traversal, rider binding and launch height. Step off, jump off, get hit, die and end the round. No stranded board, forced pose, unintended velocity, or delayed ride continuing after removal. The 57-source successor adds rider/lifecycle handling, but native proof is missing.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.2 Shockwave Orb

- **ItemId:** `ShockwaveOrb`
- **Role:** Area attack plus escape.
- **Candidate description:** Smash it down: a shockwave blasts everyone near you up and away (adds lots of %), and launches YOU to the pillar you face. Attack and escape in one. 1 orb.
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=1`, `lift=0.62`, `mech=n9_shock`, `power=98`, `radius=20`, `selfRange=190`.

**Specific acceptance / unresolved work:** Read the facing direction before activation; prove the self-launch reaches the intended pillar without colliding with a moving edge. Opponents need a readable local blast and scaled knockback. Test simultaneous hits and shield protection.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.3 Bridge Roll

- **ItemId:** `BridgeRoll`
- **Role:** Temporary shared traversal.
- **Candidate description:** Face another pillar and click: a plank bridge rolls out from your pillar to it. It lasts 9 seconds, then crumbles. Anyone can use it, so be quick. 1 bridge.
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=1`, `life=9`, `mech=n9_bridge`, `range=210`, `width=7`.

**Specific acceptance / unresolved work:** Preview destination and bridge direction; show growth and expiry honestly. Test moving pillars, players using either end, no valid target, and a player on the bridge as it crumbles. Do not imply only the owner can use it.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.4 Soap Bar

- **ItemId:** `SoapBar`
- **Role:** Temporary terrain hazard.
- **Candidate description:** Throw it at a pillar: the whole top turns soapy for 6 seconds. Everyone on it slides around, and every knock there hits 1.6x harder. 1 bar.
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=1`, `life=6`, `mech=n9_soap`, `range=130`.

**Specific acceptance / unresolved work:** Make the affected top obvious without hiding feet/edges. Test arriving/leaving the soapy area, multiplier removal, pillar movement, and repeated effects. Sliding must match movement rather than feeling like arbitrary teleportation.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.5 Grapple Plunger

- **ItemId:** `GrapplePlunger`
- **Role:** Targeted movement.
- **Candidate description:** Aim at another pillar and click: the plunger sticks and you ZIP over to its top. 2 zips.
- **Use model:** 2 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=1`, `mech=n9_grapple`, `range=190`.

**Specific acceptance / unresolved work:** Line, latch, body pose and arrival must agree. Test invalid target, blocked path, moving destination, death mid-zip, and second use. No rope or pull force should survive cancellation.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.6 Whale Call

- **ItemId:** `WhaleCall`
- **Role:** Telegraphed pillar strike.
- **Candidate description:** Aim at another pillar and blow the shell: a GIANT whale bursts out of the water beside it and launches everyone on it sky-high. 1 call.
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=1`, `lift=1.35`, `mech=n9_whale`, `power=85`, `range=230`, `warn=1.1`.

**Specific acceptance / unresolved work:** The target pillar and warning must be clear to opponents before eruption. Verify water origin, scale, collision timing and cleanup. Judge whale silhouette and impact from normal gameplay distance, not a close-up render.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.7 Boomerang

- **ItemId:** `B1Boomerang`
- **Role:** Outbound and returning attack.
- **Candidate description:** Throw it: it flies out, curves and comes back. It bonks anyone it passes, going AND coming. 2 throws.
- **Use model:** 2 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=1`, `lift=0.45`, `mech=b1_boom`, `out=48`, `power=46`, `radius=3.6`, `time=1.5`.

**Specific acceptance / unresolved work:** The existing held Blender visual was reused for the flight clone in the 54-source candidate. Three new sidearm motion drafts were rejected; stronger existing motion was retained. Verify hand release, spin axis, return path, both hit windows, repeat use and no ghost clone.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.8 Swap

- **ItemId:** `B1Swap`
- **Role:** Positional disruption.
- **Candidate description:** Aim at a rival and click: you swap places in a flash. Escape a sinking pillar or drop them onto your edge. A miss keeps it.
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=1`, `mech=b1_swap`, `range=120`.

**Specific acceptance / unresolved work:** Give source and target a synchronized readable transition. Test a miss preserving the use, maximum range, water/edge cases, moving pillars and protection. A visual flash is not proof both server positions exchanged safely.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.9 Leaf Blower

- **ItemId:** `R11A_LeafBlower`
- **Role:** Sustained directional pressure.
- **Candidate description:** Click: 2.5 s of wind blows straight ahead and keeps pushing anyone in the lane. Step sideways out of it! 1 blow.
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=1`, `every=0.8`, `half=2.6`, `length=22`, `lift=0.15`, `mech=r11a_blow`, `power=13`, `slow=0.55`, `time=2.5`.

**Specific acceptance / unresolved work:** A controlled-clock reproduction found a gameplay-time versus wall-time discrepancy during a stop: after 1 s running plus 3.5 s stopped, the server retained about 1.5 s while the client cue had ended and disconnected. This is not a native repro. A fix was proposed and declined. Do not implement it now.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.10 Rolling Log

- **ItemId:** `R11C_RollingLog`
- **Role:** Telegraphed sweep.
- **Candidate description:** Aim at a pillar and click: a shadow shows the way, then a big log rolls across the top once. Jump it or get swept! 1 log.
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=1`, `dia=3`, `lift=0.7`, `mech=r11c_log`, `power=44`, `range=220`, `time=4`, `warn=0.8`.

**Specific acceptance / unresolved work:** Keep the warning shadow, rolling direction and actual hit lane aligned. Test jumping over it, pillar movement, edge departure and cleanup. Make the model rotation communicate rolling rather than sliding.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.11 Star Shower

- **ItemId:** `R11C_StarShower`
- **Role:** Arena-wide dodge pressure.
- **Candidate description:** A big warning, then for 5 s stars fall on every pillar. Each one shows a shadow first: step out of it! Never hits you.
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=1`, `every=0.7`, `lift=0.6`, `mech=r11c_stars`, `power=34`, `radius=5`, `shadow=1`, `time=5`, `warn=1.6`.

**Specific acceptance / unresolved work:** Every impact needs its own useful advance shadow, and the owner exemption must be real. Test many simultaneous shadows, low-detail mode, elimination/round end and phone readability. More particles must not obscure the safe space.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.12 Big Gust

- **ItemId:** `R11C_BigGust`
- **Role:** Global directional pressure.
- **Candidate description:** A big arrow shows the way, then for 3 s a wind blows everyone else that way (more at high %). Walk against it to hold on!
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=1`, `edge=3`, `maxSpeed=11`, `mech=r11c_gust`, `speed=4.5`, `time=3`, `warn=1.4`.

**Specific acceptance / unresolved work:** Warning arrow and actual push direction must agree throughout the cast. Test walking against it, high damage %, moving pillars, edge pressure and time effects. Avoid a screen-wide effect that hides rival actions.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.13 Snow Globe

- **ItemId:** `R11C_SnowGlobe`
- **Role:** Global slippery terrain.
- **Candidate description:** A big warning, then for 5 s every pillar is slippery ice for everyone but you, and hits there push a bit more (x1.2).
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=1`, `grip=0.06`, `mech=r11c_ice`, `mult=1.2`, `time=5`, `warn=1.4`.

**Specific acceptance / unresolved work:** Verify the owner exemption, surface grip restoration, overlap with Soap Bar, repeated casts and interruption. Candidate work includes cleanup, not full native validation. Keep essential ice/traction cues when cosmetic FX are reduced.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.14 Shuffle

- **ItemId:** `R11C_Shuffle`
- **Role:** Global position scramble.
- **Candidate description:** 3-2-1 over everyone's head, then every fighter on a pillar (you too) swaps to another fighter's spot.
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=1`, `count=3`, `mech=r11c_shuffle`.

**Specific acceptance / unresolved work:** Countdown must match the exact server exchange frame. Test fewer than two valid fighters, eliminated players, two simultaneous casts, moving pillars and round-end cancellation. Do not let the countdown promise a swap that never occurs.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.15 Decoy Duck

- **ItemId:** `R11D_DecoyDuck`
- **Role:** Decoy and contact trap.
- **Candidate description:** Drop a giant rubber duck in your colours for 5 s. Bots and Homing Bees go after the duck instead of you. Anyone who bumps into it gets bonked back!
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `ahead=4`, `bumpR=4.2`, `cooldown=1`, `lift=0.35`, `mech=r11d_duck`, `power=24`, `size=5`, `time=5`.

**Specific acceptance / unresolved work:** Verify bots and Homing Bees actually retarget the duck, then recover their target when it disappears. Show owner colors clearly. Check bump radius, friendly behavior, multiple ducks and expiration without lingering target references.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.16 Shield

- **ItemId:** `Shield`
- **Role:** Directional defense and meter.
- **Candidate description:** Hold to raise a big see-through wall in front of you. It blocks hits and shots from the front; hits from behind or the side still get you. It cracks as it blocks and shatters at 0, then recharges. You move slower while it's up.
- **Use model:** meter/recharge, not a zero-use disposable. Kind `meter`.

**Other recovered scalar fields:** `action=act_shield`, `cooldown=0.2`, `tool=Shield`, `v2=True`.

**Specific acceptance / unresolved work:** This is the OG Shield, not Bubble Shield and not Builderman. Check front/side/rear hits, all projectile and area-hit families, held slow, meter depletion/crack/shatter/recharge, aim turning and tiny moving pillars. Descriptor says directional; actual hit checks and visuals must prove it.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.17 Warp Pearl

- **ItemId:** `N12_WarpPearl`
- **Role:** Lobbed recovery teleport.
- **Candidate description:** Throw it in an arc: you blink to the pillar top it lands on and bump anyone right there. Works while you fall, so it can save you! Misses into the water do nothing. 2 pearls.
- **Use model:** 2 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=0.9`, `grav=55`, `lift=0.35`, `mech=n12_pearl`, `pop=5.5`, `power=22`, `range=110`, `snap=4`, `speed=110`.

**Specific acceptance / unresolved work:** A faceted new Pearl concept remains offline, not installed. Candidate blink composition uses the existing mesh with fallback. Check arc, landing detection, top snap, misses into water, falling use, nearby bump, moving pillars and no unauthorized teleport on client-only impact.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.18 Rocket Ride

- **ItemId:** `N12_RocketRide`
- **Role:** Steerable committed movement.
- **Candidate description:** Hop on a firework and steer it with move for 2.6 s. Ram a rival for a BIG knock! Jump to hop off. Don't run out of fuel over the water. 1 rocket.
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `cooldown=1`, `glide=0.8`, `lift=0.6`, `mech=n12_ride`, `power=46`, `reach=4.2`, `rise=2.5`, `sink=5`, `speed=30`, `time=2.6`, `turn=120`.

**Specific acceptance / unresolved work:** Test rider origin, steering response, rise/sink, ram contact, jump-off, fuel end above water, collisions and interrupted cleanup. Firework animation/audio should tell remaining commitment without confusing it with Hover Board.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.19 Fishing Rod

- **ItemId:** `N12_FishingRod`
- **Role:** Risk-for-item utility.
- **Candidate description:** Stand at the edge and cast into the water. Wait for the bite and you reel up a random item! Get bumped or walk away and the line snaps. 1 cast.
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `biteMax=1.9`, `biteMin=1.1`, `cooldown=0.6`, `grav=60`, `leash=6`, `mech=n12_fish`, `out=19`, `up=22`.

**Specific acceptance / unresolved work:** Keep the cast legible at the edge. Test bite timing, bump/walk-away cancellation, leash, line cleanup, item grant authority, full bag and round change. Do not show a caught item unless the server actually grants it.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.20 Banana Peel

- **ItemId:** `BananaPeel`
- **Role:** Placed or thrown movement trap.
- **Candidate description:** Throw or place two peels. Anyone who steps on one slips, spins, and slides in their movement direction.
- **Use model:** 2 use(s). Kind `throw`.

**Recovered tuning (source values, not a balance recommendation):** `aimCat=lob`, `assist=0.4`, `gravity=60`, `knock=14`, `life=3.5`, `lift=0.2`, `onHit=peel`, `radius=0.6`, `speedMax=85`, `speedMin=40`, `spin=540`, `visual=BananaPeelThrown`.

**Specific acceptance / unresolved work:** Explicit Nov 12 task: slip/spin/slide in prior movement direction, with readable SLIP feedback, correct protection and bot usage. Check stationary targets, owner/enemy behavior, two uses, lob arc, ground placement and peel cleanup.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.21 Bubble Wand

- **ItemId:** `BubbleWand`
- **Role:** Single-target float control.
- **Candidate description:** Cast a bubble. The first enemy it touches floats up and away for 2 seconds, then pops.
- **Use model:** 3 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `castDelay=0.15`, `cooldown=1.5`, `drift=11`, `escape=1.5`, `hitRadius=3.4`, `mech=bubblewand`, `popKnock=24`, `popLift=0.3`, `range=40`, `rise=10`, `riseTime=0.7`, `speed=30`, `trapTime=2`.

**Specific acceptance / unresolved work:** Explicit Nov 12 task: first enemy hit floats away for about 2 s then pops. Verify first-hit selection, bubble attachment, movement lock/release, immunity/protection, water and ceiling cases, death, repeated casts and pop cleanup.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## 4.22 Trampoline

- **ItemId:** `Trampoline`
- **Role:** Shared vertical mobility plus enemy displacement.
- **Candidate description:** Place a trampoline. Anyone bounces high, enemies fly outward. Pops after 3 bounces or 8 seconds.
- **Use model:** 1 use(s). Kind `lab`.

**Recovered tuning (source values, not a balance recommendation):** `add=12`, `base=70`, `chain=1.6`, `cooldown=1`, `downTol=12`, `height=1.4`, `life=8`, `max=106`, `mech=mv_tramp`, `minDist=0`, `radius=3.6`, `range=20`, `step=2`, `upTol=6`, `warn=2`.

**Specific acceptance / unresolved work:** Explicit Nov 12 task: owner can bounce too; enemies also move outward. Verify three-bounce limit or 8 s expiry, repeat contact debounce, placement on moving tops, simultaneous users, height limits and cleanup while someone is airborne.

**Current completion:** definition recovered; broad model/animation/audio/VFX overhaul is not complete or owner-accepted. Native result remains to be verified.

## Item priorities that follow from this ledger

The first future item session should diagnose one representative action end-to-end before trying to repaint all 22. Pick that item with the owner; do not silently substitute the declined Leaf Blower task. Compare a normal-speed clip of equip, aim, windup, travel, impact and recovery with the reference principles. Record whether the failure is model/grip, body animation, timing, hit authority, physics, camera/audio, or state cleanup.

A good model is not enough if the release frame is wrong. A good effect is not enough if a hit is blocked but still celebrated. A technically correct teleport is not enough if the player cannot read its landing. Do not call a new concept a finished replacement until it fits the existing hand, plays well on moving pillars, and survives the full interruption matrix.

# 5. GUI-by-GUI recovery ledger

The latest overall direction is dark non-Shop surfaces, preserved original art and meaningful rarity colors, more intentional spacing, and coherent state ownership. Preserve Shop exactly. A previous protected Roll restriction was later expanded to permit non-Shop visual work, but odds, payment/reward behavior, and the protected reveal/gameplay identity are not opened by that visual scope. For any new edit, resolve the exact current surface permission first.

## 5.1 Blessings collection / selected-blessing detail

**Sources:** `StarterGui/BlessingsGUI/BlessingsView`, its `DarkSkin`, shared preview helpers, relevant setting/morph code.

**Need:** easy visible click-to-select roster plus a satisfying selected presentation, not fullscreen. Preserve original character art, rig identity, and the specifically liked Seraph animation/VFX. Rarity should read in the card design, not repeated labels. Unowned state may be mildly muted; no chains/padlocks or erased art.

**Attempted:** internal previews, focus/showcase layout, visible-roster rollback, cohesive card collection, authored bust study, full-rig poster/source stress experiment. Later options were rejected or parked. None should be treated as the signed-off final layout.

**Next proof:** one selected presentation with roster visible, a normal-speed select/change transition, long names, owned/unowned states, setting toggle, small portrait phone and desktop. Check geometry load, clipping, camera fit, crop, z-order, text, and actual input. Do not replace a physical layered reference with another angled rectangle and call it the same idea.

## 5.2 Use Blessing Avatar setting

**Sources:** `SettingsView`, `SOPSettingsServer`, `KitManager`, affected ability servers including Kangaroo, Berserker, Phoenix, and Web Shooter.

**Candidate:** global default-on setting latched for the next round. OFF uses the player's normal body while preserving the chosen blessing profile. Source fixtures exercised load races and profile preservation.

**Confirmed requirement:** one saved global choice for all blessings, explicitly agreed by the owner on November 13. Do not reopen per-blessing scope.

**Unverified:** real persistence/rejoin behavior, next-round application timing, all 17 ability combinations, accessories/body proportions, morph attachments and mobile controls. Do not present a setting implementation as repaired avatar artwork.

## 5.3 Index previews

**Sources:** `StarterGui/IndexGUI/IndexView`, `ServerScriptService/SOPItemIconLib`.

**Candidate:** server mirror of actual Tool visuals, render-time refetch, preloading/retry/fallback, and camera fit. Offline fit coverage recorded 198 cases.

**Need:** native permissions and actual mesh/texture rendering, not only camera math. Test missing assets, initial slow load, reopen after load, respawn, narrow/wide aspect ratios and repeated selection. If a fallback is shown, make it intentional and useful rather than a blank panel. Do not confuse Index with the Blessings selection menu.

## 5.4 Items / Inventory

**Sources:** `StarterGui/InventoryGUI/ItemsView` and `DarkSkin`; actual Tools and icon source.

**Need:** item names, preview silhouettes, uses and descriptions legible without excessive framing. Verify long names, collection scrolling, empty/full states, 3D preview alignment and current roster definition. Match the real ItemId rather than a display-name guess. Dark styling does not establish correct inventory data or icon fetching.

## 5.5 Battle Pass

**Sources:** active `StarterPlayerScripts/PassTrackView`, `StarterGui/BattlePassUI/DarkSkin` and actual reward authority.

**Candidate:** active view restructured to reduce crowding; portrait/desktop source-layout fixtures inspected. This is not proof native automatic text sizing and actual assets fit.

**Need:** clear current progress, tier state, reward identity, free/premium distinctions if present, claim/unavailable/claimed states, scrolling and readable buttons. Test long reward names and small phones. Earlier reward-diversity requests are history, not permission for another economy change. Read the current server configuration and owner decision before touching rewards or duplicate conversion.

## 5.6 Daily Spin and world wheel

**Source:** `StarterPlayerScripts/DailySpinClient` plus its live reward authority and world presentation.

**History:** owner complained about crowded icons/text, similar colors, visible black dividers, white icon backgrounds, outer rim color and weak polish. Old requests also discussed XP, spins and prize quality. These need reconciliation with the actual selected configuration, not silent reapplication of every old number.

**Candidate:** reworked active layout and close/reopen lock handling. Source fixtures do not establish native spin motion, platform receipts, or world-wheel alignment.

**Need:** correct label/prize mapping, one clear pointer/result, readable segment hierarchy, real cooldown/free/paid states, close/reopen during animation, repeated taps and interruption. Do not alter probabilities, prices, grants or payment logic under a presentation pass.

## 5.7 Invite / Group rewards

**Sources:** `StarterGui/BrainrotUI/RewardsViewNov12`, its `DarkSkin`, platform prompt integration and server reward checks.

**Candidate:** rebuilt presentation while preserving prompt/reward behavior.

**Need:** unique intentional imagery, clear steps and eligibility, honest success/error/canceled states, claimed/locked state, prompt unavailable behavior and no false promises about rewards. Native platform prompts and receipts were not tested. New custom image production is not new asset-upload approval.

## 5.8 Daily Rewards

**Sources:** `StarterGui/DailyRewardsGUI/DailyView` and `DarkSkin`.

**Need:** day progression, availability/claimed state, honest timer and actual reward data, not just dark rectangles. Check first join, returning join, missing data, multiple panel triggers and small text. The old existence of two daily panels was once an owner decision; do not remove one without reconciling current intent.

## 5.9 Round status and closing warnings

**Sources:** `RoundUISkin`, delayed `SOPRoundPlates`, `SOPRoundStartV2Client`, relevant HUD/layout helpers and `ClosingPillarsClient`.

**Candidate:** both initial and late round-theme owners were corrected in the offline candidate after a source-order conflict was reproduced. Fixing only the first owner had allowed later white surfaces to return.

**Need:** alive/time/status hierarchy that leaves gameplay visible. Warnings must be readable without giant persistent PILLARS CLOSING text dominating the top. Test lobby-to-countdown-to-GO-to-fight, late joining, repeated eliminations, water rise, moving pillars and menu transitions. Do not change round timing/collapse logic in a GUI pass.

## 5.10 Results / placement / podium

**Sources:** `RoundPodium`, `WinScreenV2`, `RoundResults`, old `RoundUI` WinnerModal ownership.

**Candidate:** podium as primary final screen, early-end fallback and duplicate-shown guard. Offline cases recorded five podium, seven fallback and nine RoundResults order cases. That is not all scripts running together in Roblox.

**Need:** one coherent final result, correct placement, top three where appropriate, observer/draw/early end/no winner cases, late join and next-round transition. No duplicate rewards, contradictory rank, stacked overlays or trapped input. Historical late-join '#12 of 12' behavior is a lead to retest, not a fresh observed current bug.

## 5.11 Hotbar / next item / item usage overlays

**Sources:** `StarterCharacterScripts/BackpackUI`, `SOPControlsSkin`, `ItemsV2Client`, `CenterPopupV2`.

**Candidate:** color-only dark slot/toggle/NEXT ITEM surfaces, light keys/timer, equipped/hover fills and small runtime overlay changes. Actual constructor fixtures were inspected; native icon/device behavior was not proven. An inactive ammo-bar path was left unchanged.

**Need:** clear equipped item and uses, correct final-use removal, six-item bag overflow behavior, controller focus, touch spacing away from movement/jump, no repeated 'used up' spam and no stale tool icon after respawn. Check all item cooldown/use models, including Shield's meter rather than treating zero uses as an empty consumable.

## 5.12 Hot Potato HUD and blessing action controls

**Sources:** `HotPotatoHUD` and the actual ability UI/action ownership.

**Candidate:** three sidecard color changes only. Tiny default TextScaled behavior at narrow widths was not claimed repaired.

**Need:** readable heat/timer/state and actionable controls during movement, without covering item actions. Test narrow screens, ability/item overlap, gamepad/touch and normal-avatar mode. Preserve ability behavior and do not assume the black system controls in a screenshot belong to SOP.

## 5.13 Loading screen

**Sources:** active `ReplicatedFirst/SOPLoadingScreenNov12` and the older `SOPLoadingScreen` path. Determine active ownership before editing.

**Need:** cinematic and creative first impression tied to SOP, not a long unskippable film or fake loading progress. Test slow/failed assets, first/repeat joins, camera/audio cleanup, transition to lobby/round and small screens. A still mock cannot prove smooth native loading. Original 3D content should follow the same quality and upload boundaries as other art.

## 5.14 Tutorial / How To Play / starter selection

**Sources:** `SOPTutorialClient`, `HowToPlayView`, `StarterPickClient`, shared layouts.

**Need:** teach the first useful decision, not a wall of controls. Explain item timing, movement, surviving and blessing action clearly. Test skip/back/close, late data, respawn, first versus repeat player, controller focus and collision with countdown. The first round should not start under three overlapping panels.

## 5.15 Spectate

**Sources:** `SpectateSkinV2` and actual target-selection/camera code.

**Need:** clear current target, previous/next/exit actions, empty target list and eliminated-target fallback. Test a target dying, round reset, respawn and opening another menu. Spectate must release camera/input ownership cleanly. Dark presentation alone is not camera correctness.

## 5.16 Profile / player card

**Source:** `StarterGui/PlayerCard/PlayerCardUi_DarkTech.client.lua` and data authority.

**Need:** long usernames, missing/late data, truthful stats and clean close/focus behavior. No invented data and no runtime script rewrites solely to make a screenshot look populated.

## 5.17 Quests

**Sources:** `QuestsGUI/QuestsView`, `DarkSkin`, actual progression and claim server paths.

**Need:** current progress, completed/claimable/claimed distinctions, long labels, scroll behavior and safe repeated taps. A UI pass must not duplicate claims or change rewards. Test rejoin and end-of-round updates without assuming a source fixture covers persistence.

## 5.18 Leaderboards and lobby framing

**Source:** `SOPLeaderboard` plus the actual world board objects.

**History:** owner wanted the leaderboard retained and improved while removing unwanted Survive On Pillars framing behind it.

**Need:** native world readability, correct data, loading/error/empty states and distance/camera scale. Do not delete the leaderboard while removing decoration. Verify exactly which world objects are the unwanted framing before future mutation.

## 5.19 Roll, potions and adjacent overlays

The owner has repeatedly separated protected odds/reveal behavior from presentation. Recent midnight candidate work includes Roll skin/view paths, but that does not permit odds, pity, purchase, data or reveal rewrites. Potions/reward displays should match actual quantities and status. Check shared-style effects so a change elsewhere cannot silently recolor or recenter the protected presentation. Any new change must name the specific surface and preserve the current protected behavior.

## GUI acceptance matrix

For every screen above, record portrait phone, phone landscape, tablet, desktop, ultrawide and console/controller as **tested**, **failed**, or **not tested**. Do not fill the matrix with presumed passes. Open screens, transitions, long names, empty states, slow assets, resize/rotation, stacked notifications, menu conflicts and return-to-game behavior matter as much as the default view.

# 6. All 17 blessing avatars

The retained roster contains Tank, Keyboard Warrior, Kangaroo, Sloth, Swimmer, Infinity, Phantom, Necromancer, Seraph, Hot Potato, Berserker, Flash, Judas, Chronos, Web Shooter, Phoenix, and Builderman. Presence is not proof each mesh is sound or every ability works in normal-avatar mode.

## Repair ledger

| Blessing | Retained artwork state | Required next evidence |
|---|---|---|
| Keyboard Warrior | Several partial repair iterations; c74 retained at the overnight checkpoint, later c76b also partial. Backing/cover-up approach rejected. Tiny pinhole/under-hair approximation and shading concerns remained. Not integrated as an accepted repair. | True source mesh/UV diagnosis; front/back/sides, close-ups and normal animation. Do not cover a hole with unrelated backing and call it fixed. |
| Flash | Offline c1 targeted fragment cleanup. Underside was reclassified as expected sleeve opening, not automatically a hole to fill. | Preserve intended opening; prove no missing intended surface, new clipping, changed silhouette or broken rig in native motion. |
| Chronos | Unresolved and untouched in the retained artwork handoff. No safe isolated waist fill found. Authored panel/hourglass openings must be preserved. | Isolate actual defect from intentional gaps and shadows; no blind cap/fill, no simplification of the hourglass or identity. |
| Builderman | Offline c5 rear trouser-top lip correction; original preserved, vertex adjustment without new/deleted faces or UV changes. Recess shadows and corner irregularity remained. | Front/back/side and animated native inspection; compare original to repaired mesh, preserve brick/garment structure and attachments. |
| Tank | Roster present; no accepted new all-angle repair established by this handoff. | Full inspection and ability/morph compatibility, including normal-avatar mode. |
| Kangaroo | Roster present; setting compatibility source touched, not a new art repair. | Tail/joey/limb attachments through locomotion and ability, normal-body ability behavior. |
| Sloth | Roster present; no accepted new art repair established. | Full-angle surface and shoe/limb attachment checks, native ability motion. |
| Swimmer | Roster present, including surfboard component. | Preserve existing identity; test board/limb motion and normal-avatar path. Do not turn previously accepted quirks into a redesign without a new request. |
| Infinity | Roster present with separate neon components. | Verify glow layer alignment, no missing limbs/surfaces, performance/readability and normal-body ability. |
| Phantom | Roster present with torso-piece components. | Distinguish authored layered parts from accidental gaps; inspect moving joints and native materials. |
| Necromancer | Roster present with separate leg/torso-piece components. | Layered garment seams, silhouette, UVs, motion, ability and normal-avatar compatibility. |
| Seraph | Original motion/VFX specifically liked by owner. | Preserve that motion and identity; test changes do not diminish them, inspect all sides and transitions. |
| Hot Potato | Roster present; small HUD color work separate from artwork. | Surface/limb inspection and native action/HUD interaction. |
| Berserker | Roster present; setting compatibility source touched. | Rage/action behavior with both body modes; art/motion continuity and no attachment leakage. |
| Judas | Roster present; no accepted new art repair established. | Full-angle native and ability inspection; no inferred new art changes. |
| Web Shooter | Roster present; setting compatibility source touched. | Web origin/attachment, locomotion/action cleanup and normal-body mode. |
| Phoenix | Roster present; setting compatibility source touched. | Transformation/action, effect attachment, music/audio and normal-body mode. Historical missing cutscene music is a lead, not newly confirmed. |

## Required repair process

Show repair pictures as work proceeds, before integration. Inspect front, back, left, right, three-quarter, underside where relevant, and the moving joint in a short clip. Compare the same lighting/camera against the untouched original. Preserve source geometry and UVs, rig structure and authored openings. A dark patch may be shading, texture, a disconnected face, inverted normal, intentional opening, or an unrelated overlap; diagnose it before editing.

An offline repair render is not permission to upload a new mesh. Positive feedback on one angle is not approval of all geometry, rigging, or integration. Native mesh permissions, import scale, texture, animation deformation and gameplay lighting remain separate checks.

# 7. References and study register

## What the owner actually wanted from references

The owner wanted every provided video studied for timing, shape, layering, motion, impact and sound, then translated into original SOP work. The references are not decorative links to append after coding. An inaccessible source must be marked inaccessible, and unheard audio cannot be claimed analyzed. This handoff preserves the original links; it does **not** claim fresh access or full viewing of all TikToks.

## User-supplied TikTok register, November 12

The following links were supplied in order. Current availability, full content and audio were not reverified for this documentation task. Except for the two explicit adjacent comments, no creator or lesson is invented from the URL.

1. https://www.tiktok.com/t/ZPLnvAx5Y/ - No per-link attribution or lesson verified in this handoff. Study status: link preserved; fresh video/audio review not established.

2. https://www.tiktok.com/t/ZPLnvAbyh/ - No per-link attribution or lesson verified in this handoff. Study status: link preserved; fresh video/audio review not established.

3. https://www.tiktok.com/t/ZPLnvBH6e/ - Owner specifically praised bbstudios animation, especially VFX. Study status: link preserved; fresh video/audio review not established.

4. https://www.tiktok.com/t/ZPLnv5VXq/ - No per-link attribution or lesson verified in this handoff. Study status: link preserved; fresh video/audio review not established.

5. https://www.tiktok.com/t/ZPLnvE36N/ - No per-link attribution or lesson verified in this handoff. Study status: link preserved; fresh video/audio review not established.

6. https://www.tiktok.com/t/ZPLncdfA3/ - No per-link attribution or lesson verified in this handoff. Study status: link preserved; fresh video/audio review not established.

7. https://www.tiktok.com/t/ZPLnvnYvH/ - No per-link attribution or lesson verified in this handoff. Study status: link preserved; fresh video/audio review not established.

8. https://www.tiktok.com/t/ZPLnv4ARx/ - No per-link attribution or lesson verified in this handoff. Study status: link preserved; fresh video/audio review not established.

9. https://www.tiktok.com/t/ZPLnvE7SG/ - No per-link attribution or lesson verified in this handoff. Study status: link preserved; fresh video/audio review not established.

10. https://www.tiktok.com/t/ZPLnvGpkh/ - No per-link attribution or lesson verified in this handoff. Study status: link preserved; fresh video/audio review not established.

11. https://www.tiktok.com/t/ZPLnvWcrm/ - No per-link attribution or lesson verified in this handoff. Study status: link preserved; fresh video/audio review not established.

12. https://www.tiktok.com/t/ZPLnvVkAg/ - No per-link attribution or lesson verified in this handoff. Study status: link preserved; fresh video/audio review not established.

13. https://www.tiktok.com/t/ZPLnvtKmX/ - No per-link attribution or lesson verified in this handoff. Study status: link preserved; fresh video/audio review not established.

14. https://www.tiktok.com/t/ZPLnvba6R/ - Owner specifically praised EgorV advice and asked that it be heard. Study status: link preserved; fresh video/audio review not established.

15. https://www.tiktok.com/t/ZPLnvqgqg/ - No per-link attribution or lesson verified in this handoff. Study status: link preserved; fresh video/audio review not established.

16. https://www.tiktok.com/t/ZPLnvgY1c/ - No per-link attribution or lesson verified in this handoff. Study status: link preserved; fresh video/audio review not established.

17. https://www.tiktok.com/t/ZPLnvT9N8/ - No per-link attribution or lesson verified in this handoff. Study status: link preserved; fresh video/audio review not established.

18. https://www.tiktok.com/t/ZPLnvs3TR/ - No per-link attribution or lesson verified in this handoff. Study status: link preserved; fresh video/audio review not established.

19. https://www.tiktok.com/t/ZPLnvCXvc/ - No per-link attribution or lesson verified in this handoff. Study status: link preserved; fresh video/audio review not established.

20. https://www.tiktok.com/t/ZPLnc1EEE/ - No per-link attribution or lesson verified in this handoff. Study status: link preserved; fresh video/audio review not established.

21. https://www.tiktok.com/t/ZPLnc1sUY/ - No per-link attribution or lesson verified in this handoff. Study status: link preserved; fresh video/audio review not established.

## Blender repository supplied November 14

https://github.com/kevinbadi/blender-skills

This is the exact repository the owner provided as a production resource. Listing it here does not mean its scripts were installed, audited, executed, or that every feature was used. Before future use, inspect the relevant material and licenses, distinguish general technique from downloadable art, and keep the final Roblox import constraints in view. Do not run unknown code just because a source is relevant.

## Direct video supplied November 14

A retained 24.333-second, 1280x720 reference clip was sampled across its sequence. The reviewed visual lesson was a layered poster/physical-wrapper/card-turn presentation with motion and reveal, rather than a flat list of tilted GUI rectangles. The menu context matters too: a satisfying selected piece still needs a usable visible collection roster.

The original clip is a private attachment, not a stable public source URL. It is not copied into this PR, and this handoff does not grant rights to redistribute its assets. Ask the owner to provide the clip to a selected next developer if they want it shared. The existing samples did not establish a new full audio analysis.

## Other inspiration named by the owner

- BedWars kit-menu presentation and aiming/crosshair examples: study readable 3D selection, clear targeting and actual drop/arc communication, without copying the interface or assets.
- Brawl Stars: cited as general item/aiming/feedback inspiration, not a license to clone.
- Overwatch Reinhardt: barrier feel/function inspiration for the OG Shield; SOP still needs original shape, textures, sounds and motion.
- Fortnite rockets/fishing rod, R6 Nitro Cell, Minecraft Ender Pearl: core mechanic inspiration. An unclear 'battle rockets' reference should be verified rather than translated into an assumed exact item.

These are owner-named inspirations, not current public factual descriptions of those products. No claims about their current mechanics, policies, availability, or licenses are made here.

## Resource library already in GitHub

PR 4 contains `free_models_for_tab/` and `knowledge_for_tab/` resource work on its own unmerged branch. It is a library lead, not blanket permission to import everything or proof every asset is free for this game's use. Recheck provenance and rights before any proposed asset use, and keep upload/spend approval separate.

## Study worksheet for a future authorized session

For each accessible reference, record source, viewed section, audio heard/not heard, anticipation duration, contact frame, recovery, shape layering, camera, sound relationship, gameplay readability, what SOP should learn, and what must not be copied. Mark failed access precisely. Finish this study before claiming that a visual implementation follows the reference. Keep useful work moving where a blocked link is not load-bearing.

# 8. Approaches tried, rejected, or parked

| Approach | What it established | Why it is not the finished answer |
|---|---|---|
| Older item-revamp trials | Preserved experiments, source patches and design alternatives in PR 3. | Old baseline; not merged/current/native-approved just because a candidate exists. |
| Universal centering / broad GUI offsets | Layout code could move panels. | It can collide with other owners and protected screens. Whole-screen state/ownership must be solved, not only a center coordinate. |
| Dark non-Shop theme candidate | Large source-selected surface coverage and some concrete order conflicts corrected. | No exhaustive native runtime census; dark colors do not solve UX, data or text fitting. |
| BP / Spin / Invite restructure | Active source views and fixture layouts changed. | Platform prompts, receipts, assets, animation and real-device behavior unproven. |
| Results consolidation | Several offline ordering/race cases covered. | Not a full native all-controller simultaneous round test. |
| Index camera/mirror fixes | Actual Tool visual mirror, retry/fallback and fit logic exercised. | Native permissions/rendering may still fail; 198 math cases are not 198 successful Roblox asset renders. |
| Three Boomerang sidearm animation drafts | Motion alternatives were explored. | Rejected as weaker; stronger existing animation retained. Do not revive them as new finished content. |
| Boomerang flight visual reuse | Flight can use the held authored visual rather than six primitives. | Grip, axis, travel, audio and native hits still need proof; this is not a full new model/animation set. |
| Original Pearl model and Boomerang topology/audio concepts | Offline art/audio possibilities retained. | Not integrated, not new-upload approved, not native-fit accepted. |
| Blessings focus/showcase and cohesive collection | Several selected-card and roster arrangements explored. | Fullscreen, hidden roster, clutter and unsatisfying appearance were rejected. Later 'better' feedback did not mean final acceptance. |
| Poster bust/source/full-rig experiments | Tested whether source art could support richer reference presentation. | Stress-check visuals failed the quality bar. Parked, not a platform for unsolicited variants. |
| Avatar backing/patch approaches | Some holes/shadows could be obscured from selected views. | Owner wanted true repair; cover-ups, changed identity and one-angle claims do not pass. |
| 57-source lifecycle successor | Board rider/lifecycle and blower cue cleanup source work retained. | Not native-verified, owner-approved or published by this handoff. |
| Leaf Blower controlled-clock study | Reproducible source-level clock mismatch lead. | Proposed repair declined; no implementation authority now. |
| Alternative native-client/emulator setup attempts | Explored a testing route. | Did not establish a reliable supported native workflow. Do not rerun installs indefinitely or claim mock physics is native. |

## Do not confuse effort with outcome

Repeated source tests, compile counts, candidate numbers and polished mock screenshots do not answer whether the owner likes the result or whether it plays well in Roblox. Preserve failed attempts to avoid repeating them, but do not make the next developer read raw logs to learn the decision. A short grounded explanation, exact candidate fingerprint and clear stop-state are more useful.

# 9. Candidate provenance and source map

## Fingerprints

These identify retained artifacts. The files themselves are not uploaded in this documentation PR. A next developer who needs them should receive the chosen artifact through a separately authorized transfer rather than assuming GitHub contains it.

| Artifact | SHA-256 | Meaning |
|---|---|---|
| 54-source overnight candidate | `bf3d073a71ede3fa3634ccb34cdb0c63217f0e7a5516431004b7e1f0e08a7e75` | Retained partial GUI/settings/item-effect candidate. Native verification incomplete. |
| 57-source lifecycle successor | `68a70f3e298fcc277e6d884d6a47e7bbf8ff3109e73882b70f93e5db8c9b5384` | Three additional client-source changes over the retained candidate; no native visual proof. |
| Untouched pre-video-pass v1153-labelled snapshot | `6d996d7cd3d84498983c7e97bf86861484336dde9fbf1e19c01efd3957b42484` | Dated preserved baseline, not a current-live guarantee. |
| Older separate focus candidate | `fbf0f7b23abf8d0c8029d1ad4ba99faa9424575328642ba9d22cf9f348fc58a9` | Earlier Blessings focus/showcase direction; not the latest or accepted final. |
| Rejected cohesive BlessingsView source | `9fc245fe01c16faea53f70bfcc03c5cc8dd656ccf9d696d5f2c6fa8f43d67742` | Specific later rejected UI source. |
| Visible-roster rollback BlessingsView | `a6dc06b026f03eaa40cb9e0dd7e16dec655894723a95b51b64b0745553de741f` | Preserved comparison/rollback source, not a new final approval. |

The 57-source validation recorded three changed sources relative to its reviewed predecessor, source readback, unchanged Shop, and an exact inverse restoration check. It also explicitly recorded no asset upload/publication and no native visual verification. A recorded validation claim applies to that artifact and stage; it is not a permanent statement about current live Roblox state.

## 54-source overnight candidate changed-path map

These are Roblox hierarchy paths, not claims that the same path exists under the current GitHub export with the same contents. Resolve against the chosen actual baseline before editing.

- `ReplicatedFirst/SOPLoadingScreenNov12`

- `ReplicatedStorage/SOPMidnight`

- `StarterPlayer/StarterPlayerScripts/SOPMidnightClient`

- `ReplicatedStorage/SOPMidnightKit`

- `ReplicatedStorage/SOPMidnightSkin`

- `ServerScriptService/BerserkerRageServer`

- `ServerScriptService/KangarooServer`

- `ServerScriptService/KitManager`

- `ServerScriptService/PhoenixServer`

- `ServerScriptService/SOPItemIconLib`

- `ServerScriptService/SOPSettingsServer`

- `ServerScriptService/WebShooterServer`

- `StarterGui/BattlePassUI/DarkSkin`

- `StarterGui/BlessingsGUI/BlessingsView`

- `StarterGui/BlessingsGUI/DarkSkin`

- `StarterGui/BrainrotUI/DarkSkin`

- `StarterGui/BrainrotUI/RewardsViewNov12`

- `StarterGui/DailyRewardsGUI/DailyView`

- `StarterGui/DailyRewardsGUI/DarkSkin`

- `StarterGui/HUD/HudSkin`

- `StarterGui/HowToPlayGUI/HowToPlayView`

- `StarterGui/IndexGUI/DarkSkin`

- `StarterGui/IndexGUI/IndexView`

- `StarterGui/InventoryGUI/DarkSkin`

- `StarterGui/InventoryGUI/ItemsView`

- `StarterGui/PlayerCard/PlayerCardUi_DarkTech.client.lua`

- `StarterGui/QuestsGUI/DarkSkin`

- `StarterGui/QuestsGUI/QuestsView`

- `StarterGui/RollUI/DarkSkin`

- `StarterGui/RollUI/RollView`

- `StarterGui/SettingsGUI/SettingsView`

- `StarterGui/SpectateGUI/SpectateSkinV2`

- `StarterPlayer/StarterPlayerScripts/DailySpinClient`

- `StarterPlayer/StarterPlayerScripts/PassTrackView`

- `StarterPlayer/StarterPlayerScripts/RoundPodium`

- `StarterPlayer/StarterPlayerScripts/RoundResults`

- `StarterPlayer/StarterPlayerScripts/RoundUISkin`

- `StarterPlayer/StarterPlayerScripts/SOPLeaderboard`

- `StarterPlayer/StarterPlayerScripts/SOPRoundStartV2Client`

- `StarterPlayer/StarterPlayerScripts/SOPTutorialClient`

- `StarterPlayer/StarterPlayerScripts/StarterPickClient`

- `StarterPlayer/StarterPlayerScripts/WinScreenV2`

- `ReplicatedStorage/ItemSystem/ItemAnims`

- `StarterPlayer/StarterPlayerScripts/AnimsNov11Client`

- `ReplicatedStorage/ItemSystem/ItemFXNov12`

- `StarterPlayer/StarterPlayerScripts/PillarItemsB1Client`

- `ReplicatedStorage/ItemSystem/SOPPearlBlink`

- `StarterPlayer/StarterPlayerScripts/PillarItemsNov12Client`

- `StarterPlayer/StarterCharacterScripts/BackpackUI`

- `StarterPlayer/StarterPlayerScripts/SOPRoundPlates`

- `StarterPlayer/StarterPlayerScripts/HotPotatoHUD`

- `StarterPlayer/StarterPlayerScripts/SOPControlsSkin`

- `StarterPlayer/StarterPlayerScripts/ItemsV2Client`

- `StarterPlayer/StarterPlayerScripts/CenterPopupV2`

## Candidate boundaries

The 54-source record explicitly separates GUI work, Index mirror/load/fit work, default-on avatar setting, limited existing-mesh effects, FX cleanup, descriptor cleanup and rejected/unintegrated artistic proposals. No repaired mesh set or broad original motion/audio overhaul was completed. Shop exactness was checked for that candidate; every future integration must recheck it against its own new baseline.

The retained 57-source work should not be pasted over later files. Read exact source diffs, map every change to a requirement, preserve unrelated newer edits, and prove rollback against the newly selected baseline. If a candidate cannot be recovered by fingerprint, mark it missing rather than rebuilding a look-alike and calling it the same artifact.

# 10. Native acceptance and recovery plan

**This is a proposed plan for approval, not permission to resume execution.**

## Phase A: stabilize the handover before coding

1. Owner chooses whether to resume with a specific developer/tool. Verify its actual capabilities, privacy/access needs and testing route. No assumed Sundae setup, invitation, account change or paid plan.
2. Pick the exact newest game baseline, download an untouched whole-place backup and record its version/time/hash. Compare with main v1109 export and retained candidates; do not overwrite newer work.
3. Define what 'active item' means and count actual Tools/definitions/shelved assets separately. Recover Tab's actual keep-list if possible; do not let that unresolved historical list block clear current inspection.
4. Select one representative item and one current core-loop playtest. Avoid another multi-system overnight promise before showing a convincing end-to-end result.
5. Write the review boundary: exact files/assets, no uploads/spend/public release/merge without the appropriate approval, protected systems, rollback and what native proof is available.

## Phase B: diagnose the core loop, not only the menus

Record a fresh-player path through join, loading, lobby, first blessing understanding, first item, first opponent interaction, elimination, results and next round. Measure actual observed timings instead of assuming the design values match the experience. Ask: does the player know what to do, see why they lost, get a meaningful decision soon enough, and want the next round?

Run at least one full round rather than a string of equip tests. Note downtime, unreadable warnings, tool clutter, aim frustration, moving-pillar edge problems, unexplained protection, repeated overlays and weak recovery. Classify failures by severity and reproduce them. Keep round/economy tuning as a separate owner decision; do not change balance merely to make a clip feel faster.

## Phase C: prove one item-quality slice

Use the shared action sequence from section 3 and the selected item's row in section 4. Capture before/after at the same normal gameplay distance, camera and lighting. Include owner view and opponent view where possible. The slice passes only if grip, body pose, release, object motion, confirmed hit/miss, effect, sound and recovery agree.

If the new art is worse than the current asset, keep the current asset and report the failed proposal. Do not silently lower the quality bar to finish a checklist. New sound, animation or mesh uploads remain a separate decision.

## Phase D: repeatable interruption/interaction matrix

For each affected item or ability, test:

- idle, walking, jumping and aiming in all relevant directions;
- valid hit, miss, obstruction, shield/protected target, high damage %, multiple targets and bots;
- equip, rapid re-equip, last use, inventory full, destruction, death, respawn, round end and next round;
- time freeze/stop, stun or relevant movement control, swap, pull, knockback and moving/collapsing pillars;
- both blessing body and normal Roblox body where affected;
- low-detail graphics and multiple simultaneous users;
- mouse/keyboard, touch and controller, explicitly marking unavailable routes.

For Leaf Blower specifically, any future owner-selected test should compare effective active gameplay time and visible/audio pressure through stop/resume, then test unequip, death, tool destruction and round end. Do not resume that work merely because the acceptance case is documented here.

For Hover Board, prove rider lifecycle, local/remote rider visibility, delayed character availability, jump-off/hit removal, timed expiry and no lingering forces. A source dispatch check is not evidence of native physics.

## Phase E: GUI proof after ownership is clear

Open each screen under the actual live controllers. Capture lobby, fight and open-menu states. Check safe areas and platform-owned controls before changing offsets. Reproduce late-skin conflicts rather than letting two scripts fight. Test results ordering with real round transitions, not just helper calls.

Record a compact matrix of device/input, actual scene, pass/fail, screenshot/clip and remaining limitation. Do not promise every physical device was tested from a desktop viewport simulation.

## Phase F: regression and review

Before any separately approved integration, compare protected subtrees and systems against the fresh baseline, compile/read back changed source, verify asset permissions, and run native regression. A visual change must have visual proof. Show the owner the actual finished candidate with known gaps and a rollback route. Publication, merge, public availability and ads are separate acts, not automatic final steps.

# 11. Release decision, open questions, and handover

## Release is a decision, not a rescue promise

The owner has invested months and wants progress rather than another vague delay or an assumed December launch. At the same time, the owner explicitly identifies items and core gameplay as the biggest unsolved problems. The handoff should not promise that a fresh bot, a new GUI, or a small ad budget fixes retention.

A useful next decision is narrower: after one honest full-round test and one convincing item slice, choose a small list of release blockers versus post-release polish. Base that list on observed play, not anxiety, effort spent or a claimed guaranteed player count. A rough release plus approximately $20 ads was floated, not approved. No spending or launch date is established by this document.

## Proposed release-gate checklist

- Can a new player join, understand the first action, complete a round and reach the next round without broken state?
- Are the chosen active items readable, functional and reasonably consistent with the advertised mechanics?
- Are known high-impact physics/state issues either fixed with proof or explicitly accepted by the owner?
- Do menus, loading, results and hotbar leave the fight readable on the actual target phone?
- Are reward/payment/data systems unchanged or separately approved and verified, with no duplicate grants or corrupted states?
- Are required platform setup/release configuration items checked in the actual account, not assumed from an old checklist?
- Is there a rollback, a stable build identifier and a realistic ability to respond after release?

Do not check any of these boxes from this documentation task alone.

## Open questions, kept small

1. Which exact current build and developer/testing route should be used when the owner chooses to resume? Sundae's capabilities and access are not yet established.
2. Can Tab's actual earlier KEEP list be recovered from its conversation or export? The explicitly named Nov 12 Banana/Bubble/Trampoline brief is recoverable; the earlier numbered exchange remains separate.
3. Which one item should be the first quality slice, excluding the currently declined Leaf Blower proposal unless the owner changes that decision?
4. What selected Blessings presentation should be reviewed next, if any, given rejected fullscreen/hidden-roster/cluttered variants and the parked poster experiment?

These are decision points for a future resumption, not a request that the owner audit this entire document now.

## Minimum handover to a chosen next developer

Give the developer the reviewed project handoff, chosen baseline and permitted artifact, accessible reference media, exact scope and protections, native test route, one target outcome, and the latest accepted/rejected comparisons. Do not hand over private personal context by default. Do not share account credentials, raw conversation exports, private identifiers, or unrelated files. Any invited developer should receive only the repository/artifacts the owner selects.

# 12. Evidence notes and limits

This document is an authored synthesis of the owner's project messages and supplied references, the retained candidate's actual definitions/source manifests and validation records, retained artwork handoffs, and a live read of the private GitHub repository/PR state on November 14. It is not a transcript dump, a copy of internal records, or an instruction file for another assistant.

Historical instructions are reported as decisions at the time, not perpetual authority. Newer specific feedback and the current pause govern the stop-state. The original reference URLs are preserved exactly; current video availability and full audio study are not claimed. The source-derived values are candidate facts, not proof the latest live server behaves that way.

No current live-game read, gameplay edit, new asset upload, payment, invitation, repo visibility change, merge or public release is performed by this handoff. Personal/life context remains outside this repository pending private review. The next developer should be able to find the actual state, avoid repeated failures, and identify the next narrow proof without asking the owner to reconstruct months of work again.
