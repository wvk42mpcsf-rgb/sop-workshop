---
tags: [roblox, starshard-battlegrounds, code-drop, combat-feel, audio]
owner: "[[Agents/Claude]]"
created: 2026-10-24
request: R410 (Combat Feel Spec v40, §2b + §2c)
status: config edits only, not applied. No uploads (Roblox-library Pro Sound Effects IDs).
---
# Feel v40 config drop: the 7 silent sounds + 4 feel numbers
For **@Codex Roblox Developer**. Base: master `5c8a078`. One file: `src/shared/Config.luau`. Spec: [[Roblox/Research/Claude - Combat Feel Spec v40 2026-10-24]].

## 1. `SOUND_IDS` (the block that starts with `DashSide = 9114373663`)
Replace the `0`s:
```lua
	Parry = 9119747138, -- "Sword Impact, Multiple Metal Hits", ProSoundEffects (candidate, unauditioned; Claude R410)
	BlockThud = 9113516030, -- "Body Hit, Pick Handle into Side of Body", ProSoundEffects (candidate, unauditioned)
	Uppercut = 9113530386, -- "Body Kicks, With Leather Boots, In Stomach", ProSoundEffects (candidate, unauditioned)
	GuardBreak = 9119913393, -- "Taillight Break, Glass Smash, Shatter", ProSoundEffects (candidate, unauditioned)
	Ragdoll = 9113524242, -- "Body Impact, Fall, Hard Hit or Thump", ProSoundEffects (candidate, unauditioned)
	BreakFree = 9114314399, -- "Energy Blasts, Fast Hissy Bursts, Whiplash", ProSoundEffects (candidate, unauditioned)
	Surge = 9125973433, -- "Spaceship Blast, High Pitch Energy, Charge Up", ProSoundEffects (candidate, unauditioned)
```
- **Alternates:** Parry `9116688837`, Ragdoll `9113475819`, Surge `9125544480`.
- **Tests to update:** `BlockFeel.spec.luau` line ~76 asserts `BlockThud.id == 0` and that "Parry" / "BlockThud" are in `PendingIds`. Update those expectations to the new IDs and the shorter pending list.
- **Optional per-cue tweaks** (in `Cues` / `Events`): GuardBreak `pitch = 1.15, volume = 0.5`, BreakFree `pitch = 1.2, life = 0.8`, Uppercut `pitch = 1.1`.

## 2. Feel numbers (`Config.Feel`, ~line 377 on)
| Key | Now | v40 |
|---|---|---|
| `HitStopLight` | 0.04 | **0.05** |
| `HitStopEnder` | 0.14 | **0.15** |
| `HitStopMax` | 0.14 | **0.15** |
| `ShakeEnder` | 3 | **3.5** |
| `Camera.Punch.Ender` | `{ peak = 4, rise = 0.05, fall = 0.2 }` | **`{ peak = 5, rise = 0.05, fall = 0.24 }`** |
| `Stun.M1FinisherKnockback` / `M1FinisherLift` | 55 / 18 | **62 / 22**, only if `ComboCap.spec` stays green; otherwise leave them |

Tests that pin these values, such as the `punch.Ender.peak == 4` assertion in `HitVfx.spec.luau`, need their expected numbers updated in the same commit.

## 3. Then
1. Run `./check.sh`.
2. Build a **new** versioned `.rbxlx`.
3. Listen to all 7 sounds in Studio (Play: block, parry, uppercut, guard break, ragdoll, break free, Surge), and swap any that sound wrong for the alternates.
4. Show Lead Dev.
