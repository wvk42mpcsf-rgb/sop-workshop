# v1405 source pack 19

Dated Nov 29, 2026 reference, exported Nov 29. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0207-part-1

Path: `ServerScriptService/NewItemsNov15Tools.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `0e020118cb1cd3a110eab4357352cfd69d1dac21a8db0d51d1d2d1ea09ef2a44`.

````lua
-- NewItemsNov15Tools (ServerScriptService ModuleScript, Nov 15 2026 overnight): turns the part-manifest table in
-- ReplicatedStorage.ItemSystem.Nov15ItemModels into real welded Tool instances for the 30 new items.
-- Callable OFFLINE (Lune / Studio command bar / the integrator's place patcher) so the Tools are SAVED instances before
-- startup - RoundSystem caches the item pool once at startup, so a runtime-only build would never be granted:
--   local Tools = require(game.ServerScriptService.NewItemsNov15Tools)
--   local built, errs = Tools.buildAll(require(game.ReplicatedStorage.ItemSystem.Nov15ItemModels), game.ServerStorage.Items)
-- The runtime boot Script (NewItemsNov15ToolsBoot) calls buildAll only for tools still missing, so a place saved with
-- prebuilt tools never double-builds. Geometry contract (shared with the art lane, manifest-spec v2.1):
--   transforms are T(pos) * Rx * Ry * Rz (degrees in the manifest); CYLINDERS spec Y-up -> native Size=(sy,sx,sz)
--   with a RIGHT-appended Rz90; BALL uniform only; WEDGE native vertices (full-height back +Z, right angle bottom-back);
--   grip same product. Every visual part: welded to the Handle, no collide/query/touch/shadow.
local M = {}

local SHAPES = { Block = true, Ball = true, Cylinder = true, Wedge = true }
local MATS = { SmoothPlastic = true, Neon = true, Glass = true, Metal = true, Plastic = true, Wood = true }

local function rad(d) return math.rad(d or 0) end
-- T(pos) * Rx * Ry * Rz - the ONE rotation convention, identical in the builder, the fixtures and the art .blend exporter
local function tr(pos, rot)
	local p = pos or {}
	local r = rot or {}
	return CFrame.new(p[1] or 0, p[2] or 0, p[3] or 0)
		* CFrame.Angles(rad(r[1]), 0, 0) * CFrame.Angles(0, rad(r[2]), 0) * CFrame.Angles(0, 0, rad(r[3]))
end
M.tr = tr
-- native size + right-appended fix for a spec shape/size (cylinder: Y-up spec -> X-axis native)
local function nativeSize(shape, size)
	if shape == "Cylinder" then
		return Vector3.new(size[2], size[1], size[3]), CFrame.Angles(0, 0, math.rad(90))
	end
	return Vector3.new(size[1], size[2], size[3]), CFrame.new()
end
M.nativeSize = nativeSize

-- pure validation: returns a list of human-readable errors (empty = good). expectTools: optional array of tool names.
function M.validate(models, expectTools)
	local errs = {}
	local function err(k, s) table.insert(errs, tostring(k) .. ": " .. s) end
	if type(models) ~= "table" then return { "manifests: not a table" } end
	if expectTools then
		for _, n in ipairs(expectTools) do
			if models[n] == nil then err(n, "missing manifest entry") end
		end
	end
	for name, spec in pairs(models) do
		if type(spec) ~= "table" then err(name, "entry is not a table")
		else
			if type(spec.handle) ~= "table" then err(name, "handle missing")
			elseif not SHAPES[spec.handle.shape or "Block"] then err(name, "handle.shape bad") end
			if type(spec.parts) ~= "table" or #spec.parts == 0 then err(name, "needs at least one visual part") end
			local neonColor = nil
			for i, p in ipairs(spec.parts or {}) do
				local tag = name .. ".parts[" .. i .. "]"
				if not SHAPES[p.shape or ""] then err(tag, "unknown shape " .. tostring(p.shape)) end
				local s = p.size
				if type(s) ~= "table" or #s ~= 3 then err(tag, "size must be {x,y,z}")
				else
					for j = 1, 3 do
						if type(s[j]) ~= "number" or s[j] ~= s[j] or s[j] < 0.1 or s[j] > 12 then err(tag, "size[" .. j .. "] out of 0.1..12: " .. tostring(s[j])) end
					end
					if p.shape == "Ball" and (s[1] ~= s[2] or s[2] ~= s[3]) then err(tag, "Ball must be uniform (sx=sy=sz)") end
				end
				local c = p.color
				if type(c) ~= "table" or #c ~= 3 then err(tag, "color must be {r,g,b}")
				else
					for j = 1, 3 do
						if type(c[j]) ~= "number" or c[j] < 0 or c[j] > 255 then err(tag, "color[" .. j .. "] out of 0..255") end
					end
				end
				local m = p.material or "SmoothPlastic"
				if not MATS[m] then err(tag, "unknown material " .. tostring(m)) end
				if m == "Neon" then
					local key = c and table.concat(c, ",") or "?"
					if neonColor == nil then neonColor = key
					elseif neonColor ~= key then err(tag, "second Neon color " .. key .. " (one glow color per item)") end
				end
				if type(p.cframe) ~= "table" or type(p.cframe.pos) ~= "table" then err(tag, "cframe.pos missing") end
			end
			if type(spec.motion) == "table" then
				for i, mo in ipairs(spec.motion) do
					local tag = name .. ".motion[" .. i .. "]"
					if mo.kind ~= "spin" and mo.kind ~= "bob" and mo.kind ~= "wobble" then err(tag, "unknown kind " .. tostring(mo.kind)) end
					if type(mo.part) ~= "string" then err(tag, "part name missing") end
				end
			end
		end
	end
	return errs
end

local function makePart(shape, name)
	local p
	if shape == "Wedge" then
		p = Instance.new("WedgePart")
	else
		p = Instance.new("Part")
		p.Shape = Enum.PartType[shape]
	end
	p.Name = name
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true -- tool parts never weigh the character down (matches every existing park tool)
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

-- build one Tool from one manifest entry. rarity: optional string attribute for the weighted give.
function M.buildOne(name, spec, rarity)
	local tool = Instance.new("Tool")
	tool.Name = name
	tool.RequiresHandle = true
	tool.CanBeDropped = false
	tool:SetAttribute("NewItemsNov15", true)
	if rarity then tool:SetAttribute("Rarity", rarity) end
	local hs = spec.handle or { shape = "Block", size = { 0.5, 1, 0.5 } }
	local handle = makePart(hs.shape or "Block", "Handle")
	local hsize, hfix = nativeSize(hs.shape or "Block", hs.size or { 0.5, 1, 0.5 })
	handle.Size = hsize
	local hc = hs.color or { 235, 238, 244 }
	handle.Color = Color3.fromRGB(hc[1], hc[2], hc[3])
	handle.Material = Enum.Material[hs.material or "SmoothPlastic"]
	if spec.handleInvisible ~= false then handle.Transparency = 1 end
	handle.CFrame = CFrame.new(0, 0, 0) * hfix -- Handle local frame: fix applied so visual offsets land as specced
	handle.Parent = tool
	-- visual parts: Handle frame * T(pos)*Rx*Ry*Rz * (cylinder fix)
	-- visual parts live in the ITEM frame: tr * (own cylinder fix). The handle's own fix only turns its geometry
	-- Y-up; composing it into parts would roll every part 90 degrees on cylinder-handled tools.
	for i, ps in ipairs(spec.parts or {}) do
		local part = makePart(ps.shape, ps.name or ("P" .. i))
		local nsize, nfix = nativeSize(ps.shape, ps.size)
		part.Size = nsize
		local pc = ps.color
		part.Color = Color3.fromRGB(pc[1], pc[2], pc[3])
		part.Material = Enum.Material[ps.material or "SmoothPlastic"]
		part.CFrame = tr(ps.cframe.pos, ps.cframe.rot) * nfix
		part.Parent = tool
		local w = Instance.new("WeldConstraint")
		w.Part0 = handle
		w.Part1 = part
		w.Parent = handle
	end
	local g = spec.grip or {}
	-- held frame: Hand * Grip * (handleCF^-1 * partCF) must equal the item-frame part transform. The handle carries
	-- hfix (cylinder roll), so Grip must carry it too, or every cylinder-handled tool rolls 90 degrees in hand.
	tool.Grip = tr(g.pos, g.rot) * hfix
	tool:SetAttribute("N15Parts", #(spec.parts or {}))
	return tool
end

-- build every entry. opts.parent: folder to receive the Tools (nil = return unparented). Skips names already there.
-- Returns (built array, errors). Validation errors mean NOTHING was built.
function M.buildAll(models, parent, rarities)
	local errs = M.validate(models)
	if #errs > 0 then return {}, errs end
	local built = {}
	local names = {}
	for name, spec in pairs(models) do table.insert(names, name) end
	table.sort(names)
	for _, name in ipairs(names) do
		local spec = models[name]
		if parent and parent:FindFirstChild(name) then
			-- already saved: leave the existing Tool exactly as it is
		else
			local r = rarities and rarities[name] or spec.rarity
			local tool = M.buildOne(name, spec, r)
			if parent then tool.Parent = parent end
			table.insert(built, tool)
		end
	end
	return built, {}
end

return M
````

## s0208-part-1

Path: `ServerScriptService/NewItemsNov15ToolsBoot.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `369a6a477779f95925f5d2952f5eb24b2f3462a29e892cccfa1b9229572a9e5a`.

````lua
-- NewItemsNov15ToolsBoot (ServerScriptService Script, Nov 15 2026 overnight): runtime wiring for the 30 new item Tools.
-- Normally the integrator saves the Tools into ServerStorage.Items BEFORE startup (RoundSystem caches the pool once);
-- this script then only wires the switch. If a Tool is missing (a fresh place, a manifest added later) it builds just
-- the missing ones, so the two paths never double-build.
-- SWITCH: ReplicatedStorage.NewItemsNov15 (BoolValue, created default true when missing). false = the new Tools move to
-- ServerStorage.NewItemsNov15_Off (out of the pool; SOPLiveItemsIndex updates the Index on its own); true = back in.
-- No existing script edited; nothing here grants items, touches odds, or builds anything but these 30 Tools.
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")

local sw = RS:FindFirstChild("NewItemsNov15")
if not sw then
	sw = Instance.new("BoolValue")
	sw.Name = "NewItemsNov15"
	sw.Value = true
	sw.Parent = RS
end

local Models = nil
local Builder = nil
local okM, m1 = pcall(function() return require(RS:WaitForChild("ItemSystem"):WaitForChild("Nov15ItemModels", 15)) end)
local okB, m2 = pcall(function() return require(SSS:WaitForChild("NewItemsNov15Tools", 15)) end)
if okM and type(m1) == "table" then Models = m1 end
if okB and type(m2) == "table" then Builder = m2 end
if not (Models and Builder) then warn("[N15Tools] manifests or builder missing; Nov 15 items stay out") return end

-- rarity for the weighted give comes from ItemDefs when available (the builder also stamps it on the Tool)
local rarities = {}
pcall(function()
	local Defs = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemDefs", 15))
	for _, id in ipairs(Defs.Nov15Order or {}) do
		local d = Defs.Items[id]
		if d and d.tool then rarities[d.tool] = (d.ui and d.ui.rarity) or "Rare" end
	end
end)

local function offFolder()
	local f = SS:FindFirstChild("NewItemsNov15_Off")
	if not f then f = Instance.new("Folder") f.Name = "NewItemsNov15_Off" f.Parent = SS end
	return f
end

local function ensureBuilt()
	local items = SS:FindFirstChild("Items")
	if not items then return end
	local missing = {}
	for name in pairs(Models) do
		local here = items:FindFirstChild(name) or offFolder():FindFirstChild(name)
		if not here then table.insert(missing, name) end
	end
	if #missing > 0 then
		local sub = {}
		for _, n in ipairs(missing) do sub[n] = Models[n] end
		local built, errs = Builder.buildAll(sub, items, rarities)
		if #errs > 0 then warn("[N15Tools] manifest errors, nothing built: " .. table.concat(errs, " | ")) return end
		print("[N15Tools] built " .. #built .. " missing Nov 15 Tools into ServerStorage.Items")
	end
end

local function applySwitch()
	local items = SS:FindFirstChild("Items")
	if not items then return end
	if sw.Value then
		ensureBuilt()
		for _, t in ipairs(offFolder():GetChildren()) do if t:IsA("Tool") then t.Parent = items end end
	else
		for _, t in ipairs(items:GetChildren()) do if t:IsA("Tool") and t:GetAttribute("NewItemsNov15") == true then t.Parent = offFolder() end end
	end
end
pcall(applySwitch)
sw:GetPropertyChangedSignal("Value"):Connect(function() pcall(applySwitch) end)
````

## s0209-part-1

Path: `ServerScriptService/Options123Nov12Switch.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `10b04f94f079aaa3a926e574c5ed46b522226a15ad6f0ea812dc4ea10a687db3`.

````lua
-- Options123Nov12Switch (Nov 12): RS.Options123Nov12 false = Banana Peel, Bubble Wand and Trampoline go back to
-- ServerStorage.ShelvedItems_Nov9 (exactly the v1108 pool). True = they stay in ServerStorage.Items and roll like the others.
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local function apply()
	local v = RS:FindFirstChild("Options123Nov12")
	local on = v ~= nil and v.Value == true
	local items = SS:FindFirstChild("Items")
	local shelf = SS:FindFirstChild("ShelvedItems_Nov9")
	if not (items and shelf) then return end
	if not on then
		for _, t in ipairs(items:GetChildren()) do
			if t:GetAttribute("Opt123Nov12") then t.Parent = shelf end
		end
	else
		for _, t in ipairs(shelf:GetChildren()) do
			if t:GetAttribute("Opt123Nov12") then t.Parent = items end
		end
	end
end
apply()
local v = RS:FindFirstChild("Options123Nov12")
if v then v.Changed:Connect(apply) end
````

## s0210-part-1

Path: `ServerScriptService/PassiveKits.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `16e852f664bbaef470b280714b4d5f0f1feb83f05107b725a3d1f3a12242c392`.

````lua
-- PassiveKits — server-side passives for kits with NO Q ability:
--   Phoenix: once per round, if you fall to your death you're flung back up.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local KILL_Y = -3
local REVIVE_VELOCITY = 130

local phoenixUsed = {}
local lastSafeY = {}
local revive
local lastGround = {} -- v45: last spot the player stood on (pillar top), where Phoenix flings them back to

RunService.Heartbeat:Connect(function(dt)
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hrp and hum and hum.Health > 0 then
			if hrp.Position.Y > KILL_Y + 5 then
				lastSafeY[player] = hrp.Position.Y
			end
			if hum.FloorMaterial ~= Enum.Material.Air and hum.FloorMaterial ~= Enum.Material.Water and hrp.Position.Y > KILL_Y + 5 then
				lastGround[player] = hrp.Position
			end
		end
	end
end)

-- v45: the revive itself, shared by the fall check below AND the water-kill paths (WaterDeath + the RoundSystem rise),
-- which used to catch a Phoenix long before Y -3 so the revive almost never fired. Once per round, as before.
revive = function(player)
	if player:GetAttribute("CurrentKit") ~= "Phoenix" or not player:GetAttribute("InRound") or phoenixUsed[player] then return false end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (hrp and hum and hum.Health > 0) then return false end
	phoenixUsed[player] = true
	-- SOP Phoenix (nextpass, Oct 23 2026): the rebirth - back on a pillar top that isn't collapsing + a fire blast (PhoenixServer);
	-- the old fling below only if that can't find a spot
	do
		local P = rawget(_G, "SOPPhoenix")
		if type(P) == "table" and type(P.rebirth) == "function" then
			local okR, placed = pcall(P.rebirth, player, lastGround[player])
			if okR and placed then return true end
		end
	end
	local g = lastGround[player]
	if g and g.Y > hrp.Position.Y + 3 then
		hrp.CFrame = CFrame.new(g.X, g.Y + 10, g.Z)
	else
		local targetY = (lastSafeY[player] or (hrp.Position.Y + 40)) + 10
		if targetY < hrp.Position.Y + 20 then targetY = hrp.Position.Y + 20 end
		hrp.CFrame = CFrame.new(hrp.Position.X, targetY, hrp.Position.Z)
	end
	hrp.AssemblyLinearVelocity = Vector3.new(0, REVIVE_VELOCITY, 0)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 140, 40)
	light.Range = 14
	light.Brightness = 4
	light.Parent = hrp
	task.delay(0.6, function() if light and light.Parent then light:Destroy() end end)
	-- v57: look-only fire burst + trail + sound (ServerScriptService.AbilityFX)
	local fx = game:GetService("ServerScriptService"):FindFirstChild("AbilityFX")
	local castEv = fx and not fx.Disabled and fx:FindFirstChild("Cast")
	if castEv then castEv:Fire(player, "Phoenix", { kind = "phoenix" }) end
	return true
end
local reviveFn = Instance.new("BindableFunction")
reviveFn.Name = "PhoenixRevive"
reviveFn.OnInvoke = function(player) return revive(player) end
reviveFn.Parent = script

RunService.Heartbeat:Connect(function(dt)
	for _, player in ipairs(Players:GetPlayers()) do
		if player:GetAttribute("CurrentKit") == "Phoenix" and player:GetAttribute("InRound") and not phoenixUsed[player] then
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hrp and hum and hum.Health > 0 and hrp.Position.Y < KILL_Y then
				revive(player)
			end
		end
	end
end)

local RoundStateEvent = game.ServerScriptService:WaitForChild("RoundStateEvent", 30) -- v571 (Gritz): wait for RoundSystem to create it so the Phoenix rebirth resets every round
if RoundStateEvent then
	RoundStateEvent.Event:Connect(function(state)
		if state == "RoundStart" then
			phoenixUsed = {}
		end
	end)
end
Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function() phoenixUsed[player] = nil end)
end)
for _, p in ipairs(Players:GetPlayers()) do
	p.CharacterAdded:Connect(function() phoenixUsed[p] = nil end)
end
Players.PlayerRemoving:Connect(function(player)
	phoenixUsed[player] = nil
	lastSafeY[player] = nil
	lastGround[player] = nil
end)
````

## s0211-part-1

