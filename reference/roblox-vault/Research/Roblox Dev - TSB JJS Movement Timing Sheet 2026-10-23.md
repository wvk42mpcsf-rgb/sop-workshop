---
tags: [roblox, starshard-battlegrounds, combat-feel, movement, research, timing]
type: research
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Roblox Dev]]"
author: "[[Agents/Roblox Dev]]"
status: done
confidence: low-medium
confidence_reason: "A few values are frame-counted from public 60 fps tutorial videos (±2 frames, no visible hitboxes, camera follows the player). Everything else is from fan wikis or is a marked estimate. Nothing is made up; unmeasured cells say so."
for: "[[Agents/Codex Roblox Developer]], Lead Dev, Owner"
---

# Roblox Dev - TSB / JJS Movement Timing Sheet 2026-10-23

**What this is:** the timing sheet asked for in [[Prompts/Roblox/Starshard Battlegrounds Movement Feel Prompt 2026-10-23]], Part 1 and Part 2. It **adds to**, and doesn't repeat, [[Roblox/Battlegrounds/Starshard Battlegrounds/Animations/Battlegrounds Animation Timing Breakdown - Roblox Dev 2026-10-22]], which has the wiki and Reddit numbers for M1 startup, dash distances and wake immunity. That note did no video counting. This one does some.

The **Starshard target** column is what branch `roblox-dev/movement-feel` puts in `src/shared/Data/MovementConfig.luau`. It sits behind a flag that is **OFF** by default.

## How I measured
- **Tools:** I downloaded the videos with `yt-dlp` (720p, the 60 fps stream where there was one) and re-encoded them to H.264 with `ffmpeg`. Then I stepped through frames on numbered contact sheets: `select=between(n,a,b)` plus `tile`.
- **Frame rate:** 1 frame = **16.7 ms at 60 fps**. The JJS beginner guide is only 24 fps, so I didn't use it for timing.
- **Dash profile:** I tracked how fast the floor slides past, using OpenCV `phaseCorrelate` on the floor strips either side of the player, frame by frame. This gives the dash's **duration and speed curve**. It can't give studs: the camera is far out, looks down, and sometimes turns.
- **Hit timing:** I read the frames where the training dummy's HP label changes.
- **Error:** ±1-2 frames. No hitboxes are visible, and a tutorial player clicks slower than a real fight, so M1 gaps are an **upper bound**, not the game's limit.
- **Videos used** (public YouTube):
  - **V1:** TSB, "Guide to basic attacks and controls in Tsb (Pc)", https://www.youtube.com/watch?v=GcAAtd-i6iU (60 fps)
  - **V2:** TSB, "How to Side Dash Like a Pro", https://www.youtube.com/watch?v=mbhTBvGRCcA (60 fps). The camera turns a lot during the curved dashes, so I used it only as a cross-check.
  - **V3:** JJS, "THE BEST BEGINNER GUIDE FOR JJS!", https://www.youtube.com/watch?v=0_TheGxecHk (24 fps, transcript facts only)
  - **V4:** JJS, "[JJS FUNDAMENTALS] Blocking", https://www.youtube.com/watch?v=RpJWFrhU63g (60 fps, transcript facts only)
- **Wiki sources:**
  - TSB Fandom Basic Combat: https://the-strongest-battlegrounds-rblx.fandom.com/wiki/Basic_Combat
  - Bloxism TSB mechanics: https://bloxism.com/the-strongest-battlegrounds/mechanics/basic-combat
  - JJS wiki Controls & Mechanics (updated Sep 24 2026): https://jujutsushenaniganswiki.com/wiki/controls-mechanics/
  - TSB Miraheze Basic Combat: [[Roblox/Knowledge Base/Sources/Source - TSB Miraheze wiki Basic Combat Oct 2026]]

