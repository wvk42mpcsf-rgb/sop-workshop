--!strict
-- The owning client's side of server-approved movement. Players own their character physics, so the server
-- sends Lunge (dash/rush) and Knockback (launch, stun, ragdoll) and this applies them. The server's movement
-- guard only allows these bursts because it sent them. Also keeps Cinderstreak afloat while Hover is active.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Dash = require(ReplicatedStorage.Shared.Logic.Dash)
local DashCap = require(ReplicatedStorage.Shared.Logic.DashCap)
local MovementFeel = require(ReplicatedStorage.Shared.Logic.MovementFeel)
local Net = require(script.Parent.Parent.Net)
local State = require(script.Parent.Parent.State)

local Motion = {}

local player = Players.LocalPlayer
local ragdollToken = 0
local lungeToken = 0
-- codex/movement-optin gap 2: the side / back dash this client started before the server answered.
local dashConfig = (Config.Feel.Movement :: MovementFeel.MovementConfig).Dash
local predictions = MovementFeel.new()
local predictedMover: LinearVelocity? = nil
-- R258: the rig the prediction was started on. Its origin is only ever written back to this same root, so a
-- stale prediction can never move a replacement rig (respawn / hero swap).
local predictedRoot: BasePart? = nil
-- R437: this controller's one active drive, including authoritative lunges.
-- Interrupted cleanup never caps velocity: the incoming knockback owns that velocity.
local activeStop: ((boolean?) -> ())? = nil
local function stopDrive()
	local stop = activeStop
	if stop then
		stop(true)
	end
end
local function handoverEnabled(): boolean
	return Config.Feel.MotionHandover.Enabled
end

local function parts(): (Humanoid?, BasePart?)
	local character = player.Character
	if not character then
		return nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	return humanoid, if root and root:IsA("BasePart") then root else nil
end

-- codex/dash-cap: when a lunge's push ends, the body keeps at most walking speed (no 5-6 stud coast past the
-- dash's distance). Vertical speed is kept. Not while ragdolled (a knock owns the body then) or KO'd.
local function capRelease(root: BasePart)
	local character = root.Parent
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or humanoid:GetState() == Enum.HumanoidStateType.Physics then
		return
	end
	local v = root.AssemblyLinearVelocity
	local x, y, z = DashCap.release(v.X, v.Y, v.Z, humanoid.WalkSpeed)
	if x ~= v.X or z ~= v.Z then
		root.AssemblyLinearVelocity = Vector3.new(x, y, z)
	end
end

-- `capOnEnd` (codex/dash-cap): a lunge (dash, rush, M1 step) caps the speed it leaves behind at WalkSpeed. A
-- knockback's short drive does not: its slide is part of the hit (the server grants Movement.ImpulseMomentum).
local function drive(
	root: BasePart,
	velocity: Vector3,
	duration: number,
	_token: number,
	capOnEnd: boolean?
): LinearVelocity
	if handoverEnabled() then
		stopDrive()
	end
	local attachment = root:FindFirstChild("MotionAttachment") :: Attachment?
	if not attachment then
		local created = Instance.new("Attachment")
		created.Name = "MotionAttachment"
		created.Parent = root
		attachment = created
	end
	local old = root:FindFirstChild("MotionVelocity")
	if old then
		old:Destroy()
	end
	local mover = Instance.new("LinearVelocity")
	mover.Name = "MotionVelocity"
	mover.Attachment0 = attachment
	mover.RelativeTo = Enum.ActuatorRelativeTo.World
	mover.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	mover.MaxForce = math.huge
	mover.VectorVelocity = velocity
	mover.Parent = root
	local byDistance: RBXScriptConnection? = nil
	local function finish(interrupted: boolean?)
		if activeStop == finish then
			activeStop = nil
		end
		if byDistance then
			byDistance:Disconnect()
			byDistance = nil
		end
		if mover.Parent then
			mover:Destroy()
			if capOnEnd and not interrupted then
				capRelease(root)
			end
		end
	end
	if handoverEnabled() then
		activeStop = finish
	end
	local flat = Vector3.new(velocity.X, 0, velocity.Z)
	local speed = flat.Magnitude
	if capOnEnd and speed > 1 then
		-- codex/dash-distance: a lunge's push stops once it has covered speed x duration along its own direction,
		-- checked every Heartbeat; its last frame is slowed to land on the distance. Blocked by a wall it never
		-- gets there; the blocked check below (or the timer) ends it.
		-- codex/dash-blocked: it also stops after DashCap.BLOCKED_FRAMES frames in a row that barely moved (a hedge
		-- or wall), instead of shoving into it until the timer.
		-- It also looks ahead along its path each frame (DashCap.wallSpeed) and stops short of anything solid.
		local start, along, distance = root.Position, flat / speed, speed * duration
		local lastTravelled, commanded, stuck = nil :: number?, speed, 0
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { root.Parent :: Instance }
		params.RespectCanCollide = true
		local function clear(want: number, dt: number): number?
			local hit = workspace:Raycast(root.Position, along * DashCap.lookahead(want, dt), params)
			return if hit then DashCap.wallSpeed(want, hit.Distance, dt) else want
		end
		local first = clear(speed, 1 / 60)
		if first ~= speed then
			commanded = first or 0
			mover.VectorVelocity = along * commanded + Vector3.new(0, velocity.Y, 0)
		end
		byDistance = RunService.Heartbeat:Connect(function(dt: number)
			if not mover.Parent then
				finish()
				return
			end
			local travelled = (root.Position - start):Dot(along)
			if lastTravelled then
				stuck = if DashCap.blocked(travelled - lastTravelled, commanded, dt) then stuck + 1 else 0
				if stuck >= DashCap.BLOCKED_FRAMES then
					finish()
					return
				end
			end
			lastTravelled = travelled
			local nextSpeed = DashCap.pushSpeed(travelled, distance, speed, dt)
			if nextSpeed then
				nextSpeed = clear(nextSpeed, dt)
			end
			if nextSpeed then
				commanded = nextSpeed
				mover.VectorVelocity = along * nextSpeed + Vector3.new(0, velocity.Y, 0)
			else
				finish()
			end
		end)
	end
	-- Each lunge owns its mover, so it always ends after its duration (token kept for debugging).
	task.delay(duration, finish)
	return mover
