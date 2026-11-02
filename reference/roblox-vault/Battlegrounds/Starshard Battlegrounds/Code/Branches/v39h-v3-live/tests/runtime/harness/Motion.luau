-- A simulated owning client for server-sent movement. Players own their character physics in Roblox, so the
-- server only sends Net.Lunge (velocity for a duration; Controllers/Motion drives it with an unlimited-force
-- LinearVelocity) and the client moves. This replays that:
--   * while a lunge is active the root moves exactly as commanded with NO collision (the worst case: a
--     max-force mover can tunnel), and every frame checks the body (feet, waist, head) against the map;
--   * after the lunge the body keeps its velocity and falls under gravity, stopped by walls, ceilings and
--     floors (normal Roblox physics), so launches show where they really land.
-- Anything the server-commanded motion put inside or through map geometry is recorded in `clips`.
local roblox = require("@lune/roblox")

local Vector3 = roblox.Vector3
local CFrame = roblox.CFrame

local BODY = { -1.8, 0, 2.2 } -- feet, waist, head offsets from the root (root sits 3 studs above the floor)

local Motion = {}

function Motion.install(world: any): any
	local state = { clips = {}, lunges = {}, movers = {}, velocity = {}, maxY = -math.huge, landed = {} }

	local function characters(): { any }
		local list = {}
		for _, player in world.game:GetService("Players"):GetPlayers() do
			if player.Character then
				table.insert(list, player.Character)
			end
		end
		return list
	end

	local function params(): any
		local p = world.globals.RaycastParams.new()
		local exclude = characters()
		local effects = world.workspace:FindFirstChild("Effects")
		if effects then
			table.insert(exclude, effects)
		end
		p.FilterDescendantsInstances = exclude
		return p
	end

	local function cast(from: any, direction: any): any?
		if direction.Magnitude < 1e-6 then
			return nil
		end
		return world.workspace:Raycast(from, direction, params())
	end

	-- Map parts (anything queryable that isn't a character or an effect) that contain `point`.
	local function inside(point: any): any?
		local skip = characters()
		for _, part in world.workspace:GetDescendants() do
			if part:IsA("BasePart") and part.CanQuery ~= false and part.ClassName ~= "Terrain" then
				local ours = false
				for _, model in skip do
					if part:IsDescendantOf(model) then
						ours = true
						break
					end
				end
				local effects = world.workspace:FindFirstChild("Effects")
				if not ours and not (effects and part:IsDescendantOf(effects)) then
					local localPoint = part.CFrame:PointToObjectSpace(point)
					local half = part.Size / 2
					if
						math.abs(localPoint.X) < half.X - 1e-3
						and math.abs(localPoint.Y) < half.Y - 1e-3
						and math.abs(localPoint.Z) < half.Z - 1e-3
					then
						return part
					end
				end
			end
		end
		return nil
	end
	state.inside = inside

	world.onSend = function(name: string, to: any, data: any)
		if name ~= "Lunge" or type(to) == "string" or not to.Character then
			return
		end
		local root = to.Character:FindFirstChild("HumanoidRootPart")
		local duration = math.clamp(data.Duration, 0.05, 1) -- the same clamp as Controllers/Motion
		state.movers[to] = { velocity = data.Velocity, untilTime = world.now + duration }
		table.insert(state.lunges, {
			player = to,
			velocity = data.Velocity,
			duration = duration,
			at = world.now,
			from = root.Position,
		})
	end

	local function moveTo(root: any, character: any, position: any)
		character:PivotTo(CFrame.new(position) * root.CFrame.Rotation)
	end

	table.insert(world.preStep, function(dt: number)
		local gravity = world.workspace.Gravity
		for _, player in world.game:GetService("Players"):GetPlayers() do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not root then
				continue
			end
			local position = root.Position
			local mover = state.movers[player]
			if mover and world.now <= mover.untilTime + 1e-9 then
				-- Commanded motion: exactly as sent, no collision.
				local nextPosition = position + mover.velocity * dt
				for _, offset in BODY do
					local from = position + Vector3.new(0, offset, 0)
					local to = nextPosition + Vector3.new(0, offset, 0)
					local through = cast(from, to - from)
					local within = inside(to)
					if through or within then
						table.insert(state.clips, {
							at = world.now,
							offset = offset,
							position = to,
							part = (through and through.Instance or within).Name,
						})
					end
				end
				moveTo(root, character, nextPosition)
				state.velocity[player] = mover.velocity
				if world.now + dt > mover.untilTime then
					state.movers[player] = nil
				end
			elseif state.velocity[player] then
				-- Free flight: momentum and gravity, stopped by geometry.
				local velocity = state.velocity[player] - Vector3.new(0, gravity * dt, 0)
				local horizontal = Vector3.new(velocity.X, 0, velocity.Z) * dt
				for _, offset in BODY do
					if cast(position + Vector3.new(0, offset, 0), horizontal) then
						horizontal = Vector3.zero
						velocity = Vector3.new(0, velocity.Y, 0)
						break
					end
				end
				local dy = velocity.Y * dt
				local nextPosition = position + horizontal
				if dy > 0 then
					if cast(nextPosition + Vector3.new(0, 2.6, 0), Vector3.new(0, dy + 0.1, 0)) then
						dy = 0
						velocity = Vector3.new(velocity.X, 0, velocity.Z)
					end
					nextPosition += Vector3.new(0, dy, 0)
				else
					local floor = cast(nextPosition, Vector3.new(0, dy - 3, 0))
					if floor then
						nextPosition = Vector3.new(nextPosition.X, floor.Position.Y + 3, nextPosition.Z)
						velocity = nil
						state.landed[player] = nextPosition
					else
						nextPosition += Vector3.new(0, dy, 0)
					end
				end
				state.velocity[player] = velocity
				moveTo(root, character, nextPosition)
			end
			state.maxY = math.max(state.maxY, root.Position.Y)
		end
	end)
	return state
end

return Motion
