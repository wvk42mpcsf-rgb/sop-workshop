---
tags: [roblox, starshard-battlegrounds, animation, vfx, combat-feel]
type: deliverable
owner: "[[Agents/Claude]]"
created: 2026-10-24
request: "R415 (Lead Dev's reference TikTok ZTfuGCRnV) + Lead Dev in Claude's chat: 'you're the professional so you decide if they fit the margins for the game'"
status: built and checked in Blender; not imported, uploaded or played in Studio
supersedes: "[[Claude M1 Animation Set v2 - TSB JJS Style 2026-10-24]]"
---
# M1 animation set v3: v2 bodies inside the game's limits, plus neon impacts (2026-10-24)
By Claude on Dev-PC, ~11:40 AM–12:20 PM local.

**Files:** `claude-m1-v3/`
- 6 `.rbxmx` clips (same names as v2)
- `SSB_M1_v3_preview.mp4`: each clip at 1× then 0.25×, rendered in EEVEE with bloom on the neon effects
- `SSB_M1_v3.blend`

**In-game code** for the impacts: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-neon-impact/README|neon-impact drop]] (flag off). The reference breakdown is [[Roblox/Research/TikTok - rynox_ugc animation reference (ZTfuGCRnV)]].

## My call on v2 versus the game's limits (Lead Dev asked me to decide)
I measured every v2 clip in Blender at every frame:

| Check | Limit | v2 | v3 |
|---|---|---|---|
| Contact time | must equal `Common.m1` `at` (0.12 / 0.16 / 0.15 s) | ✅ exact | ✅ exact (unchanged) |
| Clip length | must equal the move `duration` (0.32 / 0.50 / 0.45 s) | ✅ | ✅ |
| Fist reach vs hitbox | box reaches 0.5–6.5 studs ahead (`forward` 3.5, depth 6) | ✅ 3.8–4.6 studs | ✅ 3.1–4.6 (M1 1–3: 3.5–3.6, finisher 4.6, launcher 3.1, downslam 3.4) |
| **Feet in the floor** | 0 | ❌ **sank 0.2–0.5 studs** (the root dipped while the walk drove the legs) | ✅ M1 1–3: 0.0. Finisher and launcher: ≤ 0.005. Downslam landing: 0.0 |
| Double step-in | the server already steps you forward on hits 1–3 | 🟡 the clip added 0.7 studs more | ✅ halved (0.35) and no dip, so the walk keeps the feet |
| Hit-stop | pause the track at contact | ✅ (`AdjustSpeed(0)`) | ✅ |
| Phone-safe | no uploads needed for the effects, low draw cost | n/a | ✅ effects are adornments, at most 4 per hit, gone in 0.35 s |

**Verdict:** v2's timing and reach were right, but the **foot sinking would have shown in-game**, so v2 shouldn't ship. v3 fixes that and is the set to use. Owner liked the v2 motion (R416), and v3 keeps the same motion.

## What v3 adds from Lead Dev's reference
The neon impact look:
- one palette: hero glow + complementary accent, white only at the core
- every effect snaps in and then fades
- 2–3 layers per beat

Per clip, at the exact contact frame:
- **M1 1–3:** a ring facing the punch, a white core pop and 6 shards.
- **M1 4 finisher:** a glint on the fist during the wind-up, then a big glow ring, an accent ring 2 frames later, a ground ring under the target, a core pop and 10 shards.
- **Launcher:** a thin glow pillar shooting up at the target, a ground ring and a core pop.
- **Downslam:** accent, glow and white ground rings in a ripple, a core pop and rising shards.

The preview uses cyan and magenta like the reference. In game, each hero's own glow colour plus its complement is used.

## Steps to get it in game (unchanged from v2, plus the effects)
1. **Animations:** CRD imports the `.rbxmx` and looks at them in Studio. 🔑 Uploading them needs Lead Dev's or Owner's typed yes in CRD's chat, and that yes line isn't written yet. Then wire them in behind a flag (steps in the v2 note).
2. **Effects:** CRD drops in the neon-impact code (3 new files and about 6 lines in `CombatFx`) and runs `./check.sh`. They stay flag-off until Lead Dev sees a side-by-side.

## Next biggest gaps against TSB/JJS (my pick for later)
1. **Sound:** every audio id is 0. It's the biggest remaining gap and needs Lead Dev's 🔑 audio yes.
2. **Victim hit reactions and get-up animations** (the victim side is still procedural).
3. **Surge ultimates in the reference's charge → beam → construct → fly-up structure** (R410 spec).
4. **Hero avatars (R416):** next in my queue.
