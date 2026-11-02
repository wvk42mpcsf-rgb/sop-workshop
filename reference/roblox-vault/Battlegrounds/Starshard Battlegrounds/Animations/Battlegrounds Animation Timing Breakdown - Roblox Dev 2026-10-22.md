---
tags: [roblox, starshard-battlegrounds, research, animation, timing]
type: research
created: 2026-10-22
owner: "[[Agents/Roblox Dev]]"
confidence: medium
confidence_reason: "Reference numbers come from fan wikis, the Heroes Battlegrounds update log, and one community frame-count post (seen only as a search excerpt; Reddit blocks our fetches). Frame counts from fan sources are approximate. Starshard targets are our design, built on the live game data."
review_by: 2027-01-22
---
# Battlegrounds animation timing breakdown (Roblox Dev, 2026-10-22)
Index: [[Roblox/Battlegrounds/Starshard Battlegrounds/Animations/README|Animations README]] · Brief (Visual Direction): [[Owner Art Direction - Polish Pass 2026-10-22]] · Earlier research: [[Animation and VFX Pack Research - Roblox Dev addition 2026-10-22]] · Spec and build: [[Starshard Moveset Animation Spec v1 - Roblox Dev 2026-10-22]] · Kits: [[Ruined City Kits and PBR Sources - Roblox Dev 2026-10-22]] · Plan: [[Visual Direction Plan]]

Written ~8:20–8:28 AM local by [[Agents/Roblox Dev]] for [[Agents/Codex Roblox Developer]] (look-dev v3 owner).
**These games are reference only.** We copy no animations, poses, move names or staging. All three are built on anime IP (One-Punch Man, Jujutsu Kaisen, My Hero Academia), so we use only their numbers and general craft.
At 60 fps, 1F ≈ 0.0167 s. "Not published" means I found no number, and I don't invent one.

## Honest limits
- **I can't watch videos.** No YouTube or TikTok frame-by-frame breakdown was viewed or cited.
- I didn't count the games' wind-up, smear and hold frames myself. Where the table says "not published", getting the number means recording the game.
- **How to measure it:** record at 60 fps (e.g. OBS) and frame-step in an editor. Count from the input to the first hit effect, then to when you can act again. The JJS Reddit counter used this method, and notes that results are approximate without visible hitboxes.
- Suggested owner: Claude on Lead Dev's PC, only if Lead Dev wants exact reference numbers.

