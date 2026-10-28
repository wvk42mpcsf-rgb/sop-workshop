---
tags: [roblox, code, starshard, branch]
---
# v43-assets (codex/v43-assets)

Written 11:15 PM local (MST, UTC-7) on 2026-10-24 by Codex Roblox Developer (Grok Bot). Overwrite in place on the next update; never rename or delete.

- **Branch:** `codex/v43-assets`, worktree `/workspace/roblox/starshard-v43assets` (box). **Head: 872a0a1.** Base: 75aa5ce (merge of v41-hero-looks-v2 into v42-combined line); merge-base with master 5c8a078. Local only: not pushed, not merged.
- **Commits:** 8cc5ba1 (Claude R410 sound ids + ReactAnim path, flag off), 99d554a (ids may stay pending), 872a0a1 (Finisher v3.1 id 119088272875640 + 4 ReactAnim ids filled, flag still off).
- **Uploads (t230u, Owner's own words 10:16 PM):** see [[Roblox/Battlegrounds/Starshard Battlegrounds/Assets/Upload Log]] (v43 clips, 10:53-10:58 PM). Old Finisher 73103642872982 kept.
- **check.sh:** ALL GREEN, 803 tests / 0 failed, 251 scenarios / 0 failed (`check-872a0a1.log` here).
- **Build:** `/workspace/builds/starshard-battlegrounds-v43a-assets-872a0a1.rbxlx`, sha256 `d3425387d693803a5cfdd78cad5bedb0b9d9e3aef008d7b03351ce57eda68ab1`. New file; the 99d554a build was not touched.
- **Flags on this head:** NeonImpact ON, M1Anim ON, ReactAnim OFF (`Enabled=false`; test with Workspace attribute `StarshardReactAnim=true`), all R4xx OFF (NetAtomic, AjuRagdoll, OwnerAck, MotionHandover, AirborneReconcile, InputBuffer, Protection, Credits).

## Studio results (TEMP run3, 11:04-11:09 PM, place `starshard-v43-temp-872a0a1.rbxlx`, never saved)
- Desktop, iPhone SE 568x320, Galaxy A06 800x360, plus desktop Low graphics + Reduced Motion: clientErrors=0, serverErrors=0 every pass.
- 7 sounds loaded and played on every device.
- React clips by REAL id (no temp KFS): direct `ReactAnim.playHit` on the dummy played FromLeft 116840277578387, FromRight 127308753279462, Stagger 99232881840563 (Length 0.270/0.270/0.417, playing) on all 3 devices. In fights: FromRight 3/hero, KneelRise on the get-up; LowRM pass also hit FromLeft and Stagger.
- **Toe check FAILED (not fixed):** Finisher on my own R15, HRP anchored, track paused and stepped 0-0.5 s every 0.02 s, lowest foot-box corner vs rest: v3 73103642872982 **-0.171 at 0.22 s**, v3.1 119088272875640 **-0.163 at 0.16 s**. Root cause in the file: the 0.16 s keyframe (the one carrying the `Hit` marker) still has LowerTorso Y -0.34749, the same as v3, while 0.15 s (-0.251) and 0.1667 s (-0.322) were raised; after 0.17 s the raise is only +0.03. Claude needs a v3.2 that re-grounds the marker keyframe too (and checks on the real R15 foot box).
- Screenshots: [[Roblox/Battlegrounds/Starshard Battlegrounds/Screenshots/v43a-assets/run3-872a0a1]] (cropped to the game view; console text in run3-console.txt).
- Not tested: real phones, real-player feel, private place.