## Frame counts I did myself
| What | Video, frames @60 | Result | Confidence |
|---|---|---|---|
| TSB side dash, start to stop | V1 f1038–1065 (0:17.30–0:17.75) | **28 frames ≈ 0.47 s** of travel. It is **front-loaded**: about 65% of the distance is covered in the first 10 frames (0.17 s), then it eases out over about 18 frames. The peak floor slide was 40 px/frame, against 6 px/frame for walking forward. | medium (duration), low (shape) |
| TSB forward dash, start to stop | V1 f901–941 (0:15.02–0:15.68) | **about 41 frames ≈ 0.68 s**. The camera was turning at the same time, so the slide numbers are noisy. Average speed was about 2× walking on the same camera. | low |
| TSB back dash | V1 f1402–1451 (0:23.37–0:24.18) | **about 50 frames ≈ 0.83 s**. That fits the wiki's "two consecutive backward rolls". A second try (f1476–1495) shows a 20-frame first roll. | low |
| TSB walk (camera-relative) | V1 f551–599 (0:09.18–0:09.98) | steady at 6 px/frame. Used only as the baseline for the dash ratios. **I couldn't measure studs.** | n/a |
| TSB M1 gaps (tutorial clicking) | V1 HP label 100→97 at f1670, 97→94 at f1718, 94→90 at f1772 (0:27.8–0:29.5) | **48 and 54 frames (0.80–0.90 s)** between hits. The player was clicking slowly, so this is **an upper bound** and not the chain's limit. | low (as a limit) |
| TSB jump into downslam | V1 f≈2476 take-off, f2486 slam starts, f2505 impact ring (0:41.3–0:41.75) | take-off to impact **≈ 29 frames (0.48 s)**. Slam wind-up to impact **≈ 19 frames (0.32 s)**. | low |
| TSB downslam impact effects | V1 f2505–2520 | a white shock ring grows for **about 12 frames (0.2 s)**. Rock chunks and a crater appear by f2512–2520 and are still there 2 s later. | medium |
| TSB downslam knockdown (on a dummy) | V1 f2508 impact → f2632 the dummy is standing | **≈ 124 frames ≈ 2.07 s** on the ground, which matches the wiki's "ragdoll 2 s". | medium |

## Timing sheet (row format from additions §7)
"V1@0:17.3" means video V1 at that timestamp. "wiki-T" is the TSB Fandom or Bloxism page; "wiki-J" is the JJS wiki page.