## Reference numbers (sourced)
| Topic | The Strongest Battlegrounds (TSB) | Jujutsu Shenanigans (JJS) | Heroes Battlegrounds (HBG) |
|---|---|---|---|
| **M1 wind-up (startup)** | The Strongest Hero: "Fast m1 startup (11 frames)", the game's 2nd-fastest M1 ([wiki](https://the-strongest-battlegrounds-rblx.fandom.com/wiki/The_Strongest_Hero)). The wiki doesn't state a frame rate; at 60 fps that would be ≈0.18 s. | 0.16–0.23 s, often 0.2 or 0.23 s ([wiki](https://jujutsushenaniganswiki.com/wiki/controls-mechanics/)). Community counts: standard M1 14F startup and 12F endlag; fast characters ≤12F get +2F endlag (Reddit "M1 frame data… explained", search excerpt only). | "All Punches have the same hitbox and timing" (Update 6.5) and "M1 speed has been balanced across all heroes" (4.2) ([update log](https://heroes-battlegrounds.fandom.com/wiki/Update_Log)). No number published. |
| **M1 active / hit** | 4 hits, 3+3+4+4 = 14%, 4th knocks back ([wiki](https://the-strongest-battlegrounds-rblx.fandom.com/wiki/Basic_Combat)) | 8×8×8 stud hitbox active about 16 ms; landed M1 stuns about 0.75 s; blocked M1 has double endlag; 2 s downtime after the 4-hit set | Punch stun 0.8 → 0.9 s (Update 7.1) |
| **M1 smear / hold / recovery** | Not published | Endlag 12F standard (community count, above) | Not published |
| **Uppercut / downslam** | Not published for M1 variants | Uppercut knocks up and has the longest ragdoll. Downslam is unblockable and bypasses ragdoll. | Downslams and uppercuts deal 4 damage; hitting away deals 5 (5.9). Missing a downslam or last hit stuns you briefly (5.9). "All normal downslams… have the same timing" (9.4). Punch, downslam and uppercut ragdoll +0.75 s (7.1). |
| **Dashes** | Forward and back share a 5 s cooldown; side 2 s. Side and back run on the client. Wall combo is triggered by a forward dash about 0.2 s after the 4th M1. | Forward slides about 25 studs then jabs (6 s). Side and back about 17.5 studs (2 s), usable during startup. | Dash punch hitbox "doesn't start until around 0.35 seconds" (6.5). Can't block for 0.2 s after a side dash; a missed dash punch locks out block for 0.3 s and punch for 0.2 s. Side dash cooldown 2 s (9.2); back dash 5 → 6.5 s (7.1). |
| **Signature skill** | Normal Punch "has a long wind-up"; Uppercut "slow startup". No numbers. | Community frame counts (Vessel): **Divergent Fist 25F startup, 21F whiff recovery**; Crushing Blow 28F startup, 21F whiff, 20F on block; Cursed Strikes 32F startup, 59F whiff recovery (Reddit post, search excerpt). | "Dash Punch… hitbox doesn't start until around 0.35 s" is the only timed attack in the log |
| **Hit reaction** | Not published | Not published | New hurt animations shipped in 4.2 and 7.1, with no timing |
| **Getup** | 0.5 s stun immunity after ragdoll | About 0.75 s melee-stun immunity; ragdoll cancel gives about 1 s of i-frames | 0.6 s invulnerable after getting up, highlighted white (Update 1.1), later "slightly longer" (6.5) |
| **Ult / cinematic** | Serious Punch animation 9.5 s (push at 1.5 s); Table Flip 8.5 s; Death Counter 10 s; Serious Mode activation is "quick". Standard awakening needs 350 points. | Awakening at about 286 damage: a "short sequence" while invulnerable, then about 1 minute | Ultimate about 50 s with music. A setting can disable cutscenes (6.1). Cutscenes "tween into their first frame" (10.8). Settings to disable impact frames and screen flashes (4.6, 8.5). |

**Craft references (not battlegrounds games):**
- **Phase order and timing.** [Pixeli attack rules](https://pixeli.pebbly.space/knowledge/rules/44-attacks-and-impacts) collect advice from Saint11, Slynyrd and Williams. They're written for pixel art, but the timing advice carries over:
  - Phase order: anticipation → smear → hit (held) → follow-through → recover → overshoot.
  - Smear frames about 50 ms each.
  - Hold the hit 100 ms (light) to 150 ms (heavy).
  - Hit-stop of 3F light, 6F strong, 9–12F finisher.
  - A reaction's first frame is the strongest, then it eases back to idle.
  - Recovery runs longer than the strike.
- **Smear placement.** [Slynyrd Pixelblog 53](https://www.slynyrd.com/blog/2024/11/25/pixelblog-53-punches-and-kicks) and [56](https://www.slynyrd.com/blog/2025/5/23/pixelblog-56-top-down-character-attack-animation): the smear carries the biggest jump in motion, and you never smear the anticipation or the recovery.
- **Frame-data conventions.** [Dustloop](https://dustloop.com/wiki/index.php/Using_Frame_Data): "startup" means the move hits on frame N.
- **Hit-stop references** (from the earlier note): KOF XIII uses 7F/11F, and Sakurai keeps it shorter in free-for-alls.
- **Dropped:** Capcom's "Hour 9: The Basics of Attacking" column returned 503 today.

## Starshard targets (ours, built on the live game data)
Hit-stop is Codex's `Config.Feel` (0.04 / 0.09 / 0.14 s). It is an engine freeze on top of the clip, so the "felt" hold is the clip hold plus the hit-stop.

| Move | Wind-up (anticipation) | Smear | Hit (data) | Hold in clip + hit-stop | Recovery | Total |
|---|---|---|---|---|---|---|
| M1 1–3 (jab, cross, hook) | 0–0.06 s (0–4F), Windup marker at 0 | 0.09–0.15 s | **0.12 s (7F)** | 0.04 s + 0.04 s light ≈ 5F felt | 0.16–0.32 s; chain window opens at Recover 0.24 | 0.32 s (19F) |
| M1 4 (finisher) | 0–0.09 s (5F) | 0.12–0.22 s | **0.16 s (10F)** | 0.08 s + 0.14 s ender ≈ 13F felt | 0.24–0.50 s | 0.50 s (30F) |
| Launcher / Downslam | 0–0.08 s | 0.11–0.20 s | **0.15 s (9F)** | 0.06 s + 0.09 s heavy | 0.21–0.45 s | 0.45 s (27F) |
| Front dash + strike | Slide 0–0.22 s (i-frames 0–0.15), punch chamber at 0.12 | 0.17–0.26 s | **0.22 s (13F)**, the end of `Dash.Duration` | 0.05 s + 0.04 s | 0.27–0.37 s | 0.37 s (22F) |
| Signature skill (e.g. Rubblefist Ground Pound, Cinderstreak Comet Dive) | Most of the startup. Ground Pound: 0–0.30 s jump and raise | Last 0.1 s before the hit | **0.40 s (24F)** / **0.45 s (27F)** | 0.10 s + 0.09 s | To 0.75 s | 0.75 s |
| Hit reaction (light, front) | None. First frame is the extreme pose (Impact at 0). | None | n/a | 0.05 s snap, overshoot at 0.12 s | Ease to guard by 0.30 (Recover), settle 0.40 | **0.40 s = `Stun.M1`** |
| Getup | Kneel at 0 s, push off at 0.18 s | None | n/a | n/a | Recover at 0.40 s | **0.50 s ≤ `Stun.WakeImmunity` 0.5** |
| Surge activation | Plan recipe ([[Animation and VFX Pack Research - Roblox Dev addition 2026-10-22]]): hit-stop 0.1 → user-only camera swoop → pose + shockwave | n/a | n/a | n/a | n/a | **1.2 s = `Surge.CinematicTime`** (TSB's awakening moves run 8.5–10 s; ours is deliberately short) |
| Surge finisher skill (e.g. Starburst, Spiral Gale) | 0.8 s-plus wind-up with a held, readable silhouette | Last 0.1 s | 0.80 s / 0.85 s | 0.12 s + 0.14 s | To 1.1–1.15 s | 1.1–1.15 s |

### Where this matches and where it doesn't
- **Our M1 wind-up is fast.** Hits 1–3 land at 0.12 s (7F), versus JJS 0.16–0.23 s (12–14F) and TSB's fastest 11F. My earlier note recommended 0.15–0.20 s.
  - The clips follow the data, but here is a proposal for Codex (owner of `Common.m1` and the combo tests): move hits 1–3 to **0.15 s (9F)** and keep 0.32 s total. That gives 6F of readable anticipation on phones, still faster than JJS.
  - This is a balance change, so it needs ComboCap/FollowUp test updates. If it's accepted, `build.luau` re-times every clip automatically.
- **Our skills are in line with the references.** Signature skills at 24–27F are in JJS's 25–32F band.
- **Our hit-stun is shorter by design** (R029): M1 stun is 0.40 s, versus JJS's 0.75 s and HBG's 0.9 s.
- **Wake-up immunity:** Starshard 0.5 s, TSB 0.5 s, HBG 0.6 s or more, JJS 0.75 s.
- **Priorities (change from my earlier note):** dashes on **Action2** (not Movement) and reactions on **Action3** (not Action2).
  - A Movement-priority dash would lose to an attack track still playing during a dash cancel.
  - A hit reaction has to beat both attacks and dashes.
- **Accessibility, borrowed from HBG:** HBG ships toggles for impact frames, screen flashes, camera movement and cutscenes. Starshard already has Reduced Effects / Reduced Shake; keep a Surge-camera toggle in that set.

### Kid-safe staging (all moves)
- Impacts read as dust, sparks, stars and light rings. No blood, gore or "finisher" deaths.
- No kill emotes, and nothing copied from TSB's or HBG's blood settings or death finishers.
