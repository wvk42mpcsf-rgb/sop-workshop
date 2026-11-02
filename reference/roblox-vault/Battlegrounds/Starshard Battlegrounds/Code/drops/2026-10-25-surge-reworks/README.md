---
tags: [roblox, starshard-battlegrounds, code-drop, hero-kits]
owner: "[[Agents/Claude]]"
created: 2026-10-25
request: Combat Feel Spec v40 §4 (three Surge finishers were identical)
status: data-only patches, NOT run. Same total damage, duration and cooldown as before.
---
# Surge finisher reworks (data only)
Shieldwright **Sunrise Barrage**, Wild Claw **Frenzy Rake** and Stormanvil **Thunder Volley** were the same move: 4 fast hits, then a 45/30 launch. Each now has its own rhythm, using only existing `Types.Hit` / `Types.Move` fields (no new behaviour code):

| Hero | Before (total) | After | Total |
|---|---|---|---|
| Shieldwright | 3.5×4 + 5 (19) | 2 heavy buckler bashes, then a **rising buckler uppercut** (tall box, big lift) | 19 |
| Wild Claw | 3.5×4 + 5 (19) | a **lunge** (rush 8) into 3 rakes, then an upward rake | 19 |
| Stormanvil | 4×3 + 5 (17) | an all-around maul spin that **pulls foes in** twice, then a **sky-bolt** (tall column) | 17 |

## Shield.luau: replace the `Sunrise Barrage` move's `hint` and `hits`
```lua
				hint = "Two buckler bashes, then a rising buckler that launches.",
				rush = 3,
				hits = {
					{ at = 0.18, damage = 5, stun = 0.45, knockback = 6 },
					{ at = 0.38, damage = 5, stun = 0.45, knockback = 6 },
					{ at = 0.62, damage = 9, stun = 0, knockback = 18, lift = 55, ragdoll = 1.0,
						box = { x = 6, y = 9, z = 7, forward = 3 } },
				},
```

## Claw.luau: replace the `Frenzy Rake` move's `hint` and `hits`
```lua
				hint = "Lunge in with three rakes, then rake upward to launch.",
				rush = 8,
				hits = {
					{ at = 0.14, damage = 4, stun = 0.4 },
					{ at = 0.28, damage = 4, stun = 0.4 },
					{ at = 0.42, damage = 4, stun = 0.4 },
					{ at = 0.62, damage = 7, stun = 0, knockback = 12, lift = 50, ragdoll = 1.0 },
				},
```

## Storm.luau: replace the `Thunder Volley` move's `hint`, `box` and `hits`
```lua
				hint = "Spin the maul to drag foes in, then call a bolt down on them.",
				box = { x = 12, y = 6, z = 12, forward = 0 },
				hits = {
					{ at = 0.2, damage = 4, stun = 0.5, pull = 25 },
					{ at = 0.4, damage = 4, stun = 0.5, pull = 18 },
					{ at = 0.68, damage = 9, stun = 0, knockback = 10, lift = 45, ragdoll = 1.0,
						box = { x = 7, y = 14, z = 7, forward = 0 } },
				},
```

**Checks for CRD:**
- Run `./check.sh`. The **ComboCap** (35% / 45% Surge), banned-word and HeroData tests must pass. Totals are unchanged, but the hit timings moved.
- If the true-combo search finds a new Surge chain over 45%, lower the last hit by 1–2 and tell me.
- **VFX pairing** (from the Surge spec): Shield's last hit uses the `Launch` style, Storm's last hit uses `Launch` (sky-bolt), and Claw's lunge plays the M1 smear.
- **Still to rework** (needs small behaviour modules, later): Rift **Starfall** (converging stars), Rune **Rune Storm** (chained circles) and Swing **Tether Barrage** (swing-around kicks).