end

local function setRagdoll(humanoid: Humanoid, on: boolean)
	if on then
		humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
		humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	else
		humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, true)
		if humanoid:GetState() == Enum.HumanoidStateType.Physics and humanoid.Health > 0 then
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end
end

local function feel(v: Vector3): MovementFeel.V3
	return MovementFeel.v(v.X, v.Y, v.Z)
end

local function networkPing(): number
	local ok, ping = pcall(function()
		return player:GetNetworkPing()
	end)
	return if ok and type(ping) == "number" then ping * 2 else 0 -- one way -> round trip
end

-- R258: the single ownership handover. Any authoritative motion that supersedes a predicted dash (a hit,
-- Knockback, ragdoll or stun, a Lunge that is not its echo, KO, a new rig) drops the pending expiry and stops
-- the predicted mover BEFORE the new motion is applied, so the expiry can never rewind it to the old origin and
-- the predicted LinearVelocity can never fight the authoritative launch.
local function releasePrediction()
	MovementFeel.cancel(predictions)
	local mover = predictedMover
	predictedMover = nil
	predictedRoot = nil
	if mover and mover.Parent then
		mover:Destroy()
	end
end

-- Gap 2: start a side / back dash on the press. Only when the server would accept it as far as this client
-- knows (fighter free or blocking, that dash's cooldown done, nothing pending); the server still decides, and a
-- refused dash is put back by the Heartbeat below. The forward dash (an attack) is never predicted.
function Motion.predictDash(direction: number, aim: Vector3): boolean
	if not MovementFeel.predictsDash(direction, dashConfig) or predictions.pending ~= nil then
		return false
	end
	local fighter = State.fighter:get()
	local humanoid, root = parts()
	if not (fighter and humanoid and root) or humanoid.Health <= 0 then
		return false
	end
	if fighter.Phase ~= 0 and fighter.Phase ~= 1 then
		return false
	end
	local left = fighter.Cooldowns[Dash.cooldownKey(direction)]
	if left ~= nil and left - (os.clock() - fighter.ReceivedAt) > 0 then
		return false
	end
	local world = MovementFeel.dashVector(direction, feel(aim))
	local speed = Dash.distance(direction, fighter.Hp, Config.Fighter.MaxHealth) / Config.Dash.Duration
	local velocity = Vector3.new(world.x, 0, world.z) * speed
	lungeToken += 1
	predictedMover = drive(root, velocity, Config.Dash.Duration, lungeToken, true)
	predictedRoot = root
	MovementFeel.predict(
		predictions,
		"Dash",
		feel(velocity),
		feel(root.Position),
		os.clock(),
		networkPing(),
		dashConfig
	)
	State.dashIntent:fire(direction)
	return true
end

function Motion.start()
	Net.Lunge.On(function(data)
		local _, root = parts()
		if not root then
			return
		end
		if MovementFeel.adopt(predictions, feel(data.Velocity), os.clock(), dashConfig) then
			-- Gap 2: the server's echo of the dash we are already doing (no second drive). The mover keeps
			-- running out its own timer but stays tracked, so a later hit can still stop it.
			return
		end
		releasePrediction() -- R258: a Lunge that is not the echo supersedes the prediction
		lungeToken += 1
		drive(root, data.Velocity, math.clamp(data.Duration, 0.05, 1), lungeToken, true)
	end)

	Net.Knockback.On(function(data)
		if handoverEnabled() then
			stopDrive()
		end
		-- R258: every authoritative Knockback (hit, stun, ragdoll, or the recover/stop) supersedes a predicted dash.
		releasePrediction()
		local humanoid, root = parts()
		if not (humanoid and root) then
			return
		end
		local stopped = data.Velocity.Magnitude < 0.01 and data.Ragdoll <= 0 and data.Stun <= 0
		if stopped then
			-- Recover now (Break Free, automatic break, or the ragdoll ended early on the server).
			ragdollToken += 1
			setRagdoll(humanoid, false)
			return
		end
		if data.Ragdoll > 0 then
			ragdollToken += 1
			local token = ragdollToken
			setRagdoll(humanoid, true)
			root.AssemblyLinearVelocity = data.Velocity
			task.delay(data.Ragdoll, function()
				if token == ragdollToken then
					setRagdoll(humanoid, false)
				end
			end)
		elseif data.Velocity.Magnitude > 0 then
			lungeToken += 1
			drive(root, data.Velocity, 0.12, lungeToken)
		end
	end)

	-- Gap 2: a predicted dash the server never echoed was refused: stop it and stand back where it started
	-- (the server's movement guard holds its last legal spot and forgives that trip for a short window).
	RunService.Heartbeat:Connect(function()
		local pending = predictions.pending
		if pending then
			-- R258: KO, a new rig, or a server snapshot (received after the press) in a phase only the server
			-- moves the body in also supersede the prediction, even if their Knockback has not arrived yet.
			local humanoid, root = parts()
			local fighter = State.fighter:get()
			if
				not (humanoid and root)
				or humanoid.Health <= 0
				or root ~= predictedRoot
				or (fighter ~= nil and fighter.ReceivedAt > pending.at and MovementFeel.supersedingPhase(fighter.Phase))
			then
				releasePrediction()
				return
			end
		end
		local refused = MovementFeel.expire(predictions, os.clock())
		if not refused then
			return
		end
		local target = predictedRoot
		local mover = predictedMover
		predictedMover = nil
		predictedRoot = nil
		if mover and mover.Parent then
			mover:Destroy()
		end
		local _, root = parts()
		if root and root == target then
			local origin = Vector3.new(refused.origin.x, refused.origin.y, refused.origin.z)
			root.CFrame = root.CFrame.Rotation + origin
			root.AssemblyLinearVelocity = Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
		end
	end)
	-- R258: a new rig (respawn, hero swap) and a KO end any prediction; the old rig's origin is never written.
	local function watch(character: Model)
		local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 5)
		if humanoid and humanoid:IsA("Humanoid") then
			humanoid.Died:Connect(function()
				-- A late death callback from an obsolete rig must not stop the new rig.
				if handoverEnabled() then
					if player.Character ~= character then
						return
					end
					stopDrive()
				end
				releasePrediction()
			end)
		end
	end
	player.CharacterRemoving:Connect(function(character)
		if handoverEnabled() and player.Character == character then
			stopDrive()
		end
	end)
	player.CharacterAdded:Connect(function(character)
		if handoverEnabled() then
			stopDrive()
		end
		releasePrediction()
		task.spawn(watch, character)
	end)
	if player.Character then
		task.spawn(watch, player.Character)
	end

	-- Hover: hold altitude while the server says the Hover status is active.
	RunService.Heartbeat:Connect(function()
		local humanoid, root = parts()
		if not (humanoid and root) then
			return
		end
		local fighter = State.fighter:get()
		local hovering = fighter ~= nil and table.find(fighter.Statuses, "Hover") ~= nil
		local force = root:FindFirstChild("HoverForce") :: VectorForce?
		if hovering and not force then
			local attachment = root:FindFirstChild("MotionAttachment") :: Attachment?
			if not attachment then
				local created = Instance.new("Attachment")
				created.Name = "MotionAttachment"
				created.Parent = root
				attachment = created
			end
			local created = Instance.new("VectorForce")
			created.Name = "HoverForce"
			created.Attachment0 = attachment
			created.RelativeTo = Enum.ActuatorRelativeTo.World
			created.ApplyAtCenterOfMass = true
			created.Parent = root
			force = created
		elseif not hovering and force then
			force:Destroy()
			force = nil
		end
		if force then
			force.Force = Vector3.new(0, root.AssemblyMass * workspace.Gravity * 0.98, 0)
			local velocity = root.AssemblyLinearVelocity
			if velocity.Y < -2 then
				root.AssemblyLinearVelocity = Vector3.new(velocity.X, -2, velocity.Z)
			end
		end
	end)
end

return Motion
