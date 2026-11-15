-- Roster20Client. Local input for the new mechs, plus the VFX listener.
-- Bonk, Rocket, Snap and Meteor still fire through the Nov 15 client (same mech).
-- Their generic neon pop is swallowed here and replaced by ItemVFX_Roster20.
-- The live place keeps its own ItemVFX toolkit. This client must not require that name.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")

local IS = RS:WaitForChild("ItemSystem")
local Defs = require(IS:WaitForChild("ItemDefs"))
local Roster = require(IS:WaitForChild("ItemRoster20"))
local VFX = require(IS:WaitForChild("ItemVFX_Roster20"))

local Lab
for _ = 1, 600 do
	Lab = _G.SOPLabClient
	if Lab and Lab.H and Lab.ext and Lab.api and Lab.api.send then break end
	task.wait(0.1)
	Lab = _G.SOPLabClient
end
if not (Lab and Lab.H and Lab.ext and Lab.api) then
	warn("[Roster20Client] LabItemsClient is not running")
	return
end

local api = Lab.api

do
	local ok, FX = pcall(function()
		return require(IS:WaitForChild("LabFX"))
	end)
	if ok and type(FX) == "table" and type(FX.sound) == "function" and FX.__r20sfx ~= true then
		local orig = FX.sound
		FX.__r20sfx = true
		FX.sound = function(name, ...)
			return orig(Roster.resolveSfx(name), ...)
		end
	end
end

local function isR20(v)
	return type(v) == "string" and string.sub(v, 1, 4) == "R20_"
end

local prev = Lab.H["n15"]
Lab.H["n15"] = function(action, ...)
	local args = { ... }
	local mine = false
	for _, v in ipairs(args) do
		if isR20(v) then
			mine = true
			break
		end
	end
	if mine then
		VFX.fromLegacy(action, ...)
		return
	end
	if prev then prev(action, ...) end
end

Lab.H["r20"] = function(action, ...)
	VFX.play(action, ...)
end

local fx = RS:WaitForChild("Roster20FX", 30)
if fx then
	fx.OnClientEvent:Connect(function(action, ...)
		VFX.play(action, ...)
	end)
end

local function fire(c)
	local char = Players.LocalPlayer and Players.LocalPlayer.Character
	local pose = (c.tool and c.tool:GetAttribute("R20Pose")) or "melee"
	VFX.play("anim", char, pose)
	api.playSwing(c)
	local snd = c.def.sounds and c.def.sounds.swing
	local FX = nil
	pcall(function()
		FX = require(IS:WaitForChild("LabFX"))
	end)
	if snd and FX and FX.sound then
		local handle = api.handleOf and api.handleOf(c.tool)
		FX.sound(Roster.resolveSfx(snd), handle, 0.9)
	end
	api.send(c.id, { phase = "use", dir = api.camLook() })
end

local AIM = {
	r20_glove = "line",
	r20_thunder = "line",
	r20_grapple = "line",
	r20_fan = "line",
	r20_blink = "line",
	r20_boom = "arc",
	r20_stomp = "self",
	r20_bounce = "ground",
	r20_banana = "ground",
	r20_spring = "ground",
	r20_fake = "ground",
	r20_wall = "ground",
}

local aimFolder
local aimParts = {}

local function aimPart(name, shape)
	local existing = aimParts[name]
	if existing and existing.Parent then
		return existing
	end
	if not aimFolder or not aimFolder.Parent then
		aimFolder = Instance.new("Folder")
		aimFolder.Name = "R20Aim"
		aimFolder.Parent = Workspace.CurrentCamera
	end
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Shape = shape or Enum.PartType.Block
	p.Transparency = 1
	p.Parent = aimFolder
	aimParts[name] = p
	return p
end

local function hide()
	for _, p in pairs(aimParts) do
		p.Transparency = 1
	end
end

local function flatLook(root)
	local look = api.camLook()
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.1 then
		local facing = root.CFrame.LookVector
		flat = Vector3.new(facing.X, 0, facing.Z)
	end
	if flat.Magnitude < 0.01 then
		return Vector3.new(0, 0, -1)
	end
	return flat.Unit
end

