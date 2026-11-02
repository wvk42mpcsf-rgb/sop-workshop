---
tags: [roblox, starshard-battlegrounds, audio, sfx, listen-sheet, research]
type: playbook
niche: roblox-dev
agents: ["[[Agents/Codex Roblox Developer]]", "[[Agents/Roblox Dev]]"]
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: ready-for-Lead Dev
request: R339
confidence: medium
confidence_reason: "Every file name was checked today against the gamesounds.xyz listings of the Kenney packs, and one preview link was fetched (a valid 10.6 KB Ogg). Nobody has listened to any file yet. Starting volumes and pitches are proposals."
review_by: 2027-01-23
sources:
  - https://gamesounds.xyz/?dir=Kenney%27s+Sound+Pack
  - https://kenney.nl/assets/impact-sounds
  - https://kenney.nl/assets/sci-fi-sounds
  - https://kenney.nl/assets/digital-audio
  - https://opengameart.org/content/swishes-sound-pack
---
# Claude: impact SFX listen sheet (2026-10-23)
R339 from Cozmo, 2:25 PM local. Written ~2:27 PM local by Lead Dev's Claude. Kept short, per Lead Dev's 2:24 PM note. It's built from [[Roblox/Research/Claude - Impact SFX Free Shortlist 2026-10-23]]. **Nothing was uploaded, bought or edited in code.**

**How to use it (~10 min):** click each link and it plays in the browser. Tick one box per row. Volume and pitch are starting values for the hit-audio layers on master `964a43d` (`Config.Combat.Audio`). They're applied as the base `PlaybackSpeed`, with the ± range as jitter. Links go to the gamesounds.xyz mirror for quick listening. **For any file you keep, download it from kenney.nl / OpenGameArt**, where the CC0 licence lives.