Path: `ServerScriptService/PhantomServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `220f67a75b0d5918bd2d1574ab92e5c2eeec58145563720cbe730a77b136ba18`.

````lua
-- PhantomServer (Tab, SOP Test, Oct 23 2026, task 4bf8c332; Nov 9 2026 task 62f92cb9): PHANTOM's blessing = INVISIBILITY ONLY.
-- the owner 1:21 PM Nov 9: "phantom's invisible needs to js be invisible nun else". Press (Q / Y / the BLESSING button, 16 s cooldown):
-- a violet puff and he goes INVISIBLE to everyone else for 4 s (body, accessories, face, name/health tag; bots lose him); on his own
-- screen he is a see-through ghost so he knows. Nothing else: no float, no speed boost, no no-jump, no knockback immunity, no BOO
-- shock ring, no pull to a pillar, no camera kick. Death, round end, a morph or Chronos's freeze ends it at once and puts everything back.
-- (Nov 9 removed from the old "Phase Walk": weightless float + 1.4x walk + no jump, 2.5 s over-sea extension + ghost pull to the
-- nearest pillar, PhantomPhase knockback immunity, BOO! knock ring (12 studs, power 50), early-BOO second press, wisp trail,
-- float loop anim, exit cast anim, camera kick + BOO flash/shake.) Rollback: SOP Test v922 (the old Phase Walk).
-- Hooks: UseKitAbility beside KitAbilityHandler (kind "phasewalk" has no entry there, so the old invis no longer runs).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local KIT = "Phantom"
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KitAbilities = require(RS:WaitForChild("KitAbilities", 10))
local CombatUtil, KnockTag = nil, nil
pcall(function() CombatUtil = require(SSS:WaitForChild("CombatUtil", 10)) end)
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)

local DEF = KitAbilities[KIT] or {}
local CFG = {
	COOLDOWN = DEF.cooldown or 16, DURATION = DEF.duration or 4,
}
local SND = { whoosh = "rbxassetid://9125648137", boo = "rbxassetid://9117982785", swish = "rbxassetid://9126229490" } -- (SOPKitSoundDefs Warp / Boom / Whoosh2)
local TEX = { puff = "rbxasset://textures/particles/smoke_main.dds", spark = "rbxasset://textures/particles/sparkles_main.dds" }
-- Tab Oct 31 2026 anim fix: the phase float was the Phoenix Fly loop = an upright T-pose on the Phantom; now the same loop with the arms low and forward (70444711694607)
local ANIM = { cast = "rbxassetid://81922638531831", float = "rbxassetid://70444711694607" } -- v512 (Oct 27): cast = the new Phantom avatar's own signature move (was the reused Phoenix Cast) -- (reused R6 animations: Phoenix Cast / Fly)
local N11A = (function() local f = game:GetService("ReplicatedStorage"):FindFirstChild("AnimsNov11") return f ~= nil and f:IsA("BoolValue") and f.Value == true end)() -- Nov 11 (Tab, the owner "improve the animations ... everything"): the Blender-keyed blessing animation behind RS.AnimsNov11 (read at server start); false = the old clip, speed and start point exactly
if N11A then ANIM.cast = "rbxassetid://72965002536177" end -- plays at x1
local VIOLET = Color3.fromRGB(150, 90, 255)
local PALE = Color3.fromRGB(220, 200, 255)

local abilityRemote = RS:WaitForChild("UseKitAbility", 30)
local fxFolder = Workspace:FindFirstChild("PhantomFX")
if not fxFolder then fxFolder = Instance.new("Folder") fxFolder.Name = "PhantomFX" fxFolder.Parent = Workspace end
local pEvent = RS:FindFirstChild("PhantomEvent")
if not pEvent then pEvent = Instance.new("RemoteEvent") pEvent.Name = "PhantomEvent" pEvent.Parent = RS end
local function now() return os.clock() end
local active, readyAt = {}, {}
local PH = { active = active, readyAt = readyAt, CFG = CFG }
_G.SOPPhantom = PH

local function sendCooldown(player, s, label) if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, s, true, label) end) end end
local function frozen(char) return char and (type(char:GetAttribute("ChronosStasis")) == "number" or (char:GetAttribute("SOPTimeStopUntil") or 0) > now()) end
local function alive(player, char)
	if not char or not char.Parent or player.Character ~= char then return nil end
	local root = char:FindFirstChild("HumanoidRootPart") local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return nil end
	return root, hum
end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude < 0.05 then return fb end return f.Unit end
local function anchored(name, size, cf, color, transp, shape, mat)
	local p = Instance.new("Part") p.Name = name p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.Size = size p.CFrame = cf p.Color = color p.Material = mat or Enum.Material.SmoothPlastic p.Transparency = transp or 0
	if shape then p.Shape = shape end
	p.Parent = fxFolder
	return p
end
local function soundAt(parent, id, vol, pitch)
	local s = Instance.new("Sound") s.SoundId = id s.Volume = vol or 0.6 s.PlaybackSpeed = pitch or 1 s.RollOffMaxDistance = 140 s.RollOffMinDistance = 10
	s.Parent = parent s:Play() Debris:AddItem(s, 4)
end
local function cloud(pos, n, speed, color, size)
	local a = anchored("PhantomPuff", Vector3.new(1, 1, 1), CFrame.new(pos), VIOLET, 1)
	local e = Instance.new("ParticleEmitter") e.Texture = TEX.puff e.Color = ColorSequence.new(color or VIOLET, PALE) e.LightEmission = 0.6
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size or 2), NumberSequenceKeypoint.new(1, (size or 2) * 2.6) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.5, 0.9) e.Speed = NumberRange.new(speed * 0.4, speed) e.RotSpeed = NumberRange.new(-120, 120)
	e.SpreadAngle = Vector2.new(180, 180) e.Rate = 0 e.Drag = 3 e.Parent = a e:Emit(n)
	local s = Instance.new("ParticleEmitter") s.Texture = TEX.spark s.Color = ColorSequence.new(PALE) s.LightEmission = 1
	s.Size = NumberSequence.new(0.6, 0) s.Lifetime = NumberRange.new(0.4, 0.8) s.Speed = NumberRange.new(speed, speed * 2) s.SpreadAngle = Vector2.new(180, 180)
	s.Rate = 0 s.Parent = a s:Emit(math.floor(n * 0.8))
	Debris:AddItem(a, 1.2)
end
local function ring(pos, d0, d1, t, color, transp)
	local p = anchored("PhantomRing", Vector3.new(0.3, d0, d0), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), color, transp or 0.15, Enum.PartType.Cylinder, Enum.Material.Neon)
	TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.08, d1, d1), Transparency = 1 }):Play()
	Debris:AddItem(p, t + 0.1)
end
-- ===== the phase =====
local function hideChar(r)
	-- (Cline, v592) All parts go transparent, but the engine still draws the Humanoid's own
	-- name/health text - it is not a BillboardGui, so a floating name gave the Phantom away.
	if r.hum and not r.humSaved then
		r.humSaved = { name = r.hum.NameDisplayDistance, health = r.hum.HealthDisplayDistance }
		r.hum.NameDisplayDistance = 0
		r.hum.HealthDisplayDistance = 0
	end
	for _, d in ipairs(r.char:GetDescendants()) do
		if d:FindFirstAncestor("SOPBlessingBomb") then continue end -- (Tab, Oct 31 sweep) a Hot Potato bomb in his hand stays visible (and visible on whoever he passes it to)
		if (d:IsA("BasePart") and d.Name ~= "HumanoidRootPart") or d:IsA("Decal") or d:IsA("Texture") then
			if r.saved[d] == nil then r.saved[d] = d.Transparency pcall(d.SetAttribute, d, "SOPPhantomT", d.Transparency) end d.Transparency = 1
		elseif d:IsA("BillboardGui") then
			if r.saved[d] == nil then r.saved[d] = d.Enabled end d.Enabled = false
		end
	end
end
local function showChar(r)
	if r.humSaved and r.hum and r.hum.Parent then -- (Cline, v592) give the name/health tag back
		r.hum.NameDisplayDistance = r.humSaved.name
		r.hum.HealthDisplayDistance = r.humSaved.health
	end
	r.humSaved = nil
	for d, v in pairs(r.saved) do
		if d.Parent then
			if d:IsA("BillboardGui") then d.Enabled = v else d.Transparency = v pcall(d.SetAttribute, d, "SOPPhantomT", nil) end
		end
	end
	r.saved = {}
end
local function playAnim(hum, id, fade, speed, looped)
	if not id or id == "rbxassetid://0" then return nil end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then return nil end
	local ok, t = pcall(function()
		local a = Instance.new("Animation") a.AnimationId = id
		local tr = animator:LoadAnimation(a) tr.Priority = Enum.AnimationPriority.Action if looped ~= nil then tr.Looped = looped end tr:Play(fade or 0.05, 1, speed or 1)
		return tr
	end)
	return ok and t or nil
end
local function stop(player, why)
	local r = active[player]
	if not r then return end
	active[player] = nil
	r.stopped = why
	if r.conn then r.conn:Disconnect() r.conn = nil end
	pcall(showChar, r)
	if r.boosted then -- Nov 10 2026 (task 97204762): the 1.5x speed / jump ends the moment she is visible again (any reason)
		r.boosted = nil
		if CombatUtil and r.hum then pcall(CombatUtil.clearMod, r.hum, "phantom_boost") end
	end
	if r.char and r.char.Parent then r.char:SetAttribute("Phased", nil) r.char:SetAttribute("PhantomInvisible", nil) r.char:SetAttribute("PhantomBoost", nil) end
	pcall(function() pEvent:FireAllClients("off", player, why) end)
	if why ~= "left" and player.Parent then
		local left = (readyAt[player] or 0) - now()
		if left > 0.05 then sendCooldown(player, left) end
	end
end
PH.stop = stop
local function press(player)
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end
	if KitManager:getKitName(player) ~= KIT then return end
	local char = player.Character
	local root, hum = alive(player, char)
	if not root or frozen(char) then return end
	if active[player] then return end -- already invisible
	if (readyAt[player] or 0) > now() then return end
	local effCd = KitManager.effAbilityCooldown(player, KIT, CFG.COOLDOWN)
	readyAt[player] = now() + effCd
	sendCooldown(player, effCd)
	local r = { player = player, char = char, root = root, hum = hum, saved = {}, t0 = now() }
	active[player] = r
	char:SetAttribute("Phased", true) -- (bots, Judas, sound + look scripts read this)
	char:SetAttribute("PhantomInvisible", true) -- (KeyboardWarriorServer / HotPotatoServer skip targets with this)
	do -- (Tab, Oct 31 sweep) a Ghost Potion's own timer would un-hide him mid-invisibility: the potion ends here
		local ih = rawget(_G, "SOPItemHandler")
		if (char:GetAttribute("SOPGhostUntil") or 0) > 0 and type(ih) == "table" and type(ih.ghostOff) == "function" then pcall(ih.ghostOff, char) end
	end
	hideChar(r)
	-- Nov 10 2026 (task 97204762, the owner 8:27 AM "make her speed, knockback and jump 1.5x ... when she's invisible ... all 3"):
	-- walk speed x1.5 and jump height x1.5 through the game's one speed system (CombatUtil.setMod, so slows/freezes still combine),
	-- and every push she lands is x1.5 (ItemHandler.push reads the PhantomBoost attribute on her character). Ends in stop().
	-- Switch: ReplicatedStorage.PhantomBoost (false = invisibility only, like v986).
	do
		local sw = RS:FindFirstChild("PhantomBoost")
		local mult = tonumber(DEF.boostMult) or 1.5
		if CombatUtil and not (sw and sw.Value == false) then
			if pcall(CombatUtil.setMod, hum, "phantom_boost", { mult = mult, jumpMult = mult }, CFG.DURATION + 1) then r.boosted = true end
			char:SetAttribute("PhantomBoost", mult)
		end
	end
	playAnim(hum, ANIM.cast, 0.05, N11A and 1 or 1.3, false)
	cloud(root.Position, 22, 16, VIOLET, 2.2)
	ring(root.Position - Vector3.new(0, 2.8, 0), 2, 16, 0.4, VIOLET, 0.2)
	soundAt(root, SND.whoosh, 0.9, 0.8)
	pcall(function() pEvent:FireAllClients("on", player, root.Position, CFG.DURATION) end)
	r.conn = char.DescendantAdded:Connect(function(d) if active[player] == r then task.defer(function() if active[player] == r then hideChar(r) end end) end end)
	local endAt = now() + CFG.DURATION
	while active[player] == r do
		task.wait(0.05)
		if active[player] ~= r then return end
		if not alive(player, char) then stop(player, "died") return end
		if frozen(char) then stop(player, "frozen") return end
		if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then stop(player, "round") return end
		if KitManager:getKitName(player) ~= KIT then stop(player, "morph") return end
		if now() >= endAt then break end
	end
	if active[player] ~= r then return end
	stop(player, "end")
end
PH.press = press

if abilityRemote then
	abilityRemote.OnServerEvent:Connect(function(player)
		if KitManager:getKitName(player) ~= KIT then return end
		if not AntiCheat:isSane(player) then return end
		if not AntiCheat:rateLimit(player, "PhantomPress", 8, 1) then return end -- (Tab, Nov 10 code health) same limit as Flash / Kangaroo / Swimmer
		task.spawn(press, player)
	end)
end
local function hook(player)
	player:GetAttributeChangedSignal("InRound"):Connect(function() if player:GetAttribute("InRound") ~= true then stop(player, "round") readyAt[player] = nil end end)
	player:GetAttributeChangedSignal("RoundFrozen"):Connect(function() if player:GetAttribute("RoundFrozen") then stop(player, "frozen") end end)
	player:GetAttributeChangedSignal("CurrentKit"):Connect(function() stop(player, "morph") end)
	player.CharacterRemoving:Connect(function() stop(player, "respawn") end)
	player.CharacterAdded:Connect(function(c) local h = c:WaitForChild("Humanoid", 10) if h then h.Died:Connect(function() stop(player, "died") end) end end)
end
Players.PlayerAdded:Connect(hook)
for _, p in ipairs(Players:GetPlayers()) do hook(p) end
Players.PlayerRemoving:Connect(function(player) stop(player, "left") readyAt[player] = nil end)
print("[PhantomServer] Ready")
````

## s0212-part-1

Path: `ServerScriptService/PhoenixServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `0e26a91dc821bec0a4278f88815d16fd0b4f1eac986855d855df4fed4d10576f`.

````lua
-- PhoenixServer (Tab, SOP Test, Oct 23 2026, nextpass task ee7ad545): PHOENIX's blessing.
-- the owner 11:06 AM: "give abilities to blessings who don't got any yet and visuals to them too". Phoenix only had a passive revive.
-- (1) PHOENIX DIVE (Q / Y / the BLESSING button, 16 s): he bursts into flame (fire wings flare out), takes off, flies in an arc to the
--     pillar the camera is looking at (within 60 degrees, up to 140 studs: the next pillar is ~88 away), then dives on it head first as
--     a fireball: a fire blast where he lands knocks everyone within 14 studs away (players and bots, kill credit = him).
--     Nothing in front: he leaps up on the spot and slams back down on his own pillar (the same blast). In the air with nothing under
--     him: the nearest pillar any way round. The path is checked against every pillar so he never clips a capital.
-- (2) REBIRTH -> v529: the PHOENIX EGG rebirth (see the rebirth section below). Before v529: when he'd die (falls / drowns), PassiveKits now calls Phoenix.rebirth here: he's
--     put back on a pillar top that isn't collapsing (the last one he stood on if it's still up, else the nearest), explodes out of a
--     pillar of fire (same knock, 12 studs), and gets 1.5 s of shield so he isn't knocked straight back off.
-- Server-driven flight like Swimmer's Water Dash / Berserker's leap: the server owns his body in flight (AlignPosition + AlignOrientation,
-- rigid); death, round end, a morph, Chronos's freeze, leaving or a respawn mid-flight let go at once and clean everything up.
-- Hooks: UseKitAbility beside KitAbilityHandler (its kind "phoenixdive" has no entry there, so the handler does nothing);
-- KitAbilityUI / SOPActionHUD untouched. Look: anims + fire from here; the owner's FOV kick / shake from PhoenixClient.
-- Numbers: ReplicatedStorage.KitAbilities.Phoenix (cooldown) + CFG below.
-- ROLLBACK: disable this script + PhoenixClient, restore KitAbilities / PassiveKits from ServerStorage.SOPphoenix_Removed.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")
local SS = game:GetService("ServerStorage")

local KIT = "Phoenix"
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KitAbilities = require(RS:WaitForChild("KitAbilities", 10))
local CombatUtil, KnockTag = nil, nil
pcall(function() CombatUtil = require(SSS:WaitForChild("CombatUtil", 10)) end)
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)

local DEF = KitAbilities[KIT] or {}
local CFG = { DEBUG_LABEL = false, -- v535 diagnosis label; off since v537 (real client px536a verified the rise/glide/landing)
	
	COOLDOWN = DEF.cooldown or 16,
	CAST = 0.36, AIM_CONE = 60, RANGE = 195, BACK_RANGE = 200, -- v539: the middle pillar <-> the ring is 170 centre to centre (was out of reach both ways)
	 LAND_INSET = 7, FEET = 3.0, APEX = 22, MARGIN = 3.5,
	T0 = 0.6, TPER = 1 / 115, DIVE_AT = 0.66, -- flight time 0.6 s + 1 s per 115 studs of path; the last third is the dive
	SELF_UP = 16, SELF_T = 0.75, -- nothing ahead: leap up on the spot and slam back down
	LAND_R = 14, BOT_R = 15, POWER = 54, LIFT = 0.55, -- Nov 9 2026 balance pass (task 98ea3ba3, the owner 1:21 PM "rework cooldowns + balancing"): dive blast 64 -> 54 (it out-shoved the mythicals on top of a free revive)
	REBIRTH_R = 12, REBIRTH_POWER = 58, REBIRTH_SHIELD = 1.5,
	WATER_Y = -1, WATER_MARGIN = 2, AIM_FRESH = 1.5,
}
local ANIM = { cast = "rbxassetid://83450829714967", -- Tab Oct 31 2026 anim fix: same wing-flare cast with the arms swept up/back (was 100177861981139, read as a T-pose for ~0.4 s) -- v514 (Oct 27): cast = the new Phoenix avatar's wing-flare signature (2.3x in the 0.36 s cast, 1x on rebirth); was 114912838667627
	 fly = "rbxassetid://75264606336292" --[[ Tab Oct 31: same flight loop, arms raised into a wing V (was 71816951305954, an upright T-pose) ]], dive = "rbxassetid://82929838398281", land = "rbxassetid://133513907290421" }
local BIRD = { rebirth = "rbxassetid://103956327620274", glide = "rbxassetid://100785907818306", flap = "rbxassetid://84892341522496" } -- v534: the oct28 TRUE PHOENIX form's own clips (REBIRTH burst, GLIDE, FLAP)
local SND = { whoosh = "rbxassetid://9126229490", fire = "rbxassetid://9114446852", boom = "rbxassetid://9117982785", rare = "rbxassetid://134464238316794", flap = "rbxassetid://9126229255" }
local TEX = { fire = "rbxasset://textures/particles/fire_main.dds", spark = "rbxasset://textures/particles/sparkles_main.dds", smoke = "rbxasset://textures/particles/smoke_main.dds" }
local FLAME = Color3.fromRGB(255, 140, 40)
local GOLD = Color3.fromRGB(255, 214, 90)
local EMBER = Color3.fromRGB(255, 70, 30)
local ASH = Color3.fromRGB(70, 60, 55)

local abilityRemote = RS:WaitForChild("UseKitAbility", 30)
local phEvent = RS:FindFirstChild("PhoenixEvent")
if not phEvent then phEvent = Instance.new("RemoteEvent") phEvent.Name = "PhoenixEvent" phEvent.Parent = RS end
local function now() return os.clock() end

local active = {} -- [Player] = run
local readyAt, aimOf = {}, {}
local Phoenix = { active = active, readyAt = readyAt, aimOf = aimOf, CFG = CFG }
_G.SOPPhoenix = Phoenix -- harness / live-smoke handle + PassiveKits' rebirth hook

local function sendCooldown(player, seconds, label)
	if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, seconds, true, label) end) end
end
local function fail(player, msg)
	if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, 0, msg) end) end
end
local function fxAll(what, a, b, c) pcall(function() phEvent:FireAllClients(what, a, b, c) end) end
local function frozen(char) return char and (type(char:GetAttribute("ChronosStasis")) == "number" or (char:GetAttribute("SOPTimeStopUntil") or 0) > now()) end
local function alive(player, char)
	if not char or not char.Parent or player.Character ~= char then return nil end
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return nil end
	return root, hum
end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude < 0.05 then return fb end return f.Unit end

-- ===== the water line (WaterDeath -1; RoundSystem's risen line = its KillPlane - 1) =====
local kp, kpLook = nil, 0
local function waterLine()
	if (kp == nil or kp.Parent == nil) and now() >= kpLook then
		kpLook = now() + 2
		local arena = Workspace:FindFirstChild("Arena")
		local wc = arena and arena:FindFirstChild("WaterController")
		kp = wc and wc:FindFirstChild("KillPlane")
	end
	local y = CFG.WATER_Y
	if kp and kp.Parent and kp.Position.Y > 0 then y = math.max(y, kp.Position.Y - 1) end
	return y
end

-- ===== pillars =====
local function pillarTop(m)
	local t = m:FindFirstChild("capital_geom")
	if t and t:IsA("BasePart") then return t end
	local by = -math.huge
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d.Position.Y > by then t, by = d, d.Position.Y end
	end
	return t
end
local function pillarFalling(m) return m ~= nil and (m:GetAttribute("SOPCollapsing") == true or m:GetAttribute("SOPCollapsed") == true) end
local function pillars()
	local out = {}
	local arena = Workspace:FindFirstChild("Arena")
	if not arena then return out end
	for _, m in ipairs(arena:GetChildren()) do
		if m:IsA("Model") and m.Name ~= "WaterController" then
			local top = pillarTop(m)
			if top and top.Size.X > 20 and top.Size.Z > 20 then table.insert(out, { model = m, top = top }) end
		end
	end
	return out
end
local function pillarOf(inst)
	local arena = Workspace:FindFirstChild("Arena")
	while inst and arena and inst.Parent ~= arena do inst = inst.Parent end
	return (inst and arena and inst.Parent == arena and inst:IsA("Model")) and inst or nil
end
Phoenix.pillars, Phoenix.pillarFalling = pillars, pillarFalling
local fxFolder = Workspace:FindFirstChild("PhoenixFX")
if not fxFolder then fxFolder = Instance.new("Folder") fxFolder.Name = "PhoenixFX" fxFolder.Parent = Workspace end
local function rayParams(char)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { fxFolder }
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "AbilityFX", "SwimmerDashFX", "BerserkerRageFX" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	if char then table.insert(ex, char) end
	rp.FilterDescendantsInstances = ex
	pcall(function() rp.RespectCanCollide = true end)
	return rp
end
local function obstacles()
	local boxes = {}
	local arena = Workspace:FindFirstChild("Arena")
	if not arena then return boxes end
	for _, m in ipairs(arena:GetChildren()) do
		if m:IsA("Model") then
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") and d.CanCollide and d.Size.Magnitude > 4 then
					local c, s = d.Position, d.Size * 0.5
					table.insert(boxes, { min = c - s, max = c + s, model = m, part = d })
				end
			end
		end
	end
	return boxes
end
local function hits(b, p)
	return p.X > b.min.X - 1.4 and p.X < b.max.X + 1.4 and p.Z > b.min.Z - 1.4 and p.Z < b.max.Z + 1.4 and p.Y > b.min.Y - 2.2 and p.Y < b.max.Y + 2.7
end
-- ===== paths (centripetal Catmull-Rom, arc-length sampled) =====
local function crPoint(p0, p1, p2, p3, t)
	local function tj(ti, a, b) return ti + math.max((b - a).Magnitude, 1e-3) ^ 0.5 end
	local t0 = 0
	local t1 = tj(t0, p0, p1) local t2 = tj(t1, p1, p2) local t3 = tj(t2, p2, p3)
	local u = t1 + (t2 - t1) * t
	local a1 = p0 * ((t1 - u) / (t1 - t0)) + p1 * ((u - t0) / (t1 - t0))
	local a2 = p1 * ((t2 - u) / (t2 - t1)) + p2 * ((u - t1) / (t2 - t1))
	local a3 = p2 * ((t3 - u) / (t3 - t2)) + p3 * ((u - t2) / (t3 - t2))
	local b1 = a1 * ((t2 - u) / (t2 - t0)) + a2 * ((u - t0) / (t2 - t0))
	local b2 = a2 * ((t3 - u) / (t3 - t1)) + a3 * ((u - t1) / (t3 - t1))
	return b1 * ((t2 - u) / (t2 - t1)) + b2 * ((u - t1) / (t2 - t1))
end
local function buildPath(wp, perSeg)
	perSeg = perSeg or 16
	local ext = { wp[1] * 2 - wp[2] }
	for _, p in ipairs(wp) do table.insert(ext, p) end
	table.insert(ext, wp[#wp] * 2 - wp[#wp - 1])
	local pts = { wp[1] }
	for i = 2, #ext - 2 do
		for k = 1, perSeg do table.insert(pts, crPoint(ext[i - 1], ext[i], ext[i + 1], ext[i + 2], k / perSeg)) end
	end
	local len = { 0 }
	for i = 2, #pts do len[i] = len[i - 1] + (pts[i] - pts[i - 1]).Magnitude end
	return { pts = pts, len = len, total = len[#len] }
end
local function pathAt(path, s)
	local pts, len = path.pts, path.len
	if s <= 0 then return pts[1] end
	if s >= path.total then return pts[#pts] end
	local lo, hi = 1, #len
	while hi - lo > 1 do local mid = (lo + hi) // 2 if len[mid] <= s then lo = mid else hi = mid end end
	local a = (s - len[lo]) / math.max(len[hi] - len[lo], 1e-6)
	return pts[lo]:Lerp(pts[hi], a)
end
Phoenix.buildPath, Phoenix.pathAt = buildPath, pathAt
local function pathClear(path, boxes, land, targetModel, ownModel)
	for i, p in ipairs(path.pts) do
		if i > 1 then
			for _, b in ipairs(boxes) do
				if hits(b, p) then
					local onTarget = land and b.model == targetModel and p.Y >= land.Y - 0.4 and path.len[i] > path.total * 0.5
					local leaving = ownModel and b.model == ownModel and path.len[i] < path.total * 0.35 and p.Y >= b.max.Y - 0.5
					if not onTarget and not leaving then return false, b, p end
				end
			end
		end
	end
	return true
end
Phoenix.pathClear = pathClear
-- the landing spot on a pillar top: in from the edge nearest him, LAND_INSET studs inside the top's narrower half-width
local function landingOn(top, from, rp)
	local c = top.Position
	local u = unitFlat(from - c, Vector3.new(1, 0, 0))
	local half = math.min(top.Size.X, top.Size.Z) * 0.5
	local r = math.max(0, half - CFG.LAND_INSET)
	local m = top:FindFirstAncestorOfClass("Model")
	for _, rr in ipairs({ r, r * 0.5, 0 }) do
		local x, z = c.X + u.X * rr, c.Z + u.Z * rr
		local ok, hit = pcall(function() return Workspace:Raycast(Vector3.new(x, c.Y + top.Size.Y * 0.5 + 30, z), Vector3.new(0, -60, 0), rp) end)
		if ok and hit and hit.Instance and m and hit.Instance:IsDescendantOf(m) then
			return Vector3.new(x, hit.Position.Y + CFG.FEET, z), hit.Position.Y
		end
	end
	return nil
end
Phoenix.landingOn = landingOn
-- an enemy standing on that top: land right beside them (4 studs short, clamped LAND_INSET inside the edge) so the blast reaches
local function enemyOn(top, char)
	local c, h = top.Position, top.Size * 0.5
	local best, bd
	local function consider(m)
		if m == char then return end
		local r = m:FindFirstChild("HumanoidRootPart")
		local hm = m:FindFirstChildOfClass("Humanoid")
		if not r or not hm or hm.Health <= 0 then return end
		local q = r.Position
		if math.abs(q.X - c.X) <= h.X and math.abs(q.Z - c.Z) <= h.Z and q.Y > c.Y + h.Y - 1 and q.Y < c.Y + h.Y + 12 then
			local d = (flat(q - c)).Magnitude
			if not bd or d < bd then best, bd = q, d end
		end
	end
	for _, p in ipairs(Players:GetPlayers()) do if p.Character and p:GetAttribute("InRound") and not p:GetAttribute("RoundFrozen") then consider(p.Character) end end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, b in ipairs(bots:GetChildren()) do if b:IsA("Model") then consider(b) end end end
	return best
end
local function landingNear(top, q, from, rp)
	local c, h = top.Position, top.Size * 0.5
	local u = unitFlat(q - from, Vector3.new(1, 0, 0))
	local x = math.clamp(q.X - u.X * 4, c.X - h.X + CFG.LAND_INSET, c.X + h.X - CFG.LAND_INSET)
	local z = math.clamp(q.Z - u.Z * 4, c.Z - h.Z + CFG.LAND_INSET, c.Z + h.Z - CFG.LAND_INSET)
	local m = top:FindFirstAncestorOfClass("Model")
	local ok, hit = pcall(function() return Workspace:Raycast(Vector3.new(x, c.Y + h.Y + 30, z), Vector3.new(0, -60, 0), rp) end)
	if ok and hit and hit.Instance and m and hit.Instance:IsDescendantOf(m) then return Vector3.new(x, hit.Position.Y + CFG.FEET, z), hit.Position.Y end
	return nil
end
Phoenix.landingNear = landingNear
local function groundUnder(char, pos, rp, depth)
	local ok, hit = pcall(function() return Workspace:Raycast(pos, Vector3.new(0, -(depth or 12), 0), rp or rayParams(char)) end)
	if ok and hit then return hit end
	return nil
end
local function flightPath(B, land, topY, apexUp)
	local apexY = math.max(B.Y, topY) + apexUp
	local d = flat(land - B)
	local mid = B + d * 0.45
	local pre = land - unitFlat(d, Vector3.new(0, 0, -1)) * math.min(10, d.Magnitude * 0.18)
	local wp = { B, B + d * 0.08 + Vector3.new(0, math.max(8, (apexY - B.Y) * 0.45), 0), Vector3.new(mid.X, apexY, mid.Z),
		Vector3.new(pre.X, topY + 16, pre.Z), land }
	return buildPath(wp, 18)
end
-- the plan: which pillar, the landing spot and a clear path
local function plan(char, B, aim, ownModel)
	local rp = rayParams(char)
	local boxes = obstacles()
	local wl = waterLine()
	local cands = {}
	for _, pr in ipairs(pillars()) do
		local m, top = pr.model, pr.top
		if m ~= ownModel and not pillarFalling(m) and top.CanCollide then
			local topY = top.Position.Y + top.Size.Y * 0.5
			local d = flat(top.Position - B)
			local dist = d.Magnitude
			if topY > wl + 4 and dist <= CFG.RANGE and dist > 6 then
				local ang = math.deg(math.acos(math.clamp(d.Unit:Dot(aim), -1, 1)))
				if ang <= CFG.AIM_CONE then table.insert(cands, { m = m, top = top, score = ang + dist * 0.12, dist = dist }) end
			end
		end
	end
	table.sort(cands, function(a, b) return a.score < b.score end)
	if #cands == 0 and not ownModel then -- in the air over nothing: the nearest pillar any way round
		for _, pr in ipairs(pillars()) do
			local m, top = pr.model, pr.top
			local topY = top.Position.Y + top.Size.Y * 0.5
			local dist = flat(top.Position - B).Magnitude
			if not pillarFalling(m) and top.CanCollide and topY > wl + 4 and dist <= CFG.BACK_RANGE then
				table.insert(cands, { m = m, top = top, score = dist, dist = dist, back = true })
			end
		end
		table.sort(cands, function(a, b) return a.score < b.score end)
	end
	for _, c in ipairs(cands) do
		local land, gy
		local foe = enemyOn(c.top, char)
		if foe then land, gy = landingNear(c.top, foe, B, rp) end
		if not land then land, gy = landingOn(c.top, B, rp) end
		if land then
			for _, up in ipairs({ CFG.APEX, CFG.APEX + 10, CFG.APEX + 22 }) do
				local path = flightPath(B, land, math.max(gy, c.top.Position.Y + c.top.Size.Y * 0.5), up)
				if pathClear(path, boxes, land, c.m, ownModel) then
					return { target = c.m, land = land, path = path, dist = c.dist }
				end
			end
		end
	end
	-- nothing reachable ahead but ground under him: leap up on the spot and slam back down
	local g = groundUnder(char, B, rp, 10)
	if g then
		local land = Vector3.new(B.X, g.Position.Y + CFG.FEET, B.Z)
		local path = buildPath({ B, B + Vector3.new(0, CFG.SELF_UP * 0.7, 0), B + Vector3.new(0, CFG.SELF_UP, 0), land + Vector3.new(0, CFG.SELF_UP * 0.4, 0), land }, 10)
		return { target = pillarOf(g.Instance), land = land, path = path, self = true, dist = 0 }
	end
	return nil
end
Phoenix.plan = plan

-- ===== look =====
local function soundAt(parent, id, vol, pitch)
	local s = Instance.new("Sound") s.SoundId = id s.Volume = vol or 0.6 s.PlaybackSpeed = pitch or 1
	s.RollOffMaxDistance = 110 s.RollOffMinDistance = 10 s.Parent = parent s:Play()
	Debris:AddItem(s, 5)
	return s
end
local function anchored(name, size, cf, color, material, transp, shape)
	local p = Instance.new("Part") p.Name = name p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.Size = size p.CFrame = cf p.Color = color p.Material = material or Enum.Material.Neon p.Transparency = transp or 0
	if shape then p.Shape = shape end
	p.Parent = fxFolder
	return p
end
local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	for k, v in pairs(props) do e[k] = v end
	e.Parent = parent
	return e
end
local function seq(a, b) return NumberSequence.new(a, b) end
local function fireSeq() return ColorSequence.new({ ColorSequenceKeypoint.new(0, GOLD), ColorSequenceKeypoint.new(0.4, FLAME), ColorSequenceKeypoint.new(1, EMBER) }) end
local function ring(pos, d0, d1, t, color, transp)
	local p = anchored("PhoenixRing", Vector3.new(0.35, d0, d0), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), color, Enum.Material.Neon, transp or 0.15, Enum.PartType.Cylinder)
	TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.12, d1, d1), Transparency = 1 }):Play()
	Debris:AddItem(p, t + 0.1)
end
local function burst(pos, n, speed, life, size, tex, color, spread)
	local a = anchored("PhoenixBurst", Vector3.new(1, 1, 1), CFrame.new(pos), FLAME, Enum.Material.Neon, 1)
	local e = emitter(a, { Texture = tex or TEX.fire, Color = color or fireSeq(), LightEmission = 0.9, Size = seq(size or 3, 0), Transparency = seq(0.05, 1),
		Lifetime = NumberRange.new(life * 0.6, life), Speed = NumberRange.new(speed * 0.5, speed), SpreadAngle = Vector2.new(spread or 180, spread or 180),
		Rate = 0, Drag = 2.5, Acceleration = Vector3.new(0, 8, 0), RotSpeed = NumberRange.new(-120, 120), Rotation = NumberRange.new(0, 360) })
	e:Emit(n)
	Debris:AddItem(a, life + 0.2)
end
local function flash(pos, d0, d1, t, color)
	local p = anchored("PhoenixFlash", Vector3.new(d0, d0, d0), CFrame.new(pos), color or GOLD, Enum.Material.Neon, 0.25, Enum.PartType.Ball)
	TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(d1, d1, d1), Transparency = 1 }):Play()
	Debris:AddItem(p, t + 0.1)
