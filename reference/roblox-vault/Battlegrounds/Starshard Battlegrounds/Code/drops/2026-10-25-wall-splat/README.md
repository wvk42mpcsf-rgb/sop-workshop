---
tags: [roblox, starshard-battlegrounds, drop, combat-feel]
owner: "[[Agents/Claude]]"
created: 2026-10-25
status: draft, not run (no Lune/Studio here)
---
# Wall Splat v1: launched fighters slam into walls mid-flight (TSB/JJS feel)

**Why:** with one JJS-style city (Meridian City, playtest-fixes §4), most launches now end against a building. In TSB and JJS a knocked-back fighter who hits a wall **splats** on it (stops dead, crater, shake, a short slump) instead of sliding along it. Today we only have Gap 9a's **WallPin**, which checks for a wall within 4 studs **at hit time** on an M1 finisher. A wall 5–40 studs away does nothing.

**What this adds:** while a victim is in a ragdoll launch, the server casts along the victim's actual motion each Heartbeat. If they hit a wall (not floor or ceiling) faster than `MinSpeed`, they splat once.
- Reuses the existing `WallPinned` status and `Net.WallPin` event, so the client crater, shake and chips are already there. **No new remotes, no new assets, no uploads.**
- No extra damage by default (`Damage = 0`). The stun counts toward the combo cap and AutoBreakFree like the pin.
- Flag **off** (`Enabled = false`) until CRD's TEMP run.

Based on the mirror at master `5c8a078`. Line numbers there; please re-locate on the current branch.

## 1. Config (`src/shared/Config.luau`, next to `WallPin`, ~line 365)
```lua
			-- Wall Splat v1 (2026-10-25 playtest, one city map): a ragdoll launch that meets a wall mid-flight
			-- stops on it as a WallPinned splat (reuses Net.WallPin's client fx). Once per launch.
			WallSplat = {
				Enabled = false, -- off until a TEMP run
				MinSpeed = 35, -- studs/s along the launch when it meets the wall (enders launch at 50-55)
				MaxNormalY = 0.6, -- |normal.Y| above this is a floor/ceiling, not a wall
				Stun = 0.45, -- s splatted (slump), capped by AutoBreakFree like the pin
				Bounce = 3, -- studs/s pushed back off the wall so the rig does not sink in
				Damage = 0, -- extra damage on splat (0 = feel only)
			},
```
Add `WallSplat: SplatConfig` beside `WallPin: PinConfig` in `MovementFeel.luau` (~line 58), with the type
`{ Enabled: boolean, MinSpeed: number, MaxNormalY: number, Stun: number, Bounce: number, Damage: number }`.

## 2. Server watch (`src/server/Services/CombatService.luau`)
Near `knock` (~line 147). `RunService`, `now()` and `fxRecipients` are already in this file (lines 8, 78, 106).
```lua
-- Wall Splat v1: one Heartbeat watch per launched victim; a newer launch (or a KO) replaces/ends it.
local splatWatch: { [Fighter]: RBXScriptConnection } = {}

local function stopSplatWatch(fighter: Fighter)
	local c = splatWatch[fighter]
	if c then
		c:Disconnect()
		splatWatch[fighter] = nil
	end
end

local function watchSplat(victim: Fighter, attacker: Fighter, ragdoll: number)
	local config = movementFeel.WallSplat
	stopSplatWatch(victim)
	if not config.Enabled or ragdoll <= 0 then
		return
	end
	local root = victim.root
	local last = root.Position
	local ends = now() + ragdoll
	splatWatch[victim] = RunService.Heartbeat:Connect(function(dt)
		if now() > ends or victim.state.ko or victim.model.Parent == nil then
			stopSplatWatch(victim)
			return
		end
		local at = root.Position
		local delta = at - last
		last = at
		if dt <= 0 or delta.Magnitude / dt < config.MinSpeed then
			return
		end
		-- Cast a little past this frame's motion so a fast rig doesn't tunnel through a thin wall.
		local wall = Hitboxes.castMap(at - delta, delta * 1.5)
		if not wall or math.abs(wall.Normal.Y) > config.MaxNormalY then
			return
		end
		stopSplatWatch(victim)
		FighterState.addStatus(victim.state, { kind = "WallPinned", duration = config.Stun }, now())
		knock(victim, wall.Normal * config.Bounce, config.Stun, config.Stun)
		if config.Damage > 0 then
			-- Same path as a normal hit's damage so combo scaling, Surge meter and KO stay correct.
			ctx.damage(attacker, victim, config.Damage, "WallSplat")
		end
		Net.WallPin.FireList(
			fxRecipients(wall.Position, { attacker, victim }),
			{ Victim = victim.model, Point = wall.Position, Normal = wall.Normal }
		)
	end)
end
```
**Notes for CRD:**
- `ctx.damage`: use the damage helper `applyHit` uses. With `Damage = 0` that line never runs, so it can wait.
- **Hook:** in `applyHit`'s launch path, right after `knock(victim, velocity, report.ragdoll, report.stun)` (~line 494), add `watchSplat(victim, attacker, report.ragdoll)`. Do **not** call it on the `report.wallPinned` branch (that one already pinned).
- **Cleanup:** call `stopSplatWatch(fighter)` wherever the fighter's other per-fighter tables are cleared (KO/respawn/leave, next to `moveArmor[fighter] = nil` style cleanup).
- If the pin path's Destructible chips (Config `Destructible`, Gap 9b) are thrown server-side, call the same helper with `wall.Instance` here, so a splat on a §6 breakable shop wall chips it too.

**Security:** for players the root position is client-replicated, so a cheater could fake a splat. That only stuns **themselves** (and gives the attacker a free follow-up), so it isn't worth guarding. No speed or position grant is widened: `knock` grants only `Bounce` (3 studs/s).

## 3. Tests
- **Unit (MovementFeel spec):** `Config.WallSplat` exists, `Enabled == false`, `MinSpeed > 0`, `0 < MaxNormalY < 1`, `Stun <= AutoBreakFree`.
- **Scenario `wallsplat.scenario.luau`:** with the flag on:
  1. a Standing Dummy 12 studs in front of a wall, hit with an ender (knockback 55) → within 0.5 s it has `WallPinned`, its speed is under 5, and one `WallPin` event fired.
  2. the same hit with no wall (open Grove) → no `WallPinned`, no event.
  3. a launch straight down onto the floor (normal.Y = 1) → no splat.
  4. a second hit during the watch → only one watch exists (the old one is disconnected).
- **TEMP Studio run:** Meridian City alley (if §4 is in) or the Grove's rock wall: ender a dummy into a wall from 5, 15 and 30 studs. Expect a stop plus crater each time, with console 0/0.

## 4. Order
Apply after playtest-fixes §4 (Meridian City), since that's where it matters. It is independent of every other drop and can go on its own branch, e.g. `codex/v5x-wall-splat`.
