---
tags: [roblox, starshard-battlegrounds, code-drop, movement, feel]
owner: "[[Agents/Claude]]"
created: 2026-10-25
request: Lead Dev's playtest 2026-10-25 ("more control"); TSB parity (TSB wiki Techniques, via Playwright: "Curve Dash", loop dashes, "Uppercut Dash ... loop back directly below them")
status: patch only, NOT run. Written against master 5c8a078. Touches the movement guard, so it needs check.sh plus the MoveGuard spec cases below before anything else.
---
# Curve dash: steer side and back dashes with the camera (TSB loop dash)
**Problem:** in TSB the side dash is the core movement tool, and players **curve** it by turning the camera mid-dash. The "loop dash" around an opponent is the base of most TSB techs. Starshard's side and back dashes are a fixed straight line (`Motion.drive` locks `along`).

**Fix (two parts):**
- **Client:** the predicted side or back dash re-aims each frame toward "the same dash direction, relative to where the camera now looks". It turns at most `TurnRate` °/s and `TurnMax` ° in total. The distance travelled stays the same.
- **Server:** a dash grant gets a `spread` angle. The guard accepts a displacement within ±spread of the grant's direction, still capped at the granted distance.
  - **Safety:** a grant can never carry anyone farther than before; it can only bend.
  - **Scope:** the forward dash (an attack with a server-side strike box) is **not** steerable, and neither are knocks and lunges.

## 1. `src/shared/Logic/MoveGuard.luau`
- **`Grant` type:** add `spread: number, -- R-curve-dash: radians either side of (dirX, dirZ) the displacement may bend (0 = straight)`.
- **`MoveGuard.grant(...)`:**
  - Add a last parameter `spread: number?`.
  - Add it to the NaN/inf check list: `local bend = math.clamp(spread or 0, 0, math.rad(60))`, and include `bend` in `values`.
  - Store `spread = bend` in the inserted table.
- **`fitHorizontal`:** replace the body of the `if available > grant.usedDistance then` block with:
```lua
			local unused = (available - grant.usedDistance) * tolerance
			local dirX, dirZ = grant.dirX, grant.dirZ
			if grant.spread > 0 then
				-- Curve dash: use the grant along the rest's own direction if it is within the spread, else along the
				-- nearest edge of the spread. Distance is still capped at `unused`, so it only bends, never extends.
				local restLength = math.sqrt(restX * restX + restZ * restZ)
				if restLength > 1e-6 then
					local ux, uz = restX / restLength, restZ / restLength
					local angle = math.atan2(dirX * uz - dirZ * ux, dirX * ux + dirZ * uz)
					local bent = math.clamp(angle, -grant.spread, grant.spread)
					local c, s = math.cos(bent), math.sin(bent)
					dirX, dirZ = dirX * c - dirZ * s, dirX * s + dirZ * c
				end
			end
			local along = restX * dirX + restZ * dirZ
			local take = math.clamp(along, 0, unused)
			restX -= dirX * take
			restZ -= dirZ * take
			uses[index] = take / tolerance
```
- **New cases in `tests/MoveGuard.spec.luau`:**
  - `spread 0 behaves exactly as before`: same input and output as an existing straight-grant case.
  - `spread 30°: a 12-stud displacement 25° off the grant fits fully` (excess 0).
  - `spread 30°: 50° off only fits along the 30° edge`: excess > 0, and the fitted offset lies on the edge.
  - `spread never adds distance`: 14 studs straight along a 12-stud grant with spread still has excess ≈ 14 − 12 × tolerance − walk.

## 2. `src/server/Combat/Fighter.luau`, `allowSpeed`
- Add a last parameter `spread: number?`.
- Pass it as the last argument of `MoveGuard.grant(...)`, after the `flatSpeed` expression.

