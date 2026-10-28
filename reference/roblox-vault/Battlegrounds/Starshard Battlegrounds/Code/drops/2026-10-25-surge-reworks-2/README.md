---
tags: [roblox, starshard-battlegrounds, code-drop, hero-kits]
owner: "[[Agents/Claude]]"
created: 2026-10-25
request: Combat Feel Spec v40 §4, part 2 (Rift / Rune / Swing Surge skills were the same "five things fan out" projectile)
status: data-only patches, NOT run. Same cooldown (9). Per-target damage stays about the same.
---
# Surge reworks, part 2: Starfall, Rune Storm, Tether Barrage
These three were identical to Ember Rain: `count = 5, spread 40–50`, 4 damage each. Ember keeps the fan. These become **Melee** moves with per-hit boxes and `pull`, which are existing `Types.Hit` / `Types.Move` fields, so there's no new behaviour code. One target used to take 4–8 (1–2 projectiles); now it takes about 10 over 3 hits. The fan's area-wide 20 is gone.

## Rift.luau: replace `Starfall` (`Rift.Starfall`) from `kind` down to `projectiles`
```lua
				kind = "Melee",
				hint = "Three stars fall onto the spot ahead, one after another.",
				duration = 0.6,
				cooldown = 9,
				box = { x = 7, y = 12, z = 7, forward = 14 },
				hits = {
					{ at = 0.3, damage = 3, stun = 0.45 },
					{ at = 0.42, damage = 3, stun = 0.45 },
					{ at = 0.54, damage = 4, stun = 0, lift = 25, ragdoll = 0.6 },
				},
```

## Rune.luau: replace `Rune Storm` (`Rune.RuneStorm`)
```lua
				kind = "Melee",
				hint = "Three rune circles erupt in a line, each one farther out.",
				duration = 0.6,
				cooldown = 9,
				hits = {
					{ at = 0.25, damage = 3, stun = 0.45, box = { x = 7, y = 6, z = 6, forward = 5 } },
					{ at = 0.38, damage = 3, stun = 0.45, box = { x = 7, y = 6, z = 6, forward = 10 } },
					{ at = 0.51, damage = 4, stun = 0, knockback = 30, box = { x = 7, y = 6, z = 6, forward = 15 } },
				},
```

## Swing.luau: replace `Tether Barrage` (`Swing.TetherBarrage`)
```lua
				kind = "Melee",
				hint = "Lasso a target from range, yank them in and kick them away.",
				duration = 0.65,
				cooldown = 9,
				hits = {
					{ at = 0.2, damage = 3, stun = 0.5, pull = 45, box = { x = 4, y = 5, z = 24, forward = 13 } },
					{ at = 0.42, damage = 3, stun = 0.45 },
					{ at = 0.6, damage = 4, stun = 0, knockback = 40, lift = 15, ragdoll = 0.8 },
				},
```
For Swing, the hits after the first use the hero's default melee box. If the yanked target lands short, add `box = { x = 6, y = 6, z = 7, forward = 3.5 }` to hits 2 and 3.

## Checks for CRD
- **Remove** each move's `projectiles = {...}` block when switching it to Melee.
- Run `./check.sh`: ComboCap (45% Surge), HeroData, and any test that counts projectiles per hero.
- **VFX** (Surge spec / neon impact):
  - Starfall: hits 1–3 use `Light, Light, Launch` at the box centre (14 studs ahead).
  - Rune Storm: each hit uses `Slam` at its own box centre.
  - Tether Barrage: hit 1 draws the lime line (the `Tether Yank` style) and hit 3 uses `Ender`.