Link bases: **I** = `https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Impact%20Sounds/`, **S** = `…/Sci-Fi%20Sounds/`, **D** = `…/Digital%20Audio/`. The Swishes pack is one zip (https://opengameart.org/sites/default/files/swishes.zip, 13 WAVs: 4 light and 9 heavy), so pick a light one and a heavy one by ear.

## Listen in play order
| # | Moment | Main pick (click) | Listen for | Backup (CC0) | Vol · pitch | Layers with | Keep / Swap / Cut |
|---|---|---|---|---|---|---|---|
| 1 | M1 light, crack | [impactPunch_medium_000](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Impact%20Sounds/impactPunch_medium_000.ogg) | Short and dry, no ring | [impactPunch_medium_002](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Impact%20Sounds/impactPunch_medium_002.ogg) (also the 2nd variant) | 0.48 · 1.0 ±8% | over #2 | ☐ K ☐ S ☐ C |
| 2 | M1 light, body | [impactSoft_medium_000](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Impact%20Sounds/impactSoft_medium_000.ogg) | A soft thump under #1, not a second crack | [impactSoft_medium_003](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Impact%20Sounds/impactSoft_medium_003.ogg) | 0.5 · 1.0 ±8% | under #1 | ☐ K ☐ S ☐ C |
| 3 | M1 heavy / ender, crack | [impactPunch_heavy_000](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Impact%20Sounds/impactPunch_heavy_000.ogg) | Clearly bigger than #1 | [impactPunch_heavy_003](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Impact%20Sounds/impactPunch_heavy_003.ogg) (2nd variant) | 0.6 · 0.95 ±5% | over #4, #5 | ☐ K ☐ S ☐ C |
| 4 | M1 heavy, body | [impactSoft_heavy_001](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Impact%20Sounds/impactSoft_heavy_001.ogg) | Weight, no click | [impactSoft_heavy_000](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Impact%20Sounds/impactSoft_heavy_000.ogg) | 0.62 · 0.95 ±5% | under #3 | ☐ K ☐ S ☐ C |
| 5 | Low thump (enders, slams) | [lowFrequency_explosion_001](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Sci-Fi%20Sounds/lowFrequency_explosion_001.ogg) | Felt more than heard. Too boomy on phone speakers? | [lowFrequency_explosion_000](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Sci-Fi%20Sounds/lowFrequency_explosion_000.ogg) | 0.35 · 0.9 ±5% | under #3; GroundThud | ☐ K ☐ S ☐ C |
| 6 | Whoosh, light | Swishes: a light one (zip) | Airy, short (≤0.25 s) | [D/phaseJump4](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Digital%20Audio/phaseJump4.ogg) (only if Swishes don't fit) | 0.35 · 1.1 ±5% | 0.03 s before #1 | ☐ K ☐ S ☐ C |
| 7 | Whoosh, heavy | Swishes: a heavy one (zip) | A fuller swing | another heavy Swish | 0.35 · 0.9 ±5% | before #3 | ☐ K ☐ S ☐ C |
| 8 | Uppercut | [impactPunch_heavy_002](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Impact%20Sounds/impactPunch_heavy_002.ogg) + #7 at 1.15 | Brighter than the ender (rising) | [impactPunch_heavy_001](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Impact%20Sounds/impactPunch_heavy_001.ogg) | 0.6 · 1.05 ±5% | #4 body | ☐ K ☐ S ☐ C |
| 9 | Downslam + crater | [impactPunch_heavy_004](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Impact%20Sounds/impactPunch_heavy_004.ogg), tail [impactMining_001](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Impact%20Sounds/impactMining_001.ogg) | Rubble sounds like rubble, not coins | [impactMining_003](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Impact%20Sounds/impactMining_003.ogg) | 0.6 · 0.9 ±3%; tail 0.4 | #5 at 0.6 | ☐ K ☐ S ☐ C |
| 10 | Block | [impactPlate_light_000](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Impact%20Sounds/impactPlate_light_000.ogg) | Muffled metal: "it didn't get through" | [impactPlate_light_002](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Impact%20Sounds/impactPlate_light_002.ogg) | 0.45 · 0.8 ±5% | alone (replaces the stack) | ☐ K ☐ S ☐ C |
| 11 | Perfect block | [impactBell_heavy_004](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Impact%20Sounds/impactBell_heavy_004.ogg) | The brightest sound in the game; it cuts through a crowd | [impactPlate_medium_001](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Impact%20Sounds/impactPlate_medium_001.ogg) at 1.25 | 0.55 · 1.25 ±4% | alone | ☐ K ☐ S ☐ C |
| 12 | Guard break | [impactGlass_heavy_000](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Impact%20Sounds/impactGlass_heavy_000.ogg), shards [impactGlass_light_002](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Impact%20Sounds/impactGlass_light_002.ogg) | "Shattered." Not harsh at full volume? | [impactPlate_heavy_000](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Impact%20Sounds/impactPlate_heavy_000.ogg) | 0.6 · 0.95; shards 0.3, +0.08 s | #5 at 0.4 | ☐ K ☐ S ☐ C |
| 13 | Dash | #6 (side/back), #7 (forward) | Same as the whooshes, pitched 1.1 / 1.0 / 0.9 | current ProSoundEffects dash ids | 0.35–0.4 · ±6% | alone | ☐ K ☐ S ☐ C |
| 14 | Ragdoll thud | [impactWood_heavy_000](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Impact%20Sounds/impactWood_heavy_000.ogg) at 0.7 | A dull body on the ground, once | [impactSoft_heavy_002](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Impact%20Sounds/impactSoft_heavy_002.ogg) | 0.5 · 0.7 ±5% | #5 if it's a slam | ☐ K ☐ S ☐ C |
| 15 | Break Free | [forceField_000](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Sci-Fi%20Sounds/forceField_000.ogg) + [phaseJump1](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Digital%20Audio/phaseJump1.ogg) | A "push-out", unlike any hit | [forceField_001](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Sci-Fi%20Sounds/forceField_001.ogg) | 0.5 · 1.0 ±3% | reversed heavy Swish (own-made) | ☐ K ☐ S ☐ C |
| 16 | Surge wind-up | [phaserUp3](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Digital%20Audio/phaserUp3.ogg) | Rises over ~0.3 s; not too "arcade"? | [phaserUp5](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Digital%20Audio/phaserUp5.ogg) | 0.4 · 1.0 | before #17 | ☐ K ☐ S ☐ C |
| 17 | Surge finisher | [explosionCrunch_002](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Sci-Fi%20Sounds/explosionCrunch_002.ogg) + #3 + #5, ring [impactBell_heavy_001](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Impact%20Sounds/impactBell_heavy_001.ogg) at 0.6 | The biggest stack; the ring rings out ~1 s | [explosionCrunch_000](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Sci-Fi%20Sounds/explosionCrunch_000.ogg) | 0.7 · 0.95 ±3%; ring 0.3 | 4 voices, rank 1 | ☐ K ☐ S ☐ C |
| 18 | Surge ready (UI, 2D) | [powerUp4](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Digital%20Audio/powerUp4.ogg) | Pleasant, once, with the gold sweep | [powerUp2](https://gamesounds.xyz/Kenney%27s%20Sound%20Pack/Digital%20Audio/powerUp2.ogg) | 0.3 · 1.0 | alone | ☐ K ☐ S ☐ C |

**Hero signatures (optional, after the core set):** they're listed in §3 of the shortlist. They use the same link bases (I/S/D + file name + `.ogg`). The live game already has a ProSoundEffects HeroTone for every hero, so these can wait.

**Quick test while listening:** play #1+#2 together, then #3+#4+#5. If the heavy doesn't clearly win, swap #5 before anything else.

## Mapping to the hit-audio slots (`Config.Combat.Audio`, master 964a43d)
The current ProSoundEffects ids stay the default until Lead Dev ticks Keep **and** OKs audio uploads.
| Slot | Current id (ProSoundEffects) | Replace with | Note |
|---|---|---|---|
| `Layers.Snap` | 9117970227 Punch Kit Beefy Hit 8 | #1 (Light), #3 (Heavy/Ender) | Today one id is scaled by `Scales`. Two ids (light/heavy) would need a small config change. CRD's call. |
| `Layers.Body` | 9117969717 Punch Kit Beefy Hit 3 | #2 (Light), #4 (Heavy) | Same as above |
| `Layers.Tail` | 9117969990 Punch Kit Beefy Hit 6 | #9 tail (slams), #17 ring (Surge) | Tail plays on Ender scale |
| `Cues.Whoosh` | 9126013477 Swish Med High End… | #6 / #7 | |
| `Cues.GroundThud` | 9118616114 Rock Impact Dirt Hard Muted Thuds 1 | #5 | |
| `Cues.BlockThud` | 0 (pending) | #10 | Fills a pending slot; needs no swap |
| `Cues.Parry` | 0 (pending) | #11 | Fills a pending slot |
| `Move.Dash.*` | 9114373663 / 9126229255 | #13 | Only if Swishes beat them |
| (no slot) | none | #8, #12, #14, #15, #16–18 | Uppercut, guard break, ragdoll, Break Free and Surge have **no own slot** today; they play the Snap/Body/Tail stack. Adding slots is CRD's job, after Lead Dev's picks. |
| `Cues.HeroTone.ids` | 15 ProSoundEffects ids | shortlist §3 | Later |

**Note:** `Parry` and `BlockThud` are the only empty slots, so #10 and #11 are the most useful to pick first. They could even use a free ProSoundEffects id instead, which avoids an upload.