end
-- the fire blast where he lands: two rings of fire racing out, a fire column, embers, a flash, a scorch mark that fades, a boom
local function blastFX(pos, radius)
	local g = pos - Vector3.new(0, CFG.FEET - 0.15, 0)
	ring(g, 3, radius * 2.2, 0.45, GOLD, 0.05)
	ring(g + Vector3.new(0, 0.1, 0), 2, radius * 1.7, 0.6, EMBER, 0.15)
	flash(g + Vector3.new(0, 1.5, 0), 4, radius * 1.1, 0.35, GOLD)
	burst(g + Vector3.new(0, 1, 0), 46, 46, 0.8, 4.5, TEX.fire, nil, 80)
	burst(g + Vector3.new(0, 1, 0), 30, 70, 0.9, 0.9, TEX.spark, ColorSequence.new(GOLD, EMBER), 70)
	burst(g + Vector3.new(0, 1.5, 0), 14, 12, 1.6, 6, TEX.smoke, ColorSequence.new(ASH), 180)
	local col = anchored("PhoenixColumn", Vector3.new(4, 2, 4), CFrame.new(g + Vector3.new(0, 1, 0)), FLAME, Enum.Material.Neon, 0.3, Enum.PartType.Cylinder)
	col.CFrame = CFrame.new(g + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(90))
	col.Size = Vector3.new(2, 5, 5)
	TweenService:Create(col, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(26, 1, 1), CFrame = CFrame.new(g + Vector3.new(0, 13, 0)) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 1 }):Play()
	Debris:AddItem(col, 0.5)
	local scorch = anchored("PhoenixScorch", Vector3.new(0.05, radius * 1.3, radius * 1.3), CFrame.new(g + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(40, 25, 20), Enum.Material.SmoothPlastic, 0.35, Enum.PartType.Cylinder)
	TweenService:Create(scorch, TweenInfo.new(2.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	Debris:AddItem(scorch, 2.6)
	local lp = anchored("PhoenixLight", Vector3.new(1, 1, 1), CFrame.new(g + Vector3.new(0, 3, 0)), FLAME, Enum.Material.Neon, 1)
	local L = Instance.new("PointLight") L.Color = FLAME L.Range = 26 L.Brightness = 6 L.Parent = lp
	TweenService:Create(L, TweenInfo.new(0.7), { Brightness = 0 }):Play()
	Debris:AddItem(lp, 0.8)
	soundAt(lp, SND.boom, 1.6, 0.85)
	soundAt(lp, SND.fire, 1.1, 0.9)
	fxAll("blast", g, radius)
end
Phoenix.blastFX = blastFX
-- the body: two flame wings on his back, a fire aura, a trail and a light; returns the parts to clean up
local function bodyFX(char, root)
	local made = {}
	local torso = char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso") or root
	for _, side in ipairs({ -1, 1 }) do
		local wing = Instance.new("Part")
		wing.Name = "PhoenixWing" wing.Size = Vector3.new(0.2, 2.6, 5.2) wing.Transparency = 1 wing.CanCollide = false wing.CanTouch = false
		wing.CanQuery = false wing.Massless = true wing.CastShadow = false
		wing.CFrame = torso.CFrame * CFrame.new(side * 2.4, 0.9, 0.9) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(math.rad(side * -24), 0, math.rad(-18))
		local wc = Instance.new("WeldConstraint") wc.Part0 = torso wc.Part1 = wing wc.Parent = wing
		wing.Parent = char
		emitter(wing, { Texture = TEX.fire, Color = fireSeq(), LightEmission = 1, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(0.5, 2.2), NumberSequenceKeypoint.new(1, 0) }),
			Transparency = seq(0.1, 1), Lifetime = NumberRange.new(0.25, 0.45), Rate = 140, Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(10, 10),
			Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, LockedToPart = true, RotSpeed = NumberRange.new(-90, 90), Rotation = NumberRange.new(0, 360) })
		emitter(wing, { Texture = TEX.spark, Color = ColorSequence.new(GOLD), LightEmission = 1, Size = seq(0.35, 0), Transparency = seq(0, 1),
			Lifetime = NumberRange.new(0.4, 0.8), Rate = 30, Speed = NumberRange.new(2, 5), Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, Acceleration = Vector3.new(0, -6, 0) })
		table.insert(made, wing)
	end
	local aura = emitter(root, { Name = "PhoenixAura", Texture = TEX.fire, Color = fireSeq(), LightEmission = 0.9, Size = seq(2.4, 0.3), Transparency = seq(0.2, 1),
		Lifetime = NumberRange.new(0.3, 0.5), Rate = 70, Speed = NumberRange.new(0.5, 2), SpreadAngle = Vector2.new(180, 180), Shape = Enum.ParticleEmitterShape.Box,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume })
	table.insert(made, aura)
	local a0 = Instance.new("Attachment") a0.Name = "PhoenixTrailA" a0.Position = Vector3.new(0, 0.7, 0) a0.Parent = root
	local a1 = Instance.new("Attachment") a1.Name = "PhoenixTrailB" a1.Position = Vector3.new(0, -0.7, 0) a1.Parent = root
	local tr = Instance.new("Trail") tr.Name = "PhoenixTrail" tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Lifetime = 0.3 tr.LightEmission = 0.7 -- v436: was a wide near-white band on the real client; narrower + fire-coloured
	tr.Color = ColorSequence.new(FLAME, EMBER) tr.Transparency = seq(0.35, 1) tr.WidthScale = seq(1, 0.2) tr.FaceCamera = true tr.Parent = root
	local L = Instance.new("PointLight") L.Name = "PhoenixGlow" L.Color = FLAME L.Range = 18 L.Brightness = 3 L.Parent = root
	for _, x in ipairs({ a0, a1, tr, L }) do table.insert(made, x) end
	return made
end
local function fireball(char, root)
	local b = Instance.new("Part") b.Name = "PhoenixFireball" b.Shape = Enum.PartType.Ball b.Size = Vector3.new(6.5, 6.5, 6.5) b.Material = Enum.Material.Neon
	b.Color = FLAME b.Transparency = 0.55 b.CanCollide = false b.CanTouch = false b.CanQuery = false b.Massless = true b.CastShadow = false
	b.CFrame = root.CFrame
	local wc = Instance.new("WeldConstraint") wc.Part0 = root wc.Part1 = b wc.Parent = b
	b.Parent = char
	emitter(b, { Texture = TEX.fire, Color = fireSeq(), LightEmission = 1, Size = seq(4, 0.5), Transparency = seq(0.1, 1), Lifetime = NumberRange.new(0.25, 0.4),
		Rate = 160, Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(180, 180) })
	return b
end
local function playAnim(hum, id, fade, speed)
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then return nil end
	local ok, t = pcall(function()
		local a = Instance.new("Animation") a.AnimationId = id
		local tr = animator:LoadAnimation(a)
		tr.Priority = Enum.AnimationPriority.Action
		tr:Play(fade or 0.1, 1, speed or 1)
		return tr
	end)
	return ok and t or nil
end

-- v535 (real client px534a: the true phoenix popped out of the egg but never rose; the sequence stopped there): a stage marker on the
-- character (attribute PhoenixDbg) and, while CFG.DEBUG_LABEL is on (SOP Test only), a small label over him with the stage / the error
local function dbg(char, text)
	if not char then return end
	pcall(function() char:SetAttribute("PhoenixDbg", text) end)
	if not CFG.DEBUG_LABEL then return end
	pcall(function()
		local head = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
		if not head then return end
		local bb = head:FindFirstChild("PhoenixDbgLabel")
		if not bb then
			bb = Instance.new("BillboardGui") bb.Name = "PhoenixDbgLabel" bb.Size = UDim2.fromOffset(420, 40) bb.StudsOffset = Vector3.new(0, 6, 0) bb.AlwaysOnTop = true bb.MaxDistance = 400
			local t = Instance.new("TextLabel") t.Name = "T" t.Size = UDim2.fromScale(1, 1) t.BackgroundTransparency = 0.4 t.BackgroundColor3 = Color3.new(0, 0, 0)
			t.TextColor3 = Color3.fromRGB(255, 230, 120) t.TextScaled = true t.Font = Enum.Font.GothamBold t.Parent = bb
			bb.Parent = head
		end
		bb.T.Text = "[phoenix] " .. string.sub(tostring(text), 1, 120)
		local stamp = os.clock() bb:SetAttribute("Stamp", stamp)
		task.delay(10, function() if bb.Parent and bb:GetAttribute("Stamp") == stamp then bb:Destroy() end end)
	end)
end
Phoenix.dbg = dbg

-- ===== the knock =====
local function push(root, dir, power, lift, knocker)
	local ih = rawget(_G, "SOPItemHandler")
	local kfBefore = (CombatUtil and CombatUtil.dmgPct) and CombatUtil.dmgPct(root.Parent) or nil -- KNOCKFIX Nov 10c
	if type(ih) == "table" and type(ih.push) == "function" then
		local ok, res = pcall(ih.push, root, dir, power, lift, knocker)
		if ok then return res end
	end
	local model = root.Parent
	if CombatUtil and CombatUtil.isProtected(model) then return false end
	if knocker and KnockTag and CombatUtil and not CombatUtil.isSelfKnock(model, knocker) then pcall(function() KnockTag:tag(model, knocker) end) end
	local f = unitFlat(dir, Vector3.new(1, 0, 0))
	local s = CombatUtil and CombatUtil.knockbackScale(model) or 1
	-- KNOCKFIX Nov 10c (Tab, the owner 10:18 PM Nov 10 'fix 2 1 and 3'; switch ReplicatedStorage.KnockFixNov10c, false = v1012 exactly)
	-- backup push: now x(1 + %/100) x KnockbackScale and adds % like every other push (Tank / Berserker / shields / Sloth as before)
	if CombatUtil and CombatUtil.kfFallbackMult then s *= CombatUtil.kfFallbackMult(model, power, kfBefore) end
	local bv = Instance.new("BodyVelocity")
	bv.Velocity = (f * power + Vector3.new(0, power * lift, 0)) * s
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5) bv.P = 3000 bv.Parent = root
	Debris:AddItem(bv, 0.4)
	return true
end
Phoenix.push = push
local function fighters()
	local out = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character and p:GetAttribute("InRound") and not p:GetAttribute("RoundFrozen") then table.insert(out, p.Character) end
	end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, b in ipairs(bots:GetChildren()) do if b:IsA("Model") then table.insert(out, b) end end end
	return out
end
local function blastHit(player, char, pos, radius, power)
	local n = 0
	for _, m in ipairs(fighters()) do
		if m ~= char then
			local r = m:FindFirstChild("HumanoidRootPart")
			local h = m:FindFirstChildOfClass("Humanoid")
			local isBot = Players:GetPlayerFromCharacter(m) == nil
			local rr = isBot and CFG.BOT_R * radius / CFG.LAND_R or radius
			if r and h and h.Health > 0 and (r.Position - pos).Magnitude <= rr and not frozen(m) then
				local dir = flat(r.Position - pos)
				if dir.Magnitude < 0.3 then dir = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) end
				if push(r, dir, power, CFG.LIFT, char) then n += 1 end
			end
		end
	end
	return n
end
Phoenix.blastHit = blastHit

-- ===== flight =====
local function release(r)
	if r.released then return end
	r.released = true
	for _, k in ipairs({ "ap", "ao", "att", "ball" }) do if r[k] then pcall(function() r[k]:Destroy() end) r[k] = nil end end
	for _, x in ipairs(r.fx or {}) do pcall(function() x:Destroy() end) end
	r.fx = {}
	for _, k in ipairs({ "aCast", "aFly", "aDive" }) do if r[k] then pcall(function() r[k]:Stop(0.15) end) r[k] = nil end end
	if r.hum and r.hum.Parent then pcall(function() r.hum.AutoRotate = true end) end
	if r.root and r.root.Parent and r.char.Parent and r.player.Parent then
		pcall(function() r.root:SetNetworkOwner(r.player) end)
	end
	if r.char and r.char.Parent then r.char:SetAttribute("PhoenixDive", nil) end
end
local function stop(player, why)
	local r = active[player]
	if not r then return end
	active[player] = nil
	r.stopped = why or "stop"
	release(r)
end
Phoenix.stop = stop
local function still(r)
	return active[r.player] == r and not r.released and alive(r.player, r.char) ~= nil
		and r.player:GetAttribute("InRound") == true and not r.player:GetAttribute("RoundFrozen") and KitManager:getKitName(r.player) == KIT