## 3. `src/server/Services/CombatService.luau`
- **`push`:** add a last parameter `spread: number?` and pass it: `Fighter.allowSpeed(fighter, velocity, duration, t, nil, nil, lead, spread)`.
- **`CombatService.dash`:** change the push line to:
```lua
	-- Curve dash: side / back dashes may bend (the client steers them with the camera); the forward dash strike may not.
	local spread = if direction ~= 0 and steer.Enabled then math.rad(steer.TurnMax / 2 + steer.Margin) else nil
	push(fighter, world * (distance / Config.Dash.Duration), Config.Dash.Duration, lead, spread)
```
  with `local steer = movementFeel.Dash.Steer` next to the other `movementFeel` locals.
- **Why half of TurnMax:** a steady turn of θ in total ends at a chord θ/2 off the start direction. `Margin` covers the uneven turns a player makes.

## 4. `src/shared/Config.luau`, `Feel.Movement.Dash` (line ~321)
```lua
				-- Curve dash (TSB loop dash; playtest 2026-10-25): a side / back dash turns with the camera, at most
				-- TurnRate deg/s and TurnMax deg in all; the server bends that dash's grant by TurnMax / 2 + Margin.
				Steer = { Enabled = true, TurnRate = 360, TurnMax = 80, Margin = 12 },
```
- Add the `Steer` field to `MovementFeel.MovementConfig`'s Dash type.

## 5. `src/client/Controllers/Motion.luau`
- **`drive`:** add a last parameter `steer: (() -> Vector3?)?`. Inside the `if capOnEnd and speed > 1 then` block:
  - Make `along` reassignable. It's already a local from the multiple assignment, so this is fine.
  - Replace the travelled measure, so a curving path still counts its full length:
```lua
		local travelledSum, lastPosition, turned = 0, root.Position, 0
```
  - In the Heartbeat callback, replace `local travelled = (root.Position - start):Dot(along)` with:
```lua
			if steer then
				local want = steer()
				if want and want.Magnitude > 1e-3 then
					local angle = math.atan2(along:Cross(want).Y, along:Dot(want))
					local limit = math.min(math.rad(steerConfig.TurnRate) * dt, math.rad(steerConfig.TurnMax) - turned)
					local step = math.clamp(angle, -limit, limit)
					if math.abs(step) > 1e-4 then
						along = CFrame.Angles(0, step, 0):VectorToWorldSpace(along)
						turned += math.abs(step)
					end
				end
			end
			travelledSum += (root.Position - lastPosition):Dot(along)
			lastPosition = root.Position
			local travelled = travelledSum
```
  - `start` becomes unused in that block, so remove it from the `local start, along, distance =` line.
  - With `steer == nil`, the summed dot products equal the old single dot product, so straight dashes are unchanged.
- **Top of the file:** add `local steerConfig = dashConfig.Steer`.
- **`predictDash`:** pass a steer function when steering is on:
```lua
	local steer = if steerConfig.Enabled
		then function(): Vector3?
			local camera = workspace.CurrentCamera
			if not camera then
				return nil
			end
			local look = camera.CFrame.LookVector
			local world = MovementFeel.dashVector(direction, feel(Vector3.new(look.X, 0, look.Z)))
			local flat = Vector3.new(world.x, 0, world.z)
			return if flat.Magnitude > 1e-3 then flat.Unit else nil
		end
		else nil
	predictedMover = drive(root, velocity, Config.Dash.Duration, lungeToken, true, steer)
```
  - `MovementFeel.dashVector` already maps "left / right / back of this look" to a world direction.
  - Turning the camera to the right during a right dash curves you around in front of the target. That's the loop.
- **Server echo (`Net.Lunge`):** an adopted echo doesn't start a second drive (unchanged), so the steered mover keeps running.

## Studio check
1. Side dash past the Standing dummy while turning the camera toward it. You should arc around it (up to 80°) and land beside or behind it. There should be **no rubber-band** and no guard strike in the output.
2. Back dash while turning the camera: it curves the same way.
3. The forward dash still goes straight, and its strike still lands.
4. Exploit check: a speed hack (the existing MoveGuard runtime scenario) still strikes, with Steer ON and OFF. (Corrected 3:30 PM per Roblox Dev: a dash spoofed 60° off is clamped in the fit but is **not** a strike, since its ~1.7-stud excess past the 52° edge is inside Slack; master gives 0 strikes for it too.)
