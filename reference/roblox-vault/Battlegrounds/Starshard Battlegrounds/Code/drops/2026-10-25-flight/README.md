---
tags: [roblox, starshard-battlegrounds, code-drop, movement, feel]
owner: "[[Agents/Claude]]"
created: 2026-10-25
request: Lead Dev's playtest 2026-10-25 ("when you fly, maybe use your powers to shoot down instead of just shooting straight. Like, having more control over what's going on.")
status: patch only, NOT run. Written against master 5c8a078. Pairs with playtest-fixes §3 (free aim) and §5 (air variants).
---
# Flight v1: fly the Hover moves (rise, dive, follow the camera)
**Today:** Hover moves (Ember **Flare Hover** 3 s, Steel **Thruster Hover** 2.5 s, Swing's 2 s) hop about 8 studs, then only *hold altitude* (falling at no more than 2 studs/s). You can drift at walk speed but can't climb, dive or steer in 3D, so "flying" feels stuck. With free aim you *can* now shoot down, but there's little reason to be up there.

**Flight v1:** while Hover is active,
- **Jump held** (Space; the jump button on phones) climbs at 12 studs/s.
- **Ctrl held** (or the crouch button on gamepad) dives at 30 studs/s.
- **Moving with neither held:** you climb or sink with the camera pitch. Look up and fly up, look down and swoop down, at up to 18 studs/s. Stop moving and you hold height, as today.
- Horizontal speed stays the hero's walk speed (no new horizontal grant), so dashes and rushes are unchanged.

The climb is granted by the server, so the movement guard never flags it. Falling is never limited by the guard. **Flight ends with the status** (the existing timer), so you then fall and can use the air variants on the way down.

## 1. `src/shared/Config.luau`
```lua
	-- Flight v1 (playtest 2026-10-25): steering while a Hover status is active (client Controllers/Motion). The server
	-- grants RiseSpeed x duration of climb when the status starts (CombatService.startMove), so climbing is legal.
	Flight = {
		Enabled = true,
		RiseSpeed = 12, -- studs/s while Jump is held
		DiveSpeed = 30, -- studs/s while Ctrl is held
		PitchSpeed = 18, -- studs/s x camera pitch (sin) while moving with neither held
	},
```

## 2. `src/server/Services/CombatService.luau`, `startMove`
Right after `FighterState.addStatus(fighter.state, move.selfStatus, t)`:
```lua
		if move.selfStatus.kind == "Hover" and Config.Flight.Enabled then
			-- Flight v1: the climb a flier may do during the hover, granted like any other server-approved motion.
			Fighter.allowSpeed(fighter, Vector3.new(0, Config.Flight.RiseSpeed, 0), move.selfStatus.duration, t)
		end
```
- `allowSpeed` turns this into a rise of `RiseSpeed × duration` (36 studs for Ember), reachable at RiseSpeed. That uses the same R105 driven-rise rule as every launch, with no horizontal distance.
- **Flying higher than that, or faster upward, is still a guard strike.** Pitch climbing is capped at 18 × sin(pitch) ≤ 18 studs/s, and the grant's `availableRise` limits how much height is available by each moment. **Check:** a pitch climb at 18 for the whole hover would need 54 studs, but the grant gives 36. The client clamps this too (below), so honest play never exceeds it.

## 3. `src/client/Controllers/Motion.luau`, the Hover Heartbeat (~line 324)
- Add `local UserInputService = game:GetService("UserInputService")` at the top.
- Add a per-hover budget next to `ragdollToken`: `local climbed, hoverStartY = 0, nil :: number?`.
- Replace the `if force then ... end` block with:
```lua
		if force then
			force.Force = Vector3.new(0, root.AssemblyMass * workspace.Gravity * 0.98, 0)
			local velocity = root.AssemblyLinearVelocity
			local flight = Config.Flight
			if not flight.Enabled then
				if velocity.Y < -2 then
					root.AssemblyLinearVelocity = Vector3.new(velocity.X, -2, velocity.Z)
				end
				return
			end
			-- Flight v1: Jump climbs, Ctrl dives, moving follows the camera's pitch; otherwise hold height.
			local camera = workspace.CurrentCamera
			local vertical = 0
			if humanoid.Jump or UserInputService:IsKeyDown(Enum.KeyCode.Space) then
				vertical = flight.RiseSpeed
			elseif UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then -- no ButtonL2: L2 is Block in Input.luau; gamepad dives by looking down (fixed 3:30 PM per Roblox Dev)
				vertical = -flight.DiveSpeed
			elseif humanoid.MoveDirection.Magnitude > 0.1 and camera then
				vertical = math.clamp(camera.CFrame.LookVector.Y * flight.PitchSpeed, -flight.DiveSpeed, flight.RiseSpeed)
			end
			-- Never climb past the server's grant (RiseSpeed x the hover's duration, from where the hover began).
			hoverStartY = hoverStartY or root.Position.Y
			local ceiling = (hoverStartY :: number) + flight.RiseSpeed * hoverLength()
			if vertical > 0 and root.Position.Y >= ceiling then
				vertical = 0
			end
			root.AssemblyLinearVelocity = Vector3.new(velocity.X, vertical, velocity.Z)
		end
```
- **`hoverLength()`** returns the Hover status duration:
  - It isn't in `FighterState` on the client, so read it from the hero data. Add `local function hoverLength(): number`: find the `selfStatus.kind == "Hover"` skill of `State.fighter:get().Hero` through `HeroRegistry.get`, and fall back to 2.
  - Reset `hoverStartY = nil` when the force is destroyed (`elseif not hovering and force then`).
  - `hoverStartY` is taken *after* the hop (the first frame the force exists). The hop has its own grant, so the ceiling is conservative.
- `humanoid.Jump` is true while the jump button is held on phones and gamepads. In the air it does nothing else, so reading it is safe.

## 4. Hints (the HUD and the picker)
- Ember `Flare Hover` hint: `"Fly for 3 s: hold Jump to climb, Ctrl to dive, or steer with the camera."`
- Steel and Swing: the same wording with their own durations.

## Studio check (Training Grove)
1. Ember: Flare Hover, hold Space. You should climb steadily and stop climbing at about 36 studs. Then press Ember Shot while looking down at a dummy: the embers go down (§3) and splash (§3 GroundSplash).
2. Look down and walk forward: you swoop down. Hold Ctrl: you dive fast.
3. Before the hover ends, press Comet Dive while airborne: Meteor Drop (§5) crashes down where you aim.
4. Server output: **no MoveGuard strikes** during any of the above. Also try a scripted climb past 36 studs, which **must** strike.