local function showAim(c, root, ok)
	hide()
	if not (c and c.def and c.def.lab and root) then
		return
	end
	local kind = AIM[c.def.lab.mech]
	if not kind then
		return
	end
	local raw = c.def.color
	local col = Color3.fromRGB(255, 255, 255)
	if typeof(raw) == "Color3" then
		col = raw
	elseif type(raw) == "table" then
		col = Color3.fromRGB(raw[1] or 255, raw[2] or 255, raw[3] or 255)
	end
	local card = c.def.lab
	local fade = ok and 0.35 or 0.75
	if kind == "line" then
		local look = flatLook(root)
		local len = math.clamp(card.range or card.dist or card.length or 18, 8, 40)
		local line = aimPart("Line")
		line.Color = col
		line.Size = Vector3.new(0.16, 0.05, len)
		local mid = root.Position - Vector3.new(0, 2.6, 0) + look * (len * 0.5 + 1.5)
		line.CFrame = CFrame.lookAt(mid, mid + look)
		line.Transparency = fade
	elseif c.def.lab.mech == "r20_wall" then
		local look = flatLook(root)
		local ahead = card.ahead or 6
		local ghost = aimPart("Wall")
		ghost.Color = col
		ghost.Material = Enum.Material.Ice
		ghost.Size = Vector3.new(card.width or 10, card.height or 6.5, card.thick or 1.4)
		local spot = root.Position + look * ahead
		ghost.CFrame = CFrame.new(spot + Vector3.new(0, ghost.Size.Y * 0.5, 0), spot + look)
		ghost.Transparency = 0.45
	elseif kind == "ground" or kind == "self" then
		local look = flatLook(root)
		local ahead = kind == "self" and 0 or (card.ahead or 6)
		local radius = card.radius or card.blastR or card.trig or 3.2
		local ring = aimPart("Ring", Enum.PartType.Cylinder)
		ring.Color = col
		ring.Size = Vector3.new(0.1, radius * 2, radius * 2)
		local spot = root.Position + look * ahead - Vector3.new(0, 2.7, 0)
		ring.CFrame = CFrame.new(spot) * CFrame.Angles(0, 0, math.rad(90))
		ring.Transparency = fade
	elseif kind == "arc" then
		local origin = root.Position + Vector3.new(0, 1.4, 0)
		local look = api.camLook()
		if look.Magnitude < 0.1 then
			look = root.CFrame.LookVector
		end
		look = look.Unit
		local speed = card.speed or 46
		local grav = card.grav or 70
		for i = 1, 6 do
			local t = i * 0.12
			local pos = origin + look * speed * t + Vector3.new(0, -0.5 * grav * t * t, 0)
			local dot = aimPart("Arc" .. i, Enum.PartType.Ball)
			dot.Color = col
			dot.Size = Vector3.new(0.32, 0.32, 0.32)
			dot.CFrame = CFrame.new(pos)
			dot.Transparency = fade
		end
	end
end

for _, d in pairs(Defs.Items or {}) do
	if d.roster20 and d.lab and d.lab.mech and string.sub(d.lab.mech, 1, 4) == "r20_" then
		local mech = d.lab.mech
		if not Lab.ext[mech] then
			Lab.ext[mech] = {
				fire = fire,
				aim = showAim,
				unequip = hide,
			}
		end
	end
end

local function friendlyWith(ownerId)
	local lp = Players.LocalPlayer
	if not lp or type(ownerId) ~= "number" then return false end
	if lp.UserId == ownerId then return true end
	local owner = Players:GetPlayerByUserId(ownerId)
	return owner ~= nil and lp.Team ~= nil and owner.Team == lp.Team
end

local function restyleTrap(part)
	if not (part and part:IsA("BasePart") and part:GetAttribute("R20Deploy") == true) then return end
	local friendly = friendlyWith(part:GetAttribute("R20Owner"))
	local bb = part:FindFirstChild("TrapLabel")
	if bb and bb:IsA("BillboardGui") then
		bb.Enabled = friendly
	end
	local ring = part:FindFirstChild("TrapDecal")
	local decal = ring and ring:FindFirstChild("Ring")
	if decal and decal:IsA("Decal") then
		decal.Transparency = friendly and 0 or 0.72
	end
	part.LocalTransparencyModifier = friendly and 0 or 0.28
end

local function shoutEquip(tool)
	if not (tool and tool:GetAttribute("Roster20") == true) then return end
	local text = tool:GetAttribute("R20Shout")
	if type(text) ~= "string" or text == "" then return end
	local char = Players.LocalPlayer and Players.LocalPlayer.Character
	local head = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
	if not head then return end
	local old = head:FindFirstChild("R20Shout")
	if old then old:Destroy() end
	local bb = Instance.new("BillboardGui")
	bb.Name = "R20Shout"
	bb.Size = UDim2.fromOffset(280, 48)
	bb.StudsOffset = Vector3.new(0, 2.4, 0)
	bb.AlwaysOnTop = true
	bb.Parent = head
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 0.2
	label.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Size = UDim2.fromScale(1, 1)
	label.Text = tool.Name .. "  " .. text
	label.Parent = bb
	task.delay(2.2, function()
		if bb.Parent then bb:Destroy() end
	end)
end

local function watchChar(char)
	char.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then
			shoutEquip(child)
		end
	end)
	local held = char:FindFirstChildOfClass("Tool")
	if held then shoutEquip(held) end
end

if Players.LocalPlayer then
	Players.LocalPlayer.CharacterAdded:Connect(watchChar)
	if Players.LocalPlayer.Character then
		watchChar(Players.LocalPlayer.Character)
	end
end

Workspace.DescendantAdded:Connect(function(inst)
	if inst:IsA("BasePart") then
		task.defer(function()
			restyleTrap(inst)
		end)
	end
end)

RunService.Heartbeat:Connect(function(dt)
	VFX.stepIdle(math.min(dt or 0.016, 0.05))
end)
