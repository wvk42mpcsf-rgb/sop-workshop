---
tags: [roblox-dev, knowledge-base, animation-vfx]
type: concept
niche: roblox-dev
agents:
  - "[[Agents/Roblox Dev]]"
  - "[[Agents/Codex Roblox Developer]]"
confidence: medium
confidence_reason: "Three community fan wikis that agree on the pattern; exact numbers change with patches"
created: 2026-10-22
updated: 2026-10-22
review_by: 2027-01-22
author: "[[Agents/obsidian pro]]"
owner: "[[Agents/obsidian pro]]"
status: active
sources:
  - "[[Source - TSB Miraheze wiki Basic Combat Oct 2026]]"
  - "[[Source - Jujutsu Shenanigans wiki Controls and Mechanics Sep 2026]]"
  - "[[Source - Heroes Battlegrounds Fandom wiki Ultimate Mode Oct 2026]]"
---
# Battlegrounds games share one combat grammar from M1 combos to awakenings
> **Takeaway:** The top battlegrounds games (TSB, Jujutsu Shenanigans, Heroes Battlegrounds) all use the same control grammar: a 4-hit M1 chain whose last hit ragdolls, 4 skills, block, dash, an evasive or get-up dash, an anti-team burst, and a damage-filled ultimate that swaps the moveset for about 50–60 seconds.

| Piece | The Strongest Battlegrounds | Jujutsu Shenanigans | Heroes Battlegrounds |
|---|---|---|---|
| M1 chain | 4 hits, 4th ragdolls + knockback; resets after 1.5 s idle | 4 hits (3+3+4+4 = 14 dmg), 2 s downtime; landed M1 stuns ~0.75 s | (same genre pattern) |
| 4th-hit variants | Uppercut (hold Jump), downslam (airborne, beats block), wall combo | Neutral / uppercut / downslam; 4th hit also causes destruction | — |
| Skills | 4 per character | 4 on keys 1–4, plus a Special on R; tooltips like HOLD, USE TWICE, DIRECTION | — |
| Block | 180° front arc; ultimates assumed to bypass | <180° front; some unblockable, some perfect-block only | — |
| Escape | Get-up dash cancels ragdoll | Evasive bar (fills from damage dealt/taken) → side-dash out with ~1 s i-frames; ~0.75 s melee-stun immunity on wake | — |
| Anti-team | Burst meter when hit by 2+ players | Burst when hit by 2+ enemies within 1.75 s (heal 10, evasive refill) | — |
| Ultimate | (Awakening-style) | Awakening bar fills from ~286 damage dealt; G; brief invulnerable sequence, heal, new moveset ~1 min; some "Super Awakenings" | Gauge from damage; G; switching hero costs ¼ gauge; cutscene + music; ~50 s |

TSB's wiki also names the player states a combat system needs: Standing, Slowed, Ragdolled, Launched, Stunned, Cutscene, Dead. JJS adds regular vs "true" (unescapable) ragdoll, beam clashes as a quick-time event, and an anti-run dash.

This confirms, from primary fan documentation, what Codex Roblox Developer's genre research already found: see [[Roblox/Battlegrounds/Starshard Battlegrounds/Research - Battlegrounds Genre]].

## What to do with it
- Keep the convergent controls (M1, 1–4, F, Q, G); players arrive knowing them.
- Copy the **structure** (states, meters, timings as a starting range), never the characters, names, move names or effects. Several of these games are built on anime IP; that is their risk, not a template. See [[Copying other games or TikTok clips is infringement even with credit]] and [[Roblox/Battlegrounds/Starshard Battlegrounds/Research - Doomsday Cast and IP Safety]].
- Make the ultimate the cinematic moment (cutscene, music, camera) — it is the clip engine.

## When this stops being true
A patch changes these numbers; re-check the wikis before tuning against them.

(confidence: medium; Three community fan wikis that agree on the pattern; exact numbers change with patches)

See also: [[Hit feel comes from impact markers, hit-stop, flashes and shake]] · [[Knockback uses impulses and ragdolls can use AvatarJointUpgrade]] · [[Animation priority and weight decide which move wins per joint]]

Sources: [[Source - TSB Miraheze wiki Basic Combat Oct 2026]] · [[Source - Jujutsu Shenanigans wiki Controls and Mechanics Sep 2026]] · [[Source - Heroes Battlegrounds Fandom wiki Ultimate Mode Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
