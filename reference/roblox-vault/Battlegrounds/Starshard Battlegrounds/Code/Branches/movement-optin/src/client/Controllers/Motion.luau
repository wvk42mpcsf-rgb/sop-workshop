--!strict
-- The owning client's side of server-approved movement. Players own their character physics, so the server
-- sends Lunge (dash/rush) and Knockback (launch, stun, ragdoll) and this applies them. The server's movement
-- guard only allows these bursts because it sent them. Also keeps Cinderstreak afloat while Hover is active.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Dash = require(ReplicatedStorage.Shared.Logic.Dash)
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

local function parts(): (Humanoid?, BasePart?)
	local character = player.Character
	if not character then
		return nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	return humanoid, if root and root:IsA("BasePart") then root else nil
end

local function drive(root: BasePart, velocity: Vector3, duration: number, _token: number): LinearVelocity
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
	task.delay(duration, function()
		-- Each lunge owns its mover, so it always ends after its duration (token kept for debugging).
		if mover.Parent then
			mover:Destroy()
		end
	end)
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
	predictedMover = drive(root, velocity, Config.Dash.Duration, lungeToken)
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
			predictedMover = nil
			return -- gap 2: the server's echo of the dash we are already doing
		end
		lungeToken += 1
		drive(root, data.Velocity, math.clamp(data.Duration, 0.05, 1), lungeToken)
	end)

	Net.Knockback.On(function(data)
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
	-- (the server's movement guard forgives that trip; it never moved the trusted position).
	RunService.Heartbeat:Connect(function()
		local refused = MovementFeel.expire(predictions, os.clock())
		if not refused then
			return
		end
		local mover = predictedMover
		predictedMover = nil
		if mover and mover.Parent then
			mover:Destroy()
		end
		local _, root = parts()
		if root then
			local origin = Vector3.new(refused.origin.x, refused.origin.y, refused.origin.z)
			root.CFrame = root.CFrame.Rotation + origin
			root.AssemblyLinearVelocity = Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
		end
	end)
	player.CharacterAdded:Connect(function()
		predictions.pending = nil
		predictedMover = nil
	end)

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