end
-- (Cline, v593, owner's call) Chronos's freeze used to ABORT the dive, so he dropped out of the sky
-- after the thaw with the cooldown spent. The dive now holds in the air while time is stopped and
-- carries on from the same point afterwards; r.frozenAcc is the paused time, taken off the progress
-- clock so the flight cannot skip ahead.
local function holdFrozen(r)
	while frozen(r.char) do
		if active[r.player] ~= r or r.released or alive(r.player, r.char) == nil
			or r.player:GetAttribute("InRound") ~= true or r.player:GetAttribute("RoundFrozen")
			or KitManager:getKitName(r.player) ~= KIT then return false end
		local t = now()
		task.wait(0.05)
		r.frozenAcc = (r.frozenAcc or 0) + (now() - t)
	end
	return true
end
local function grab(player, char, root, hum)
	local r = { player = player, char = char, root = root, hum = hum, t0 = now(), fx = {} }
	local att = Instance.new("Attachment") att.Name = "PhoenixAtt" att.Parent = root
	local ap = Instance.new("AlignPosition") ap.Name = "PhoenixAP" ap.Mode = Enum.PositionAlignmentMode.OneAttachment ap.Attachment0 = att
	ap.RigidityEnabled = true ap.Position = root.Position ap.Parent = root
	local ao = Instance.new("AlignOrientation") ao.Name = "PhoenixAO" ao.Mode = Enum.OrientationAlignmentMode.OneAttachment ao.Attachment0 = att
	ao.RigidityEnabled = true ao.CFrame = root.CFrame - root.Position ao.Parent = root
	r.att, r.ap, r.ao = att, ap, ao
	pcall(function() root:SetNetworkOwner(nil) end)
	hum.AutoRotate = false
	char:SetAttribute("PhoenixDive", true)
	active[player] = r
	return r
end
local function upright(dir) return CFrame.lookAt(Vector3.new(), unitFlat(dir, Vector3.new(0, 0, -1))) end

local function doDive(player, r, aim, p)
	local root, hum, char = r.root, r.hum, r.char
	local face = upright(flat(p.land - root.Position).Magnitude > 1 and (p.land - root.Position) or aim)
	-- cast: crouch, wings flare, fire bursts out
	r.aCast = playAnim(hum, ANIM.cast, 0.05, 2.3) -- v514: gather + flare fit the cast
	for _, x in ipairs(bodyFX(char, root)) do table.insert(r.fx, x) end
	local g = root.Position - Vector3.new(0, CFG.FEET - 0.15, 0)
	ring(g, 2, 16, 0.4, FLAME, 0.1)
	burst(root.Position, 26, 26, 0.6, 3, TEX.fire, nil, 60)
	soundAt(root, SND.fire, 0.9, 1.15)
	soundAt(root, SND.whoosh, 0.8, 0.9)
	fxAll("cast", player, root.Position)
	local t0 = now()
	while now() - t0 - (r.frozenAcc or 0) < CFG.CAST do -- (Cline, v593) cast clock pauses while frozen
		if not holdFrozen(r) or not still(r) then return end
		r.ao.CFrame = face
		task.wait()
	end
	if r.aCast then r.aCast:Stop(0.1) r.aCast = nil end
	-- flight + dive
	local path = p.path
	local T = p.self and CFG.SELF_T or (CFG.T0 + path.total * CFG.TPER)
	r.aFly = playAnim(hum, ANIM.fly, 0.1)
	soundAt(root, SND.flap, 0.7, 0.8)
	local diving = false
	r.frozenAcc = 0 -- (Cline, v593) the cast is done; the dive counts its own paused time
	local tStart = now()
	while true do
		if not holdFrozen(r) or not still(r) then return end -- (Cline, v593) hold in the air, do not abort
		local u = math.clamp((now() - tStart - (r.frozenAcc or 0)) / T, 0, 1)
		-- ease: quick lift, steady glide, accelerate into the dive
		local e = u < CFG.DIVE_AT and (u / CFG.DIVE_AT) ^ 0.85 * CFG.DIVE_AT or CFG.DIVE_AT + ((u - CFG.DIVE_AT) / (1 - CFG.DIVE_AT)) ^ 1.6 * (1 - CFG.DIVE_AT)
		local s = e * path.total
		local pos = pathAt(path, s)
		local ahead = pathAt(path, math.min(path.total, s + 2))
		r.ap.Position = pos
		r.ao.CFrame = upright(flat(ahead - pos).Magnitude > 0.2 and (ahead - pos) or face.LookVector)
		if not diving and u >= CFG.DIVE_AT then
			diving = true
			if r.aFly then r.aFly:Stop(0.08) r.aFly = nil end
			r.aDive = playAnim(hum, ANIM.dive, 0.08)
			r.ball = fireball(char, root)
			soundAt(root, SND.whoosh, 1.0, 1.25)
			fxAll("dive", player)
		end
		if u >= 1 then break end
		task.wait()
	end
	if not still(r) then return end
	-- impact: hold the landing until he is on it (<= 0.25 s), then put him exactly there, still, while the server still owns him
	-- (real client ph434a: releasing on the last flight frame handed him back mid-dive at full speed and he slid off the far side)
	local pos = p.land
	r.ap.Position = pos
	local faceL = upright(flat(pos - root.Position).Magnitude > 0.5 and (pos - root.Position) or face.LookVector)
	r.ao.CFrame = faceL
	local t1 = now()
	while now() - t1 < 0.25 and (root.Position - pos).Magnitude > 1 do
		task.wait()
		if not still(r) then return end
	end
	pcall(function()
		if (root.Position - pos).Magnitude > 1 then root.CFrame = CFrame.new(pos) * faceL end
		root.AssemblyLinearVelocity = Vector3.new()
		root.AssemblyAngularVelocity = Vector3.new()
	end)
	release(r)
	active[player] = nil
	pcall(function() root.AssemblyLinearVelocity = Vector3.new() end)
	playAnim(hum, ANIM.land, 0.03)
	blastFX(pos, CFG.LAND_R)
	r.hits = blastHit(player, char, pos, CFG.LAND_R, CFG.POWER)
	return true
end

local function aimFor(player, root)
	local a = aimOf[player]
	if a and now() - a.t <= CFG.AIM_FRESH then return a.v end
	return unitFlat(root.CFrame.LookVector, Vector3.new(0, 0, -1))
end
local function press(player)
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end
	if KitManager:getKitName(player) ~= KIT then return end
	local char = player.Character
	local root, hum = alive(player, char)
	if not root then return end
	if frozen(char) or active[player] then return end
	if (readyAt[player] or 0) > now() then return end
	local aim = aimFor(player, root)
	local rp = rayParams(char)
	local g = groundUnder(char, root.Position, rp, 8)
	local own = g and pillarOf(g.Instance) or nil
	local B = root.Position
	local p = plan(char, B, aim, own)
	if not p then fail(player, "No pillar in reach!") return end
	local effCd = KitManager.effAbilityCooldown(player, KIT, CFG.COOLDOWN)
	readyAt[player] = now() + effCd
	sendCooldown(player, effCd) -- v498 (the owner 9:57 AM Oct 25, bug 2): the button counts the seconds down (was "DIVE" for the whole cooldown)
	local r = grab(player, char, root, hum)
	local ok, err = pcall(doDive, player, r, aim, p)
	if not ok then warn("[PhoenixServer] dive: " .. tostring(err)) end
	if active[player] == r then stop(player, "end") end
	release(r)
end
Phoenix.press = press

-- ===== rebirth (PassiveKits' once-a-round revive calls this) =====
-- v529 PHOENIX EGG REBIRTH (the owner, Oct 27 10:38 PM: "his ability whenever he falls in the water the guy should morph into a phoenix egg
-- in the water, then for 4 seconds it should shake around until finally pop up rise up super high and the guy should fall down and glide
-- down slowly with the new phoenix avatar"). Once per round, when he would die in the water (or fall out):
--   EGG (4 s): he vanishes into a big phoenix egg sitting in a floating nest on the water where he fell (ServerStorage.SOPPhoenixAssets
--     .Egg / .Nest when ART's meshes are there, else a built egg + twig nest). It wobbles harder and harder, cracks glow, embers rise
--     (every client animates the wobble: PhoenixClient "egg"). He is held just above the water and shielded, so nothing can drown or
--     knock him.
--   POP: the shell bursts into shards in a ring of fire; he shoots up out of it, super high (RISE_TO studs over the tallest top), now the
--     TRUE PHOENIX (ServerStorage.SOPPhoenixAssets.BirdRig: its Skin_* parts and props replace his schoolboy skin; without it, flame
--     wings). He keeps the bird form until he dies / the round ends.
--   GLIDE: he glides down slowly (GLIDE_SPEED studs/s) in a gentle arc to a pillar top that isn't collapsing (the last one he stood on,
--     else the nearest), then lands in the old rebirth blast (knock 12 studs, 1.5 s shield).
-- Returns true at once (PassiveKits / WaterDeath then spare him); the sequence runs on its own.
local EGG = { HOLD = 4, LIFT = 4.5, RISE_TO = 75, RISE_T = 1.1, GLIDE_SPEED = 17, GLIDE_MIN = 3.2, GLIDE_MAX = 6.5, EGG_H = 7.5 }
Phoenix.EGG = EGG
local rebirthing = {}
Phoenix.rebirthing = rebirthing
local function bestLanding(char, from, lastGround, rp)
	local wl = waterLine()
	local best, bestD, prefer
	if typeof(lastGround) == "Vector3" then
		local ok, hit = pcall(function() return Workspace:Raycast(lastGround + Vector3.new(0, 4, 0), Vector3.new(0, -12, 0), rp) end)
		if ok and hit then prefer = pillarOf(hit.Instance) end
	end
	for _, pr in ipairs(pillars()) do
		local m, top = pr.model, pr.top
		local topY = top.Position.Y + top.Size.Y * 0.5
		if not pillarFalling(m) and top.CanCollide and topY > wl + 4 then
			local d = flat(top.Position - from).Magnitude
			if m == prefer then d = -1 end
			if not bestD or d < bestD then best, bestD = pr, d end
		end
	end
	if not best then return nil end
	local land = landingOn(best.top, from, rp)
	if not land then
		local c = best.top.Position
		land = Vector3.new(c.X, c.Y + best.top.Size.Y * 0.5 + CFG.FEET, c.Z)
	end
	if prefer == best.model and typeof(lastGround) == "Vector3" then
		local ok, hit = pcall(function() return Workspace:Raycast(lastGround + Vector3.new(0, 6, 0), Vector3.new(0, -14, 0), rp) end)
		if ok and hit and pillarOf(hit.Instance) == best.model then land = Vector3.new(lastGround.X, hit.Position.Y + CFG.FEET, lastGround.Z) end
	end
	return land, best
end
Phoenix.bestLanding = bestLanding
local function tallest()
	local y = 150
	for _, pr in ipairs(pillars()) do y = math.max(y, pr.top.Position.Y + pr.top.Size.Y * 0.5) end
	return y
end
-- hide / show his whole body (server Transparency, saved per part)
local function hideBody(char)
	local saved = {}
	for _, d in ipairs(char:GetDescendants()) do
		if (d:IsA("BasePart") and d.Name ~= "HumanoidRootPart") or d:IsA("Decal") then
			saved[d] = d.Transparency d.Transparency = 1
		elseif d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("BillboardGui") or d:IsA("PointLight") then
			saved[d] = d.Enabled d.Enabled = false
		end
	end
	return saved
end
local function showBody(saved)
	for d, v in pairs(saved or {}) do
		if d.Parent then pcall(function() if type(v) == "boolean" then d.Enabled = v else d.Transparency = v end end) end
	end
end
-- the egg + nest model at pos (the water surface)
local function buildEgg(pos)
	local model = Instance.new("Model") model.Name = "PhoenixEgg"
	local assets = SS:FindFirstChild("SOPPhoenixAssets")
	local eggT = assets and assets:FindFirstChild("Egg")
	local nestT = assets and assets:FindFirstChild("Nest")
	local eggNestT = assets and assets:FindFirstChild("EggNest") -- v534: ART's egg-in-a-nest mesh (one piece)
	local egg
	if eggNestT and eggNestT:IsA("BasePart") then
		egg = eggNestT:Clone()
		local k = (EGG.EGG_H * 1.25) / math.max(0.1, egg.Size.Y)
		egg.Size = egg.Size * k
		nestT = nil
	elseif eggT and eggT:IsA("BasePart") then
		egg = eggT:Clone()
		local k = EGG.EGG_H / math.max(0.1, egg.Size.Y)
		egg.Size = egg.Size * k
	else
		egg = Instance.new("Part") egg.Shape = Enum.PartType.Ball egg.Size = Vector3.new(EGG.EGG_H * 0.74, EGG.EGG_H * 0.74, EGG.EGG_H * 0.74)
		local m = Instance.new("SpecialMesh") m.MeshType = Enum.MeshType.Sphere m.Scale = Vector3.new(1, 1.35, 1) m.Parent = egg
		egg.Color = Color3.fromRGB(255, 196, 120) egg.Material = Enum.Material.SmoothPlastic
		-- flame speckles
		for k = 1, 9 do
			local sp = Instance.new("Part") sp.Name = "Speckle" sp.Shape = Enum.PartType.Ball sp.Size = Vector3.new(0.9, 0.9, 0.9) sp.Material = Enum.Material.Neon
			sp.Color = (k % 2 == 0) and EMBER or FLAME sp.Anchored = true sp.CanCollide = false sp.CanQuery = false sp.CanTouch = false sp.CastShadow = false
			local a, h = k * 2.39, (k / 9 - 0.5) * 0.8
			local r = egg.Size.X * 0.5 * math.sqrt(1 - h * h)
			sp:SetAttribute("Off", Vector3.new(math.cos(a) * r * 0.97, h * egg.Size.Y * 0.5 * 1.35, math.sin(a) * r * 0.97))
			sp.Parent = model
		end
	end
	egg.Name = "Egg" egg.Anchored = true egg.CanCollide = false egg.CanQuery = false egg.CanTouch = false egg.CastShadow = true
	egg.CFrame = CFrame.new(pos + Vector3.new(0, eggNestT and (egg.Size.Y * 0.5 - 0.9) or EGG.EGG_H * 0.42, 0)) -- (v534: the nest sits in the water line)
	egg.Parent = model
	model.PrimaryPart = egg
	for _, sp in ipairs(model:GetChildren()) do
		local off = sp:GetAttribute("Off")
		if off then sp.CFrame = egg.CFrame * CFrame.new(off) end
	end
	if nestT and nestT:IsA("BasePart") then
		local n = nestT:Clone()
		local k = (EGG.EGG_H * 1.35) / math.max(0.1, math.max(n.Size.X, n.Size.Z))
		n.Size = n.Size * k
		n.Name = "Nest" n.Anchored = true n.CanCollide = false n.CanQuery = false n.CanTouch = false
		n.CFrame = CFrame.new(pos + Vector3.new(0, n.Size.Y * 0.3, 0))
		n.Parent = model
	elseif eggNestT then -- v534: the nest is part of the mesh
	else -- a twig ring floating on the water
		for k = 0, 13 do
			local a = k * math.pi * 2 / 14
			local tw = Instance.new("Part") tw.Name = "Twig" tw.Shape = Enum.PartType.Cylinder
			tw.Size = Vector3.new(4.2, 0.75, 0.75) tw.Material = Enum.Material.Wood
			tw.Color = (k % 3 == 0) and Color3.fromRGB(110, 72, 40) or Color3.fromRGB(140, 96, 52)
			tw.Anchored = true tw.CanCollide = false tw.CanQuery = false tw.CanTouch = false
			local r = EGG.EGG_H * 0.48
			tw.CFrame = CFrame.new(pos + Vector3.new(math.cos(a) * r, 0.5 + (k % 2) * 0.45, math.sin(a) * r)) * CFrame.Angles(0, -a + math.pi / 2, math.rad((k % 2 == 0) and 12 or -12))
			tw.Parent = model
		end
	end
	local glow = Instance.new("PointLight") glow.Name = "EggGlow" glow.Color = FLAME glow.Range = 20 glow.Brightness = 1 glow.Parent = egg
	emitter(egg, { Name = "EggEmbers", Texture = TEX.spark, Color = ColorSequence.new(GOLD, EMBER), LightEmission = 1, Size = seq(0.5, 0),
		Transparency = seq(0, 1), Lifetime = NumberRange.new(0.8, 1.4), Rate = 8, Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(25, 25),
		Acceleration = Vector3.new(0, 5, 0) })
	model.Parent = fxFolder
	return model, egg
end
-- the TRUE PHOENIX: the BirdRig's skins + props replace his skins (welded to his own limbs, the same weld offsets)
local function birdForm(char)
	local assets = SS:FindFirstChild("SOPPhoenixAssets")
	local rig = assets and assets:FindFirstChild("BirdRig")
	if not rig then return false end
	local hidden = 0
	for _, d in ipairs(char:GetChildren()) do
		if d:IsA("BasePart") and (string.sub(d.Name, 1, 5) == "Skin_" or d.Name == "BackpackBling") then d.Transparency = 1 hidden += 1 end -- (v534: + the schoolboy backpack)
		if d:IsA("Accessory") then pcall(function() d.Handle.Transparency = 1 end) end
	end
	local added = 0
	for _, p in ipairs(rig:GetChildren()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and not (char:FindFirstChild(p.Name) and not string.find(p.Name, "_")) then
			local w = p:FindFirstChildWhichIsA("JointInstance")
			local other = w and ((w.Part0 == p) and w.Part1 or w.Part0)
			local limb = other and char:FindFirstChild(other.Name)
			if limb and limb:IsA("BasePart") then
				local skinIs0 = (w.Part0 == p)
				local c = p:Clone()
				c.Name = (string.sub(p.Name, 1, 4) == "Wing") and p.Name or ("Bird_" .. p.Name) -- v534: WingL / WingR keep their names (the bird clips pose them)
				c.Anchored = false c.CanCollide = false c.CanQuery = false c.CanTouch = false c.Massless = true
				local cw = c:FindFirstChildWhichIsA("JointInstance")
				if skinIs0 then cw.Part0 = c cw.Part1 = limb else cw.Part0 = limb cw.Part1 = c end
				c.Parent = char
				added += 1
			end
		end
	end
	char:SetAttribute("PhoenixForm", "bird")
	return added > 0
end
Phoenix.birdForm = birdForm
local function eggOK(player, char)
	return alive(player, char) ~= nil and player:GetAttribute("InRound") == true and KitManager:getKitName(player) == KIT
end
function Phoenix.rebirth(player, lastGround)
	local char = player.Character
	local root, hum = alive(player, char)
	if not root then return false end
	if rebirthing[player] then return true end
	stop(player, "rebirth")
	local rp = rayParams(char)
	local land0 = bestLanding(char, typeof(lastGround) == "Vector3" and lastGround or root.Position, lastGround, rp)
	if not land0 then return false end
	local wl = waterLine()
	local eggPos = Vector3.new(root.Position.X, wl + 0.2, root.Position.Z)
	local r = grab(player, char, root, hum)
	r.rebirth = true
	rebirthing[player] = r
	char:SetAttribute("PhoenixDive", nil)
	char:SetAttribute("PhoenixEgg", true)
	local hold = CFrame.new(eggPos + Vector3.new(0, EGG.LIFT, 0))
	root.AssemblyLinearVelocity = Vector3.new() root.AssemblyAngularVelocity = Vector3.new()
	root.CFrame = hold
	r.ap.Position = hold.Position
	if CombatUtil and CombatUtil.addShield then pcall(function() CombatUtil.addShield(char, EGG.HOLD + EGG.RISE_T + EGG.GLIDE_MAX + 1) end) end
	local saved = hideBody(char)
	r.saved = saved
	local model, egg = buildEgg(eggPos)
	r.egg = model
	soundAt(egg, SND.rare, 0.8, 0.8)
	fxAll("egg", player, model, EGG.HOLD)
	task.spawn(function()
		local okSeq, err = pcall(function()
			-- EGG: hold him there (re-asserted every beat: the water scripts must find him above the line)
			local t0 = now()
			while now() - t0 < EGG.HOLD do
				task.wait(0.1)
				if not eggOK(player, char) then error("gone: egg not ok") end
				if rebirthing[player] ~= r then error("gone: replaced (egg)") end
				-- (Tab, Oct 31 sweep) the sea keeps RISING in sudden death; RoundSystem drowns anyone below water + 1, egg shield or not.
				-- The egg was held at the water height from the moment he died, so ~2 s in the rise drowned him. It now rides up with the water.
				local wlNow = waterLine()
				if wlNow > wl then
					local dy = wlNow - wl
					wl = wlNow
					hold = hold + Vector3.new(0, dy, 0)
					if r.ap then r.ap.Position = hold.Position end
					pcall(function() model:PivotTo(model:GetPivot() + Vector3.new(0, dy, 0)) model:SetAttribute("Lift", (tonumber(model:GetAttribute("Lift")) or 0) + dy) end)
				end
				if root.Position.Y < wl + 2.5 then root.CFrame = hold end
				local u = (now() - t0) / EGG.HOLD
				local gl = egg:FindFirstChild("EggGlow") if gl then gl.Brightness = 1 + 5 * u end
				local em = egg:FindFirstChild("EggEmbers") if em then em.Rate = 8 + 60 * u end
			end
			-- POP
			local top = egg.Position
			blastFX(top, 9)
			fxAll("eggpop", player, top)
			soundAt(root, SND.boom, 0.9, 1.1)
			for _, pt in ipairs(model:GetChildren()) do
				if pt:IsA("BasePart") and pt ~= egg and pt.Name ~= "Nest" and pt.Name ~= "Twig" then pt:Destroy() end
			end
			for k = 1, 12 do -- shell shards
				local a = k * math.pi * 2 / 12
				local sh = anchored("EggShard", Vector3.new(1.8, 1.4, 0.3), CFrame.new(top + Vector3.new(math.cos(a) * 2, math.random() * 2, math.sin(a) * 2)) * CFrame.Angles(math.random() * 3, a, 0),
					(egg:IsA("MeshPart") and Color3.fromRGB(255, 176, 92) or egg.Color), Enum.Material.SmoothPlastic, 0)
				TweenService:Create(sh, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = sh.CFrame + Vector3.new(math.cos(a) * 11, 7 + math.random() * 6, math.sin(a) * 11), Transparency = 1 }):Play()
				Debris:AddItem(sh, 1)
			end
			egg.Transparency = 1
			for _, x in ipairs(egg:GetChildren()) do pcall(function() x.Enabled = false end) end
			Debris:AddItem(model, 3)
			r.egg = nil
			char:SetAttribute("PhoenixEgg", nil)
			showBody(saved)
			r.saved = nil
			dbg(char, "pop")
			local okB, bird = pcall(birdForm, char)
			if not okB then dbg(char, "birdForm error: " .. tostring(bird)) bird = false end
			pcall(function() root:SetNetworkOwner(nil) end) -- v535: new parts joined his assembly: keep the server driving it
			dbg(char, "anch " .. tostring(root.Anchored) .. " aroot " .. tostring(root.AssemblyRootPart and root.AssemblyRootPart.Name) .. " mass " .. tostring(math.floor(tonumber(root.AssemblyMass) or -1)) .. " ap " .. tostring(r.ap and r.ap.Enabled) .. " " .. tostring(r.ap and r.ap.Parent ~= nil))
			dbg(char, (char:GetAttribute("PhoenixDbg") or "") .. " | bird " .. tostring(bird) .. " owner " .. tostring((function() local o local ok = pcall(function() o = root:GetNetworkOwner() end) return ok and (o and o.Name or "server") or "?" end)()))
			if not bird then for _, x in ipairs(bodyFX(char, root)) do table.insert(r.fx, x) end end
			r.aFly = playAnim(hum, bird and BIRD.rebirth or ANIM.cast, 0.05, 1) -- v534: the true phoenix bursts open (REBIRTH clip)
			-- RISE: straight up, super high
			local y1 = math.max(tallest() + EGG.RISE_TO, hold.Position.Y + 60)
			local p0 = hold.Position
			local p1 = Vector3.new(p0.X, y1, p0.Z)
			t0 = now()
			local nextOwn = 0
			while now() - t0 < EGG.RISE_T do
				RunService.Heartbeat:Wait()
				if not eggOK(player, char) then error("gone: rise not ok") end
				if rebirthing[player] ~= r then error("gone: replaced (rise)") end
				if not r.ap or not r.ap.Parent then error("gone: lift lost (rise)") end
				if now() >= nextOwn then nextOwn = now() + 0.25 pcall(function() root:SetNetworkOwner(nil) end) end
				local u = math.clamp((now() - t0) / EGG.RISE_T, 0, 1)
				local tp = p0:Lerp(p1, 1 - (1 - u) ^ 3)
				r.ap.Position = tp
				-- v536 (real client px535a: the lift alone left the bird at the water line - "rose to 62 (asked 238)"): carry him there too
				if (root.Position - tp).Magnitude > 2.5 then
					root.CFrame = CFrame.new(tp) * (root.CFrame - root.Position)
					root.AssemblyLinearVelocity = Vector3.new()
				end
			end
			-- GLIDE: a slow arc down to a standing top (re-picked now: pillars may have fallen while he was an egg)
			dbg(char, string.format("rose to %d (asked %d) anch %s aroot %s", math.floor(root.Position.Y), math.floor(p1.Y), tostring(root.Anchored), tostring(root.AssemblyRootPart and root.AssemblyRootPart.Name)))
			local land = bestLanding(char, p1, lastGround, rp) or land0
			local dist = (land - p1).Magnitude
			local T = math.clamp(dist / EGG.GLIDE_SPEED, EGG.GLIDE_MIN, EGG.GLIDE_MAX)
			local dir = unitFlat(land - p1, Vector3.new(0, 0, -1))
			r.ao.CFrame = upright(dir)
			soundAt(root, SND.flap, 0.8, 0.9)
			if bird then -- v534: glide down on spread wings (GLIDE clip, looped), a few strong flaps first
				if r.aFly then pcall(function() r.aFly:Stop(0.25) end) end
				r.aFly = playAnim(hum, BIRD.glide, 0.25, 1)
				if r.aFly then pcall(function() r.aFly.Looped = true end) end
				local fl = playAnim(hum, BIRD.flap, 0.1, 1)
				if fl then pcall(function() fl.Looped = false end) task.delay(1.1, function() pcall(function() fl:Stop(0.3) end) end) end
			end
			fxAll("glide", player, land, T)
			t0 = now()
			while now() - t0 < T do
				RunService.Heartbeat:Wait()
				if not eggOK(player, char) then error("gone: glide not ok") end
				if rebirthing[player] ~= r then error("gone: replaced (glide)") end
				if now() >= nextOwn then nextOwn = now() + 0.25 pcall(function() root:SetNetworkOwner(nil) end) end
				local u = math.clamp((now() - t0) / T, 0, 1)
				local h = Vector3.new(p1.X, 0, p1.Z):Lerp(Vector3.new(land.X, 0, land.Z), u)
				local y = p1.Y + (land.Y - p1.Y) * (u * u * (3 - 2 * u)) + math.sin(u * math.pi) * 6
				local gp = Vector3.new(h.X, y, h.Z)
				r.ap.Position = gp
				if (root.Position - gp).Magnitude > 2.5 then -- v536: carried along the glide too (see the rise)
					root.CFrame = CFrame.new(gp) * (r.ao and r.ao.CFrame or (root.CFrame - root.Position))
					root.AssemblyLinearVelocity = Vector3.new()
				end
			end
			r.ap.Position = land
			task.wait(0.05)
			if not eggOK(player, char) or rebirthing[player] ~= r or active[player] ~= r or r.released then error("gone: landing cancelled") end
			-- LAND: the rebirth blast (as before)
			blastFX(land, CFG.REBIRTH_R)
			soundAt(root, SND.rare, 0.9, 1)
			fxAll("rebirth", player, land)
			blastHit(player, char, land, CFG.REBIRTH_R, CFG.REBIRTH_POWER)
			if CombatUtil and CombatUtil.addShield then pcall(function() CombatUtil.addShield(char, CFG.REBIRTH_SHIELD) end) end
			playAnim(hum, ANIM.land, 0.05, 1)
		end)
		if not okSeq and tostring(err):find("gone") == nil then warn("[PhoenixServer] rebirth: " .. tostring(err)) end
		if not okSeq then dbg(char, "stopped: " .. tostring(err)) else dbg(char, "landed") end
		if r.egg then pcall(function() r.egg:Destroy() end) r.egg = nil end
		if r.saved then showBody(r.saved) r.saved = nil end
		if char.Parent then char:SetAttribute("PhoenixEgg", nil) end
		if rebirthing[player] == r then rebirthing[player] = nil end
		if active[player] == r then active[player] = nil end
		release(r)
		-- dropped mid-sequence (round end / morph / left) while still above the sea: nothing else to do; the water scripts own him again
	end)
	return true
end

-- ===== wiring =====
if abilityRemote then
	abilityRemote.OnServerEvent:Connect(function(player)
		if KitManager:getKitName(player) ~= KIT then return end
		if not AntiCheat:isSane(player) then return end
		if not AntiCheat:rateLimit(player, "PhoenixPress", 8, 1) then return end -- (Tab, Nov 10 code health) same limit as Flash / Kangaroo / Swimmer
		task.spawn(press, player)
	end)
end
phEvent.OnServerEvent:Connect(function(player, what, v)
	if not AntiCheat:isSane(player) or not AntiCheat:rateLimit(player, "PhoenixAim", 30, 1) then return end -- (Tab, Oct 31 sweep) same checks as the Judas aim remote
	if what == "aim" and typeof(v) == "Vector3" and v.X == v.X and v.Z == v.Z and math.abs(v.X) < 1e4 and math.abs(v.Z) < 1e4 then
		local f = flat(v)
		if f.Magnitude > 0.05 then aimOf[player] = { v = f.Unit, t = now() } end
	end
end)
local function hook(player)
	player:GetAttributeChangedSignal("InRound"):Connect(function()
		if player:GetAttribute("InRound") ~= true then stop(player, "round") readyAt[player] = nil end
	end)
	player:GetAttributeChangedSignal("RoundFrozen"):Connect(function() if player:GetAttribute("RoundFrozen") then stop(player, "frozen") end end)
	player:GetAttributeChangedSignal("CurrentKit"):Connect(function() stop(player, "morph") end)
	player.CharacterRemoving:Connect(function() stop(player, "respawn") end)
	player.CharacterAdded:Connect(function(c)
		local h = c:WaitForChild("Humanoid", 10)
		if h then h.Died:Connect(function() stop(player, "died") end) end
	end)
end
Players.PlayerAdded:Connect(hook)
for _, p in ipairs(Players:GetPlayers()) do hook(p) end
Players.PlayerRemoving:Connect(function(player)
	stop(player, "left")
	readyAt[player] = nil
	aimOf[player] = nil
end)
print("[PhoenixServer] Ready (v534 oct28 true phoenix)")
````

## s0213-part-1

Path: `ServerScriptService/PillarCollapse.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `ae3c2f0a72636d939ecb290a56a9c8601b7dd3c088500c45ba0f3f8aa034e7f5`.

````lua
-- PillarCollapse (Tab, Oct 22 2026, v404 ENDGAME PACING & DRAW FIX; the owner 11:06 AM directive, written with Poke):
--   "When water level reaches 70%, trigger Pillar Collapse: randomly sink or crumble remaining outer pillars one by one every
--    4 seconds, forcing surviving players onto the central 1-2 pillars to fight."
-- RoundSystem publishes the water level as Workspace.SOPWaterPct (0-100) during the rise and clears it when the round ends.
-- From 70%: every 4 s a random outer pillar that is still up shakes and flashes for 1 s (low rumble), then breaks off a few
-- chunks and sinks into the sea. Whoever stands on it falls in and the normal water rules take them (DROWNED!). The
-- MiddlePillar never goes. Everything waits while Chronos has time frozen (Workspace.SOPTimeStoppedUntil) and carries on
-- after. All pillars are back in place at the end of the round (and again at intermission / round start).
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local SSS = game:GetService("ServerScriptService")
local SS = game:GetService("ServerStorage")
local Debris = game:GetService("Debris")

-- v407 COLLAPSE RETUNE (Tab, Oct 22 2026; the owner 3:32 PM directive with Poke): from 52% water (was 70%) one random outer pillar
--   every 2.5 s (was 4 s). Telegraph 1.0 s: aggressive X/Z shake + neon orange #FF6600 flash + rumble. Crumble 1.5 s: every part's
--   CanCollide = false (whoever stands on it drops into the sea), a rock + dust burst off the top, a splash at the water line, and
--   it sinks fast. 2 neighbouring outer pillars (random each round; the arena has no inner ring) are protected until 85% water,
--   then join the same 2.5 s cadence. The MiddlePillar never goes. Bodies on a crumbling pillar get SOPCollapseFallAt (server
--   time) so the client labels the death DROWNED!, not a knock-off. Freeze pause + round reset as before (collision restored).
local Pacing = require(SSS:WaitForChild("SuddenDeathPacing", 10))
-- Presentation exports track the actual pacing configuration; clients never choose protection.
Workspace:SetAttribute("SOPCollapseCueStartsAt",Pacing.COLLAPSE_AT)
Workspace:SetAttribute("SOPCollapseCueUntil",Pacing.PROTECT_UNTIL)
local arena = Workspace:WaitForChild("Arena", 30)
if not arena then return end

local RUMBLE_ID = "rbxassetid://9118749929" -- SOPAudio.Rumble, already in the game
local BOOM_ID = "rbxassetid://9117982785"   -- SOPKitSoundDefs.Boom, already in the game
local WARN_COLOR = Pacing.WARN_COLOR or Color3.fromRGB(255, 102, 0) -- v407: #FF6600 (was 255,120,40)
local Players = game:GetService("Players")
local DUST_TEX = "rbxasset://textures/particles/smoke_main.dds" -- built-in
local DROP_TEX = "rbxassetid://102205518711597" -- WaterFX's droplet, already in the game
local SPRAY_TEX = "rbxassetid://74946196921889" -- WaterFX's white spray flipbook, already in the game

local pillars = {}
for _, m in ipairs(arena:GetChildren()) do
	if m:IsA("Model") and Pacing.isOuter(m.Name) then
		local e = { name = m.Name, model = m, home = m:GetPivot(), down = false, cc = {} }
		e.phase = (tonumber(m.Name:match("%d+")) or 0) * 0.73
		e.pos = e.home.Position
		for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then e.cc[d] = d.CanCollide end end -- v407: restored at reset
		table.insert(pillars, e)
	end
end
table.sort(pillars, function(a, b) return a.name < b.name end)

local token = 0
local running = false
local rng = Random.new()
local PillarMotion = require(SSS:WaitForChild("PillarMotionNov15"))


local function frozen()
	return (tonumber(Workspace:GetAttribute("SOPTimeStoppedUntil")) or 0) > Workspace:GetServerTimeNow()
end

-- waits `secs` of un-frozen time; false if the round moved on meanwhile
local function waitRun(secs, my)
	local left = secs
	while left > 0 do
		local dt = RunService.Heartbeat:Wait()
		if token ~= my then return false end
		if not frozen() then left -= dt end
	end
	return true
end

local function playAt(id, part, vol, speed)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = vol
	s.PlaybackSpeed = speed or 1
	s.RollOffMaxDistance = 700
	s.Parent = part
	s:Play()
	Debris:AddItem(s, 4)
end

local function topPart(e)
	local best, by = nil, -math.huge
	for _, d in ipairs(e.model:GetDescendants()) do
		if d:IsA("BasePart") and d.Position.Y > by then best, by = d, d.Position.Y end
	end
	return best
end

local function chunks(e)
	local top = topPart(e)
	if not top then return end
	local c = top.Position
	local w = top.Size.X * 0.5
	for i = 1, 7 do
		local p = Instance.new("Part")
		p.Name = "SOPPillarChunk"
		local s = rng:NextNumber(2.5, 5.5)
		p.Size = Vector3.new(s, s * rng:NextNumber(0.6, 1), s)
		p.Material = Enum.Material.SmoothPlastic
		p.Color = top.Color
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		local a = (i / 7) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		p.CFrame = CFrame.new(c + Vector3.new(math.cos(a) * w * 0.8, top.Size.Y * 0.3, math.sin(a) * w * 0.8))
			* CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0)
		p.AssemblyLinearVelocity = Vector3.new(math.cos(a) * rng:NextNumber(18, 32), rng:NextNumber(22, 40), math.sin(a) * rng:NextNumber(18, 32))
		p.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-6, 6), rng:NextNumber(-6, 6), rng:NextNumber(-6, 6))
		p.Parent = Workspace
		Debris:AddItem(p, 3)
	end
end

-- v407: every body standing on (or just above) this pillar's top as it crumbles: SOPCollapseFallAt = server time. The client
-- (KnockoffFX / kill cam / kill feed) then calls it a drowning, not a knock-off. Look only; kill credit is untouched.
local function markFallers(e, top)
	if not top then return end
	local c, r = top.Position, math.max(top.Size.X, top.Size.Z) * 0.5 + 6
	local now = Workspace:GetServerTimeNow()
	local function check(model)
		local root = model and model:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local p = root.Position
			local dx, dz = p.X - c.X, p.Z - c.Z
			if dx * dx + dz * dz <= r * r and p.Y > c.Y - top.Size.Y * 0.5 - 4 and p.Y < c.Y + 40 then model:SetAttribute("SOPCollapseFallAt", now) end
		end
	end
	for _, plr in ipairs(Players:GetPlayers()) do pcall(check, plr.Character) end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, b in ipairs(bots:GetChildren()) do if b:IsA("Model") then pcall(check, b) end end end
end

-- v407: where the sea surface is beside this pillar (a ray down onto the terrain water), else from the water %
local waterRay = RaycastParams.new()
waterRay.FilterType = Enum.RaycastFilterType.Include
waterRay.FilterDescendantsInstances = { Workspace.Terrain }
waterRay.IgnoreWater = false
local function seaY(e, top)
	local c = (top and top.Position) or e.home.Position
	local off = ((top and top.Size.X) or 40) * 0.5 + 8
	local from = Vector3.new(c.X + off, c.Y + 10, c.Z)
	local ok, hit = pcall(function() return Workspace:Raycast(from, Vector3.new(0, -300, 0), waterRay) end)
	if ok and hit and hit.Material == Enum.Material.Water then return hit.Position.Y end
	local pct = tonumber(Workspace:GetAttribute("SOPWaterPct")) or 50
	return -16 + 211 * pct / 100
end

-- v407: one-shot particle burst on an invisible anchored holder (Enabled for a moment: property changes replicate)
local function emitAt(pos, props, secs, life)
	local holder = Instance.new("Part")
	holder.Name = "SOPCollapseFX"
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.Transparency = 1
	holder.Size = Vector3.new(30, 1, 30)
	holder.CFrame = CFrame.new(pos)
	local pe = Instance.new("ParticleEmitter")
	for k, v in pairs(props) do pe[k] = v end
	pe.Parent = holder
	holder.Parent = Workspace
	task.delay(secs, function() pe.Enabled = false end)
	Debris:AddItem(holder, secs + life + 0.5)
end

local function burst(e, top)
	if not top then return end
	local c = top.Position
	-- rock + dust off the top
	pcall(emitAt, c + Vector3.new(0, top.Size.Y * 0.4, 0), {
		Texture = DUST_TEX, Rate = 180, Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(14, 30),
		SpreadAngle = Vector2.new(70, 70), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 4), NumberSequenceKeypoint.new(1, 9) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) }),
		Color = ColorSequence.new(Color3.fromRGB(196, 170, 140), Color3.fromRGB(120, 105, 90)), Acceleration = Vector3.new(0, -25, 0),
		RotSpeed = NumberRange.new(-90, 90), Rotation = NumberRange.new(0, 360), LightEmission = 0,
	}, 0.35, 1.4)
	-- splash at the water line where it goes in
	local y = seaY(e, top)
	pcall(emitAt, Vector3.new(c.X, y + 1, c.Z), {
		Texture = DROP_TEX, Rate = 220, Lifetime = NumberRange.new(0.7, 1.2), Speed = NumberRange.new(30, 55),
		SpreadAngle = Vector2.new(35, 35), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.2), NumberSequenceKeypoint.new(1, 1.2) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(1, 1) }),
		Color = ColorSequence.new(Color3.fromRGB(235, 250, 255)), Acceleration = Vector3.new(0, -60, 0),
		EmissionDirection = Enum.NormalId.Top, Orientation = Enum.ParticleOrientation.VelocityParallel,
	}, 0.5, 1.2)
	pcall(emitAt, Vector3.new(c.X, y + 2, c.Z), {
		Texture = DUST_TEX, Rate = 90, Lifetime = NumberRange.new(1.0, 1.6), Speed = NumberRange.new(8, 18),
		SpreadAngle = Vector2.new(80, 80), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 8), NumberSequenceKeypoint.new(1, 18) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) }),
		Color = ColorSequence.new(Color3.fromRGB(240, 250, 255)), Acceleration = Vector3.new(0, 4, 0),
		EmissionDirection = Enum.NormalId.Top,
	}, 0.6, 1.6)
end

local function collapse(e, my)
	e.down = true
	e.model:SetAttribute("SOPCollapsing", true)
	local hl = Instance.new("Highlight")
	hl.Name = "SOPCollapseFlash"
	hl.FillColor = WARN_COLOR
	hl.OutlineColor = WARN_COLOR -- v407: neon orange rim too
	hl.FillTransparency = 0.2
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Adornee = e.model
	hl.Parent = e.model
	local top = topPart(e)
	local glow = nil
	if top then
		playAt(RUMBLE_ID, top, 1.4, 0.8)
		glow = Instance.new("PointLight") -- v407: the orange flash lights up the pillar top too
		glow.Name = "SOPCollapseGlow"
		glow.Color = WARN_COLOR
		glow.Range = 40
		glow.Brightness = 4
		glow.Parent = top
	end
	-- 1) telegraph: aggressive X/Z shake + flashing neon orange (WARN_TIME of un-frozen time)
	local t = 0
	while t < Pacing.WARN_TIME do
		local dt = RunService.Heartbeat:Wait()
		if token ~= my then if glow then glow:Destroy() end return end
		if not frozen() then
			t += dt
			e.model:PivotTo(PillarMotion.warning(e.home, math.min(t, Pacing.WARN_TIME), Pacing.WARN_TIME, e.phase))
			local on = math.floor(t * 12) % 2 == 0 -- v407: hard on/off flash, 6 per second
			hl.FillTransparency = on and 0.05 or 0.65
			if glow then glow.Enabled = on end
		end
	end
	if glow then glow:Destroy() end
	if token ~= my then return end
	-- 2) crumble: collision off (whoever is on it drops), chunks + dust off the top, a splash at the water line, a boom, and it
	--    sinks fast (ease-in, a slight cartoon tilt)
	for part in pairs(e.cc) do if part.Parent then part.CanCollide = false end end -- v407
	markFallers(e, top) -- v407
	chunks(e)
	burst(e, top) -- v407
	if top then playAt(BOOM_ID, top, 1.0, 0.75) end
	local splash = SS:FindFirstChild("WaterSplash")
	if splash and top then local s = splash:Clone() s.Parent = top s:Play() Debris:AddItem(s, 3) end
	local tiltX, tiltZ = math.rad(rng:NextNumber(-7, 7)), math.rad(rng:NextNumber(-7, 7))
	t = 0
	while t < Pacing.SINK_TIME do
		local dt = RunService.Heartbeat:Wait()
		if token ~= my then return end
		if not frozen() then
			t = math.min(Pacing.SINK_TIME, t + dt)
			local k = t / Pacing.SINK_TIME
			local ease = k * k
			e.model:PivotTo(e.home * CFrame.new(0, -Pacing.SINK_DEPTH * ease, 0) * CFrame.Angles(tiltX * k, 0, tiltZ * k))
			hl.FillTransparency = 0.45 + 0.5 * k
		end
	end
	hl:Destroy()
	e.model:SetAttribute("SOPCollapsing", nil)
	e.model:SetAttribute("SOPCollapsed", true)
end

local function resetAll()
	token += 1
	if Workspace:GetAttribute("SOPCollapseProtected") ~= nil then Workspace:SetAttribute("SOPCollapseProtected", nil) end -- v407
	running = false
	Pacing.resetKeeper()
	for _, e in ipairs(pillars) do
		pcall(function()
			local hl = e.model:FindFirstChild("SOPCollapseFlash")
			if hl then hl:Destroy() end
			for _, d in ipairs(e.model:GetDescendants()) do if d.Name == "SOPCollapseGlow" then d:Destroy() end end -- v407
			for part, cc in pairs(e.cc) do if part.Parent then part.CanCollide = cc end end -- v407: solid again
			e.model:PivotTo(e.home)
			e.model:SetAttribute("SOPCollapsing", nil)
			e.model:SetAttribute("SOPCollapsed", nil)
			e.model:SetAttribute("SOPCollapseProtected", nil) -- v407
		end)
		e.down = false
		e.protected = nil
	end
end

local function waterPct() return tonumber(Workspace:GetAttribute("SOPWaterPct")) or 0 end
local function run(my)
	Pacing.pickProtected(pillars, rng) -- v407: this round's protected pair (neighbours)
	local names = {}
	for _, e in ipairs(pillars) do if e.protected then table.insert(names, e.name) e.model:SetAttribute("SOPCollapseProtected", true) end end
	Workspace:SetAttribute("SOPCollapseProtected", table.concat(names, ","))
	while token == my do
		local e = Pacing.pickPillar(pillars, rng, waterPct())
		if e then
			task.spawn(collapse, e, my)
			if not waitRun(Pacing.COLLAPSE_EVERY, my) then return end
		elseif Pacing.waitingProtected(pillars, waterPct()) then
			-- v407: only the protected pair is left: wait for 85% (frozen time doesn't count; the water waits too)
			if not waitRun(0.1, my) then return end
		else
			return
		end
	end
end

Workspace:GetAttributeChangedSignal("SOPWaterPct"):Connect(function()
	local pct = Workspace:GetAttribute("SOPWaterPct")
	if pct == nil then
		resetAll()
		return
	end
	if not running and tonumber(pct) and pct >= Pacing.COLLAPSE_AT then
		running = true
		task.spawn(run, token)
	end
end)

local rse = SSS:FindFirstChild("RoundStateEvent") or SSS:WaitForChild("RoundStateEvent", 10)
if rse then
	rse.Event:Connect(function(state)
		if state == "Intermission" or state == "RoundStart" then
			if running or Workspace:GetAttribute("SOPWaterPct") ~= nil then Workspace:SetAttribute("SOPWaterPct", nil) end
			resetAll()
		end
	end)
end
````

## s0214-part-1

Path: `ServerScriptService/PillarExtrasServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `737ad863f7aad5e28871e0ed31b12d2da16d87fa84dceb8f94ba0d81b92e67ff`.

````lua
-- PillarExtrasServer (Tab, Nov 7 2026 afternoon, SOP Test). The server side of the two Nov 7 movement items
-- (ReplicatedStorage.ItemSystem.ExtraDefs_Nov7): LILY PAD (nw_lily) and PAPER GLIDER (nw_glide). It adds both mechanics to
-- LabItemsServer's handler table, so ItemHandler's gating (round / GO! / frozen / rate limit) runs them like every lab item,
-- and it uses MovementItemsServer's helpers (_G.SOPMovementItems) for the aim, the cooldown + uses and the refusal text.
--  * LILY PAD: an anchored pad that rides the water surface: the sea (y 0) before the flood, the flood line while it rises
--    (RoundSystem's KillPlane sits 1 stud over the water; the drown check is root.Y < water + 1, the pad keeps a standing
--    root ~4 studs over it). 10 s, then it sinks. Never inside a pillar. Falling? It goes on the water right under you.
--  * PAPER GLIDER: the server checks + spends it, then tells YOUR client to glide (a client owns its own body; server
--    velocity on it is not reliable, Oct 29 lesson). Everyone sees the paper glider over the glider's head.
-- Nothing here pushes anyone. Bots are refused. Locked scripts untouched.
-- ROLLBACK: Disabled = true (the two items then do nothing when used) or delete their Tools from ServerStorage.Items.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local SSS = game:GetService("ServerScriptService")

local Lab, MV
for _ = 1, 900 do
	Lab, MV = _G.SOPLabItems, _G.SOPMovementItems
	if Lab and MV and Lab.HANDLERS and MV.aimOf and MV.used and MV.refuse then break end
	task.wait(0.1)
end
if not (Lab and MV and Lab.HANDLERS and MV.aimOf) then warn("[PillarExtras] lab/movement items not running; the Nov 7 items stay inert") return nil end

local moveEv = RS:FindFirstChild("PillarExtrasMove")
if not moveEv then
	moveEv = Instance.new("RemoteEvent")
	moveEv.Name = "PillarExtrasMove"
	moveEv.Parent = RS
end
local PX = { version = 1, stats = { pads = 0, glides = 0, refused = 0 } }
_G.SOPPillarExtras = PX
local function now() return os.clock() end
local function fxAll(...) Lab.fx:FireAllClients(...) end
local function folder()
	local f = Workspace:FindFirstChild("MovementItems")
	if not f then f = Instance.new("Folder") f.Name = "MovementItems" f.Parent = Workspace end
	return f
end
local function finite(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end
local function isUse(a) return a.phase == "release" or a.phase == "swing" end
local function preamble(def, a, char, isBot)
	if isBot then return false, false end
	if not isUse(a) then return false, (a.phase == "start" or a.phase == "cancel") end
	if Lab.onCd(char, def.id) then return false, false end
	return true
end
local function refuse(player, id, text) PX.stats.refused += 1 return MV.refuse(player, id, text) end

-- the water surface the drown check uses: the flood line while it rises (KillPlane = water + 1), else the sea (y 0)
local SEA_Y = 0
local killPlane
local function waterY()
	if Workspace:GetAttribute("SOPWaterPct") == nil then return SEA_Y, false end
	if not (killPlane and killPlane.Parent) then
		killPlane = nil
		local wc = Workspace:FindFirstChild("WaterController", true)
		killPlane = wc and wc:FindFirstChild("KillPlane", true) or Workspace:FindFirstChild("KillPlane", true)
	end
	if killPlane then return math.max(SEA_Y, killPlane.Position.Y - 1), true end
	return SEA_Y, false
end
PX.waterY = waterY
local function padTopY()
	local y, rising = waterY()
	return y + (rising and 2.0 or 0.7)
end

local function charsList()
	local list = {}
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(list, pl.Character) end end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, m in ipairs(bots:GetChildren()) do table.insert(list, m) end end
	return list
end
local function solidAbove(x, z, fromY, toY)
	local p = RaycastParams.new()
	local ex = charsList()
	table.insert(ex, folder())
	local fxF = Workspace:FindFirstChild("LabFX") if fxF then table.insert(ex, fxF) end
	p.FilterDescendantsInstances = ex
	p.FilterType = Enum.RaycastFilterType.Exclude
	p.IgnoreWater = true
	local r = Workspace:Raycast(Vector3.new(x, fromY, z), Vector3.new(0, toY - fromY, 0), p)
	if r and r.Instance and r.Instance ~= Workspace.Terrain and r.Instance.CanCollide then return r end
	return nil
end
PX.solidAbove = solidAbove

-- where the pad goes: under you while you fall over open water, else where your aim meets the water (clamped to range)
-- v770 (real client: standing on the rim of a round pillar top counted as "falling over open water" and spent a pad
-- under you): "under me" now needs no floor under any part of your feet (5 rays, not 1); the client also checks the humanoid is off the ground
local function feetClear(base, T)
	local d = base.Y - (T.fallUnder or 12)
	for _, o in ipairs({ Vector3.zero, Vector3.new(2.2, 0, 0), Vector3.new(-2.2, 0, 0), Vector3.new(0, 0, 2.2), Vector3.new(0, 0, -2.2) }) do
		if solidAbove(base.X + o.X, base.Z + o.Z, base.Y, d) then return false end
	end
	return true
end
function PX.lilySpot(base, origin, dir, vel, T)
	local top = padTopY()
	local falling = finite(vel) and vel.Y < 3
	if falling and base.Y - top > 5 and feetClear(base, T) then
		local s = Vector3.new(base.X, top, base.Z)
		if not solidAbove(s.X, s.Z, base.Y - 4, top - 1) then return s, true end
	end
	if not (finite(origin) and finite(dir)) then return nil end
	if dir.Y < -0.03 then
		local t = (top - origin.Y) / dir.Y
		if t > 0 and t < 600 then
			local hit = origin + dir * t
			local fl = Vector3.new(hit.X - base.X, 0, hit.Z - base.Z)
			if fl.Magnitude > T.range then fl = fl.Unit * T.range end
			local s = Vector3.new(base.X + fl.X, top, base.Z + fl.Z)
			if not solidAbove(s.X, s.Z, top + 150, top - 1) then return s, false end
		end
	end
	-- not aiming at open water: toss it ahead, onto the first open water past the pillar's edge (same rule as the client)
	local look = Vector3.new(dir.X, 0, dir.Z)
	if look.Magnitude < 0.05 then return nil end
	look = look.Unit
	for d = 14, T.range, 5 do
		local s = Vector3.new(base.X + look.X * d, top, base.Z + look.Z * d)
		if not solidAbove(s.X, s.Z, top + 150, top - 1) then return s, false end
	end
	return nil, false, "pillar"
end

-- ============================================================================================================
-- LILY PAD
-- ============================================================================================================
local pads = setmetatable({}, { __mode = "k" }) -- [char] = { pad, ... }
local live = {} -- [model] = { parts = { {p, offset} }, born, life }
local PAD_GREEN = Color3.fromRGB(76, 160, 104)
local PAD_DARK = Color3.fromRGB(46, 118, 78)
local PETAL = Color3.fromRGB(255, 196, 214)
local PETAL_IN = Color3.fromRGB(255, 236, 170)
local function mk(cls, props, parent)
	local p = Instance.new(cls)
	for k, v in pairs(props) do p[k] = v end
	p.Parent = parent
	return p
end
local function buildPad(at, T, ownerId, life)
	local m = Instance.new("Model")
	m.Name = "MvLilyPad"
	m:SetAttribute("MvOwner", ownerId)
	local R = T.size / 2
	local parts = {}
	local function add(p, off) p.Anchored = true p.CastShadow = false p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth p.Parent = m table.insert(parts, { p, off }) return p end
	-- the pad (the only solid part): a flat round leaf
	local pad = add(mk("Part", { Name = "Pad", Shape = Enum.PartType.Cylinder, Size = Vector3.new(T.thick, T.size, T.size),
		Color = PAD_GREEN, Material = Enum.Material.SmoothPlastic, CanCollide = true, CanTouch = false, CanQuery = true }),
		CFrame.Angles(0, 0, math.rad(90)))
	-- a darker rim + vein ring (looks only)
	add(mk("Part", { Name = "Rim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(T.thick * 0.8, T.size + 0.5, T.size + 0.5),
		Color = PAD_DARK, Material = Enum.Material.SmoothPlastic, CanCollide = false, CanTouch = false, CanQuery = false }),
		CFrame.new(0, -0.12, 0) * CFrame.Angles(0, 0, math.rad(90)))
	-- the notch (a wedge of water cut into the leaf, like a real lily pad)
	add(mk("WedgePart", { Name = "Notch", Size = Vector3.new(0.2, T.thick + 0.06, R * 0.9),
		Color = Color3.fromRGB(28, 120, 140), Material = Enum.Material.SmoothPlastic, CanCollide = false, CanTouch = false, CanQuery = false, Transparency = 0.15 }),
		CFrame.new(0, 0.02, R * 0.55) * CFrame.Angles(0, 0, 0))
	-- the flower on the edge (petals around a soft yellow middle); it sits off the walking area
	local fc = CFrame.new(R * 0.55, T.thick / 2 + 0.35, -R * 0.35)
	add(mk("Part", { Name = "Bloom", Shape = Enum.PartType.Ball, Size = Vector3.new(0.9, 0.9, 0.9), Color = PETAL_IN,
		Material = Enum.Material.SmoothPlastic, CanCollide = false, CanTouch = false, CanQuery = false }), fc)
	for i = 1, 6 do
		local ang = (i / 6) * math.pi * 2
		add(mk("Part", { Name = "Petal" .. i, Shape = Enum.PartType.Ball, Size = Vector3.new(1.3, 0.55, 0.75), Color = PETAL,
			Material = Enum.Material.SmoothPlastic, CanCollide = false, CanTouch = false, CanQuery = false }),
			fc * CFrame.Angles(0, ang, 0) * CFrame.new(0.75, 0.05, 0) * CFrame.Angles(0, 0, math.rad(18)))
	end
	m.PrimaryPart = pad
	local rec = { parts = parts, born = now(), life = life or T.life, x = at.X, z = at.Z, yaw = math.random() * math.pi * 2, sink = 0 }
	local function place(top)
		local base = CFrame.new(rec.x, top - T.thick / 2, rec.z) * CFrame.Angles(0, rec.yaw, 0)
		for _, pr in ipairs(parts) do pr[1].CFrame = base * pr[2] end
	end
	rec.place = place
	place(at.Y)
	m.Parent = folder()
	live[m] = rec
	return m, pad
end
local function endPad(m)
	local rec = live[m]
	live[m] = nil
	if m.Parent then
		local pad = m:FindFirstChild("Pad")
		fxAll("nwLilyEnd", "LilyPad", m, pad and pad.Position or nil)
		Debris:AddItem(m, 0.05)
	end
	return rec
end
-- the pads ride the water: every frame each pad's top = the water + a little (it sinks away in its last 0.6 s)
RunService.Heartbeat:Connect(function()
	if next(live) == nil then return end
	local top = padTopY()
	for m, rec in pairs(live) do
		if not m.Parent then live[m] = nil
		else
			local age = now() - rec.born
			if age > rec.life then
				endPad(m)
			else
				local s = 0
				if age > rec.life - 0.6 then s = (age - (rec.life - 0.6)) / 0.6 * 2.6 end
				rec.place(top - s)
			end
		end
	end
end)

local function lily(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, isBot)
	if not go then return ret end
	local T = def.lab
	local origin, dir, base = MV.aimOf(char, root, a)
	local vel = root.AssemblyLinearVelocity
	local spot, under, why = PX.lilySpot(base, origin, dir, vel, T)
	if not spot then return refuse(player, def.id, why == "pillar" and "No open water ahead!" or "Face the water!") end
	MV.used(char, def, player, tool, 0.4)
	-- Nov 8 (Tab, late-round items): a Lily Pad lasts 1.5x as long while the water is high (ItemSystem.ItemCounters.Late)
	local life = T.life
	pcall(function()
		local m = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("ItemCounters")
		local lm = m and require(m).lateMult(def.id) or 1
		if type(lm) == "number" and lm > 1 and lm <= 2 then life = T.life * lm PX.stats.late = (PX.stats.late or 0) + 1 end
	end)
	local m, pad = buildPad(spot, T, ownerId, life)
	if life > T.life then m:SetAttribute("SOPLateBoost", life / T.life) end
	local list = pads[char] or {}
	pads[char] = list
	table.insert(list, m)
	while #list > (T.maxPerOwner or 2) do
		local old = table.remove(list, 1)
		if old and old.Parent then endPad(old) end
	end
	PX.stats.pads += 1
	fxAll("nwLily", def.id, char, m, spot, T.size, life, T.warn, under)
	Debris:AddItem(m, life + 3)
	return true
end

-- ============================================================================================================
-- PAPER GLIDER
-- ============================================================================================================
local gliding = setmetatable({}, { __mode = "k" }) -- [char] = until
local function glide(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, isBot)
	if not go then return ret end
	if char:GetAttribute("LabBubbled") then return refuse(player, def.id, "Bubbled!") end
	if char:GetAttribute("LabLeaping") then return refuse(player, def.id, "Not now!") end
	if (char:GetAttribute("SOPChainUntil") or 0) > now() then return refuse(player, def.id, "Too heavy to glide!") end
	if char:GetAttribute("CTornadoCaught") then return refuse(player, def.id, "Not now!") end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local okW, wsp = pcall(function() return hum and hum.WalkSpeed end)
	if okW and type(wsp) == "number" and wsp <= 0.01 then return refuse(player, def.id, "You're stuck!") end
	if (gliding[char] or 0) > now() then return refuse(player, def.id, "Already gliding!") end
	local T = def.lab
	MV.used(char, def, player, tool, 0.4)
	gliding[char] = now() + T.time
	char:SetAttribute("NwGlidingUntil", Workspace:GetServerTimeNow() + T.time)
	PX.stats.glides += 1
	if player then moveEv:FireClient(player, { k = "glide", id = def.id, time = T.time, speed = T.speed, sink = T.sink, hop = T.hop, hopTime = T.hopTime }) end
	fxAll("nwGlide", def.id, char, T.time)
	return true
end
-- the owner's client says when its glide ended (landing / hit), so everyone's paper glider folds away then
moveEv.OnServerEvent:Connect(function(player, msg)
	if type(msg) ~= "table" or msg.k ~= "glideEnd" then return end
	local char = player.Character
	if not char or (gliding[char] or 0) < now() then return end
	gliding[char] = 0
	char:SetAttribute("NwGlidingUntil", nil)
	fxAll("nwGlideEnd", "PaperGlider", char)
end)

-- ============================================================================================================
-- v772 (Tab, Nov 7 evening; owner: "add and improve items just keep working"): BUBBLE SHIELD + SHORT DASH
-- ============================================================================================================
local CombatUtil
pcall(function() CombatUtil = require(SSS:WaitForChild("CombatUtil", 20)) end)
local bubbles = setmetatable({}, { __mode = "k" }) -- [char] = { untilT, token }
-- BUBBLE SHIELD: 5 s of the game's own shield (CombatUtil.addShield, the same protection the Shield item and Builderman's
-- Fortify use): every push, pull, swap, freeze and slow from other players' blessings and items that asks
-- CombatUtil.isProtected skips you. Its default sparkle is hidden; everyone sees a pearl + gold bubble instead.
-- It does NOT stop the water, a pillar falling, or Chronos' time stop (that one never asks the shield check).
local function bubble(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, isBot)
	if not go then return ret end
	if not (CombatUtil and CombatUtil.addShield and CombatUtil.SHIELD_NAME) then return refuse(player, def.id, "Not now!") end
	local b = bubbles[char]
	if b and b.untilT > now() then return refuse(player, def.id, "Already in a bubble!") end
	local T = def.lab
	local dur = T.time or 5
	MV.used(char, def, player, tool, 0.3)
	local had = char:FindFirstChild(CombatUtil.SHIELD_NAME)
	local ok, ff = pcall(CombatUtil.addShield, char, dur)
	if not ok or typeof(ff) ~= "Instance" then return refuse(player, def.id, "Not now!") end
	if not had then ff.Visible = false ff:SetAttribute("NwBubble", true) end
	local token = {}
	bubbles[char] = { untilT = now() + dur, token = token }
	char:SetAttribute("NwBubbleUntil", Workspace:GetServerTimeNow() + dur)
	PX.stats.bubbles = (PX.stats.bubbles or 0) + 1
	fxAll("nwBubble", def.id, char, dur)
	task.delay(dur, function()
		local bb = bubbles[char]
		if bb and bb.token == token then
			bubbles[char] = nil
			if char.Parent then char:SetAttribute("NwBubbleUntil", nil) end
			if not had and ff.Parent then ff:SetAttribute("NwBubble", nil) end -- v775: a Shield raised meanwhile keeps this ForceField; it is a plain shield again
			fxAll("nwBubbleEnd", def.id, char)
		end
	end)
	return true
end
-- SHORT DASH: a quick flat burst (100 studs/s for 0.28 s = about 28 studs) where you are MOVING (stick / WASD), or where
-- you look when standing still. It rides MovementItemsServer's own dash (the Dash Boots flight: a BodyVelocity, so walls
-- and pillars stop you, nothing teleports) with a gold trail. Flat: no height gained.
local function shortDash(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local go, ret = preamble(def, a, char, isBot)
	if not go then return ret end
	if not MV.fly then return refuse(player, def.id, "Not now!") end
	if char:GetAttribute("LabBubbled") then return refuse(player, def.id, "Bubbled!") end
	if char:GetAttribute("LabLeaping") then return refuse(player, def.id, "Not now!") end
	if (char:GetAttribute("SOPChainUntil") or 0) > now() then return refuse(player, def.id, "Too heavy to dash!") end
	if char:GetAttribute("CTornadoCaught") then return refuse(player, def.id, "Not now!") end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local okW, wsp = pcall(function() return hum and hum.WalkSpeed end)
	if okW and type(wsp) == "number" and wsp <= 0.01 then return refuse(player, def.id, "You're stuck!") end
	local T = def.lab
	local d
	local md = a.move
	if typeof(md) == "Vector3" and finite(md) then
		md = Vector3.new(md.X, 0, md.Z)
		if md.Magnitude > 0.2 then d = md.Unit end
	end
	if not d and hum then
		local m2 = hum.MoveDirection
		m2 = Vector3.new(m2.X, 0, m2.Z)
		if m2.Magnitude > 0.2 then d = m2.Unit end
	end
	if not d then
		local okA, _, dir = pcall(MV.aimOf, char, root, a)
		if okA and typeof(dir) == "Vector3" then
			local f = Vector3.new(dir.X, 0, dir.Z)
			if f.Magnitude > 0.05 then d = f.Unit end
		end
	end
	if not d then
		local f = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		d = f.Magnitude > 0.05 and f.Unit or Vector3.new(0, 0, -1)
	end
	PX.stats.dashes = (PX.stats.dashes or 0) + 1
	local ok = MV.fly(char, root, def, player, tool, { dir = d, speed = T.speed, time = T.time, hang = T.hang, keep = T.keep }, "dash", 0.3)
	if ok then fxAll("nwDash", def.id, char, (T.time or 0.28) + (T.hang or 0.08), d) end -- v773: the gold streak everyone sees
	return ok
end
-- v776: when the bubble stops an item's push, everyone sees a gold BLOCKED! on it. ItemHandler's push calls
-- CombatUtil.onShieldBlock for every hit a shield stops (MeterItemServer owns that hook for the raised Shield's meter);
-- we wrap it once it exists and only add the effect for a bubble's ForceField, then hand the call on unchanged.
local lastBlockFx = setmetatable({}, { __mode = "k" })
task.spawn(function()
	if not CombatUtil then return end
	for _ = 1, 60 do
		if type(CombatUtil.onShieldBlock) == "function" then break end
		task.wait(0.5)
	end -- (installs after 30 s even if the meter hook never appears; prev is then nil and only our effect runs)
	if CombatUtil.nwBubbleHook then return end
	CombatUtil.nwBubbleHook = true
	local prev = CombatUtil.onShieldBlock
	CombatUtil.onShieldBlock = function(model, ...)
		pcall(function()
			if typeof(model) ~= "Instance" then return end
			local ff = model:FindFirstChild(CombatUtil.SHIELD_NAME)
			if not (ff and ff:GetAttribute("NwBubble")) then return end
			local t = now()
			if lastBlockFx[model] and t - lastBlockFx[model] < 0.3 then return end
			lastBlockFx[model] = t
			PX.stats.blocks = (PX.stats.blocks or 0) + 1
			fxAll("nwBubbleBlock", "BubbleShield", model)
		end)
		if type(prev) == "function" then return prev(model, ...) end
	end
end)
Lab.HANDLERS.nw_bubble = bubble
Lab.HANDLERS.nw_dash = shortDash
Lab.HANDLERS.nw_lily = lily
Lab.HANDLERS.nw_glide = glide
PX.HANDLERS = { nw_lily = lily, nw_glide = glide, nw_bubble = bubble, nw_dash = shortDash }

-- round start / intermission: every pad goes
local routeEvent = SSS:FindFirstChild("RoundStateEvent")
if routeEvent then routeEvent.Event:Connect(function(state)
	if state ~= "RoundStart" and state ~= "Intermission" then return end
	for m in pairs(live) do endPad(m) end
	for c in pairs(bubbles) do bubbles[c] = nil pcall(function() c:SetAttribute("NwBubbleUntil", nil) end) fxAll("nwBubbleEnd", "BubbleShield", c)
		local ff = CombatUtil and c:FindFirstChild(CombatUtil.SHIELD_NAME)
		if ff and ff:GetAttribute("NwBubble") and not ff:GetAttribute("MeterItem") and not ff:GetAttribute("MeterHeld") then ff:Destroy() end
	end
end) end
return nil
````

## s0215-part-1

Path: `ServerScriptService/PillarItems11AServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `1940f1d6ff6f7f88dde0090c2d6c34343dec08d389b40df5b76979aefae28bfb`.

````lua
-- PillarItems11AServer (Tab, Nov 11 2026, SOP Test). The server side of ITEM REHAUL helper A: 16 HIT items
-- (ReplicatedStorage.ItemSystem.ExtraDefs_Nov11A). the owner, 12:03 AM Nov 11: "Each item needs a clear purpose a kid can understand in
-- about 5 seconds, readable counterplay ... Make them feel different without turning every hit into an instant unfair knockout. Keep the
-- damage % system consistent." Each item does ONE obvious thing, modelled on a proven party-game item:
--   Foam Bat        hold to charge, let go to swing (Smash Home-Run Bat)                       push 40..52
--   Leaf Blower     2.5 s of wind in a lane ahead, step aside to escape (Smash FLUDD)           push 13 per gust, max 3 gusts each
--   Homing Bee      a slow bee chases the nearest rival for 4 s (Mario Kart homing shell)       push 44
--   Magnet          a warning ring, then rivals on your pillar get pulled close (no %)           pull 13 st/s, stops 4 studs from you
--   Cream Pie       lobbed pie: small push + cream on their screen corners 2 s                  push 36
--   Dodgeball       fast throw, bounces on to the next rival close by                           push 38 then 30
--   Party Bomb      lands, blinks 1.5 s with a ring, then pops everyone in the ring (Bob-omb)   push 50 centre .. 35 edge
--   Toy Car         a wind-up car drives along the floor, bumps the first rival (green shell)   push 40
--   Uppercut Mitt   punch straight UP: they land near where they were (Smash up-smash)          push 30, lift 1.3
--   Party Horn      unrolls 16 studs, boops the first rival on the line                         push 34
--   Pepper Shaker   a puff: anyone in it sneezes 3x, each ACHOO pushes them away                3 x push 18
--   Toss Mitts      grab the rival in front for 0.6 s, then toss them the way you face (grab)   push 50
--   Pin             pops item shields (Mirror, Metal Box, Bubble Wrap, Fort), then a poke       push 30
--   Tickle Feather  2 s giggles: no items, no jumping, tiny push (Slap Battles stun)            push 20
--   Bounce Cap      8 s: land on a rival's head, bounce up, bonk them (Mario stomp)            push 40
--   Mega Beach Ball a huge slow ball rolls straight ahead for 3 s (Fall Guys big balls)         push 46 each
-- Balance (lead's rule): nothing over the Boxing Glove (58); at 0% from the middle of a start pillar nothing travels over 17 emulator
-- studs (all <= 52 here: <= 14.6 studs). Every knock goes through _G.SOPItemsNov9.hit -> ItemHandler.pushItem, where the damage %
-- helper multiplies it and adds % (no knock maths here). Melee hits pick their target AT the contact frame (where the rival really is),
-- thrown things check walls / pillars / forts on every step (cover), anything left on a pillar rides that pillar (moving / sinking).
-- Movement of a PLAYER's own body (Magnet pull, Toss hold, Bounce Cap bounce) is done by that player's client (R11AFX), bots here.
-- Timers use the SOPWorldClock task shim and step loops stand still while Chronos has time stopped. Plugs into LabItemsServer HANDLERS
-- (ItemHandler's gating runs first: round / GO! / frozen / grabbed / silenced / rate limit). Locked scripts untouched; no uploads.
local WC = nil
local task = (function() local ok, W = pcall(function() return require(game:GetService("ServerScriptService"):WaitForChild("SOPWorldClock", 10)) end) if ok and type(W) == "table" then WC = W return W.task end return task end)()
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local Lab, N9
for _ = 1, 900 do
	Lab, N9 = _G.SOPLabItems, _G.SOPItemsNov9
	if Lab and Lab.HANDLERS and Lab.consume and Lab.setCd and N9 and N9.hit and N9.pillars then break end
	task.wait(0.1)
end
if not (Lab and Lab.HANDLERS and N9 and N9.hit) then warn("[R11A] LabItemsServer / Nov9 items not running; helper-A items inert") return nil end
local CombatUtil = require(SSS:WaitForChild("CombatUtil"))

local fxEv = RS:FindFirstChild("R11AFX")
if not fxEv then fxEv = Instance.new("RemoteEvent") fxEv.Name = "R11AFX" fxEv.Parent = RS end
local A = { version = 1, stats = { uses = {}, hits = {}, misses = 0, refused = 0, pops = 0, grabs = 0, stomps = 0 } }
_G.SOPItems11A = A
local function now() return os.clock() end
-- game time: stands still while Chronos has time stopped (all lifetimes / fuses below run on it)
local gt = 0
local function stopped() return WC ~= nil and WC.stopped and WC.stopped() == true end
local function gnow() return gt end
A.gnow = gnow
local function fxAll(...) fxEv:FireAllClients(...) end
local function fxTo(p, ...) if p then fxEv:FireClient(p, ...) end end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude > 0.05 then return f.Unit end return fb or Vector3.new(0, 0, -1) end
local function finite(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end
local function isUse(a) return a.phase == "release" or a.phase == "swing" or a.phase == "use" end
local function log(s) print("[R11A] " .. s) end
local function who(char, player) return player and player.Name or (char and char.Name) or "?" end
local function folder()
	local f = Workspace:FindFirstChild("R11AItems")
	if not f then f = Instance.new("Folder") f.Name = "R11AItems" f.Parent = Workspace end
	return f
end
local function alive(m)
	if not (m and m.Parent) then return false end
	local h = m:FindFirstChildOfClass("Humanoid")
	return h ~= nil and h.Health > 0 and m:FindFirstChild("HumanoidRootPart") ~= nil
end
local function playerOf(m) return m and Players:GetPlayerFromCharacter(m) or nil end
local function refuse(player, text)
	A.stats.refused += 1
	fxTo(player, "r11refuse", text)
	return false
end
local function spend(char, def, player, tool, delay)
	Lab.setCd(char, def.id, def.lab.cooldown or def.cooldown or 0.8, player)
	Lab.consume(tool, def, delay or 0.4)
	A.stats.uses[def.id] = (A.stats.uses[def.id] or 0) + 1
end
local function softCd(char, def, player, t) Lab.setCd(char, def.id, t or 0.4, player) end
local function hit(e, dir, power, lift, knocker, ownerId, id, kind)
	local ok = N9.hit(e, dir, power, lift, knocker, ownerId, id, kind)
	if ok then A.stats.hits[id] = (A.stats.hits[id] or 0) + 1 end
	return ok
end
A.hit = hit
local function entry(m)
	local r = m and m:FindFirstChild("HumanoidRootPart")
	local h = m and m:FindFirstChildOfClass("Humanoid")
	if not (r and h) then return nil end
	return { model = m, root = r, hum = h, player = playerOf(m) }
end
local function aimOf(char, root, a)
	local head = char:FindFirstChild("Head")
	local hp = head and head.Position or (root.Position + Vector3.new(0, 1.5, 0))
	local dir = (finite(a.dir) and a.dir.Magnitude > 0.3) and a.dir.Unit or root.CFrame.LookVector
	local origin = (finite(a.origin) and (a.origin - hp).Magnitude < 140) and a.origin or hp
	return origin, dir, hp
end
local function standH(char, root)
	local hum = char:FindFirstChildOfClass("Humanoid")
	local ok, h = pcall(function()
		if hum.RigType == Enum.HumanoidRigType.R6 then return 3 end
		return hum.HipHeight + root.Size.Y / 2
	end)
	return (ok and type(h) == "number" and h > 0.8 and h < 20) and h or 3
end
local function rayExcl(extra)
	local prm = RaycastParams.new()
	prm.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { folder() }
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(ex, pl.Character) end end
	for _, n in ipairs({ "Bots", "LabFX", "MovementItems", "Nov9Items", "B1Items", "R11AFX" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	if extra then for _, x in ipairs(extra) do table.insert(ex, x) end end
	prm.FilterDescendantsInstances = ex
	return prm
end
A.rayExcl = rayExcl
-- cover: is there a wall / pillar / fort between a and b?
local function blocked(a, b, prm)
	local v = b - a
	if v.Magnitude < 0.05 then return false end
	return Workspace:Raycast(a, v, prm or rayExcl()) ~= nil
end
A.blocked = blocked
-- whoever is in front: within reach (flat), |dy| < 8, in a cone of the aim OR the body's facing, in sight; nearest first
local function inFront(char, root, look, reach, dotMin)
	local body = unitFlat(root.CFrame.LookVector, look)
	local e, bd = nil, math.huge
	local prm = nil
	for _, x in ipairs(CombatUtil.getTargets(char)) do
		local v = x.root.Position - root.Position
		local f = flat(v)
		local dd = f.Magnitude
		local dot = dd > 0.5 and math.max(f.Unit:Dot(look), f.Unit:Dot(body)) or 1
		if dd <= reach and math.abs(v.Y) < 8 and dot >= dotMin and dd < bd then
			prm = prm or rayExcl()
			if not blocked(root.Position, x.root.Position, prm) then e, bd = x, dd end
		end
	end
	return e
end
A.inFront = inFront
-- the rival nearest the aim ray, in sight
local function aimTarget(char, origin, dir, range, assist)
	local best, bs = nil, math.huge
	for _, e in ipairs(CombatUtil.getTargets(char)) do
		local v = e.root.Position - origin
		local along = v:Dot(dir)
		if along > 2 and along < range then
			local perp = (v - dir * along).Magnitude
			if perp <= 3.5 + along * (assist or 0.06) then
				local s = perp / math.max(along, 1) + along * 0.0015
				if s < bs and not blocked(origin, e.root.Position) then best, bs = e, s end
			end
		end
	end
	return best
end
local function waterY()
	local PX = _G.SOPPillarExtras
	if PX and PX.waterY then local ok, y = pcall(PX.waterY) if ok and type(y) == "number" then return y end end
	return 0
end
local C = Color3.fromRGB
local WHITE, PEARL, NAVY, GOLD = C(255, 255, 255), C(243, 246, 251), C(30, 42, 74), C(245, 183, 59)
local PINK, BLUE, PURPLE, CYAN, SKY = C(255, 77, 109), C(61, 139, 255), C(162, 89, 255), C(54, 214, 231), C(150, 220, 255)
local function mk(cls, props, parent)
	local p = Instance.new(cls)
	if p:IsA("BasePart") then
		p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	end
	for k, v in pairs(props) do if k ~= "Mesh" then p[k] = v end end
	if props.Mesh then local sm = Instance.new("SpecialMesh") sm.MeshType = props.Mesh sm.Parent = p end
	p.Parent = parent
	return p
end
-- a world model built of parts, all positioned relative to the model's pivot (one PivotTo moves it)
local function model(name, pivot, parts)
	local m = Instance.new("Model")
	m.Name = name
	local root = nil
	for _, s in ipairs(parts) do
		local cls = s.cls or "Part"
		local props = { Name = s.name or "Part", Size = s.size, CFrame = pivot * (s.cf or CFrame.new()), Color = s.color or WHITE,
			Material = s.mat or Enum.Material.SmoothPlastic, Transparency = s.tr or 0, Reflectance = s.refl or 0 }
		if s.shape then props.Shape = s.shape end
		if s.mesh then props.Mesh = s.mesh end
		local p = mk(cls, props, m)
		root = root or p
	end
	m.PrimaryPart = root
	m:SetAttribute("R11A", true)
	m.Parent = folder()
	return m
end
A.model = model
-- pillars: the part a thing sits on, so it rides that pillar when it moves (Closing Pillars) or sinks
local function capOf(pl)
	if not pl then return nil end
	local cap = pl.model:FindFirstChild("capital_geom") or pl.model:FindFirstChild("capital_geom", true)
	return (cap and cap:IsA("BasePart")) and cap or nil
end
local function attachAt(pos)
	local pl = N9.pillarUnder(pos, 1.5)
	local cap = capOf(pl)
	if not cap then return nil end
	return { part = cap, off = cap.CFrame:PointToObjectSpace(pos), pl = pl }
end
local function follow(att, fb)
	if att and att.part and att.part.Parent then return att.part.CFrame:PointToWorldSpace(att.off) end
	return fb
end
A.attachAt, A.follow = attachAt, follow
local function onPillar(e)
	local pl = N9.pillarUnder(e.root.Position, 1)
	return pl
end
local BALL, CYL, BLOCK = Enum.PartType.Ball, Enum.PartType.Cylinder, Enum.PartType.Block
local SPH = Enum.MeshType.Sphere
local NEON, GLASS, METAL = Enum.Material.Neon, Enum.Material.Glass, Enum.Material.Metal
local Hn = {}
local steps = {} -- name -> fn(dt) run every Heartbeat while time runs

-- ===================== MELEE (Foam Bat, Uppercut Mitt, Pin, Tickle Feather, Toss Mitts) =====================
-- The swing plays at once; the target is chosen AT the contact frame (o.windup later), from where everyone really is then.
-- A miss keeps the item (only a short cooldown); a hit spends one use.
local function meleeAt(char, root, def, a, knocker, ownerId, player, tool, o)
	local L = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	softCd(char, def, player, L.cooldown or 0.5)
	fxAll("r11swing", def.id, char, look, o.fx)
	task.delay(o.windup or L.windup or 0.08, function()
		if not alive(char) then return end
		local lk = look -- the aim of the press (the body's own facing also counts inside inFront)
		local e = inFront(char, root, lk, o.reach or L.reach, o.dot or L.dot or 0.3)
		if not e then
			A.stats.misses += 1
			fxAll("r11whiff", def.id, char, lk)
			return
		end
		spend(char, def, player, tool, 0.15)
		local to = unitFlat(e.root.Position - root.Position, lk)
		local hd = unitFlat(to + lk, lk)
		local okH, err = pcall(o.onHit, e, hd, lk)
		if not okH then warn("[R11A] " .. def.id .. " hit: " .. tostring(err)) end
	end)
	return true
end
A.meleeAt = meleeAt

-- 1. FOAM BAT: hold to charge (the server times it), let go to swing. A tap = 40, a full 1 s charge = 52.
local charging = setmetatable({}, { __mode = "k" })
A.charging = charging
function Hn.r11a_bat(char, root, def, a, knocker, ownerId, player, tool, isBot)
	local L = def.lab
	if a.phase == "start" then
		if Lab.onCd(char, def.id) then return false end
		charging[char] = { t0 = now() }
		fxAll("r11charge", char, L.chargeTime)
		return true
	elseif a.phase == "cancel" then
		if charging[char] then charging[char] = nil fxAll("r11chargeEnd", char) end
		return true
	end
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local ch = charging[char]
	charging[char] = nil
	local charge
	if isBot then
		charge = tonumber(a.charge) or (math.random() < 0.35 and 1 or 0.25 + math.random() * 0.5)
	else
		charge = ch and (now() - ch.t0) / L.chargeTime or 0
	end
	charge = math.clamp(charge, 0, 1)
	local power = L.powerMin + (L.powerMax - L.powerMin) * charge
	local lift = L.liftMin + (L.liftMax - L.liftMin) * charge
	if ch then fxAll("r11chargeEnd", char) end
	return meleeAt(char, root, def, a, knocker, ownerId, player, tool, { fx = charge, reach = L.reach + charge,
		onHit = function(e, hd) hit(e, hd, power, lift, knocker, ownerId, def.id, charge >= 0.95 and "full" or "tap") end })
end

-- 9. UPPERCUT MITT: mostly UP (lift 1.3 on a push of 30): they pop up and land near where they were; at high % they fly
function Hn.r11a_upper(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	return meleeAt(char, root, def, a, knocker, ownerId, player, tool, {
		onHit = function(e, hd) hit(e, hd, L.power, L.lift, knocker, ownerId, def.id, "upper") end })
end

-- 13. PIN: pops the ITEM shields on whoever is in front (Mirror, Metal Box, Bubble Wrap, Pop-Up Fort, Bubble Shield), then a poke.
-- Never touches blessing protection (sleeping Sloth, flopping Tank, phasing Phantom), the round-start shield or the Super Star.
local function popShields(m)
	local popped = {}
	local t = now()
	if (m:GetAttribute("B1MirrorUntil") or 0) > t then
		m:SetAttribute("SOPParryUntil", nil) m:SetAttribute("B1MirrorUntil", nil)
		table.insert(popped, "mirror")
	end
	if (m:GetAttribute("B1MetalUntil") or 0) > Workspace:GetServerTimeNow() or (m:GetAttribute("SOPKnockResistUntil") or 0) > t and m:GetAttribute("B1MetalUntil") then
		m:SetAttribute("SOPKnockResist", nil) m:SetAttribute("SOPKnockResistUntil", nil) m:SetAttribute("B1MetalUntil", nil)
		table.insert(popped, "metal")
	end
	-- helper C's Bubble Wrap (and any later item shield) marks itself R11ItemShield / R11C_BubbleWrapUntil
	local C11 = _G.SOPItems11C -- (lead merge) helper C's Bubble Wrap lives in its own table: pop every bubble left
	if C11 and C11.wraps and C11.wraps[m] and C11.popWrap then
		for _ = 1, 4 do if not C11.wraps[m] then break end C11.popWrap(m, nil, nil) end
		table.insert(popped, "wrap")
	end
	if (m:GetAttribute("R11C_BubbleWrapUntil") or 0) > t or (m:GetAttribute("R11C_BubbleWrapHits") or 0) > 0 then
		m:SetAttribute("R11C_BubbleWrapUntil", nil) m:SetAttribute("R11C_BubbleWrapHits", nil)
		table.insert(popped, "wrap")
	end
	local star = (m:GetAttribute("B1StarUntil") or 0) > t
	for _, ff in ipairs(m:GetChildren()) do
		if ff:IsA("ForceField") and not star and (ff:GetAttribute("N9Fort") or ff:GetAttribute("NwBubble") or ff:GetAttribute("R11ItemShield")) then
			table.insert(popped, ff:GetAttribute("N9Fort") and "fort" or "bubble")
			ff:Destroy()
		end
	end
	return popped
end
A.popShields = popShields
function Hn.r11a_pin(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	return meleeAt(char, root, def, a, knocker, ownerId, player, tool, {
		onHit = function(e, hd)
			local popped = popShields(e.model)
			if #popped > 0 then A.stats.pops += #popped end
			fxAll("r11pop", e.model, e.root.Position, #popped)
			hit(e, hd, L.power, L.lift, knocker, ownerId, def.id, #popped > 0 and "pop" or "poke")
		end })
end

-- 14. TICKLE FEATHER: a landed tickle = 2 s of giggles: no items (ItemHandler's SOPSilenceUntil gate), no jumping, a tiny push
local tickled = setmetatable({}, { __mode = "k" })
function Hn.r11a_tickle(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	return meleeAt(char, root, def, a, knocker, ownerId, player, tool, {
		onHit = function(e, hd)
			if hit(e, hd, L.power, L.lift, knocker, ownerId, def.id, "tickle") then
				local tok = {}
				tickled[e.model] = tok
				e.model:SetAttribute("SOPSilenceUntil", math.max(e.model:GetAttribute("SOPSilenceUntil") or 0, now() + L.time))
				e.model:SetAttribute("R11TickleUntil", now() + L.time)
				CombatUtil.setMod(e.hum, "r11a_tickle", { noJump = true }, L.time + 2)
				fxAll("r11tickle", e.model, L.time)
				task.delay(L.time, function()
					if tickled[e.model] ~= tok then return end
					tickled[e.model] = nil
					if e.hum.Parent then CombatUtil.clearMod(e.hum, "r11a_tickle") end
					if e.model.Parent then e.model:SetAttribute("R11TickleUntil", nil) end
				end)
			end
		end })
end

-- 12. TOSS MITTS: grab the rival in front (reach 7) for 0.6 s - they hang in front of you (their client holds them there; a bot is
-- held here), can't use items - then a toss the way YOU face. The hold spot is kept on your pillar top (never out over the water).
local holds = {} -- [victim model] = { by, byRoot, e, untilT, def, knocker, ownerId, ahead }
A.holds = holds
local function holdSpot(byRoot, ahead, look)
	look = look or unitFlat(byRoot.CFrame.LookVector)
	local p = byRoot.Position + look * ahead
	local pl = N9.pillarUnder(byRoot.Position, 1.5)
	if pl then
		local off = flat(p - pl.center)
		local lim = math.max(pl.r - 1.8, 0.5)
		if off.Magnitude > lim then p = Vector3.new(pl.center.X, p.Y, pl.center.Z) + off.Unit * lim end
	end
	return p
end
A.holdSpot = holdSpot
local function release(m, toss)
	local h = holds[m]
	if not h then return end
	holds[m] = nil
	if m.Parent then m:SetAttribute("SOPGrabbedUntil", nil) m:SetAttribute("R11HeldBy", nil) end
	fxAll("r11release", m, h.by, toss == true)
	if toss and alive(m) and alive(h.by) then
		local dir = h.look or unitFlat(h.byRoot.CFrame.LookVector)
		hit(h.e, dir, h.def.lab.power, h.def.lab.lift, h.knocker, h.ownerId, h.def.id, "toss")
	end
end
A.release = release
function Hn.r11a_toss(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	if char:GetAttribute("R11HeldBy") then return false end
	local L = def.lab
	return meleeAt(char, root, def, a, knocker, ownerId, player, tool, {
		onHit = function(e, hd, lk)
			if CombatUtil.isProtected(e.model) or holds[e.model] or (e.model:GetAttribute("SOPParryUntil") or 0) > now() then
				-- a shield / a Mirror / already held: the grab bounces off (the hit shows the block / the Mirror bounces it back)
				hit(e, hd, 20, 0.3, knocker, ownerId, def.id, "grab")
				return
			end
			A.stats.grabs += 1
			-- the toss goes the way you faced when you grabbed (shown to everyone while they hang there)
			holds[e.model] = { by = char, byRoot = root, e = e, untilT = gnow() + L.hold, def = def, knocker = knocker, ownerId = ownerId, ahead = L.ahead, look = lk }
			e.model:SetAttribute("SOPGrabbedUntil", now() + L.hold + 0.3)
			e.model:SetAttribute("R11HeldBy", char.Name)
			pcall(function() local old = e.root:FindFirstChild("SOPItemKnock") if old then old:Destroy() end end)
			fxAll("r11grab", e.model, char, L.hold, lk)
			if e.player then fxTo(e.player, "r11held", char, L.hold, L.ahead, lk) end
		end })
end
steps.holds = function(dt)
	for m, h in pairs(holds) do
		local hurt = h.byRoot:FindFirstChild("SOPItemKnock") ~= nil -- the holder got knocked: they drop you
		if not alive(m) or not alive(h.by) or hurt then
			release(m, false)
		elseif gnow() >= h.untilT then
			release(m, true)
		elseif not h.e.player then
			local p = holdSpot(h.byRoot, h.ahead, h.look)
			local face = unitFlat(h.byRoot.Position - p, -h.look)
			pcall(function()
				h.e.root.CFrame = CFrame.lookAt(p, p + face)
				h.e.root.AssemblyLinearVelocity = Vector3.zero
			end)
		end
	end
end

-- ===================== THROWN (Cream Pie, Dodgeball, Party Bomb) =====================
-- one simulated arc on the server (gravity G), checked against walls / pillar tops / forts every step (cover), bodies within radius.
-- Every client draws the same arc from (start, vel, G) (r11shot) and the end (r11shotEnd).
local shotN = 0
local shots = {} -- [id] = shot
A.shots = shots
local function throwArc(char, root, def, a, isBot, o)
	local L = def.lab
	local origin, dir, hp = aimOf(char, root, a)
	local range = o.range or L.range
	local aimPt = nil
	if isBot then
		local e = aimTarget(char, origin, dir, range, 0.15)
		if e then aimPt = e.root.Position - Vector3.new(0, o.landing and standH(e.model, e.root) or 0.5, 0) end
	end
	if not aimPt then
		local r = Workspace:Raycast(origin, dir * (range + 40), rayExcl())
		aimPt = r and r.Position or (origin + dir * range)
	end
	local start = hp + unitFlat(dir) * 2
	local v = aimPt - start
	if v.Magnitude > range then v = v.Unit * range end
	if v.Magnitude < 1 then v = dir end
	local G = o.grav or L.grav or 30
	local T = math.max(v.Magnitude / (o.speed or L.speed), 0.05)
	local vel = v / T + Vector3.new(0, 0.5 * G * T, 0)
	shotN += 1
	local s = { id = shotN, kind = o.kind, char = char, start = start, vel = vel, G = G, t = 0, maxT = math.min(range / (o.speed or L.speed) + 0.8, 3),
		last = start, radius = o.radius or L.radius, onHit = o.onHit, onLand = o.onLand, hitsBodies = o.onHit ~= nil, prm = rayExcl() }
	shots[s.id] = s
	fxAll("r11shot", o.kind, s.id, char, start, vel, G, s.maxT)
	return s
end
A.throwArc = throwArc
steps.shots = function(dt)
	for id, s in pairs(shots) do
		s.t += dt
		local t = s.t
		local p = s.start + s.vel * t - Vector3.new(0, 0.5 * s.G * t * t, 0)
		local seg = p - s.last
		local wall = seg.Magnitude > 0.01 and Workspace:Raycast(s.last, seg, s.prm) or nil
		local found = nil
		if s.hitsBodies then
			local best = math.huge
			for _, e in ipairs(CombatUtil.getTargets(s.char)) do
				local c = e.root.Position
				local ab = seg
				local k = ab.Magnitude > 0.01 and math.clamp((c - s.last):Dot(ab) / ab:Dot(ab), 0, 1) or 1
				local q = s.last + ab * k
				-- the body must be reached before the wall is
				if (q - c).Magnitude <= s.radius and (not wall or (q - s.last).Magnitude <= (wall.Position - s.last).Magnitude + 0.5) and k < best then found, best = e, k end
			end
		end
		local prevP = s.last
		s.last = p
		if found then
			shots[id] = nil
			fxAll("r11shotEnd", id, found.root.Position, found.model)
			local okH, err = pcall(s.onHit, found, unitFlat(p - prevP, unitFlat(s.vel)), s)
			if not okH then warn("[R11A] shot hit: " .. tostring(err)) end
		elseif wall or t >= s.maxT or p.Y < waterY() - 4 then
			shots[id] = nil
			local at = wall and wall.Position or p
			fxAll("r11shotEnd", id, at, nil, wall and wall.Normal or nil)
			if s.onLand then
				local okL, err = pcall(s.onLand, at, wall, s)
				if not okL then warn("[R11A] shot land: " .. tostring(err)) end
			else
				A.stats.misses += 1
			end
		end
	end
end

-- 5. CREAM PIE: lobbed; SPLAT = a small push + cream on the corners of THEIR screen (their client; the centre stays clear) for 2 s
function Hn.r11a_pie(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	spend(char, def, player, tool, 0.35)
	throwArc(char, root, def, a, isBot, { kind = "pie", onHit = function(e, d)
		if hit(e, d, L.power, L.lift, knocker, ownerId, def.id, "pie") then
			fxAll("r11pieHit", e.model, L.splat)
			if e.player then fxTo(e.player, "r11splat", L.splat) end
		end
	end })
	return true
end

-- 6. DODGEBALL: fast and nearly straight; a bonk, then it bounces on to the nearest OTHER rival within 25 studs (in sight) for 30
function Hn.r11a_dodge(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	spend(char, def, player, tool, 0.35)
	throwArc(char, root, def, a, isBot, { kind = "dodge", onHit = function(e, d)
		hit(e, d, L.power, L.lift, knocker, ownerId, def.id, "dodge")
		local from = e.root.Position
		local nxt, bd = nil, L.bounce
		local prm = rayExcl()
		for _, x in ipairs(CombatUtil.getTargets(char)) do
			if x.model ~= e.model then
				local dd = (x.root.Position - from).Magnitude
				if dd <= bd and not blocked(from, x.root.Position, prm) then nxt, bd = x, dd end
			end
		end
		if nxt then
			local fly = math.clamp(bd / 70, 0.12, 0.4)
			fxAll("r11dodgeBounce", from, nxt.model, fly)
			task.delay(fly, function()
				if alive(nxt.model) then hit(nxt, unitFlat(nxt.root.Position - from, d), L.power2, L.lift, knocker, ownerId, def.id, "bounce") end
			end)
		end
	end })
	return true
end

-- 7. PARTY BOMB: a lobbed gift ball. It lands (on a pillar top: it rides that pillar), blinks + ticks 1.5 s with a ring on the ground,
-- then pops everyone in the ring outward (50 at the centre, 70% at the edge). Into the water = a fizzle.
local bombs = {} -- [model] = { att, at, t0, def, knocker, ownerId, owner }
A.bombs = bombs
local function buildBomb(at)
	local pv = CFrame.new(at + Vector3.new(0, 1.1, 0))
	return model("R11APartyBomb", pv, {
		{ name = "Ball", shape = BALL, size = Vector3.new(2.2, 2.2, 2.2), color = PEARL },
		{ name = "Ribbon1", size = Vector3.new(2.28, 2.28, 0.42), color = PURPLE, mesh = SPH },
		{ name = "Ribbon2", size = Vector3.new(0.42, 2.28, 2.28), color = PURPLE, mesh = SPH },
		{ name = "Bow1", size = Vector3.new(0.9, 0.5, 0.5), color = GOLD, mesh = SPH, cf = CFrame.new(-0.35, 1.2, 0) * CFrame.Angles(0, 0, math.rad(25)) },
		{ name = "Bow2", size = Vector3.new(0.9, 0.5, 0.5), color = GOLD, mesh = SPH, cf = CFrame.new(0.35, 1.2, 0) * CFrame.Angles(0, 0, math.rad(-25)) },
		{ name = "Fuse", shape = CYL, size = Vector3.new(0.5, 0.16, 0.16), color = NAVY, cf = CFrame.new(0, 1.5, 0) * CFrame.Angles(0, 0, math.rad(90)) },
		{ name = "Spark", shape = BALL, size = Vector3.new(0.4, 0.4, 0.4), color = GOLD, mat = NEON, cf = CFrame.new(0, 1.8, 0) },
	})
end
local function boom(m, b)
	bombs[m] = nil
	local at = follow(b.att, b.at)
	local L = b.def.lab
	local n = 0
	for _, e in ipairs(CombatUtil.getTargets(b.owner)) do
		local v = e.root.Position - at
		local d = flat(v).Magnitude
		if d <= L.radius and v.Y > -4 and v.Y < 9 then
			local k = 1 - (1 - L.edge) * math.clamp(d / L.radius, 0, 1)
			if hit(e, unitFlat(v, unitFlat(e.root.CFrame.LookVector)), L.power * k, L.lift, b.knocker, b.ownerId, b.def.id, "bomb") then n += 1 end
		end
	end
	if n == 0 then A.stats.misses += 1 end
	fxAll("r11bombBoom", at, L.radius)
	if m.Parent then m:Destroy() end
end
function Hn.r11a_bomb(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	spend(char, def, player, tool, 0.35)
	throwArc(char, root, def, a, isBot, { kind = "bomb", landing = true, onLand = function(at, wall)
		local ground = nil
		if wall and wall.Normal.Y > 0.55 and at.Y > waterY() + 0.5 then ground = at
		else
			-- hit a wall side / ran out: drop straight down onto whatever is below (a pillar top), else fizzle in the sea
			local g = Workspace:Raycast(at + Vector3.new(0, 1, 0), Vector3.new(0, -60, 0), rayExcl())
			if g and g.Normal.Y > 0.55 and g.Position.Y > waterY() + 0.5 then ground = g.Position end
		end
		if not ground then fxAll("r11bombFizzle", at) A.stats.misses += 1 return end
		local m = buildBomb(ground)
		bombs[m] = { att = attachAt(ground + Vector3.new(0, 0.05, 0)), at = ground + Vector3.new(0, 0.05, 0), t0 = gnow(), def = def, knocker = knocker, ownerId = ownerId, owner = char }
		fxAll("r11bombSet", m, ground, L.radius, L.fuse)
	end })
	return true
end
steps.bombs = function(dt)
	for m, b in pairs(bombs) do
		if not m.Parent then bombs[m] = nil
		else
			local at = follow(b.att, b.at)
			if (at - b.at).Magnitude > 0.01 then
				pcall(function() m:PivotTo(CFrame.new(at + Vector3.new(0, 1.1, 0))) end)
				b.at = at
			end
			if gnow() - b.t0 >= b.def.lab.fuse then boom(m, b) end
		end
	end
end

-- ===================== 3. HOMING BEE: slow (18 st/s), turns gently, climbs slowly: outrun it, jump it, or put a wall between =====
local bees = {} -- [model] = bee
A.bees = bees
local function buildBee(at, look)
	local pv = CFrame.lookAt(at, at + look)
	return model("R11AHomingBee", pv, {
		{ name = "Body", size = Vector3.new(1.3, 1.2, 1.7), color = GOLD, mesh = SPH },
		{ name = "Stripe1", size = Vector3.new(1.36, 1.26, 0.28), color = NAVY, mesh = SPH, cf = CFrame.new(0, 0, 0.25) },
		{ name = "Stripe2", size = Vector3.new(1.2, 1.1, 0.24), color = NAVY, mesh = SPH, cf = CFrame.new(0, 0, 0.6) },
		{ name = "Head", shape = BALL, size = Vector3.new(0.85, 0.85, 0.85), color = NAVY, cf = CFrame.new(0, 0.1, -0.85) },
		{ name = "WingL", size = Vector3.new(1.1, 0.12, 0.7), color = WHITE, mat = GLASS, tr = 0.25, mesh = SPH, cf = CFrame.new(-0.6, 0.65, 0) * CFrame.Angles(0, 0, math.rad(25)) },
		{ name = "WingR", size = Vector3.new(1.1, 0.12, 0.7), color = WHITE, mat = GLASS, tr = 0.25, mesh = SPH, cf = CFrame.new(0.6, 0.65, 0) * CFrame.Angles(0, 0, math.rad(-25)) },
		{ name = "Antenna1", shape = BALL, size = Vector3.new(0.22, 0.22, 0.22), color = GOLD, cf = CFrame.new(0.22, 0.65, -1.05) },
		{ name = "Antenna2", shape = BALL, size = Vector3.new(0.22, 0.22, 0.22), color = GOLD, cf = CFrame.new(-0.22, 0.65, -1.05) },
	})
end
local function beeTarget(owner, pos, look, range, notM)
	local best, bs = nil, math.huge
	for _, e in ipairs(CombatUtil.getTargets(owner)) do
		if e.model ~= notM then
			local v = e.root.Position - pos
			local d = v.Magnitude
			if d <= range then
				local dot = d > 0.5 and unitFlat(v):Dot(look) or 1
				local s = d * (1.5 - 0.5 * dot)
				if s < bs then best, bs = e, s end
			end
		end
	end
	return best
end
function Hn.r11a_bee(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local _, dir, hp = aimOf(char, root, a)
	local look = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	local tgt = beeTarget(char, root.Position, look, L.range)
	if not tgt then softCd(char, def, player, 0.4) return refuse(player, "No one close to chase!") end
	spend(char, def, player, tool, 0.35)
	local start = hp + look * 2
	local m = buildBee(start, look)
	bees[m] = { pos = start, dir = (look + Vector3.new(0, 0.15, 0)).Unit, t0 = gnow(), target = tgt, def = def, owner = char, knocker = knocker, ownerId = ownerId, prm = rayExcl() }
	fxAll("r11bee", m, tgt.model, L.life)
	return true
end
local function beeEnd(m, why, at)
	bees[m] = nil
	fxAll("r11beeEnd", m, at, why)
	if m.Parent then m:Destroy() end
end
steps.bees = function(dt)
	for m, b in pairs(bees) do
		local L = b.def.lab
		if not m.Parent then bees[m] = nil
		elseif gnow() - b.t0 > L.life then beeEnd(m, "tired", b.pos) A.stats.misses += 1
		else
			if not alive(b.target.model) then
				b.target = beeTarget(b.owner, b.pos, b.dir, L.range)
				if not b.target then beeEnd(m, "lost", b.pos) A.stats.misses += 1 continue end
			end
			local want = (b.target.root.Position + Vector3.new(0, 0.4, 0)) - b.pos
			local wd = want.Magnitude > 0.05 and want.Unit or b.dir
			-- turns gently far away (dodgeable), tighter up close so it never just circles a rival standing still
			local nd = (b.dir + (wd - b.dir) * math.clamp(L.turn * dt * math.max(1, 9 / math.max(want.Magnitude, 1)), 0, 1))
			nd = nd.Magnitude > 0.01 and nd.Unit or wd
			local vel = nd * L.speed
			vel = Vector3.new(vel.X, math.clamp(vel.Y, -L.climb, L.climb), vel.Z)
			local np = b.pos + vel * dt
			local wall = Workspace:Raycast(b.pos, np - b.pos, b.prm)
			if wall then beeEnd(m, "wall", wall.Position) A.stats.misses += 1 continue end
			local seg = np - b.pos
			for _, e in ipairs(CombatUtil.getTargets(b.owner)) do
				local c = e.root.Position
				local k = seg.Magnitude > 0.01 and math.clamp((c - b.pos):Dot(seg) / seg:Dot(seg), 0, 1) or 1
				if (b.pos + seg * k - c).Magnitude <= L.radius then
					beeEnd(m, "bonk", np)
					hit(e, unitFlat(nd, unitFlat(e.root.Position - np)), L.power, L.lift, b.knocker, b.ownerId, b.def.id, "bee")
					break
				end
			end
			if bees[m] then
				b.pos, b.dir = np, nd
				pcall(function() m:PivotTo(CFrame.lookAt(np, np + unitFlat(nd, Vector3.new(0, 0, -1)))) end)
			end
		end
	end
end

-- ===================== 8. TOY CAR: drives along the floor, bumps the first rival whose feet it reaches (jump it!), drives off edges ====
local cars = {} -- [model] = car
A.cars = cars
local function buildCar(at, look)
	local pv = CFrame.lookAt(at, at + look)
	return model("R11AToyCar", pv * CFrame.new(0, 0.75, 0), {
		{ name = "Body", size = Vector3.new(1.7, 0.75, 2.6), color = BLUE },
		{ name = "Cab", size = Vector3.new(1.4, 0.6, 1.2), color = WHITE, cf = CFrame.new(0, 0.6, 0.25) },
		{ name = "Window", size = Vector3.new(1.42, 0.38, 0.7), color = SKY, mat = GLASS, tr = 0.2, cf = CFrame.new(0, 0.65, -0.1) },
		{ name = "Stripe", size = Vector3.new(0.36, 0.77, 2.62), color = WHITE },
		{ name = "Bumper", size = Vector3.new(1.75, 0.3, 0.3), color = GOLD, cf = CFrame.new(0, -0.15, -1.35) },
		{ name = "Key", shape = CYL, size = Vector3.new(0.55, 0.14, 0.14), color = GOLD, mat = METAL, cf = CFrame.new(0, 0.55, 1.45) * CFrame.Angles(0, math.rad(90), 0) },
		{ name = "KeyLoop", size = Vector3.new(0.12, 0.55, 0.55), color = GOLD, mat = METAL, mesh = SPH, cf = CFrame.new(0, 0.95, 1.75) },
		{ name = "W1", shape = CYL, size = Vector3.new(0.3, 0.75, 0.75), color = NAVY, cf = CFrame.new(-0.88, -0.3, -0.8) },
		{ name = "W2", shape = CYL, size = Vector3.new(0.3, 0.75, 0.75), color = NAVY, cf = CFrame.new(0.88, -0.3, -0.8) },
		{ name = "W3", shape = CYL, size = Vector3.new(0.3, 0.75, 0.75), color = NAVY, cf = CFrame.new(-0.88, -0.3, 0.8) },
		{ name = "W4", shape = CYL, size = Vector3.new(0.3, 0.75, 0.75), color = NAVY, cf = CFrame.new(0.88, -0.3, 0.8) },
		{ name = "Light1", shape = BALL, size = Vector3.new(0.28, 0.28, 0.28), color = GOLD, mat = NEON, cf = CFrame.new(-0.55, 0.05, -1.32) },
		{ name = "Light2", shape = BALL, size = Vector3.new(0.28, 0.28, 0.28), color = GOLD, mat = NEON, cf = CFrame.new(0.55, 0.05, -1.32) },
	})
end
function Hn.r11a_car(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	local prm = rayExcl()
	local spot = nil
	for _, k in ipairs({ 2.5, 1, 0 }) do
		local g = Workspace:Raycast(root.Position + look * k + Vector3.new(0, 2, 0), Vector3.new(0, -14, 0), prm)
		if g and g.Position.Y > waterY() + 1 and g.Normal.Y > 0.6 then spot = g.Position break end
	end
	if not spot then softCd(char, def, player, 0.4) return refuse(player, "Stand on a pillar to set it down!") end
	spend(char, def, player, tool, 0.35)
	local m = buildCar(spot, look)
	cars[m] = { pos = spot, dir = look, vy = 0, gone = 0, startY = spot.Y, def = def, owner = char, knocker = knocker, ownerId = ownerId, prm = prm }
	fxAll("r11car", m, spot, look)
	return true
end
local function carEnd(m, why, at)
	cars[m] = nil
	fxAll("r11carEnd", m, at, why)
	if m.Parent then m:Destroy() end
end
steps.cars = function(dt)
	for m, c in pairs(cars) do
		local L = c.def.lab
		if not m.Parent then cars[m] = nil continue end
		local stepV = c.dir * L.speed * dt
		local wall = Workspace:Raycast(c.pos + Vector3.new(0, 0.7, 0), stepV + c.dir * 1.3, c.prm)
		if wall and wall.Normal.Y < 0.5 then carEnd(m, "wall", wall.Position) A.stats.misses += 1 continue end
		local np = c.pos + stepV
		local g = Workspace:Raycast(np + Vector3.new(0, 1.6, 0), Vector3.new(0, -3.4, 0), c.prm)
		if g and g.Normal.Y > 0.5 and c.vy >= -1 then
			np = Vector3.new(np.X, g.Position.Y, np.Z) c.vy = 0
		else
			c.vy -= Workspace.Gravity * dt
			np += Vector3.new(0, c.vy * dt, 0)
		end
		c.pos = np
		c.gone += L.speed * dt
		pcall(function() m:PivotTo(CFrame.lookAt(np, np + c.dir) * CFrame.new(0, 0.75, 0)) end)
		if np.Y < c.startY - 25 or np.Y < waterY() - 2 then carEnd(m, "sea", np) A.stats.misses += 1 continue end
		if c.gone >= L.dist then carEnd(m, "done", np) A.stats.misses += 1 continue end
		for _, e in ipairs(CombatUtil.getTargets(c.owner)) do
			local v = e.root.Position - np
			local feet = v.Y - standH(e.model, e.root)
			if flat(v).Magnitude <= 2.4 and feet > -1.2 and feet < L.height then
				carEnd(m, "bump", np)
				local side = unitFlat(v, c.dir)
				hit(e, unitFlat(c.dir * 1.6 + side * 0.4, c.dir), L.power, L.lift, c.knocker, c.ownerId, c.def.id, "car")
				break
			end
		end
	end
end

-- ===================== 10. PARTY HORN: unrolls 16 studs straight ahead, boops the first rival on the line (walls stop it) ============
function Hn.r11a_horn(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	spend(char, def, player, tool, 0.3)
	local o = root.Position + Vector3.new(0, 0.6, 0)
	local wall = Workspace:Raycast(o, look * L.length, rayExcl())
	local len = wall and (wall.Position - o).Magnitude or L.length
	local best, bd = nil, len + 0.01
	for _, e in ipairs(CombatUtil.getTargets(char)) do
		local v = e.root.Position - root.Position
		local along = flat(v):Dot(look)
		local perp = (flat(v) - look * along).Magnitude
		if along > 0.5 and along <= bd and perp <= L.half + 0.6 and math.abs(v.Y) < 6 then best, bd = e, along end
	end
	fxAll("r11horn", char, look, best and bd or len, best ~= nil)
	if not best then A.stats.misses += 1 return true end
	task.delay(L.unroll * math.clamp(bd / L.length, 0.3, 1), function()
		if alive(best.model) and alive(char) then hit(best, look, L.power, L.lift, knocker, ownerId, def.id, "horn") end
	end)
	return true
end

-- ===================== 11. PEPPER SHAKER: a puff ahead; anyone in it sneezes 3 times, each ACHOO pushes them away from you ========
local sneezing = setmetatable({}, { __mode = "k" })
function Hn.r11a_pepper(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	spend(char, def, player, tool, 0.35)
	local at = root.Position + look * L.ahead
	fxAll("r11pepper", char, at, L.radius)
	local caught = {}
	local function catch()
		local prm = rayExcl()
		for _, e in ipairs(CombatUtil.getTargets(char)) do
			local v = e.root.Position - at
			if not caught[e.model] and flat(v).Magnitude <= L.radius and math.abs(v.Y) < 7 and not blocked(root.Position, e.root.Position, prm) then
				caught[e.model] = true
				local tok = {}
				sneezing[e.model] = tok
				fxAll("r11sniff", e.model, L.first + L.gap * (L.sneezes - 1))
				for k = 1, L.sneezes do
					task.delay(L.first + L.gap * (k - 1), function()
						if sneezing[e.model] ~= tok or not alive(e.model) then return end
						local from = root.Parent and root.Position or at
						fxAll("r11sneeze", e.model, k)
						hit(e, unitFlat(e.root.Position - from, look), L.power, L.lift, knocker, ownerId, def.id, "sneeze")
						if k == L.sneezes then sneezing[e.model] = nil end
					end)
				end
			end
		end
	end
	catch()
	task.delay(0.35, catch) -- walking into the fresh puff counts too
	task.delay(0.4, function() if next(caught) == nil then A.stats.misses += 1 end end)
	return true
end
A.sneezing = sneezing

-- ===================== 2. LEAF BLOWER: 2.5 s of wind in a lane straight ahead of the body; you walk slowly while it runs ============
-- each rival in the lane (in sight: walls / pillars / forts block the wind) is pushed every 0.8 s, at most 3 gusts each
local blowers = {} -- [char] = { untilT, def, knocker, ownerId, last = {}, n = {}, hum }
A.blowers = blowers
local function activeBlowerGuardOn()
 local f=game:GetService('ReplicatedStorage'):FindFirstChild('ItemActiveRideGuardCandidate')
 return f and f:IsA('BoolValue')and f.Value==true
end
local function activeBlowerActorValid(ch,b)
 if not ch or not ch.Parent or not b.root or b.root.Parent~=ch or ch:FindFirstChild('HumanoidRootPart')~=b.root then return false end
 local hum=ch:FindFirstChildOfClass('Humanoid')
 if hum~=b.hum or not hum or hum.Health<=0 then return false end
 local pl=b.player
 return not pl or(pl.Parent==Players and pl.Character==ch and pl:GetAttribute('InRound')==true)
end
local function blowEnd(ch)
	local b = blowers[ch]
	if not b then return end
	blowers[ch] = nil
	if b.hum and b.hum.Parent then CombatUtil.clearMod(b.hum, "r11a_blow") end
	fxAll("r11blowEnd", ch)
end
function Hn.r11a_blow(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	if blowers[char] then return false end
	local L = def.lab
	spend(char, def, player, tool, 0.4)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then CombatUtil.setMod(hum, "r11a_blow", { mult = L.slow }, L.time + 3) end
	-- the lane is the way you aimed when you switched it on (the preview showed it): step sideways out of it
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	blowers[char] = { untilT = gnow() + L.time, def = def, knocker = knocker, ownerId = ownerId, last = {}, n = {}, hum = hum, root = root, look = look, player = player }
	fxAll("r11blow", char, L.time, L.length, look)
	return true
end
steps.blowers = function(dt)
	for ch, b in pairs(blowers) do
		if (activeBlowerGuardOn()and not activeBlowerActorValid(ch,b))or not alive(ch)or gnow()>b.untilT then blowEnd(ch)
		else
			local L = b.def.lab
			local root = b.root
			local look = b.look
			local o = root.Position
			local prm = nil
			for _, e in ipairs(CombatUtil.getTargets(ch)) do
				local v = e.root.Position - o
				local fv = flat(v)
				local along = fv:Dot(look)
				local perp = (fv - look * along).Magnitude
				if along > 0.5 and along <= L.length and perp <= L.half + along * 0.05 and math.abs(v.Y) < 8
					and (b.n[e.model] or 0) < 3 and (b.last[e.model] or -99) <= gnow() - L.every then
					prm = prm or rayExcl()
					if not blocked(o, e.root.Position, prm) then
						b.last[e.model] = gnow()
						b.n[e.model] = (b.n[e.model] or 0) + 1
						hit(e, unitFlat(look * 1.5 + unitFlat(fv, look) * 0.4, look), L.power, L.lift, b.knocker, b.ownerId, b.def.id, "blow")
					end
				end
			end
		end
	end
end

-- ===================== 4. MAGNET: a 0.5 s warning ring, then rivals ON YOUR PILLAR within 16 studs are pulled toward you for 1 s ====
-- (no %, never past you: it stops 4 studs away, never pulls anyone off a top: the pull only runs while they stay on the same top).
-- A player is pulled by their own client (r11pull), a bot here. Walking away beats it (13 vs 16 studs/s).
local pulls = {} -- [victim model] = { by, byRoot, pl, untilT, pull, stop }
A.pulls = pulls
function Hn.r11a_magnet(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local pl = N9.pillarUnder(root.Position, 1.5)
	if not pl then softCd(char, def, player, 0.4) return refuse(player, "Stand on a pillar first!") end
	spend(char, def, player, tool, 0.35)
	fxAll("r11magWarn", char, L.radius, L.warn)
	task.delay(L.warn, function()
		if not alive(char) then return end
		local pl2 = N9.pillarUnder(root.Position, 1.5) or pl
		local models = {}
		for _, e in ipairs(CombatUtil.getTargets(char)) do
			local v = e.root.Position - root.Position
			local on = N9.pillarUnder(e.root.Position, 1)
			if flat(v).Magnitude <= L.radius and math.abs(v.Y) < 7 and on and on.model == pl2.model and not CombatUtil.isProtected(e.model) then
				table.insert(models, e.model)
				pulls[e.model] = { by = char, byRoot = root, pl = pl2, untilT = gnow() + L.time, pull = L.pull, stop = L.stop, e = e }
				if e.player then fxTo(e.player, "r11pull", char, L.time, L.pull, L.stop, pl2.model) end
			end
		end
		if #models == 0 then A.stats.misses += 1 end
		fxAll("r11magPull", char, models, L.time)
	end)
	return true
end
steps.pulls = function(dt)
	for m, p in pairs(pulls) do
		if gnow() > p.untilT or not alive(m) or not alive(p.by) or p.e.root:FindFirstChild("SOPItemKnock") then pulls[m] = nil
		elseif not p.e.player then
			local r = p.e.root
			local to = flat(p.byRoot.Position - r.Position)
			if to.Magnitude > p.stop then
				local np = r.Position + to.Unit * math.min(p.pull * dt, to.Magnitude - p.stop)
				if flat(np - p.pl.center).Magnitude <= p.pl.r - 1.2 then
					pcall(function() r.CFrame = r.CFrame + (np - r.Position) end)
				end
			end
		end
	end
end

-- ===================== 15. BOUNCE CAP: 8 s; land on a rival's head = you bounce up high, they get bonked away ========================
local caps = {} -- [char] = { untilT, def, knocker, ownerId, last = {}, player }
A.caps = caps
function Hn.r11a_cap(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	spend(char, def, player, tool, 0.35)
	caps[char] = { untilT = gnow() + L.time, def = def, knocker = knocker, ownerId = ownerId, last = setmetatable({}, { __mode = "k" }), player = player, root = root }
	char:SetAttribute("R11CapUntil", Workspace:GetServerTimeNow() + L.time)
	fxAll("r11cap", char, L.time)
	return true
end
local function capEnd(ch)
	caps[ch] = nil
	if ch.Parent then ch:SetAttribute("R11CapUntil", nil) end
	fxAll("r11capEnd", ch)
end
steps.caps = function(dt)
	for ch, c in pairs(caps) do
		if not alive(ch) or gnow() > c.untilT then capEnd(ch)
		else
			local L = c.def.lab
			local r = c.root
			local vy = r.AssemblyLinearVelocity.Y
			for _, e in ipairs(CombatUtil.getTargets(ch)) do
				local v = r.Position - e.root.Position
				if v.Y >= 2.2 and v.Y <= 6.5 and flat(v).Magnitude <= 2.8 and vy <= 6 and (c.last[e.model] or -99) <= gnow() - L.again then
					c.last[e.model] = gnow()
					A.stats.stomps += 1
					fxAll("r11stomp", e.model, e.root.Position + Vector3.new(0, 2.5, 0), ch)
					hit(e, unitFlat(-v, unitFlat(r.CFrame.LookVector)), L.power, L.lift, c.knocker, c.ownerId, c.def.id, "stomp")
					if c.player then fxTo(c.player, "r11bounce", L.bounce)
					else pcall(function() local w = r.AssemblyLinearVelocity r.AssemblyLinearVelocity = Vector3.new(w.X, L.bounce, w.Z) end) end
					break
				end
			end
		end
	end
end

-- ===================== 16. MEGA BEACH BALL: puffs up 0.6 s (a ghost ball + its lane show), then rolls straight 3 s at 24 st/s ========
-- 14 studs wide and slow: easy to see, step aside. Bumps each rival it rolls over once. Never you.
local balls = {} -- [model] = ball
A.balls = balls
local function buildBall(at, size)
	local pv = CFrame.new(at)
	local s = size
	local parts = { { name = "Ball", shape = BALL, size = Vector3.new(s, s, s), color = WHITE } }
	-- three wide colour bands crossing at the poles = six colour lunes with white between (a real beach ball)
	local cols = { PINK, BLUE, GOLD }
	for k = 1, 3 do
		table.insert(parts, { name = "Gore" .. k, size = Vector3.new(s * 1.05, s * 1.05, s * 0.75), color = cols[k], mesh = SPH, cf = CFrame.Angles(0, math.rad(k * 60), 0) })
	end
	table.insert(parts, { name = "CapTop", shape = BALL, size = Vector3.new(s * 0.3, s * 0.3, s * 0.3), color = WHITE, cf = CFrame.new(0, s * 0.42, 0) })
	table.insert(parts, { name = "CapBot", shape = BALL, size = Vector3.new(s * 0.3, s * 0.3, s * 0.3), color = WHITE, cf = CFrame.new(0, -s * 0.42, 0) })
	return model("R11AMegaBeachBall", pv, parts)
end
function Hn.r11a_ball(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	local L = def.lab
	local _, dir = aimOf(char, root, a)
	local look = unitFlat(dir, unitFlat(root.CFrame.LookVector))
	spend(char, def, player, tool, 0.4)
	local feet = root.Position - Vector3.new(0, standH(char, root), 0)
	local start = feet + look * (L.size / 2 + 2) + Vector3.new(0, L.size / 2, 0)
	fxAll("r11ballWarn", char, start, look, L.size, L.inflate, L.speed * L.time)
	task.delay(L.inflate, function()
		if not alive(char) then return end
		local m = buildBall(start, L.size)
		balls[m] = { pos = start, dir = look, t0 = gnow(), def = def, owner = char, knocker = knocker, ownerId = ownerId, seen = {}, spin = 0, prm = rayExcl() }
		fxAll("r11ball", m, L.time)
	end)
	return true
end
local function ballEnd(m, why, at)
	balls[m] = nil
	fxAll("r11ballEnd", m, at, why)
	if m.Parent then m:Destroy() end
end
steps.balls = function(dt)
	for m, b in pairs(balls) do
		local L = b.def.lab
		if not m.Parent then balls[m] = nil continue end
		if gnow() - b.t0 > L.time then ballEnd(m, "done", b.pos) continue end
		local stepV = b.dir * L.speed * dt
		local R = L.size / 2
		local wall = Workspace:Raycast(b.pos, b.dir * (R + stepV.Magnitude), b.prm)
		if wall and wall.Normal.Y < 0.5 then ballEnd(m, "wall", wall.Position) continue end
		b.pos += stepV
		b.spin += L.speed * dt / R
		local axis = Vector3.new(-b.dir.Z, 0, b.dir.X)
		pcall(function() m:PivotTo(CFrame.new(b.pos) * CFrame.fromAxisAngle(axis, -b.spin)) end)
		for _, e in ipairs(CombatUtil.getTargets(b.owner)) do
			if not b.seen[e.model] and (e.root.Position - b.pos).Magnitude <= R + 1.4 then
				b.seen[e.model] = true
				local side = unitFlat(flat(e.root.Position - b.pos), b.dir)
				hit(e, unitFlat(b.dir * 1.2 + side * 0.8, b.dir), L.power, L.lift, b.knocker, b.ownerId, b.def.id, "ball")
			end
		end
	end
end

-- ===================== wiring =====================
for k, fn in pairs(Hn) do
	Lab.HANDLERS[k] = function(...)
		local ok, res = pcall(fn, ...)
		if not ok then warn("[R11A] " .. k .. ": " .. tostring(res)) return false end
		return res
	end
end
A.HANDLERS = Hn
local ORDER = { "holds", "shots", "bombs", "bees", "cars", "blowers", "pulls", "caps", "balls" }
RunService.Heartbeat:Connect(function(dt)
	if stopped() then return end -- Chronos: nothing of ours moves, ticks or counts down while time is stopped
	dt = math.min(dt, 0.1)
	gt += dt
	for _, n in ipairs(ORDER) do
		local ok, err = pcall(steps[n], dt)
		if not ok then warn("[R11A] " .. n .. ": " .. tostring(err)) end
	end
end)
-- a new round: clear everything left over (placed / flying things, holds, pulls, caps, blowers, sneezes, tickles)
local function clearAll()
	local f = Workspace:FindFirstChild("R11AItems")
	if f then f:ClearAllChildren() end
	for m in pairs(holds) do pcall(function() m:SetAttribute("SOPGrabbedUntil", nil) m:SetAttribute("R11HeldBy", nil) end) end
	for ch, b in pairs(blowers) do if b.hum and b.hum.Parent then pcall(CombatUtil.clearMod, b.hum, "r11a_blow") end end
	for ch in pairs(caps) do pcall(function() ch:SetAttribute("R11CapUntil", nil) end) end
	for m in pairs(tickled) do pcall(function() m:SetAttribute("R11TickleUntil", nil) end) end
	for _, t in ipairs({ shots, bombs, bees, cars, blowers, pulls, caps, balls, holds, charging, sneezing, tickled }) do table.clear(t) end
	fxAll("r11clear")
end
A.clearAll = clearAll
local rse = SSS:FindFirstChild("RoundStateEvent") or SSS:WaitForChild("RoundStateEvent", 10)
if rse then
	rse.Event:Connect(function(state)
		if state == "Intermission" or state == "RoundStart" then clearAll() end
	end)
end
log("ready")
return nil
````