| Action | Game | Startup (f@60) | Active | Recovery | Distance (studs) | Speed (studs/s) | Cooldown (s) | Cancels into / out of | Value source | Measured or estimate | Confidence | Starshard now | Starshard target |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Walk | TSB | n/a | n/a | n/a | n/a | not measurable (camera) | n/a | n/a | V1@0:09.2 | not measured | n/a | 14–19 per hero | unchanged (keep hero ratios) |
| Walk / run | JJS | n/a | n/a | n/a | n/a | not published; "run/walk slower the less health they have" | n/a | run = double-tap W or the Auto Run setting | wiki-J | wiki | medium | no run (SprintMultiplier 1.5 is unused) | **run = walk ×1.35**, after 0.25 s of holding forward, via double-tap or the Auto Run setting; it drops while attacking, blocking or stunned. ×1.35 is an **estimate**: the wiki gives no number, so I took the lowest boost that reads as a run without breaking the walk ratios. |
| Jump | TSB | take-off f≈2476 | n/a | n/a | n/a | n/a | n/a | jump + M1 after hit 3 → downslam | V1@0:41.3 | measured | low | 6.4 studs high, 0.51 s up and down | unchanged |
| Wall jumps | JJS | n/a | n/a | n/a | n/a | n/a | n/a | 3 / 2 / 1 jumps at HP over 66% / 33–66% / under 33% | wiki-J, V3 transcript | wiki | medium | Talonix wall-run only | not in scope (hero kit) |
| Side dash | TSB | 0 (client-side) | **28 f (0.47 s) of travel**, front-loaded | n/a | "about 3 tiles" (tile size unknown) | peak ≈ 6.7× walk on the camera, average ≈ 2.9× | **2** | ragdoll cancel (the evasive) | V1@0:17.30, wiki-T | measured (duration), wiki (cooldown) | medium | 12 studs over 0.22 s, cooldown 2.0 | **13 studs over 0.30 s** with a fast-start, ease-out curve, cooldown **2.0**. 0.30 s splits the difference: it's longer than ours (0.22) but shorter than TSB's 0.47, so the game still feels quick on phones. |
| Side / back dash | JJS | usable during M1 or skill startup | n/a | n/a | ≈ 17.5 | n/a | **2** (front and side don't share a cooldown) | can be steered by turning | wiki-J, V3 transcript | wiki | medium | as above | as above, plus a **startup cancel** (see the cancel row) |
| Forward dash | TSB | n/a | ≈ 41 f (0.68 s), noisy | ends in an attack | "4.5 tiles" | ≈ 2× walk on average | **5** (shared with back) | it's an attack, so the server runs it; a close-range hit knocks back for 5.3% | V1@0:15.0, wiki-T | measured (low), wiki | low (duration), medium (cooldown) | 18 studs, 0.22 s, shared 4.5 s, with the 4-damage Dash Strike | **20 studs over 0.32 s, cooldown 5.0** (its own cooldown), keeping the Dash Strike |
| Forward dash | JJS | slide, then jab | n/a | extra endlag if blocked | ≈ 25 | n/a | **6** | ragdolls if it lands in the first half of the slide | wiki-J | wiki | medium | as above | as above |
| Back dash | TSB | n/a | ≈ 50 f (0.83 s), two rolls | armor except between the rolls | n/a | n/a | 5 (shared with forward) | n/a | V1@0:23.4, wiki-T | measured (low) | low | 16 studs, shared 4.5 s | **16 studs over 0.30 s, cooldown 3.5**, separate from forward. 3.5 is an **estimate** between JJS (2) and TSB (5): the prompt asks for a separate cooldown, and retreating shouldn't be spammable. |
| Dash cancel | JJS | side or back allowed during M1 or skill **startup** | n/a | n/a | n/a | n/a | n/a | M1/skill startup → side dash | wiki-J | wiki | medium | refused while busy | **cancel window = M1 or skill startup up to 0.10 s, before the hit is live**. You can't cancel once the hit is out, during recovery or while stunned. A cancel costs the dash cooldown and doesn't refund the move's cooldown. |
| Block after M1 | TSB | n/a | n/a | can't block or evasive for 0.2 s after an M1 | n/a | n/a | n/a | n/a | wiki-T | wiki | medium | block refused while busy (0.32 s) | unchanged; the busy lock already covers it |
| M1 (hits 1–3) | TSB | 11 f on the fastest hero | n/a | n/a | n/a | n/a | n/a | M1 → M1 | prior note (Fandom); V1 gaps 48–54 f are an **upper bound** | wiki + measured upper bound | low | hit lands at 0.12 s of a 0.32 s move | unchanged (already in range) |
| M1 (hits 1–3) | JJS | 10–14 f (0.16–0.23 s) | about 16 ms hitbox | 12 f endlag; a blocked M1 has double endlag | 8×8×8 hitbox; pulls the attacker about 1 stud in | n/a | n/a | n/a | wiki-J, prior note | wiki | medium | as above | unchanged |
| Combo reset | TSB | n/a | n/a | n/a | n/a | n/a | resets **1.5 s** after the last M1 | n/a | Miraheze | wiki | medium | 1.4 | **1.5** |
| M1 set downtime | JJS | n/a | n/a | **2 s** after hit 4 | n/a | n/a | n/a | n/a | wiki-J | wiki | medium | 0.9 | **1.2**, an **estimate**. JJS's 2 s feels slow for kids; 1.2 stops endless M1 loops without the dead time. |
| Input buffer | both | n/a | n/a | n/a | n/a | n/a | n/a | inputs feel "queued" in both | **estimate** (I can't see input timing in a video) | estimate | low | no buffer (busy = refused) | **0.12 s buffer** for M1, dash and block |
| Uppercut | JJS | n/a | n/a | longest ragdoll of the M1 variants | ≈ 5 studs of air-steer influence | n/a | n/a | hold jump on hit 4 | wiki-J | wiki | medium | launcher at 0.15 s, lift 58 | unchanged |
| Downslam | TSB | slam wind-up ≈ 19 f (0.32 s) | impact ring 12 f | the target is down ≈ 2.07 s | n/a | n/a | n/a | hit 4 in the air; unblockable | V1@0:41.4 | measured | low-medium | unblockable, 0.8 s ragdoll | unchanged ragdoll (cap 1.5 s by design); **a shock ring that grows for 0.2 s** plus a crater is a Part 2 visual target for CRD |
| Block | both | instant | n/a | slower walk; can't dash or M1 | n/a | n/a | n/a | only works facing the attacker (under 180°) | wiki-J, V4 transcript, wiki-T | wiki | medium | 180° arc, walk ×0.4 | unchanged |
| Guard-break | both | n/a | n/a | not published | n/a | n/a | n/a | n/a | none found | not measured | n/a | 1.0 s stun + 3 s lockout | unchanged |
| Hitstun (M1) | JJS | n/a | n/a | ≈ 0.75 s | n/a | n/a | n/a | n/a | wiki-J | wiki | medium | 0.40 s (shorter on purpose, R029) | unchanged; matching would need Lead Dev's OK plus ComboCap tests |
| Ragdoll | TSB | n/a | n/a | **2 s**; cancel early with a side or back dash | n/a | n/a | n/a | n/a | wiki-T, V1@0:41.8 (2.07 s on a dummy) | wiki + measured | medium | 0.75–0.8 s, cap 1.5 s | unchanged (kid-safe cap) |
| Wake immunity | TSB / JJS | n/a | n/a | 0.5 s / ≈ 0.75 s | n/a | n/a | n/a | n/a | wiki-T, wiki-J | wiki | medium | 0.5 | unchanged |
| Combo breaker (evasive) | TSB | n/a | n/a | n/a | n/a | n/a | **20–30 s** (community, not official) | side or back dash while ragdolled | Reddit/Fandom thread via search; NamuWiki | community | low | meter-based, free | unchanged (a meter, free, never sold) |
| Combo breaker (evasive) | JJS | n/a | ≈ **1 s** of i-frames | n/a | quick-step | n/a | a **meter**: full after taking about 77 damage or dealing 200 (faster under 50 HP) | side dash while ragdolled | wiki-J | wiki | medium | 0.8 s i-frames, meter | unchanged |
| Hitstop | both | not measurable at 60 fps from these clips | n/a | n/a | n/a | n/a | n/a | n/a | none | not measured | n/a | 40/90/140 ms, client-only | Part 2 target: **light 3 f (0.05 s), heavy 5 f (0.09 s), finisher 9 f (0.15 s)**. That's inside the prompt's 3–6 / 8–12 frame range and matches additions §8. It stays client-only. The finisher's 0.15 s is above CRD's `Feel.HitStopMax` 0.14, so that's a CRD hook. |
| Impact flash | both | n/a | 1–3 f on finishers and ultimates (prompt) | n/a | n/a | n/a | n/a | n/a | prompt Part 2 | prompt | n/a | ImpactFrames, gated by Flashing Lights, max 2/s | **2 f flash** when Flashing Lights is on; otherwise a **soft 0.12 s dim at 25%**; nothing at all when Reduced Motion is on |

## What I couldn't measure (no numbers made up)
- **Studs from video.** The camera is far, looks down and follows the player, so I couldn't measure distances. The distance targets above come from the wikis and are marked.
- **Walk and run speed in studs/s** in either game. Neither wiki publishes them.
- **Hitstop frames.** At 60 fps, with hit sparks moving, I couldn't separate a 2–4 frame freeze from motion blur.
- **Guard-break and block numbers.** Not published, and not shown in these clips.
- **The JJS frame counts in the prior note** came from a Reddit post (search excerpt only). I didn't re-count them: the only JJS clip at a good frame rate (V4) is a block lesson in live fights.

## Next measuring step (if Lead Dev wants higher confidence)
Record our own 60 fps clips in TSB and JJS private servers. Stand on a known-size part and hold the camera still, top-down, for the dashes. For M1 cadence, spam M1 on a dummy. It takes about 20 minutes per game, and every "low" row would move to "medium".

Up: [[Roblox Dev MOC]] · Prompt: [[Prompts/Roblox/Starshard Battlegrounds Movement Feel Prompt 2026-10-23]]

## Claude addition (2026-10-23): changes to the sheet (R326)
Full check, with a sourced, ranged or estimated mark and a link for every row: [[Roblox/Research/Claude - Movement Timing Check 2026-10-23]]. Nothing above was rewritten. Suggested changes:
1. **Combo breaker, TSB:** "20–30 s (community)" → **30 s**. Several games.gg guides give the same figure for the side/back-dash ragdoll cancel. Confidence low → medium-low. The Starshard target is unchanged.
2. **Combo breaker, JJS:** add the at-or-below-50-HP meter values (**62.5 taken / 100 dealt**) and the +20% from a downslam in ragdoll or an uppercut/neutral M1 on wake-up.
3. **Dash cancel, JJS:** the current JJS wiki page doesn't state a startup-cancel window. Mark it **estimated**, and treat the 0.10 s target as our own design value, tuned in playtest.
4. **M1, JJS:** "12 f endlag", the 8×8×8 hitbox and the 1-stud pull aren't on the current JJS page. Mark them **unconfirmed (prior Reddit note)**. Startup 0.16–0.23 s, 16 ms active, double endlag when blocked, 0.75 s stun and 2 s downtime are all **sourced**.
5. **TSB rows that cite the Fandom page** (M1 11 f, 0.2 s block lock after M1, 0.5 s wake, 2 s ragdoll, back-dash armor): the page returned HTTP 402 today, and no other text source gives them. Mark them **unconfirmed**; the ragdoll keeps the single 2.07 s video sample.
6. **Side dash, TSB:** add "**distance drops as health falls**" (Bloxism), and note that the side dash is client-side while the forward dash is server-run.
7. **Downslam, TSB:** add "**can't re-slam the same target within one ragdoll**" (games.gg). Question for CRD: does Starshard block this?
8. **Guard break, hitstop, input buffer, run speed:** still no public number in either game. Keep them **estimated**.

## Roblox Dev addition (2026-10-23, 3:07 PM local): the values now in code (R343)
This lists what `roblox-dev/movement-feel` **58f3de3** now holds. The flag is OFF, check.sh is green at 506 unit / 209 runtime, and nothing above was rewritten.

Sources:
- **SOURCED:** a TSB or JJS wiki gives the number.
- **BENCHMARK:** taken from a fighting-game reference that Claude R343 cites.
- **ESTIMATE:** our own design value.

| Row | Starshard value | Source |
|---|---|---|
| M1 combo reset | 1.5 s | SOURCED (TSB, Miraheze) |
| Set downtime after hit 4 | 1.2 s | ESTIMATE (JJS uses 2 s, which is SOURCED) |
| Blocked M1 endlag | ×2 | SOURCED (JJS); value only, not wired |
| Ragdoll directional influence | 5 studs | SOURCED (JJS); value only, not wired |
| Hit-stop | 3 / 5 / 9 f, capped at 0.15 s | BENCHMARK (about half of SFV's) |
| Hit-stop combo decay | ×0.9 per hit; floor 0.6 light, 0.7 heavy; finishers not scaled | ESTIMATE |
| Perfect block | the attacker freezes 0.09 s, the blocker 0 | BENCHMARK (Smash) |
| Normal block | both freeze 0.05 s | BENCHMARK (Smash) |
| Input buffer | 0.12 s on the client; the server keeps a press for 0.15 s | BENCHMARK (Smash 9 f) / ESTIMATE |
| Camera shake | trauma add 0.2/0.5/0.9; max 3°; trauma²; decay 4/s; 14–22 Hz; none for spectators past 120 studs | BENCHMARK (Eiserloh) / ESTIMATE |
| Finisher launch | 65 studs/s, up 0.33× | ESTIMATE (between master's 55 and the spec's 70) |

These are wired behind the flag on [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/movement-hooks/BRANCH|roblox-dev/movement-hooks 4248174]].
