# v1405 source pack 03

Dated Nov 29, 2026 reference, exported Nov 29. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0045-part-1

Path: `ReplicatedStorage/ItemSystem/ExtraDefs_ZZZFXNov12.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `32037750262163a9acae13fa616e49af7154d9771bec5126d436cbc3990b79ef`.

````lua
-- ExtraDefs_ZZZFXNov12 (Tab, Nov 12 2026 overnight, SOP Test): the owner Nov 11, "Give each item one clear sequence ... the sound,
-- pose, trail and hit feedback need to line up with the real server action". Sorted after ExtraDefs_ZZAnimsNov11, so it sees every
-- item. ONLY swaps which use clip a few kept items play (hand-keyed in Blender on the R6 rig, R15 copies for the R15 bots):
--   Star Shower / Big Gust / Snow Globe / Shuffle: N12Summon (punch the item up at the sky; they all used the "drink" clip)
--   Whale Call: N12HornCall (horn to the lips, blow, point at the target pillar; was "drink")
--   Leaf Blower: N12Blower (a braced 2.6 s two-hand hold for the 2.5 s stream; was a 0.5 s point-and-fire, the arm dropped mid-stream)
--   Boomerang: N12BoomThrow (flat side-arm frisbee whip), Grapple Plunger: N12PlungerShot (aimed shot + recoil),
--   Swap: N12SwapZap (jab + flick)
-- Every clip reaches its release pose by ~0.07 s: the action still fires the instant the clip starts, as before. No stat,
-- cooldown, hitbox or timing is read or written.
-- SWITCH: ReplicatedStorage.ItemFXNov12 (BoolValue). false (or missing) = nothing here changes anything.
return function(Defs)
	local RS = game:GetService("ReplicatedStorage")
	local flag = RS:FindFirstChild("ItemFXNov12")
	if not flag and game:GetService("RunService"):IsClient() then
		pcall(function() flag = RS:WaitForChild("ItemFXNov12", 3) end)
	end
	if not (flag and flag:IsA("BoolValue") and flag.Value) then return end
	local A = "rbxassetid://"
	local NEW = {
		N12Summon = A .. "139038657877621", N12HornCall = A .. "104431210999579", N12Blower = A .. "98025952823539",
		N12BoomThrow = A .. "86595684746444", N12PlungerShot = A .. "135087474153592", N12SwapZap = A .. "102394671366918",
	}
	local NEW15 = {
		N12Summon = A .. "85707533152967", N12HornCall = A .. "116311364197742", N12Blower = A .. "134187235612489",
		N12BoomThrow = A .. "128636687198766", N12PlungerShot = A .. "73424858880470", N12SwapZap = A .. "89848414455150",
	}
	Defs.Anims.R6 = Defs.Anims.R6 or {}
	Defs.Anims.R15 = Defs.Anims.R15 or {}
	for n, v in pairs(NEW) do Defs.Anims.R6[n] = v end
	for n, v in pairs(NEW15) do Defs.Anims.R15[n] = v end
	Defs.ItemFXNov12 = { new = NEW, new15 = NEW15, swapped = {} }
	local USE = { ["Star Shower"] = "N12Summon", ["Big Gust"] = "N12Summon", ["Snow Globe"] = "N12Summon", ["Shuffle"] = "N12Summon",
		["Whale Call"] = "N12HornCall", ["Leaf Blower"] = "N12Blower", ["Boomerang"] = "N12BoomThrow",
		["Grapple Plunger"] = "N12PlungerShot", ["Swap"] = "N12SwapZap" }
	for id, d in pairs(Defs.Items or {}) do
		local nm = d.tool and USE[d.tool]
		if nm and type(d.anims) == "table" then
			local a = table.clone(d.anims)
			Defs.ItemFXNov12.swapped[id] = type(a.swing) == "table" and a.swing[1] or a.swing
			a.swing = { nm }
			d.anims = a
		end
	end
end
````

## s0046-part-1

Path: `ReplicatedStorage/ItemSystem/ExtraDefs_ZZZOpt123Nov12.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `948176fc82f2eb732eac885b15763a955ef898c65e6334ee06bef28e8c0fc066`.

````lua
-- Last-of-ExtraDefs, scoped to the three-item switch. Banana first; other two still use existing paths.
return function(Defs)
 local RS = game:GetService("ReplicatedStorage")
 local f = RS:FindFirstChild("Options123Nov12")
 if not (f and f:IsA("BoolValue") and f.Value) then return end
 local d = Defs.Items.BananaPeel
 if not d then return end
 Defs.Anims.R6.N12BananaUse = "rbxassetid://108651319827974"
 -- Keep existing R15 bot animation; this upload is specifically the requested R6 use clip.
 Defs.Anims.R15.N12BananaUse = Defs.Anims.R15[d.anims.use]
 d.anims = table.clone(d.anims)
 d.anims.use = "N12BananaUse"
 d.anims.fire = "N12BananaUse"
 d.desc = "Throw or place two peels. Anyone who steps on one slips, spins, and slides in their movement direction."
 local b = Defs.Items.BubbleWand
 if b then
  Defs.Anims.R6.N12BubbleUse = "rbxassetid://133827717890286"
  Defs.Anims.R15.N12BubbleUse = Defs.Anims.R15[b.anims.swing[1]]
  b.anims = table.clone(b.anims) b.anims.swing = {"N12BubbleUse"}
  b.lab = table.clone(b.lab)
  b.lab.trapTime = 2 b.lab.rise = 10 b.lab.riseTime = .7 b.lab.drift = 11 b.lab.escape = 1.5
  b.desc = "Cast a bubble. The first enemy it touches floats up and away for 2 seconds, then pops."
 end
 local t = Defs.Items.Trampoline
 if t then
  Defs.Anims.R6.N12TrampolineUse = "rbxassetid://81934947179528"
  Defs.Anims.R15.N12TrampolineUse = Defs.Anims.R15[t.anims.swing[1]]
  t.anims = table.clone(t.anims) t.anims.swing = {"N12TrampolineUse"}
  t.lab = table.clone(t.lab) t.lab.life = 8
  t.bot = table.clone(t.bot) t.bot.use = "melee" t.bot.range = 12
  t.desc = "Place a trampoline. Anyone bounces high, enemies fly outward. Pops after 3 bounces or 8 seconds."
 end
end
````

## s0047-part-1

Path: `ReplicatedStorage/ItemSystem/HookshotFX.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `60e0f4131bb529c30380e5ddb63622a7f75f0621bf36b98bcaec48608ec44fc7`.

````lua
-- HookshotFX (Tab, v285): the Hookshot's client-side look + feel. Look only: the server (ItemHandler) decides every hit,
-- pull, yank, range and cooldown; nothing here changes a number or a hit. Used by ProjectileFX (the flying claw + its
-- cable) and ItemClient (grapple / hook events). Everything is pcall-safe: if this module is missing or errors, the old
-- v284 visuals still run.
--  * claw: Assets.GrappleClaw is the rev3 claw (invisible root at the old size + welded brass/iron/chrome parts)
--  * cable: a dark braided steel core with a brass sheen (was one flat grey line, then a brown one once it bit)
--  * launch: muzzle flash + brass sparks + smoke at the gun tip, a small camera kick for the shooter, a cable whip
--  * bite: the claw stays planted where it bit (prongs in), sparks + clank; on a miss it reels back to the gun
--    (it used to vanish in mid-air and the gun stayed clawless for half a second)
--  * reel: the cable hums taut (vibrates, sheen pulses), spool sparks at the gun, then the claw snaps home
--  * the glass claw core on the gun hides while the claw is out (it used to float on its own at the muzzle)
--  * aim hint (client only, while held, not while drawing): a small brass bite marker on the spot the claw can reach;
--    no marker = out of reach. No screen crosshair (the owner, v194).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")

local HF = {}
HF.ID = "Hookshot"
HF.VERSION = 285
HF.AIM_HINT = true
HF.COL = {
	brass = Color3.fromRGB(230, 161, 36),
	brassHot = Color3.fromRGB(255, 214, 120),
	steel = Color3.fromRGB(184, 194, 206),
	cable = Color3.fromRGB(46, 48, 54),
	spark = Color3.fromRGB(255, 236, 190),
	smoke = Color3.fromRGB(205, 200, 190),
}
HF.ROPE_W, HF.SHEEN_W = 0.13, 0.04
HF.CLAIM_T = 0.22   -- how long a claw that bit the world waits for the server's grapple before it reels back
HF.RETRACT_T = 0.28 -- reel-back time on a miss / a refused bite
HF.HOOK_T = 0.32    -- how long the claw rides a yanked player
HF.KICK_DEG = 1.8   -- shooter camera kick
HF.BITE_DEPTH = 0.32 -- prong tips sink this far past the bite point (pivot is the claw's middle)
HF.stats = { spawns = 0, bites = 0, retracts = 0, grapples = 0, hooks = 0, coreHides = 0 }

local env = {} -- ItemClient's own helpers (sound, burst, shake), bound at start
function HF.bind(t) for k, v in pairs(t or {}) do env[k] = v end end
local function snd(name, at, vol) if env.sound then pcall(env.sound, name, at, vol) end end
local function burst(...) if env.burst then pcall(env.burst, ...) end end

local Defs
local function defs()
	if Defs then return Defs end
	local ok, m = pcall(function() return require(script.Parent:FindFirstChild("ItemDefs")) end)
	if ok then Defs = m end
	return Defs
end
local function folder()
	local f = Workspace:FindFirstChild("SOPItemFX")
	if not f then f = Instance.new("Folder") f.Name = "SOPItemFX" f.Parent = Workspace end
	return f
end
local function toolOf(char) return char and char:FindFirstChildOfClass("Tool") end
local function tipOf(char)
	local tool = toolOf(char)
	local tip = tool and tool:FindFirstChild("RodTip", true)
	if tip and tip:IsA("Attachment") then return tip end
	return nil
end
local function mainOf(m) return m and (m:IsA("BasePart") and m or m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)) end
local function pivotOf(m) if m:IsA("BasePart") then return m.CFrame end return m:GetPivot() end
local function setPivot(m, cf) if m:IsA("BasePart") then m.CFrame = cf else m:PivotTo(cf) end end
HF.tipOf, HF.toolOf = tipOf, toolOf

-- ===== the cable =====
function HF.styleRope(beam)
	if not (beam and beam:IsA("Beam")) then return nil end
	beam.Width0, beam.Width1 = HF.ROPE_W, HF.ROPE_W
	beam.Color = ColorSequence.new(HF.COL.cable)
	beam.LightEmission = 0
	beam.LightInfluence = 1
	beam.Transparency = NumberSequence.new(0)
	beam.Segments = 16
	beam.FaceCamera = true
	beam:SetAttribute("HookRope", HF.VERSION)
	local sheen = beam.Parent and beam.Parent:FindFirstChild("HookSheen")
	if not sheen then
		sheen = Instance.new("Beam")
		sheen.Name = "HookSheen"
		sheen.Parent = beam.Parent
	end
	sheen.Attachment0, sheen.Attachment1 = beam.Attachment0, beam.Attachment1
	sheen.Width0, sheen.Width1 = HF.SHEEN_W, HF.SHEEN_W
	sheen.Color = ColorSequence.new(HF.COL.brass, HF.COL.brassHot)
	sheen.LightEmission = 0.35
	sheen.LightInfluence = 0.6
	sheen.Transparency = NumberSequence.new(0.15)
	sheen.Segments = 16
	sheen.FaceCamera = true
	sheen.ZOffset = 0.02
	return sheen
end
local function newRope(a0, a1, parent)
	local b = Instance.new("Beam")
	b.Name = "HookRope"
	b.Attachment0, b.Attachment1 = a0, a1
	b.Parent = parent
	HF.styleRope(b)
	return b
end
HF.newRope = newRope

-- per-frame work: cable whips / tension, claws reeling home, claws riding a yanked player
local ropes = {}   -- [beam] = { t0, mode = "whip" | "taut", dur, amp }
local moving = {}  -- [model] = { kind = "retract" | "follow", ... }
local pending = {} -- [char] = { model, t0 } claw that bit the world, waiting for the grapple
HF._ropes, HF._moving, HF._pending = ropes, moving, pending

local function ropeMode(beam, mode, dur, amp)
	if beam then ropes[beam] = { t0 = os.clock(), mode = mode, dur = dur or 0.2, amp = amp or 1 } end
end
local function ropeOf(m)
	local main = mainOf(m)
	return main and (main:FindFirstChild("FishingLine") or main:FindFirstChild("HookRope"))
end
HF.ropeOf = ropeOf

local function retract(m, tip, t)
	if not (m and m.Parent) then return end
	HF.stats.retracts += 1
	moving[m] = { kind = "retract", from = pivotOf(m), tip = tip, t0 = os.clock(), dur = t or HF.RETRACT_T }
	ropeMode(ropeOf(m), "whip", t or HF.RETRACT_T, 0.5)
	snd("Reel", tip and tip.Parent or pivotOf(m).Position, 0.55)
end
HF.retract = retract

-- ===== the gun's glass claw core hides while the claw is out (the server hides the claw base + prongs only) =====
local watchedCore = setmetatable({}, { __mode = "k" }) -- SOAK (Nov 10): weak keys, old hookshot tools are not kept in memory after the round
local function hideCore(tool)
	local d = defs()
	local def = d and d.Items[HF.ID]
	if not (tool and def and def.hidePart) then return end
	local base = tool:FindFirstChild(def.hidePart, true)
	local cores = {}
	for _, p in ipairs(tool:GetDescendants()) do
		if p:IsA("BasePart") and string.find(p.Name, "_clawcore", 1, true) then table.insert(cores, p) end
	end
	if #cores == 0 then return end
	HF.stats.coreHides += 1
	local function show(on)
		for _, c in ipairs(cores) do
			c.LocalTransparencyModifier = on and 0 or 1
			for _, e in ipairs(c:GetChildren()) do
				if e:IsA("ParticleEmitter") then
					if e:GetAttribute("HookWasOn") == nil then e:SetAttribute("HookWasOn", e.Enabled) end
					e.Enabled = on and (e:GetAttribute("HookWasOn") == true) or false
				end
			end
		end
	end
	show(false)
	if base and not watchedCore[tool] then
		watchedCore[tool] = true
		base:GetPropertyChangedSignal("Transparency"):Connect(function() if base.Transparency < 1 then show(true) end end)
	end
	task.delay(1.6, function() if not base or base.Transparency < 1 then show(true) end end) -- safety: a refused shot never hid the claw base
end
HF.hideCore = hideCore

-- ===== launch =====
local kick = { t0 = 0, mag = 0 }
local function camKick(mag) kick.t0 = os.clock() kick.mag = mag end
function HF.onSpawn(m, shooter, proj)
	HF.stats.spawns += 1
	local rope = ropeOf(m)
	if rope then HF.styleRope(rope) ropeMode(rope, "whip", 0.2, 1) end
	local tip = tipOf(shooter)
	if tip then
		local p = tip.WorldPosition
		burst(p, HF.COL.spark, 8, 16, 0.22)
		burst(p, HF.COL.smoke, 5, 4, 0.5, "rbxasset://textures/particles/smoke_main.dds")
		local a = Instance.new("Attachment") a.Parent = tip.Parent a.WorldPosition = p
		local l = Instance.new("PointLight") l.Color = HF.COL.brassHot l.Range = 9 l.Brightness = 3 l.Shadows = false l.Parent = a
		Debris:AddItem(a, 0.07)
		hideCore(toolOf(shooter))
	end
	local lp = Players.LocalPlayer
	if lp and shooter and shooter == lp.Character then camKick(HF.KICK_DEG) end
	return true
end

-- ===== the claw stops: bite / hook / miss =====
function HF.onFinish(m, pos, how, shooter, what)
	if not (m and m.Parent) or typeof(pos) ~= "Vector3" then return false end
	if how == "reflect" then return false end
	local tip = tipOf(shooter)
	local cf = pivotOf(m)
	local fwd = cf.LookVector
	if how == "world" then
		HF.stats.bites += 1
		setPivot(m, CFrame.lookAt(pos - fwd * (0.46 - HF.BITE_DEPTH), pos - fwd * (0.46 - HF.BITE_DEPTH) + fwd))
		burst(pos, HF.COL.spark, 12, 22, 0.2)
		burst(pos, HF.COL.smoke, 4, 3, 0.45, "rbxasset://textures/particles/smoke_main.dds")
		snd("Pan", pos, 0.55)
		local rope = ropeOf(m)
		if rope then ropes[rope] = nil rope.CurveSize0 = 0 rope.CurveSize1 = 0 end
		local key = shooter or m
		pending[key] = { model = m, t0 = os.clock() }
		task.delay(HF.CLAIM_T, function()
			local pd = pending[key]
			if pd and pd.model == m then pending[key] = nil retract(m, tip) end
		end)
		return true
	elseif how == "char" then
		HF.stats.bites += 1
		local r = typeof(what) == "Instance" and what:FindFirstChild("HumanoidRootPart")
		burst(pos, HF.COL.spark, 10, 18, 0.2)
		snd("Pan", pos, 0.45)
		if r then
			moving[m] = { kind = "follow", part = r, off = r.CFrame:ToObjectSpace(CFrame.lookAt(pos - fwd * 0.1, pos - fwd * 0.1 + fwd)), t0 = os.clock(), dur = HF.HOOK_T, tip = tip }
			ropeMode(ropeOf(m), "taut", HF.HOOK_T, 1)
		else
			retract(m, tip)
		end
		return true
	elseif how == "expire" or how == "water" or how == "block" or how == "pan" or how == "catch" then
		if how == "block" or how == "pan" then burst(pos, HF.COL.spark, 10, 20, 0.2) end
		setPivot(m, CFrame.lookAt(pos, pos + fwd))
		retract(m, tip)
		return true
	end
	return false
end

-- ===== the server's grapple: you get reeled to where the claw bit =====
function HF.onGrapple(char, dest, bite, dur)
	if typeof(bite) ~= "Vector3" then return false end
	HF.stats.grapples += 1
	dur = tonumber(dur) or 1
	local tip = tipOf(char)
	local pd = pending[char]
	local m = pd and pd.model
	pending[char] = nil
	if not (m and m.Parent) then
		-- nobody saw this claw fly (joined late, or the shot came from far away): plant a fresh one
		local d = defs()
		local assets = script.Parent:FindFirstChild("Assets")
		local tpl = assets and assets:FindFirstChild("GrappleClaw")
		if not tpl then return false end
		m = tpl:Clone()
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") then p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false end
		end
		local from = tip and tip.WorldPosition or (bite + Vector3.new(0, 0, 1))
		local dir = (bite - from).Magnitude > 0.5 and (bite - from).Unit or Vector3.new(0, 0, -1)
		local at = bite - dir * (0.46 - HF.BITE_DEPTH)
		setPivot(m, CFrame.lookAt(at, at + dir))
		m.Parent = folder()
		local main = mainOf(m)
		if tip and main then
			local eye = Instance.new("Attachment") eye.Name = "LineEye"
			eye.Position = main.CFrame:PointToObjectSpace(pivotOf(m):PointToWorldSpace(Vector3.new(0, 0, 0.37)))
			eye.Parent = main
			newRope(tip, eye, main)
		end
		burst(bite, HF.COL.spark, 12, 22, 0.2)
		snd("Pan", bite, 0.55)
	end
	moving[m] = nil
	ropeMode(ropeOf(m), "taut", dur, 1)
	if tip then
		local pe = Instance.new("ParticleEmitter")
		pe.Name = "HookSpoolSparks"
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Rate = 45
		pe.Lifetime = NumberRange.new(0.12, 0.25)
		pe.Speed = NumberRange.new(4, 9)
		pe.SpreadAngle = Vector2.new(35, 35)
		pe.LightEmission = 1
		pe.Color = ColorSequence.new(HF.COL.brassHot, HF.COL.brass)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.18), NumberSequenceKeypoint.new(1, 0) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
		pe.Parent = tip
		Debris:AddItem(pe, dur)
	end
	snd("Reel", char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")) or bite, 0.9)
	local lp = Players.LocalPlayer
	if lp and char == lp.Character and env.shake then pcall(env.shake, 0.5, math.min(dur, 0.6)) end
	task.delay(dur, function()
		if m.Parent then retract(m, tipOf(char), 0.16) end
	end)
	return true
end

-- ===== the server's yank: the claw caught a player =====
function HF.onHook(shooter, model)
	HF.stats.hooks += 1
	local r = model and model:FindFirstChild("HumanoidRootPart")
	for m, mv in pairs(moving) do
		if mv.kind == "follow" and mv.part == r then
			mv.t0 = os.clock() -- ride them for the whole yank
			return true
		end
	end
	local tip = tipOf(shooter)
	if not (tip and r) then return false end
	local a1 = Instance.new("Attachment") a1.Parent = r
	local b = newRope(tip, a1, r)
	ropeMode(b, "taut", HF.HOOK_T, 1)
	Debris:AddItem(a1, HF.HOOK_T) Debris:AddItem(b, HF.HOOK_T)
	local sh = r:FindFirstChild("HookSheen") if sh then Debris:AddItem(sh, HF.HOOK_T) end
	return true
end

-- ===== aim hint =====
local marker
local function ensureMarker()
	if marker and marker:FindFirstChild("Ring") then return marker end
	marker = Instance.new("Model")
	marker.Name = "SOPHookAim"
	local ring = Instance.new("Part")
	ring.Name = "Ring"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.05, 1.1, 1.1)
	ring.Material = Enum.Material.Neon
	ring.Color = HF.COL.brass
	ring.Transparency = 0.35
	local dot = Instance.new("Part")
	dot.Name = "Dot"
	dot.Shape = Enum.PartType.Cylinder
	dot.Size = Vector3.new(0.07, 0.3, 0.3)
	dot.Material = Enum.Material.Neon
	dot.Color = HF.COL.brassHot
	dot.Transparency = 0.1
	for _, p in ipairs({ ring, dot }) do
		p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
		p.Parent = marker
	end
	marker.PrimaryPart = ring
	marker.Parent = Workspace.CurrentCamera
	return marker
end
local function hideMarker() if marker and marker.Parent then marker.Parent = nil end end
HF.hideMarker = hideMarker
function HF.reach()
	local d = defs()
	local p = d and d.Items[HF.ID] and d.Items[HF.ID].proj
	if not p then return 0 end
	return (p.speedMax or 150) * (p.life or 0.72)
end
local aimArc
local function drawing()
	if not (aimArc and aimArc.Parent) then aimArc = Workspace.Terrain:FindFirstChild("SOPAimArc") end
	return aimArc ~= nil and aimArc.Enabled
end
function HF.aimStep()
	if not HF.AIM_HINT then hideMarker() return end
	local lp = Players.LocalPlayer
	local char = lp and lp.Character
	local tool = toolOf(char)
	if not (tool and tool:GetAttribute("ItemId") == HF.ID and not tool:GetAttribute("UsedUp")) or drawing() then hideMarker() return end
	local tip = tool:FindFirstChild("RodTip", true)
	local cam = Workspace.CurrentCamera
	if not (tip and tip:IsA("Attachment") and cam) then hideMarker() return end
	local okAC, AC = pcall(function() return require(script.Parent:FindFirstChild("AimController")) end)
	local sx, sy
	if okAC and AC and AC.screenPoint then sx, sy = AC.screenPoint() else sx, sy = cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2 end
	local ray = cam:ViewportPointToRay(sx, sy)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char, cam, folder() }
	params.IgnoreWater = true
	local res = Workspace:Raycast(ray.Origin, ray.Direction.Unit * 1000, params)
	if not res then hideMarker() return end
	local from = tip.WorldPosition
	local to = res.Position
	local reach = HF.reach()
	if (to - from).Magnitude > reach then hideMarker() return end
	local block = Workspace:Raycast(from, to - from, params) -- the claw flies from the gun: it bites the first thing in the way
	local hitPos, n, inst = to, res.Normal, res.Instance
	if block and (block.Position - to).Magnitude > 0.5 then hitPos, n, inst = block.Position, block.Normal, block.Instance end
	local mk = ensureMarker()
	local isFighter = inst and inst:FindFirstAncestorOfClass("Model") and inst:FindFirstAncestorOfClass("Model"):FindFirstChildOfClass("Humanoid") ~= nil
	local col = isFighter and HF.COL.steel or HF.COL.brass
	local ring, dot = mk:FindFirstChild("Ring"), mk:FindFirstChild("Dot")
	if not (ring and dot) then hideMarker() return end
	if mk.Parent ~= cam then mk.Parent = cam end
	ring.Color = col
	local cf = CFrame.lookAt(hitPos + n * 0.06, hitPos + n * 1.06) * CFrame.Angles(0, math.rad(90), 0)
	ring.CFrame = cf
	dot.CFrame = cf
	local pulse = 1 + 0.08 * math.sin(os.clock() * 6)
	ring.Size = Vector3.new(0.05, 1.1 * pulse, 1.1 * pulse)
	return hitPos
end

-- ===== per frame =====
local function ease(x) return 1 - (1 - x) * (1 - x) end
function HF.step()
	local now = os.clock()
	for beam, r in pairs(ropes) do
		if not beam.Parent then ropes[beam] = nil
		else
			local t = now - r.t0
			local sheen = beam.Parent:FindFirstChild("HookSheen")
			if r.mode == "whip" then
				local k = math.max(0, 1 - t / r.dur)
				local c = 1.4 * r.amp * k * k
				beam.CurveSize0, beam.CurveSize1 = c * math.sin(t * 40), -c * 0.6
				if sheen then sheen.CurveSize0, sheen.CurveSize1 = beam.CurveSize0, beam.CurveSize1 end
				if t >= r.dur then beam.CurveSize0, beam.CurveSize1 = 0, 0 if sheen then sheen.CurveSize0, sheen.CurveSize1 = 0, 0 end ropes[beam] = nil end
			elseif r.mode == "taut" then
				local a = 0.12 * r.amp
				beam.CurveSize0, beam.CurveSize1 = a * math.sin(t * 62), -a * math.sin(t * 62 + 1.3)
				beam.Width0 = HF.ROPE_W * 0.85 beam.Width1 = HF.ROPE_W * 0.85
				if sheen then
					sheen.CurveSize0, sheen.CurveSize1 = beam.CurveSize0, beam.CurveSize1
					local w = HF.SHEEN_W * (1.1 + 0.5 * math.abs(math.sin(t * 18)))
					sheen.Width0, sheen.Width1 = w, w
				end
				if t >= r.dur then ropes[beam] = nil end
			end
		end
	end
	for m, mv in pairs(moving) do
		if not m.Parent then moving[m] = nil
		elseif mv.kind == "retract" then
			local k = math.clamp((now - mv.t0) / mv.dur, 0, 1)
			local tipPos = (mv.tip and mv.tip.Parent) and mv.tip.WorldPosition or mv.from.Position
			local p = mv.from.Position:Lerp(tipPos, ease(k))
			local away = p - tipPos
			local look = away.Magnitude > 0.2 and CFrame.lookAt(p, p + away.Unit) or mv.from.Rotation + p
			setPivot(m, look)
			if k >= 1 then
				moving[m] = nil
				if mv.tip and mv.tip.Parent then burst(tipPos, HF.COL.spark, 5, 8, 0.16) snd("Pan", mv.tip.Parent, 0.3) end
				m:Destroy()
			end
		elseif mv.kind == "follow" then
			if mv.part.Parent then setPivot(m, mv.part.CFrame * mv.off) end
			if now - mv.t0 >= mv.dur then retract(m, mv.tip, 0.2) end
		end
	end
	-- the shooter's camera kick (applied after the camera script, never accumulates)
	local kt = now - kick.t0
	if kick.mag > 0 and kt < 0.18 then
		local cam = Workspace.CurrentCamera
		local k = 1 - kt / 0.18
		if cam then cam.CFrame = cam.CFrame * CFrame.Angles(math.rad(kick.mag * k * k), 0, 0) end
	end
	pcall(HF.aimStep)
end

local started = false
function HF.start()
	if started then return end
	started = true
	pcall(function()
		RunService:BindToRenderStep("SOPHookshotFX", Enum.RenderPriority.Camera.Value + 2, function() pcall(HF.step) end)
	end)
end
return HF
````

## s0048-part-1

Path: `ReplicatedStorage/ItemSystem/ItemAimInputMode.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `0d32f806e7d8ebcb8a71d1c9f5e615993e6dcf1e486eec37fe307b6cd3b231e4`.

````lua
-- Shared aim input policy. Hardware touch capability is not the currently selected input.
-- Current API: UserInputService.PreferredInput. Fallback is retained for older clients.
local Mode={}
function Mode.primary(uis)
 local ok,p=pcall(function()return uis.PreferredInput end)
 if ok and p then
  local name=p.Name
  if name=="KeyboardAndMouse"then return "mouse"end
  if name=="Gamepad"or name=="MicroGamepad"then return "pad"end
  if name=="Touch"then return "touch"end
 end
 local lastOk,last=pcall(function()return uis:GetLastInputType()end)
 if lastOk and last then
  local name=last.Name
  if name=="Touch"then return "touch"end
  if string.find(name,"Gamepad",1,true)then return "pad"end
  if name=="Keyboard"or name=="MouseMovement"or name=="MouseWheel"or name=="MouseButton1"or name=="MouseButton2"or name=="MouseButton3"then return "mouse"end
 end
 return uis.MouseEnabled and not uis.TouchEnabled and "mouse"or "touch"
end
function Mode.freeMouse(uis)
 return uis.MouseEnabled and uis.MouseBehavior~=Enum.MouseBehavior.LockCenter and Mode.primary(uis)=="mouse"
end
return Mode
````

## s0049-part-1

Path: `ReplicatedStorage/ItemSystem/ItemAimLine.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `71a8b559bad473e316f4a3deb918033ec4489dee1ca2eec56e51f0301db36b49`.

````lua
-- Offline item-feel candidate. Presentation only: consumes the caller's path, never chooses a target or sends a shot.
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Line = { MAX_SEGMENTS = 128, STALE = 0.24 }
-- Reference-based preview only. No item-feel, steering, rules or physics flag is enabled.
function Line.on() return true end
local pool, folder, owner, shown, at = {}, nil, nil, 0, 0
local function finite(p)
 return typeof(p)=="Vector3" and p.X==p.X and p.Y==p.Y and p.Z==p.Z
  and math.abs(p.X)<1e6 and math.abs(p.Y)<1e6 and math.abs(p.Z)<1e6
end
-- Pure geometry. Adjacent segments share exact endpoints, including the final collision point.
function Line.geometry(points)
 local out={}
 if type(points)~="table" or #points<2 then return out end
 for _,p in ipairs(points) do if not finite(p) then return out end end
 -- Current callers have at most121 points. Refuse an unbounded caller instead of shortening its path silently.
 if #points>Line.MAX_SEGMENTS+1 then return out end
 for i=2,#points do
  local a,b=points[i-1],points[i];local length=(b-a).Magnitude
  if length>0.001 then out[#out+1]={a=a,b=b,length=length} end
 end
 return out
end
local function park()
 for i=1,shown do local p=pool[i];if p then p.Transparency=1 end end
 shown=0;owner=nil
end
function Line.hide(key)
 if key==nil or key==owner then park() end
end
local function part(i)
 if not folder or not folder.Parent then
  if folder then folder:Destroy() end
  folder=Instance.new("Folder");folder.Name="SOPItemAimLine";folder.Parent=Workspace.CurrentCamera
  table.clear(pool);shown=0
 end
 if folder.Parent~=Workspace.CurrentCamera then folder.Parent=Workspace.CurrentCamera end
 local p=pool[i]
 if not p then
  p=Instance.new("Part");p.Name="Path"..i;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
  p.Material=Enum.Material.Neon;p.Transparency=1;p.Parent=folder;pool[i]=p
 end
 return p
end
function Line.draw(key,points,color)
 if not Line.on()then Line.hide();return 0 end
 if owner=="Infinity" and key~="Infinity" and os.clock()-at<=Line.STALE then return 0 end
 local segments=Line.geometry(points)
 if #segments==0 or not Workspace.CurrentCamera then Line.hide(key);return 0 end
 local previous=shown
 local cam=Workspace.CurrentCamera
 for i,s in ipairs(segments) do
  local p=part(i)
  local distance=((s.a+s.b)*0.5-cam.CFrame.Position).Magnitude
  local width=math.clamp(distance*0.0012,0.055,0.14)
  p.Size=Vector3.new(width,width,s.length)
  p.CFrame=CFrame.lookAt((s.a+s.b)*0.5,s.b)
  p.Color=Color3.new(1,1,1);p.Transparency=0.08+0.24*(i/#segments)
 end
 for i=#segments+1,previous do if pool[i]then pool[i].Transparency=1 end end
 shown=#segments;owner=key;at=os.clock()
 return shown
end
function Line.destroy()
 if folder then folder:Destroy() end
 folder=nil;table.clear(pool);shown=0;owner=nil
end
RunService.Heartbeat:Connect(function()
 if shown>0 and os.clock()-at>Line.STALE then park() end
end)
local player=Players.LocalPlayer
if player then
 player.CharacterRemoving:Connect(Line.destroy)
 player:GetAttributeChangedSignal("InRound"):Connect(function()if player:GetAttribute("InRound")~=true then Line.hide() end end)
end
return Line
````

## s0050-part-1

Path: `ReplicatedStorage/ItemSystem/ItemAnims.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `df5aaf2d8958ac0061bfc43e1fb10f191aa44d46037cc7cd1c9dfe064ddbac97`.

````lua
-- ItemAnims (Tab, v96): plays the item animations (uploaded R6 + R15 versions, ids in ItemDefs.Anims) on a Humanoid.
-- Client: a player's own Animator replicates to everyone. Tracks are cached per Humanoid.
local Defs = require(script.Parent:WaitForChild("ItemDefs"))
local ItemAnims = {}
local cache = setmetatable({}, { __mode = "k" })
local stoppedAt = setmetatable({}, { __mode = "k" }) -- hum -> { [name] = os.clock() of the last deliberate stop }

local function rigOf(hum) return hum.RigType == Enum.HumanoidRigType.R6 and "R6" or "R15" end

function ItemAnims.track(hum, name)
	if not hum or not name then return nil end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then return nil end
	local c = cache[hum]
	-- task 1bcaddee (Oct 23 2026): a new Animator (a blessing avatar swapped in) starts a fresh set of tracks
	if not c or c.__animator ~= animator then c = { __animator = animator } cache[hum] = c end
	if c[name] ~= nil then return c[name] or nil end
	local idv = Defs.Anims[rigOf(hum)][name]
	if not idv then c[name] = false return nil end
	local a = Instance.new("Animation")
	a.AnimationId = idv
	local ok, tr = pcall(function() return animator:LoadAnimation(a) end)
	if ok and tr then c[name] = tr return tr end
	return nil -- (a failed load is tried again next time, not remembered as "no track")
end

function ItemAnims.play(hum, name, fade, speed, weight)
	local tr = ItemAnims.track(hum, name)
	if tr then tr:Play(fade or 0.12, weight or 1, speed or 1) end
	return tr
end

function ItemAnims.stop(hum, name, fade)
	local c = hum and cache[hum]
	local tr = c and c[name]
	if hum and name then local s = stoppedAt[hum] if not s then s = {} stoppedAt[hum] = s end s[name] = os.clock() end
	if tr then pcall(function() tr:Stop(fade or 0.15) end) end
end

function ItemAnims.stopAll(hum, fade)
	local c = hum and cache[hum]
	if not c then return end
	for k, tr in pairs(c) do if k ~= "__animator" and tr then pcall(function() tr:Stop(fade or 0.15) end) end end
end

-- task 1bcaddee (Oct 23 2026), the item-grip bug: on the blessing avatars (Seraph, Swimmer ...) the hold animation was
-- sometimes not playing while the item was in hand (client log: only the avatar's idle track; the arm hung at the hip and
-- the item poked through the leg). The avatar's own Animate clears every playing track when it starts, which killed the
-- hold that had just been started, and nothing started it again until the next equip. Now, on your own character: while
-- an item is in hand and none of its own actions (charge / fire / use / swing) is playing, its hold is put back within
-- ~0.6 s (on a fresh track). A deliberate stop (a charge, a fan blow) is left alone for 0.8 s.
local RunService = game:GetService("RunService")
if RunService:IsClient() then
	local player = game:GetService("Players").LocalPlayer
	local miss, acc = 0, 0
	local function idNum(s) return s and tonumber(string.match(tostring(s), "%d+")) end
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.2 then return end
		local step = acc acc = 0
		local char = player and player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local tool = char and char:FindFirstChildOfClass("Tool")
		if not hum or not tool or hum.Health <= 0 then miss = 0 return end
		local okId, id = pcall(Defs.idForTool, tool)
		local def = okId and id and Defs.Items[id]
		local idle = def and def.anims and def.anims.idle
		if not idle or tool:GetAttribute("UsedUp") then miss = 0 return end
		local animator = hum:FindFirstChildOfClass("Animator")
		if not animator then return end
		local c = cache[hum]
		local tr = c and c.__animator == animator and c[idle] or nil
		if tr and tr.IsPlaying then miss = 0 return end
		local s = stoppedAt[hum]
		if s and s[idle] and os.clock() - s[idle] < 0.8 then miss = 0 return end
		-- one of the item's own actions playing = the item is busy, leave the arm to it
		local rig = rigOf(hum)
		local busyIds = {}
		for k, v in pairs(def.anims) do
			if k ~= "idle" then
				for _, nm in ipairs(type(v) == "table" and v or { v }) do
					if nm ~= idle then local n = idNum(Defs.Anims[rig] and Defs.Anims[rig][nm]) if n then busyIds[n] = true end end
				end
			end
		end
		for _, t in ipairs(animator:GetPlayingAnimationTracks()) do
			local ok, n = pcall(function() return idNum(t.Animation and t.Animation.AnimationId) end)
			if ok and n and busyIds[n] and t.WeightCurrent > 0.05 then miss = 0 return end
		end
		miss += step
		if miss >= 0.6 then
			miss = 0
			if c and c[idle] then pcall(function() c[idle]:Stop(0) end) c[idle] = nil end -- maybe destroyed: start a fresh one
			ItemAnims.play(hum, idle, 0.2)
		end
	end)
end

return ItemAnims
````

## s0051-part-1

Path: `ReplicatedStorage/ItemSystem/ItemAnims_Roster20.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `fab55f680f593b10b62e7d5904a33b4590197473e30e8b9f1f63d3179b7de8b5`.

````lua
-- ItemAnims_Roster20. Exaggerated procedural poses for the roster.
-- The live place keeps its own ItemAnims. This module uses a different name.
-- Angles are degrees on Motor6D.Transform.
-- R15: RightShoulder, RightElbow, RightWrist, Waist, Root.
-- R6: "Right Shoulder", "Right Elbow", RootJoint. A missing wrist is skipped.
-- A swing winds up, snaps, holds for a hitstop, then overshoots and settles.
-- buildClip / spawnSequence describe a KeyframeSequence the client can register.
local M = {}

M.JOINTS = { "RightShoulder", "RightElbow", "RightWrist", "Waist", "RootJoint" }

M.ALIASES = {
	RightShoulder = { "RightShoulder", "Right Shoulder" },
	RightElbow = { "RightElbow", "Right Elbow" },
	RightWrist = { "RightWrist", "Right Wrist" },
	Waist = { "Waist" },
	RootJoint = { "Root", "RootJoint" },
}

local function pose(shoulder, elbow, wrist, waist, root)
	return {
		RightShoulder = shoulder,
		RightElbow = elbow,
		RightWrist = wrist,
		Waist = waist,
		RootJoint = root or { 0, 0, 0 },
	}
end

-- POLISH v1162: equip is the held idle and is now sign-correct. Positive shoulder X lifts the arm forward and positive elbow X bends it
-- up (the old idle used negative values, which swung the arm back and hyper-extended the elbow). Ready = (62, 52), aim = (86, 14),
-- carry = (42, 78); no shoulder twist, waist or root, so ItemModels grips are solved against exactly these angles.
-- equip is the held idle. windup anticipates. snap is the hit. follow overshoots.
M.STYLES = {
	heavy = {
		equip = pose({ 42, 0, 0 }, { 78, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }),
		windup = pose({ -168, 42, 18 }, { -18, 0, 0 }, { -36, 0, 0 }, { -28, -36, 0 }, { -34, 0, 0 }),
		snap = pose({ 72, -42, 58 }, { 18, 0, 0 }, { 42, 0, 0 }, { 36, 50, 0 }, { 44, 0, 0 }),
		follow = pose({ 96, -8, 22 }, { -48, 0, 0 }, { 8, 0, 0 }, { 12, 16, 0 }, { 16, 0, 0 }),
	},
	melee = {
		equip = pose({ 62, 0, 0 }, { 52, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }),
		windup = pose({ -130, 30, 12 }, { -24, 0, 0 }, { -18, 0, 0 }, { -16, -22, 0 }, { -22, 0, 0 }),
		snap = pose({ 36, -22, 40 }, { -8, 0, 0 }, { 24, 0, 0 }, { 22, 32, 0 }, { 28, 0, 0 }),
		follow = pose({ 18, 0, 16 }, { -36, 0, 0 }, { 0, 0, 0 }, { 8, 8, 0 }, { 8, 0, 0 }),
	},
	pistol = {
		equip = pose({ 86, 0, 0 }, { 14, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }),
		windup = pose({ 102, -6, -2 }, { -4, 0, 0 }, { 14, 0, 0 }, { 0, 16, 0 }, { -6, 0, 0 }),
		snap = pose({ 18, -58, -42 }, { -72, 0, 0 }, { -28, 0, 0 }, { -18, 46, 0 }, { -16, 0, 0 }),
		follow = pose({ 64, -20, -10 }, { -32, 0, 0 }, { 0, 0, 6 }, { 0, 22, 0 }, { 2, 0, 0 }),
	},
	staff = {
		equip = pose({ 62, 0, 0 }, { 52, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }),
		windup = pose({ -142, 22, 8 }, { -16, 0, 0 }, { -14, 0, 0 }, { -18, -16, 0 }, { -24, 0, 0 }),
		snap = pose({ -18, -18, 36 }, { -6, 0, 0 }, { 20, 0, 0 }, { 22, 28, 0 }, { 30, 0, 0 }),
		follow = pose({ -48, 6, 14 }, { -36, 0, 0 }, { 0, 0, 0 }, { 6, 8, 0 }, { 8, 0, 0 }),
	},
	throw = {
		equip = pose({ 42, 0, 0 }, { 78, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }),
		windup = pose({ -142, 72, -22 }, { -108, 0, 0 }, { -24, 0, 0 }, { -16, -42, 0 }, { -20, 0, 0 }),
		snap = pose({ 64, -46, 32 }, { -6, 0, 0 }, { 28, 0, 0 }, { 26, 48, 0 }, { 24, 0, 0 }),
		follow = pose({ 28, -8, 12 }, { -28, 0, 0 }, { 0, 0, 0 }, { 8, 12, 0 }, { 6, 0, 0 }),
	},
	palm = {
		equip = pose({ 42, 0, 0 }, { 78, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }),
		windup = pose({ -58, 18, 40 }, { -78, 0, 0 }, { 10, 0, 0 }, { 0, -8, 0 }, { -8, 0, 0 }),
		snap = pose({ -96, 36, 64 }, { -118, 0, 0 }, { 28, 0, 0 }, { 8, 14, 0 }, { 12, 0, 0 }),
		follow = pose({ -64, 22, 46 }, { -84, 0, 0 }, { 12, 0, 0 }, { 0, 6, 0 }, { 2, 0, 0 }),
	},
	drink = {
		equip = pose({ 42, 0, 0 }, { 78, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }),
		windup = pose({ -118, 12, 24 }, { -128, 0, 0 }, { 30, 0, 0 }, { -8, 0, 0 }, { -22, 0, 0 }),
		snap = pose({ -148, 8, 18 }, { -142, 0, 0 }, { 40, 0, 0 }, { -12, 0, 0 }, { -38, 0, 0 }),
		follow = pose({ -54, 14, 32 }, { -70, 0, 0 }, { 0, 0, 0 }, { 2, 4, 0 }, { -6, 0, 0 }),
	},
	fan = {
		equip = pose({ 62, 0, 0 }, { 52, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }),
		windup = pose({ -8, 70, 4 }, { -16, 0, 0 }, { 10, 0, 0 }, { 0, 12, 0 }, { -8, 0, 0 }),
		snap = pose({ 8, 12, 24 }, { -4, 0, 0 }, { 16, 0, 0 }, { 10, 36, 0 }, { 14, 0, 0 }),
		follow = pose({ -14, 40, 10 }, { -26, 0, 0 }, { 0, 0, 0 }, { 0, 18, 0 }, { 4, 0, 0 }),
	},
	stomp = {
		equip = pose({ 12, 0, 10 }, { -16, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }, { 4, 0, 0 }),
		windup = pose({ -48, 0, 62 }, { -28, 0, 0 }, { 0, 0, 0 }, { -8, 0, 0 }, { -36, 0, 0 }),
		snap = pose({ 28, 0, 70 }, { -6, 0, 0 }, { 0, 0, 0 }, { 12, 0, 0 }, { 40, 0, 0 }),
		follow = pose({ 6, 0, 16 }, { -18, 0, 0 }, { 0, 0, 0 }, { 4, 0, 0 }, { 8, 0, 0 }),
	},
	self = {
		equip = pose({ -28, 0, 82 }, { -22, 0, 0 }, { 0, 0, 0 }, { -6, 0, 0 }, { -6, 0, 0 }),
		windup = pose({ -58, 0, 96 }, { -12, 0, 0 }, { 0, 0, 0 }, { -14, 0, 0 }, { -16, 0, 0 }),
		snap = pose({ -8, 0, 54 }, { -6, 0, 0 }, { 0, 0, 0 }, { 12, 0, 0 }, { 18, 0, 0 }),
		follow = pose({ -18, 0, 72 }, { -16, 0, 0 }, { 0, 0, 0 }, { -4, 0, 0 }, { -2, 0, 0 }),
	},
}

M.SLUG_STYLE = {
	bonk_hammer = "heavy",
	boom_blaster = "throw",
	punch_glove_gun = "pistol",
	thunder_staff = "staff",
	stomp_boots = "stomp",
	rocket_dash = "pistol",
	grapple_hook = "throw",
	bounce_pad = "throw",
	blink_crystal = "palm",
	banana_peel = "throw",
	snap_trap = "throw",
	spring_mine = "throw",
	fake_item_box = "throw",
	giant_potion = "drink",
	bubble_shield = "self",
	speed_soda = "drink",
	angel_wings = "self",
	ice_wall = "throw",
	meteor_strike = "staff",
	tornado_fan = "fan",
}

M.ACTION_STYLE = {
	bonk = "heavy",
	melee = "heavy",
	boomThrow = "throw",
	boomBlast = "throw",
	glove = "pistol",
	thunderTell = "staff",
	thunderHit = "staff",
	stompHop = "stomp",
	stompSlam = "stomp",
	rocket = "pistol",
	dash = "pistol",
	grapple = "throw",
	pad = "throw",
	padPop = "throw",
	blink = "palm",
	banana = "throw",
	bananaSlip = "throw",
	snap = "throw",
	spring = "throw",
	springPop = "throw",
	fake = "throw",
	fakeBoom = "throw",
	giant = "drink",
	bubble = "self",
	speed = "drink",
	wings = "self",
	wingsSave = "self",
	wall = "throw",
	meteorTell = "staff",
	meteorHit = "staff",
	fan = "fan",
}

-- Windup, snap, hitstop hold, then an overshoot follow-through.
M.SEQUENCE = {
	{ phase = "windup", dur = 0.16, ease = "QuintIn" },
	{ phase = "snap", dur = 0.05, ease = "BackOut" },
	{ phase = "hold", dur = 0.06, ease = "Linear" },
	{ phase = "follow", dur = 0.26, ease = "BackOut" },
}

function M.styleOf(slug)
	return M.SLUG_STYLE[slug] or "melee"
end

function M.styleForAction(action)
	if M.STYLES[action] then
		return action
	end
	return M.ACTION_STYLE[action]
end

function M.angles(style, phase)
	local sheet = M.STYLES[style] or M.STYLES.melee
	if phase == "hold" then
		return sheet.snap or sheet.equip
	end
	return sheet[phase] or sheet.equip
end

function M.ease(name, t)
	if t <= 0 then return 0 end
	if t >= 1 then return 1 end
	if name == "Linear" then
		return t
	end
	if name == "QuintIn" then
		return t * t * t * t * t
	end
	if name == "QuintOut" then
		local u = 1 - t
		return 1 - u * u * u * u * u
	end
	if name == "BackOut" then
		local c = 2.4
		local u = t - 1
		return 1 + (c + 1) * u * u * u + c * u * u
	end
	return t
end

function M.blend(a, b, t)
	return {
		a[1] + (b[1] - a[1]) * t,
		a[2] + (b[2] - a[2]) * t,
		a[3] + (b[3] - a[3]) * t,
	}
end

function M.sway(style, time)
	local base = M.angles(style, "equip")
	local out = {}
	local s = math.sin(time * 2.2) * 6
	for joint, ang in pairs(base) do
		local x = ang[1]
		if joint == "RightShoulder" then
			x += s
		end
		out[joint] = { x, ang[2], ang[3] }
	end
	return out
end

-- Pose list a KeyframeSequence is built from. Times are seconds from the swing start.
function M.buildClip(style)
	local frames = {}
	local t = 0
	frames[#frames + 1] = { time = 0, pose = M.angles(style, "equip") }
	for _, step in ipairs(M.SEQUENCE) do
		t += step.dur
		frames[#frames + 1] = { time = t, pose = M.angles(style, step.phase) }
	end
	return frames
end

-- Builds a KeyframeSequence. RegisterKeyframeSequence is called by the client when the service exists.
function M.spawnSequence(style)
	local ks = Instance.new("KeyframeSequence")
	ks.Name = "R20_" .. tostring(style)
	ks.Loop = false
	pcall(function()
		ks.Priority = Enum.AnimationPriority.Action
	end)
	for _, frame in ipairs(M.buildClip(style)) do
		local kf = Instance.new("Keyframe")
		kf.Time = frame.time
		local rootPose = Instance.new("Pose")
		rootPose.Name = "HumanoidRootPart"
		rootPose.Parent = kf
		for _, joint in ipairs(M.JOINTS) do
			local ang = frame.pose[joint]
			if ang then
				local node = Instance.new("Pose")
				node.Name = joint
				node.CFrame = CFrame.Angles(math.rad(ang[1]), math.rad(ang[2]), math.rad(ang[3]))
				node.Parent = rootPose
			end
		end
		kf.Parent = ks
	end
	return ks
end

return M
````

## s0052-part-1

Path: `ReplicatedStorage/ItemSystem/ItemAssets.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `133df71b39dd004484a33a76bf28226cebb146d2a250eea4b0e19e5d8443a550`.

````lua
-- ItemAssets. One lookup for every roster tool's mesh.
-- meshId / MeshId and textureId / TextureId stay empty until an uploaded AI mesh is pasted in.
-- ModelAssetId is the Open Cloud Model id from art/ai/asset_ids.lua. 0 keeps the procedural parts.
-- An empty id means the game builds the procedural parts below (Neon accent, chunky colors).
-- The FBX is Z-up, 1 unit tall, centred on the ground, with -Y forward.
-- No outline hull and no black Highlight. The FBX is smooth bevels plus one emissive accent.
local M = {}

M.WHY_OUTLINE = "No outline. The FBX uses smooth bevels, weighted normals, a dark or metal base, and one emissive accent. While meshId is empty, the tool uses the procedural parts below."

local function P(shape, name, pos, size, color, material)
	return {
		shape = shape, name = name, pos = pos, rot = { 0, 0, 0 }, size = size,
		color = color, material = material or "SmoothPlastic",
	}
end

local function asset(meshSize, grip, parts, accent)
	return {
		meshId = "",
		textureId = "",
		MeshId = "",
		TextureId = "",
		meshSize = meshSize,
		grip = grip,
		parts = parts,
		accent = accent,
	}
end

-- Each tool's grip CFrame is assigned below from ItemModels (pos, rot, hold).
-- No OrbitRing on the tool. Held items do not get an idle neon ring.
M.BY_TOOL = {
	["Bonk Hammer"] = asset({ 1.4, 3.2, 1.2 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Cylinder", "Grip", { 0, 0.7, 0 }, { 0.28, 1.4, 0.28 }, { 92, 58, 36 }, "Wood"),
		P("Cylinder", "Wrap", { 0, 0.45, 0 }, { 0.34, 0.28, 0.34 }, { 48, 36, 32 }),
		P("Block", "Head", { 0, 1.7, 0 }, { 1.35, 0.85, 0.95 }, { 196, 122, 52 }, "Wood"),
		P("Block", "CapL", { -0.62, 1.7, 0 }, { 0.16, 0.7, 0.8 }, { 70, 74, 82 }, "Metal"),
		P("Block", "CapR", { 0.62, 1.7, 0 }, { 0.16, 0.7, 0.8 }, { 70, 74, 82 }, "Metal"),
		P("Block", "Crack", { 0, 1.72, 0.42 }, { 0.18, 0.55, 0.08 }, { 72, 220, 255 }, "Neon"),
		P("Block", "Spike", { 0, 2.15, 0 }, { 0.16, 0.42, 0.16 }, { 170, 176, 186 }, "Metal"),
		P("Cylinder", "Pommel", { 0, 0.08, 0 }, { 0.28, 0.14, 0.28 }, { 70, 74, 82 }, "Metal"),
	}, { 72, 220, 255 }),
	["Boom Blaster"] = asset({ 1.5, 1.6, 1.5 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Ball", "Body", { 0, 0.7, 0 }, { 1.15, 1.15, 1.15 }, { 210, 42, 48 }),
		P("Cylinder", "Band", { 0, 0.7, 0 }, { 1.2, 0.22, 1.2 }, { 255, 196, 48 }),
		P("Cylinder", "Fuse", { 0, 1.35, 0 }, { 0.12, 0.35, 0.12 }, { 48, 32, 24 }),
		P("Ball", "Spark", { 0, 1.58, 0 }, { 0.22, 0.22, 0.22 }, { 255, 196, 48 }, "Neon"),
		P("Block", "Grip", { 0, 0.05, 0 }, { 0.28, 0.4, 0.28 }, { 40, 24, 28 }),
		P("Block", "Plate", { 0, 0.7, 0.48 }, { 0.28, 0.22, 0.08 }, { 210, 42, 48 }),
		P("Block", "Nose", { 0, 0.7, 0.62 }, { 0.16, 0.16, 0.12 }, { 255, 196, 48 }, "Neon"),
		P("Cylinder", "Collar", { 0, 1.15, 0 }, { 0.36, 0.08, 0.36 }, { 220, 170, 64 }, "Metal"),
	}, { 255, 196, 48 }),
	["Punch Glove Gun"] = asset({ 1.2, 1.1, 2.4 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Block", "Body", { 0, 0.35, -0.2 }, { 0.45, 0.45, 1.3 }, { 28, 28, 32 }),
		P("Cylinder", "Spring", { 0, 0.35, 0.55 }, { 0.28, 0.45, 0.28 }, { 255, 210, 64 }, "Metal"),
		P("Ball", "Glove", { 0, 0.4, 1.05 }, { 0.7, 0.7, 0.7 }, { 220, 48, 52 }),
		P("Block", "Cuff", { 0, 0.4, 0.78 }, { 0.4, 0.28, 0.16 }, { 245, 245, 245 }),
		P("Block", "Mag", { 0, 0.05, -0.15 }, { 0.22, 0.28, 0.18 }, { 28, 28, 32 }),
		P("Block", "Barrel", { 0, 0.35, 0.35 }, { 0.22, 0.22, 0.28 }, { 170, 174, 180 }, "Metal"),
		P("Ball", "Gem", { 0.18, 0.55, -0.1 }, { 0.12, 0.12, 0.12 }, { 255, 210, 64 }, "Neon"),
		P("Block", "Thumb", { 0.28, 0.55, 0.95 }, { 0.16, 0.16, 0.28 }, { 220, 48, 52 }),
	}, { 255, 210, 64 }),
	["Thunder Staff"] = asset({ 0.6, 3.2, 0.6 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Cylinder", "Shaft", { 0, 1.1, 0 }, { 0.16, 2.0, 0.16 }, { 54, 64, 82 }, "Metal"),
		P("Cylinder", "Band", { 0, 1.5, 0 }, { 0.28, 0.12, 0.28 }, { 212, 168, 64 }, "Metal"),
		P("Ball", "Crystal", { 0, 2.25, 0 }, { 0.42, 0.42, 0.42 }, { 88, 214, 255 }, "Neon"),
		P("Block", "Prong", { 0.16, 2.15, 0 }, { 0.08, 0.4, 0.08 }, { 212, 168, 64 }, "Metal"),
		P("Block", "ProngB", { -0.16, 2.15, 0 }, { 0.08, 0.4, 0.08 }, { 212, 168, 64 }, "Metal"),
		P("Block", "WingL", { -0.28, 1.55, 0 }, { 0.4, 0.08, 0.1 }, { 212, 168, 64 }, "Metal"),
		P("Block", "WingR", { 0.28, 1.55, 0 }, { 0.4, 0.08, 0.1 }, { 212, 168, 64 }, "Metal"),
		P("Ball", "Pommel", { 0, 0.1, 0 }, { 0.16, 0.16, 0.16 }, { 88, 214, 255 }, "Neon"),
	}, { 88, 214, 255 }),
	["Stomp Boots"] = asset({ 1.4, 1.3, 2.2 }, { pos = { 0, 0, 0 }, rot = { 10, 90, 0 } }, {
		P("Block", "Boot", { 0, 0.45, 0.1 }, { 0.7, 0.7, 1.3 }, { 245, 196, 48 }),
		P("Block", "Sole", { 0, 0.12, 0.15 }, { 0.8, 0.18, 1.5 }, { 48, 32, 24 }),
		P("Block", "Cuff", { 0, 0.85, -0.35 }, { 0.62, 0.28, 0.4 }, { 245, 245, 245 }),
		P("Block", "Rune", { 0, 0.08, 0.35 }, { 0.35, 0.06, 0.35 }, { 255, 92, 36 }, "Neon"),
		P("Block", "Toe", { 0, 0.28, 0.55 }, { 0.62, 0.28, 0.4 }, { 245, 196, 48 }),
		P("Block", "Lace", { 0, 0.62, 0.05 }, { 0.16, 0.06, 0.28 }, { 245, 245, 245 }),
		P("Block", "Cap", { 0, 0.22, 0.72 }, { 0.5, 0.12, 0.22 }, { 160, 164, 172 }, "Metal"),
		P("Block", "Spike", { 0, 0.18, 0.9 }, { 0.1, 0.1, 0.16 }, { 255, 92, 36 }, "Neon"),
	}, { 255, 92, 36 }),
	["Rocket Dash"] = asset({ 0.9, 0.9, 2.4 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Cylinder", "Body", { 0, 0.35, 0 }, { 0.42, 1.5, 0.42 }, { 236, 240, 244 }),
		P("Ball", "Nose", { 0, 0.35, -0.85 }, { 0.42, 0.42, 0.42 }, { 255, 106, 32 }),
		P("Wedge", "Fin", { 0.28, 0.35, 0.45 }, { 0.28, 0.4, 0.45 }, { 255, 106, 32 }),
		P("Wedge", "FinB", { -0.28, 0.35, 0.45 }, { 0.28, 0.4, 0.45 }, { 255, 106, 32 }),
		P("Ball", "Nozzle", { 0, 0.35, 0.85 }, { 0.28, 0.28, 0.28 }, { 255, 106, 32 }, "Neon"),
		P("Cylinder", "TankL", { -0.22, 0.35, 0 }, { 0.28, 1.2, 0.28 }, { 236, 240, 244 }),
		P("Cylinder", "TankR", { 0.22, 0.35, 0 }, { 0.28, 1.2, 0.28 }, { 236, 240, 244 }),
		P("Block", "Strap", { 0, 0.55, 0.2 }, { 0.7, 0.08, 0.12 }, { 28, 28, 32 }),
	}, { 255, 106, 32 }),
	["Grapple Hook"] = asset({ 1.2, 1.6, 1.4 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Cylinder", "Spool", { 0, 0.4, 0 }, { 0.55, 0.35, 0.55 }, { 212, 168, 64 }, "Metal"),
		P("Block", "Hook", { 0, 1.05, 0.15 }, { 0.16, 0.7, 0.16 }, { 36, 168, 156 }, "Metal"),
		P("Block", "Tip", { 0.22, 1.35, 0.15 }, { 0.4, 0.14, 0.14 }, { 36, 168, 156 }, "Metal"),
		P("Ball", "Latch", { 0.4, 1.35, 0.15 }, { 0.2, 0.2, 0.2 }, { 255, 204, 72 }, "Neon"),
		P("Block", "Shank", { 0, 0.85, 0.15 }, { 0.14, 0.4, 0.14 }, { 36, 168, 156 }, "Metal"),
		P("Block", "Grip", { 0, 0.12, 0 }, { 0.18, 0.16, 0.18 }, { 28, 30, 34 }),
		P("Block", "Barb", { 0.42, 1.22, 0.15 }, { 0.12, 0.16, 0.1 }, { 180, 184, 190 }, "Metal"),
		P("Cylinder", "Cable", { 0, 0.4, 0 }, { 0.4, 0.08, 0.4 }, { 36, 168, 156 }, "Metal"),
	}, { 255, 204, 72 }),
	["Bounce Pad"] = asset({ 1.8, 0.9, 1.8 }, { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } }, {
		P("Cylinder", "Base", { 0, 0.12, 0 }, { 1.5, 0.18, 1.5 }, { 255, 92, 168 }),
		P("Cylinder", "Spring", { 0, 0.45, 0 }, { 0.45, 0.45, 0.45 }, { 255, 220, 64 }, "Metal"),
		P("Cylinder", "Top", { 0, 0.75, 0 }, { 1.15, 0.12, 1.15 }, { 255, 245, 250 }),
		P("Cylinder", "Lip", { 0, 0.84, 0 }, { 1.25, 0.06, 1.25 }, { 255, 92, 168 }),
		P("Ball", "Core", { 0, 0.5, 0 }, { 0.18, 0.18, 0.18 }, { 255, 220, 64 }, "Neon"),
		P("Cylinder", "Bolt", { 0.55, 0.16, 0 }, { 0.08, 0.06, 0.08 }, { 255, 220, 64 }, "Metal"),
		P("Cylinder", "Rim", { 0, 0.2, 0 }, { 1.1, 0.06, 1.1 }, { 40, 20, 28 }),
		P("Block", "Rune", { 0, 0.82, 0.4 }, { 0.22, 0.04, 0.22 }, { 255, 220, 64 }, "Neon"),
	}, { 255, 220, 64 }),
	["Blink Crystal"] = asset({ 0.9, 1.6, 0.9 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Block", "Gem", { 0, 0.7, 0 }, { 0.55, 0.9, 0.55 }, { 168, 92, 255 }),
		P("Ball", "Core", { 0, 0.75, 0 }, { 0.28, 0.28, 0.28 }, { 255, 230, 120 }, "Neon"),
		P("Cylinder", "Cap", { 0, 0.2, 0 }, { 0.4, 0.16, 0.4 }, { 212, 168, 64 }, "Metal"),
		P("Block", "Shard", { 0.16, 0.85, 0 }, { 0.1, 0.28, 0.1 }, { 168, 92, 255 }),
		P("Block", "Grip", { 0, 0.08, 0 }, { 0.14, 0.16, 0.14 }, { 28, 16, 36 }),
		P("Ball", "Pommel", { 0, 0.02, 0 }, { 0.12, 0.12, 0.12 }, { 255, 230, 120 }, "Neon"),
		P("Block", "Wing", { 0.22, 0.28, 0 }, { 0.28, 0.06, 0.08 }, { 212, 168, 64 }, "Metal"),
		P("Cylinder", "Band", { 0, 0.32, 0 }, { 0.36, 0.06, 0.36 }, { 212, 168, 64 }, "Metal"),
	}, { 255, 230, 120 }),
	["Banana Peel"] = asset({ 0.7, 0.5, 1.4 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Wedge", "Peel", { 0, 0.15, 0.1 }, { 0.45, 0.2, 0.9 }, { 255, 214, 48 }),
		P("Wedge", "PeelB", { 0.2, 0.12, -0.15 }, { 0.35, 0.16, 0.7 }, { 255, 196, 32 }),
		P("Cylinder", "Stem", { 0, 0.22, -0.45 }, { 0.12, 0.28, 0.12 }, { 120, 72, 32 }),
		P("Wedge", "Inner", { 0, 0.18, 0.05 }, { 0.22, 0.1, 0.5 }, { 250, 236, 140 }),
		P("Block", "Tip", { 0, 0.08, 0.4 }, { 0.12, 0.08, 0.16 }, { 120, 72, 32 }),
		P("Ball", "Spot", { 0.08, 0.16, 0.15 }, { 0.08, 0.06, 0.1 }, { 120, 72, 32 }),
		P("Ball", "Crown", { 0, 0.16, -0.32 }, { 0.14, 0.14, 0.14 }, { 120, 72, 32 }),
		P("Ball", "Gem", { 0, 0.28, 0 }, { 0.08, 0.08, 0.08 }, { 255, 230, 120 }, "Neon"),
	}, { 255, 214, 48 }),
	["Snap Trap"] = asset({ 1.6, 0.6, 1.4 }, { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } }, {
		P("Block", "Base", { 0, 0.1, 0 }, { 1.2, 0.16, 0.8 }, { 176, 48, 48 }),
		P("Wedge", "JawL", { -0.35, 0.28, 0 }, { 0.55, 0.28, 0.7 }, { 168, 174, 184 }, "Metal"),
		P("Wedge", "JawR", { 0.35, 0.28, 0 }, { 0.55, 0.28, 0.7 }, { 168, 174, 184 }, "Metal"),
		P("Block", "Tooth", { 0, 0.22, 0.2 }, { 0.1, 0.16, 0.1 }, { 220, 48, 48 }, "Neon"),
		P("Cylinder", "Hinge", { 0, 0.22, 0 }, { 0.12, 0.7, 0.12 }, { 40, 42, 48 }, "Metal"),
		P("Block", "Spring", { 0, 0.24, -0.28 }, { 0.16, 0.12, 0.16 }, { 220, 48, 48 }),
		P("Block", "Plate", { 0, 0.16, 0 }, { 0.7, 0.06, 0.45 }, { 36, 38, 44 }, "Metal"),
		P("Cylinder", "Bolt", { 0.4, 0.12, -0.2 }, { 0.08, 0.06, 0.08 }, { 180, 184, 190 }, "Metal"),
	}, { 220, 48, 48 }),
	["Spring Mine"] = asset({ 1.3, 0.9, 1.3 }, { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } }, {
		P("Cylinder", "Body", { 0, 0.22, 0 }, { 1.05, 0.32, 1.05 }, { 150, 72, 220 }),
		P("Cylinder", "Coil", { 0, 0.55, 0 }, { 0.4, 0.4, 0.4 }, { 255, 220, 48 }, "Metal"),
		P("Ball", "Cap", { 0, 0.82, 0 }, { 0.32, 0.32, 0.32 }, { 255, 220, 48 }, "Neon"),
		P("Cylinder", "Plate", { 0, 0.06, 0 }, { 1.15, 0.08, 1.15 }, { 28, 16, 36 }),
		P("Cylinder", "Neck", { 0, 0.68, 0 }, { 0.22, 0.12, 0.22 }, { 170, 174, 180 }, "Metal"),
		P("Cylinder", "Foot", { 0.35, 0.08, 0.35 }, { 0.1, 0.1, 0.1 }, { 170, 174, 180 }, "Metal"),
		P("Block", "Spike", { 0.28, 0.16, -0.28 }, { 0.08, 0.12, 0.08 }, { 255, 220, 48 }, "Neon"),
		P("Block", "Stripe", { 0, 0.22, 0.48 }, { 0.28, 0.08, 0.04 }, { 255, 220, 48 }, "Neon"),
	}, { 255, 220, 48 }),
	["Fake Item Box"] = asset({ 1.3, 1.3, 1.3 }, { pos = { 0, 0, 0 }, rot = { 0, 20, 0 } }, {
		P("Block", "Crate", { 0, 0.55, 0 }, { 1.05, 1.05, 1.05 }, { 255, 196, 48 }),
		P("Block", "Ribbon", { 0, 0.55, 0 }, { 0.18, 1.12, 1.12 }, { 255, 92, 168 }),
		P("Block", "RibbonB", { 0, 0.55, 0 }, { 1.12, 1.12, 0.18 }, { 255, 92, 168 }),
		P("Ball", "Mark", { 0, 1.2, 0 }, { 0.28, 0.28, 0.28 }, { 255, 255, 255 }, "Neon"),
		P("Block", "Lid", { 0, 1.05, 0 }, { 1.08, 0.1, 1.08 }, { 196, 140, 64 }, "Wood"),
		P("Block", "Bow", { 0.16, 1.18, 0 }, { 0.22, 0.12, 0.1 }, { 255, 92, 168 }),
		P("Block", "Bracket", { 0.46, 0.55, 0.46 }, { 0.12, 0.9, 0.12 }, { 220, 170, 64 }, "Metal"),
		P("Cylinder", "Nail", { 0.32, 1.08, 0.32 }, { 0.06, 0.06, 0.06 }, { 220, 170, 64 }, "Metal"),
	}, { 255, 92, 168 }),
	["Giant Potion"] = asset({ 0.8, 1.6, 0.8 }, { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } }, {
		P("Cylinder", "Bottle", { 0, 0.55, 0 }, { 0.55, 0.85, 0.55 }, { 64, 200, 72 }, "Glass"),
		P("Cylinder", "Neck", { 0, 1.1, 0 }, { 0.22, 0.28, 0.22 }, { 64, 200, 72 }, "Glass"),
		P("Cylinder", "Cork", { 0, 1.32, 0 }, { 0.2, 0.16, 0.2 }, { 120, 78, 40 }, "Wood"),
		P("Cylinder", "Liquid", { 0, 0.45, 0 }, { 0.4, 0.45, 0.4 }, { 180, 255, 96 }, "Neon"),
		P("Block", "Label", { 0, 0.5, 0.26 }, { 0.22, 0.28, 0.04 }, { 220, 180, 72 }),
		P("Ball", "Gem", { 0, 0.5, 0.3 }, { 0.1, 0.1, 0.1 }, { 180, 255, 96 }, "Neon"),
		P("Cylinder", "Foot", { 0, 0.08, 0 }, { 0.36, 0.08, 0.36 }, { 48, 100, 56 }),
		P("Block", "Vine", { 0.16, 0.6, 0 }, { 0.06, 0.4, 0.06 }, { 36, 110, 48 }),
	}, { 180, 255, 96 }),
	["Bubble Shield"] = asset({ 1.2, 1.2, 0.4 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Cylinder", "Ring", { 0, 0.45, 0 }, { 0.85, 0.12, 0.85 }, { 212, 168, 64 }, "Metal"),
		P("Ball", "Bubble", { 0, 0.55, 0 }, { 0.7, 0.7, 0.7 }, { 120, 220, 255 }, "Glass"),
		P("Ball", "Boss", { 0, 0.55, 0.28 }, { 0.18, 0.18, 0.18 }, { 245, 250, 255 }, "Neon"),
		P("Block", "Grip", { 0, 0.2, -0.1 }, { 0.12, 0.32, 0.12 }, { 24, 32, 40 }),
		P("Block", "Spike", { 0, 0.55, 0.42 }, { 0.08, 0.08, 0.14 }, { 212, 168, 64 }, "Metal"),
		P("Cylinder", "Rivet", { 0.28, 0.4, 0.1 }, { 0.06, 0.05, 0.06 }, { 212, 168, 64 }, "Metal"),
		P("Block", "Handle", { 0.12, 0.35, -0.05 }, { 0.06, 0.22, 0.08 }, { 212, 168, 64 }, "Metal"),
		P("Block", "Plate", { 0, 0.5, 0.22 }, { 0.22, 0.22, 0.06 }, { 212, 168, 64 }, "Metal"),
	}, { 120, 220, 255 }),
	["Speed Soda"] = asset({ 0.55, 1.4, 0.55 }, { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } }, {
		P("Cylinder", "Can", { 0, 0.55, 0 }, { 0.4, 0.95, 0.4 }, { 220, 40, 56 }),
		P("Cylinder", "Band", { 0, 0.7, 0 }, { 0.42, 0.16, 0.42 }, { 245, 245, 245 }),
		P("Block", "Bolt", { 0, 0.55, 0.18 }, { 0.12, 0.4, 0.04 }, { 88, 220, 255 }, "Neon"),
		P("Cylinder", "Top", { 0, 1.02, 0 }, { 0.38, 0.06, 0.38 }, { 190, 194, 200 }, "Metal"),
		P("Block", "Tab", { 0.08, 1.08, 0 }, { 0.12, 0.04, 0.06 }, { 190, 194, 200 }, "Metal"),
		P("Block", "Stripe", { 0, 0.78, 0.18 }, { 0.22, 0.05, 0.04 }, { 88, 220, 255 }, "Neon"),
		P("Ball", "Bubble", { 0.1, 0.4, 0.16 }, { 0.08, 0.08, 0.08 }, { 88, 220, 255 }, "Neon"),
		P("Block", "Label", { 0, 0.55, 0.16 }, { 0.16, 0.28, 0.04 }, { 245, 245, 246 }),
	}, { 88, 220, 255 }),
	["Angel Wings"] = asset({ 1.8, 1.2, 0.4 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Wedge", "WingL", { -0.45, 0.55, 0 }, { 0.7, 0.7, 0.12 }, { 245, 245, 250 }),
		P("Wedge", "WingR", { 0.45, 0.55, 0 }, { 0.7, 0.7, 0.12 }, { 245, 245, 250 }),
		P("Block", "Gem", { 0, 0.55, 0.08 }, { 0.16, 0.16, 0.1 }, { 255, 214, 96 }, "Neon"),
		P("Block", "Grip", { 0, 0.15, 0 }, { 0.16, 0.35, 0.16 }, { 212, 168, 64 }, "Metal"),
		P("Wedge", "FeatherL", { -0.7, 0.4, 0 }, { 0.45, 0.4, 0.08 }, { 250, 244, 230 }),
		P("Wedge", "FeatherR", { 0.7, 0.4, 0 }, { 0.45, 0.4, 0.08 }, { 250, 244, 230 }),
		P("Block", "Trim", { -0.4, 0.7, 0 }, { 0.35, 0.06, 0.06 }, { 255, 214, 96 }, "Metal"),
		P("Block", "Clasp", { 0, 0.4, 0 }, { 0.12, 0.22, 0.1 }, { 255, 214, 96 }, "Metal"),
	}, { 255, 214, 96 }),
	["Ice Wall"] = asset({ 0.8, 1.2, 0.5 }, { pos = { 0, 0, 0 }, rot = { 0, 0, 0 } }, {
		P("Block", "Brick", { 0, 0.45, 0 }, { 0.55, 0.7, 0.35 }, { 186, 230, 248 }, "Glass"),
		P("Block", "Frost", { 0, 0.45, 0.16 }, { 0.28, 0.4, 0.06 }, { 120, 210, 255 }, "Neon"),
		P("Block", "Cap", { 0, 0.85, 0 }, { 0.4, 0.12, 0.28 }, { 245, 250, 255 }),
		P("Block", "Shard", { 0.16, 0.55, 0 }, { 0.16, 0.55, 0.16 }, { 186, 230, 248 }, "Glass"),
		P("Block", "Slab", { -0.12, 0.4, 0 }, { 0.22, 0.4, 0.2 }, { 160, 210, 235 }, "Glass"),
		P("Block", "Seam", { 0, 0.5, 0.14 }, { 0.04, 0.3, 0.04 }, { 120, 210, 255 }, "Neon"),
		P("Cylinder", "Rivet", { 0.22, 0.1, 0.12 }, { 0.06, 0.05, 0.06 }, { 245, 250, 255 }),
		P("Ball", "Core", { 0, 0.4, 0.1 }, { 0.12, 0.12, 0.12 }, { 120, 210, 255 }, "Neon"),
	}, { 120, 210, 255 }),
	["Meteor Strike"] = asset({ 1.2, 1.2, 1.2 }, { pos = { 0, 0, 0 }, rot = { 0, 30, 0 } }, {
		P("Ball", "Rock", { 0, 0.55, 0 }, { 0.9, 0.9, 0.9 }, { 48, 36, 40 }),
		P("Block", "Crack", { 0, 0.6, 0.35 }, { 0.12, 0.5, 0.08 }, { 255, 120, 32 }, "Neon"),
		P("Block", "CrackB", { 0.2, 0.45, 0.3 }, { 0.35, 0.08, 0.08 }, { 255, 120, 32 }, "Neon"),
		P("Ball", "Chunk", { 0.28, 0.6, 0.1 }, { 0.28, 0.28, 0.28 }, { 32, 22, 26 }),
		P("Block", "Seam", { -0.15, 0.5, 0.28 }, { 0.06, 0.28, 0.06 }, { 255, 120, 32 }, "Neon"),
		P("Ball", "Heart", { 0, 0.55, 0.2 }, { 0.16, 0.16, 0.16 }, { 255, 120, 32 }, "Neon"),
		P("Block", "Crust", { 0.1, 0.4, -0.15 }, { 0.3, 0.22, 0.22 }, { 24, 16, 18 }),
		P("Block", "Spike", { 0.22, 0.75, -0.1 }, { 0.1, 0.16, 0.1 }, { 48, 36, 40 }),
	}, { 255, 120, 32 }),
	["Tornado Fan"] = asset({ 1.4, 1.2, 0.5 }, { pos = { 0, 0, 0 }, rot = { 0, 90, 0 } }, {
		P("Cylinder", "Hub", { 0, 0.45, 0 }, { 0.4, 0.2, 0.4 }, { 48, 180, 96 }),
		P("Block", "Blade", { 0, 0.45, 0 }, { 1.2, 0.12, 0.18 }, { 245, 245, 250 }),
		P("Block", "BladeB", { 0, 0.45, 0 }, { 0.18, 0.12, 1.2 }, { 245, 245, 250 }),
		P("Block", "Handle", { 0, 0.1, -0.15 }, { 0.16, 0.4, 0.16 }, { 32, 40, 36 }),
		P("Ball", "Core", { 0, 0.45, 0 }, { 0.22, 0.22, 0.22 }, { 210, 255, 220 }, "Neon"),
		P("Cylinder", "Cage", { 0, 0.45, 0 }, { 0.9, 0.08, 0.9 }, { 140, 150, 155 }, "Metal"),
		P("Block", "Bar", { 0.4, 0.45, 0 }, { 0.06, 0.28, 0.06 }, { 140, 150, 155 }, "Metal"),
		P("Block", "Grip", { 0, 0.08, -0.05 }, { 0.14, 0.12, 0.12 }, { 48, 140, 80 }),
		P("Ball", "Gem", { 0, 0.2, -0.12 }, { 0.1, 0.1, 0.1 }, { 210, 255, 220 }, "Neon"),
	}, { 210, 255, 220 }),
}

local Models = require("./ItemModels")

local function readAssetIds()
	local okScript, scriptObj = pcall(function()
		return script
	end)
	if okScript and typeof(scriptObj) == "Instance" and scriptObj.Parent then
		local ok, ids = pcall(function()
			return require(scriptObj.Parent:WaitForChild("AssetIds"))
		end)
		if ok and type(ids) == "table" then
			return ids
		end
	end
	local ok, ids = pcall(function()
		return require("../../../../art/ai/asset_ids")
	end)
	if ok and type(ids) == "table" then
		return ids
	end
	return {}
end

local ASSET_IDS = readAssetIds()
for name, spec in pairs(M.BY_TOOL) do
	local slug = Models.slugFor(name)
	spec.slug = slug
	spec.ModelAssetId = Models.idOf(ASSET_IDS, slug)
	local g = Models.gripFor(slug, spec.meshSize)
	spec.modelGrip = g
	-- POLISH v1162: targets re-tuned (the old 3 to 5 stud held items covered the whole avatar). The 15 AI items take
	-- target from ItemModels.GRIP; this table only serves the disabled legacy slugs.
	local TARGET = {
		bubble_shield = 3.2, speed_soda = 3.4, angel_wings = 4.8, ice_wall = 3.2, meteor_strike = 3.8,
	}
	spec.targetLength = g.target or TARGET[slug] or 4
	-- Hand CFrame: offset plus rotation, one per item. Worn items ignore it while equipped.
	spec.grip = { pos = g.pos, rot = g.rot }
end

function M.get(name)
	return M.BY_TOOL[name]
end

function M.idsEmpty(spec)
	return type(spec) == "table"
		and spec.meshId == "" and spec.textureId == ""
		and spec.MeshId == "" and spec.TextureId == ""
end

function M.fallbackOk(spec)
	if type(spec) ~= "table" or type(spec.parts) ~= "table" or #spec.parts < 8 then return false end
	local neon = false
	for _, p in ipairs(spec.parts) do
		if p.name == "OrbitRing" then return false end
		if p.material == "Neon" then neon = true end
		if type(p.size) ~= "table" or #p.size ~= 3 then return false end
		for i = 1, 3 do
			if type(p.size[i]) ~= "number" or p.size[i] < 0.04 or p.size[i] > 4 then return false end
		end
	end
	return neon
end

return M
````

## s0053-part-1

Path: `ReplicatedStorage/ItemSystem/ItemCombat.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `d07cc25848dba84f26a0422819c5553d898b68a380f02c4eb9d3a0462bce9f6e`.

````lua
-- ItemCombat. Pure decisions for the roster gaps. No game services.
-- Roster20Server applies these. Lune tests call them directly.
local M = {}

-- A surface pulls the caster to a stand-off along the normal.
-- A character hit yanks that character toward the caster.
M.GRAPPLE_STANDOFF = 3.5
M.YANK_STANDOFF = 4

function M.grapplePlan(kind)
	if kind == "player" then
		return { ok = true, mode = "yank", standoff = M.YANK_STANDOFF }
	end
	if kind == "surface" then
		return { ok = true, mode = "pull", standoff = M.GRAPPLE_STANDOFF }
	end
	return { ok = false, mode = "miss" }
end

function M.grapplePoint(hx, hy, hz, nx, ny, nz, standoff)
	local n = math.sqrt(nx * nx + ny * ny + nz * nz)
	if n < 1e-6 then
		return hx, hy, hz
	end
	local s = (standoff or M.GRAPPLE_STANDOFF) / n
	return hx + nx * s, hy + ny * s, hz + nz * s
end

-- Flat cone in front of the fan. Continuous: a body inside the cone is pushed every step.
function M.inCone(ox, oy, oz, fx, fz, px, py, pz, length, dotMin, ySlack)
	local dx, dz = px - ox, pz - oz
	local dist = math.sqrt(dx * dx + dz * dz)
	if dist < 0.5 or dist > (length or 24) then
		return false
	end
	if math.abs(py - oy) > (ySlack or 6) then
		return false
	end
	local face = math.sqrt(fx * fx + fz * fz)
	if face < 1e-6 then
		return false
	end
	local dot = (dx * fx + dz * fz) / (dist * face)
	return dot >= (dotMin or 0.55)
end

-- Power is studs of push per second, spread across the wind's lifetime. Not a burst of full hits.
function M.fanImpulse(power, dt)
	if type(power) ~= "number" or type(dt) ~= "number" then
		return 0
	end
	if dt <= 0 then
		return 0
	end
	return power * math.min(dt, 0.05)
end

-- Any knockback entry point is blocked. The old wrap only saw N9.hit.
M.KNOCK_SOURCES = { "N9.hit", "push", "pushItem", "melee", "blessing", "velocity" }

function M.bubbleBlocks(source)
	if source == nil then
		return true
	end
	return type(source) == "string"
end

-- ScaleTo is preferred. R15 without a working ScaleTo uses the four BodyScale values.
function M.giantScale(base, factor, canScaleTo)
	local b = (type(base) == "number" and base > 0) and base or 1
	local f = (type(factor) == "number" and factor > 0) and factor or 1.45
	local scale = b * f
	if canScaleTo then
		return { method = "ScaleTo", scale = scale }
	end
	return {
		method = "BodyScale",
		scale = scale,
		BodyWidthScale = scale,
		BodyHeightScale = scale,
		BodyDepthScale = scale,
		HeadScale = scale,
	}
end

-- After a ScaleTo attempt, a mismatch means the call did not stick (typical of some R15 rigs).
function M.scaleStuck(requested, observed)
	if type(observed) ~= "number" then
		return false
	end
	return math.abs(observed - requested) < 0.05
end

M.LOOT_WEIGHT = { Common = 10, Rare = 5, Epic = 2, Legendary = 1 }

function M.lootWeight(tier)
	return M.LOOT_WEIGHT[tier] or 1
end

function M.weightedPick(entries, rng)
	if type(entries) ~= "table" or #entries == 0 then
		return nil
	end
	local total = 0
	for _, e in ipairs(entries) do
		total += M.lootWeight(e.tier)
	end
	if total <= 0 then
		return entries[1].name
	end
	local roll = (rng or math.random)() * total
	local acc = 0
	for _, e in ipairs(entries) do
		acc += M.lootWeight(e.tier)
		if roll < acc then
			return e.name
		end
	end
	return entries[#entries].name
end
-- Defensive swat only: front cone, still airborne, incoming, not already claimed.
-- Returns horizontal components only; caller preserves vertical velocity and all ownership/timers.
function M.fanSwat(ox, oy, oz, fx, fz, px, py, pz, vx, vz, length, dotMin, grounded, fused, swatted)
 if grounded or fused or swatted then return nil end
 if not M.inCone(ox, oy, oz, fx, fz, px, py, pz, length, dotMin, 6) then return nil end
 local face = math.sqrt(fx*fx+fz*fz)
 if face < 1e-6 or vx*fx+vz*fz >= 0 then return nil end
 local speed = math.sqrt(vx*vx+vz*vz)
 if speed < 0.1 then return nil end
 return fx/face*speed, fz/face*speed
end

-- Staff prototype: one original target, fixed position; no retarget or tracking after tell.
M.THUNDER_WARN = 0.4
M.THUNDER_RADIUS = 2.5
M.THUNDER_Y = 4
function M.thunderContains(cx, cy, cz, x, y, z)
 local dx, dz = x-cx, z-cz
 return dx*dx+dz*dz <= M.THUNDER_RADIUS*M.THUNDER_RADIUS and math.abs(y-cy) <= M.THUNDER_Y
end

-- Finite punch travel; hit tests run over this whole segment, not just the end position.
M.GLOVE_SPEED, M.GLOVE_RADIUS = 60, 1.4
function M.gloveAdvance(remaining, dt)
 return math.min(math.max(remaining,0), M.GLOVE_SPEED*math.clamp(dt or 0,0,0.05))
end

-- Distance to the actual newly observed flat segment, not the configured whole dash lane.
function M.dashContact(ax,ay,az,bx,by,bz,x,y,z,radius)
 local dx,dz=bx-ax,bz-az
 local n=dx*dx+dz*dz
 if n<0.0025 then return false end
 local u=math.clamp(((x-ax)*dx+(z-az)*dz)/n,0,1)
 local qx,qz=ax+dx*u,az+dz*u
 return (x-qx)^2+(z-qz)^2<=radius^2 and math.abs(y-(ay+(by-ay)*u))<=4
end

return M
````

## s0054-part-1

Path: `ReplicatedStorage/ItemSystem/ItemCounters.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `eda1e20b612f3b899cf3344ffad7ae731c3978fc29ee82d61f9c3668d3ba01fd`.

````lua
-- ItemCounters (ReplicatedStorage.ItemSystem ModuleScript) - Tab, Nov 8 2026. Owner (the owner, 3:54 PM Nov 8): "do all of them"
-- (denied-press toasts, counter lines, late-round items).
-- 1. COUNTER LINES: one short line per round item (keyed by ItemId) saying what it beats or is good for. Read from each item's
--    own def (ItemDefs, ExtraDefs_Combat, ExtraDefs_Movement, ExtraDefs_Nov7) so it says what the item really does. Shown on the
--    item's name card (ItemsV2Client, hover a hotbar slot / the ITEM button, or press-and-hold a slot on touch) and on
--    BackpackUI's small fallback tooltip.
-- 2. LATE-ROUND ITEMS: while the water is high (Workspace attribute SOPWaterPct, RoundSystem's rise %, at or over
--    Late.threshold) the items in Late.items last Late.mult times as long. Read by MovementItemsServer (Cloud in a Bottle,
--    Pillar Pop) and PillarExtrasServer (Lily Pad). Lifetime only: no push, no HP, no spawn, odds, cap or price change.
-- ROLLBACK: delete this module (the card shows no counter line, the three items keep their normal lifetimes).
local Workspace = game:GetService("Workspace")
local M = {}

M.Lines = {
	AnvilDrop = "beats: rivals standing still",
	BalloonBundle = "good for: drifting back after a knock",
	BananaPeel = "beats: rushers, if dropped at your edge",
	BearTrap = "beats: runners and rushers",
	BlackHoleBomb = "beats: groups standing near an edge",
	BlinkCrystal = "good for: escaping to the next pillar",
	Bola = "beats: jumpers and runners",
	BounceHelmet = "good for: hopping head to head",
	BowlingBall = "beats: rivals lined up in a lane",
	BubbleShield = "beats: pushes, pulls and freezes for 5 s",
	BubbleWand = "beats: anyone sitting safe on a pillar",
	BumperPost = "beats: rushers coming at your edge",
	CactusSuit = "beats: rushers trying to get close",
	ClimbingClaws = "beats: knock-offs: climb back up",
	CloudBottle = "saves falls; lasts longer when water's high",
	CloudWalkers = "good for: walking straight across a gap",
	CometGauntlet = "good for: leaping pillars and landing a hit",
	DashBoots = "good for: dashing back after a hit",
	Fireball = "beats: crowds bunched on one pillar",
	FireworkRocket = "beats: groups at mid range",
	FlashBomb = "beats: aimers looking your way",
	FreezeRay = "beats: dodgers: freeze, then shatter",
	FrogCharm = "good for: jumping back after a hit",
	FrostAxe = "good for: freeze-then-smash from range",
	FryingPan = "beats: any hit, if you time it",
	GlueBottle = "beats: dodgers: glue the edge first",
	GrabbyHand = "beats: anyone right in front of you",
	GullCall = "beats: the nearest rival who stands still",
	GustFan = "beats: players walking up to push you",
	Hookshot = "good for: crossing gaps, yanking edge-campers",
	HoverBoard = "good for: surfing across gaps",
	IronAnchor = "beats: big hits for 6 s",
	JellyWall = "beats: shots and rushers coming your way",
	Jetpack = "good for: crossing one gap fast",
	KickMeSign = "good for: setting up a big knockoff",
	Lasso = "beats: edge-campers up to 26 studs away",
	LaunchPad = "good for: launching across a gap fast",
	LifeBuoy = "beats: your next knock-off, one save",
	LilyPad = "beats the flood; lasts longer when water's high",
	Longbow = "good for: long-range knockoffs",
	MagmaWrench = "beats: rivals lined up in front",
	MirrorDecoy = "beats: whoever is hunting you",
	MoonMilk = "good for: dodging and drifting back",
	PaperGlider = "good for: sailing between pillars",
	PhoenixFeather = "good for: saving yourself after a knock",
	PillarCannon = "good for: reaching far pillars safely",
	PillarPop = "saves falls; lasts longer when water's high",
	PlankBridge = "good for: crossing a gap, anyone can",
	PogoStick = "good for: bouncing over heads and gaps",
	PoleVault = "good for: clearing wide gaps at a sprint",
	RecallBell = "beats: a knock-off: ring to warp back",
	RewindHourglass = "beats: a knock-off: rewind 3 s",
	RopeLadder = "beats: knock-offs from your pillar",
	RubberBall = "good for: bank shots off pillars",
	ShadowKnife = "beats: campers standing in front of you",
	Shield = "beats: every push, pull, swap and freeze",
	ShockwaveDrum = "beats: grounded crowds, even next pillar",
	ShortDash = "good for: dodging a hit",
	SkyStairs = "good for: reaching higher pillars",
	SlamHammer = "beats: anyone rushing you up close",
	SmokeBomb = "beats: rivals aiming at you",
	SnowPlow = "beats: rivals between you and the edge",
	SpringBoots = "beats: slams and ground shockwaves",
	SpringGlove = "beats: rivals on the next pillar",
	SpudBomb = "good for: chaos in a crowd",
	StickyBomb = "beats: a rival standing in a crowd",
	StompBoots = "beats: crowds close around you",
	SwapBlaster = "good for: stealing someone's safer spot",
	SwingHook = "good for: swinging across a gap",
	ThunderBat = "beats: two rivals standing close together",
	ThunderCloud = "beats: rivals camping one spot",
	TideWave = "beats: crowds around you on the ground",
	TornadoJar = "beats: up to 3 rivals at once",
	Trampoline = "good for: reaching higher pillars",
	TripWire = "beats: sprinters crossing your edge",
	TurboSoda = "good for: outrunning and higher jumps",
	UpdraftVent = "beats: falling: catches anyone below it",
	WarpPads = "good for: escape routes and traps",
	WhoopeeCushion = "beats: rivals walking your path",
	WindSword = "beats: groups in front of you",
	WindUpChomper = "beats: rivals on flat ground ahead",
	WreckingBall = "beats: everyone in one lane",
	ZiplineGun = "good for: crossing far gaps",
}

M.Late = { threshold = 60, mult = 1.5, items = { LilyPad = true, PillarPop = true, CloudBottle = true },
	activeLine = "water's high: lasts 50% longer now" }

function M.waterPct()
	local p = tonumber(Workspace:GetAttribute("SOPWaterPct"))
	return p
end
function M.waterHigh()
	local p = M.waterPct()
	return p ~= nil and p >= M.Late.threshold
end
-- how much longer this item lasts right now (1 = normal)
function M.lateMult(id)
	if id and M.Late.items[id] and M.waterHigh() then return M.Late.mult end
	return 1
end
-- the card's line for an item: (text, boostedNow)
function M.lineFor(id)
	local l = id and M.Lines[id]
	if not l then return nil, false end
	if M.Late.items[id] and M.waterHigh() then return M.Late.activeLine, true end
	return l, false
end
return M
````

## s0055-part-1

Path: `ReplicatedStorage/ItemSystem/ItemDefs.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `f66b8dbc5b5f452e5042df0f9121655c8adf11689ea6ca1864b22de67c268b02`.

````lua
-- ItemDefs (ItemsV2, Tab lane C2, Oct 14 2026): the 14-item roster of night/ITEMS-REBUILD.md. the owner: "DELETE EVERY ITEM
-- AND RESTART ... quality over quantity". Same schema as the v229 table, read by ItemHandler (server engine, unchanged
-- push/hit/cooldown code), ItemClient (input, aim, projectile visuals), BotAI and the ItemsV2 scripts.
-- kind: "charge" hold to draw, release to fire | "throw" hold to wind up, release to throw | "melee" click to swing
--       "self" click to use on yourself | "target" point at someone and click | "place" set it down
--       "meter" (v2) hold to use while its % meter lasts: ReplicatedStorage.SOPMeterItem (Shield, Phoenix Feather, Gust Fan)
-- uses: how many times it works before it is used up (0 = unlimited). Every push number is the v229 tested value of the
-- item it descends from (ITEMS-REBUILD 3.x); nothing hits harder than the Longbow's full draw (56).
-- action / ui.action: the mobile ITEM button icon (night/ICON-IDS.json via ReplicatedStorage.SOPIcons).
-- ui.rarity: the item-giving weight (ItemsV2 ItemGiver: Common 10, Rare 6, Epic 3; the Sword is the starter).
local Defs = {}

Defs.VERSION = 300 -- ItemsV2

Defs.RarityWeight = { Common = 10, Rare = 6, Epic = 3 }
Defs.RarityColor = { Starter = Color3.fromRGB(190, 205, 225), Common = Color3.fromRGB(235, 238, 244), Rare = Color3.fromRGB(59, 163, 255), Epic = Color3.fromRGB(175, 120, 255) }
Defs.Order = { "Shield", "Longbow", "Fireball", "SlamHammer", "Hookshot", "PhoenixFeather", "LaunchPad", "GustFan",
	"SwapBlaster", "TurboSoda", "BlackHoleBomb", "BananaPeel", "FreezeRay" }

Defs.Items = {
	-- 1. SHIELD (ITEMS-REBUILD 3.1): a meter item (night/modules/MeterItem). HOLD to raise: immune to ALL knockback while
	-- raised. 7 s meter that RECHARGES. Numbers live in ReplicatedStorage.SOPMeterItem.Items.Shield.
	Shield = {
		tool = "Shield", kind = "meter", v2 = true, uses = 0, cooldown = 0.2,
		action = "act_shield", ui = { action = "act_shield", rarity = "Rare", verb = "hold to block all knockback" },
		color = Color3.fromRGB(59, 163, 255),
		desc = "Hold to raise it: nothing can push, pull, swap or freeze you while it's up. 7 s meter that recharges.",
		-- Nov 12 (switch ReplicatedStorage.ShieldBarrierNov12): the forward barrier's words replace these below (Defs.Items.Shield fix-up)
		anims = { idle = "ShieldIdle", use = "ShieldBlock", equip = "ShieldEquip" },
		sounds = { use = "ShieldUp", block = "ShieldBlock", equip = "Equip" },
		bot = { use = "defend", hold = { 1.5, 2.5 }, minMeter = 40 },
	},
	-- 2. (v360) the SWORD left the roster (the owner: "the sword was a good placeholder but now it's gonna be removed"); its
	-- entry is kept whole in ServerStorage.SOPv360_Removed.ItemDefs_v359 and its Tool in SOPv360_Removed.RemovedTools.
	-- 3. LONGBOW: v229 Bow, 5 arrows (was 3). Full draw = 56, the strongest single hit in the game.
	Longbow = {
		tool = "Longbow", kind = "charge", uses = 5, cooldown = 0.75, chargeTime = 1.0, minCharge = 0.12,
		proj = { speedMin = 60, speedMax = 175, gravity = 75, radius = 0.55, life = 3.2, visual = "Arrow",
			knockMin = 22, knockMax = 56, lift = 0.32, stick = true, onHit = "push" },
		action = "act_aim", ui = { action = "act_aim", rarity = "Common", verb = "hold to draw, let go to shoot" },
		color = Color3.fromRGB(214, 160, 96),
		desc = "Hold to draw, release to shoot. 5 arrows; a full draw flies far and hits hard.",
		anims = { idle = "LBowIdle", charge = "LBowDraw", fire = "LBowFire", equip = "LBowEquip" },
		leftHold = { cant = 15, drawTime = 0.4, nocked = "Arrow" },
		sounds = { charge = "BowDraw", fire = "BowFire", hit = "ArrowHit", equip = "Equip" },
		bot = { range = 140, minCharge = 0.55, maxCharge = 1.0 },
	},
	-- 4. FIREBALL: v229 numbers. Owner immune (was "blast": could catch its thrower).
	Fireball = {
		tool = "Fireball", kind = "throw", uses = 2, cooldown = 0.8, chargeTime = 0.6, minCharge = 0.4,
		proj = { speedMin = 45, speedMax = 95, gravity = 55, radius = 0.7, life = 3.5, visual = "Fireball", visualRot = 90,
			onHit = "explode", blastRadius = 9, blastMax = 50, blastMin = 24, lift = 0.5, trail = Color3.fromRGB(255, 170, 60), glow = Color3.fromRGB(255, 140, 40) },
		action = "act_throw", ui = { action = "act_throw", rarity = "Common", verb = "throw it: it blasts everyone near" },
		color = Color3.fromRGB(255, 130, 40),
		desc = "Throw it: it explodes where it lands and blasts everyone nearby away. 2 throws.",
		anims = { idle = "HoldShared", charge = "ThrowCharge", fire = "ThrowRelease", equip = "HoldSharedEquip" },
		sounds = { charge = "Fire", fire = "Throw", hit = "Pow", equip = "Equip" },
		bot = { range = 80, min = 12, minCharge = 0.55, maxCharge = 1.0 },
	},
	-- 5. SLAM HAMMER: v229 Hammer; wind-up 0.45 (was 0.35, the floor ring telegraphs it), knock 38 (was 40), lift 0.75.
	SlamHammer = {
		tool = "Slam Hammer", kind = "melee", uses = 3, consumeOnSwing = true, cooldown = 1.6, windup = 0.45, range = 8, arcDot = -1,
		knock = 38, lift = 0.75, maxTargets = 6, slam = true, heavy = true, groundOnly = true, airClear = 2.5,
		action = "act_slam", ui = { action = "act_slam", rarity = "Epic", verb = "SLAM: knocks everyone around you" },
		color = Color3.fromRGB(150, 152, 160),
		desc = "Raise it and SLAM: everyone around you (8 studs, every side) gets popped up and away, unless you are well off the ground when it lands. 3 slams.",
		anims = { idle = "HoldShared", swing = { "HammerSlam" }, equip = "HoldSharedEquip" },
		sounds = { swing = "Whoosh", hit = "BatHit", equip = "Unsheath" },
		bot = { range = 6 },
	},
	-- 6. HOOKSHOT: Grappling Hook + Fishing Rod in one. The claw bites a pillar/ground = reels YOU in (v229 grapple:
	-- pull 80, climb 14); it bites a player = yanks THEM toward you (v229 hook: 32, lift 0.5). Shielded = clanks off.
	Hookshot = {
		tool = "Hookshot", kind = "charge", uses = 3, cooldown = 1.2, chargeTime = 0.3, minCharge = 0.5,
		proj = { speedMin = 125, speedMax = 150, gravity = 0, radius = 0.6, life = 0.72, visual = "GrappleClaw", line = true,
			onHit = "hookshot", pullSpeed = 80, pullMax = 1.5, climb = 14, knockMin = 32, knockMax = 32, lift = 0.5,
			trail = Color3.fromRGB(200, 205, 215), lineEye = Vector3.new(0, 0, 0.37), lineColor = Color3.fromRGB(150, 150, 160), lineWidth = 0.09 },
		hidePart = "Hookshot_clawbase_C4D0E2", -- the claw on the gun is what flies (its 3 prongs follow: ItemsV2Server)
		action = "act_grapple", ui = { action = "act_grapple", rarity = "Rare", verb = "hook a pillar to fly, a player to yank" },
		color = Color3.fromRGB(205, 60, 50),
		desc = "Fire the claw. Hit a pillar: you get reeled over. Hit a player: you YANK them toward you. 3 shots.",
		anims = { idle = "HoldShared", charge = "GunIdle", fire = "GunFire", equip = "HoldSharedEquip" },
		sounds = { charge = nil, fire = "Chain", hit = "Reel", equip = "Equip" },
		bot = { use = "grapple", range = 95 },
	},
	-- 7. PHOENIX FEATHER: fuel meter item. HOLD while falling = glide (fall speed capped at 9); press in the air = a flap
	-- (up 50) for 20 %. 5 s of fuel, drains only while gliding / flapping, never refills. Empty = burns to embers.
	PhoenixFeather = {
		tool = "Phoenix Feather", kind = "meter", v2 = true, uses = 0, cooldown = 0.2, fallCap = 9, flapSpeed = 50, flapCost = 20, flapGap = 0.35,
		action = "fx_feather", ui = { action = "fx_feather", rarity = "Rare", verb = "hold to glide, tap in the air to flap" },
		color = Color3.fromRGB(255, 154, 46),
		desc = "Hold while falling to glide, tap in the air to flap back up. 5 s of fire, then it burns out.",
		anims = { idle = "HoldShared", use = "FeatherUse", equip = "HoldSharedEquip" },
		sounds = { use = "Flap", equip = "Equip" },
		bot = { use = "jet" }, -- BotAI's knock-recovery (Jetpack branch) calls use with a dir toward its pillar
	},
	-- 8. LAUNCH PAD: v229 Jump Pad. Anyone who steps on it is launched ~50 studs (the owner may choose to).
	-- v329 (the owner: "you should be able to throw that shi too"): THROWN like the Fireball (same hold/aim/arc); wherever it lands
	-- (floor / pillar top; a person = at their feet) it is set down as the same launch pad (same v328 model), facing the way it
	-- flew, set down 1.5x bigger (5.04 -> 7.57 studs wide, 1.07 -> 1.6 tall) with the step-on area scaled the same (radius 1.7 ->
	-- 2.55). Launch numbers unchanged. Bots still set it down (phase "use").
	LaunchPad = {
		tool = "Launch Pad", kind = "throw", uses = 1, cooldown = 0.5, useTime = 0.25, chargeTime = 0.55, minCharge = 0.4,
		proj = { speedMin = 35, speedMax = 75, gravity = 65, radius = 0.7, life = 3.5, visual = "LaunchPadThrown", onHit = "padland",
			trail = Color3.fromRGB(255, 194, 26) },
		place = { kind = "pad", ahead = 3, armTime = 0.4, life = 20, radius = 2.55, up = 66, upTime = 0.18, fwd = 54, fwdTime = 0.95,
			maxPerOwner = 1, scale = 4.45, scaleY = 2.9, arrowS = 1.5, arrowY = 0.57 }, -- v330: the new 1.7-stud model is scaled to the same 7.57-wide, 1.6-tall placed pad (chevrons as v329)
		action = "act_throw", ui = { action = "act_throw", rarity = "Common", verb = "throw it: it lands as a launch pad" },
		color = Color3.fromRGB(46, 196, 182),
		desc = "Throw it: it lands as a launch pad facing the way you threw. Step on it to launch ~50 studs that way. An enemy launched off counts as yours.",
		anims = { idle = "HoldShared", charge = "ThrowCharge", fire = "ThrowRelease", use = "ThrowRelease", equip = "HoldSharedEquip" },
		sounds = { fire = "Throw", use = "Throw", hit = "Boing", equip = "Equip" },
		bot = { use = "pad" },
	},
	-- 9. GUST FAN: fuel meter item. HOLD to blow: v229 Wind Fan cone (22 studs, dot 0.72, 9-17 every 0.45 s, lift 0.12).
	-- 3 s of fuel, never refills. Owner immune.
	GustFan = {
		tool = "Gust Fan", kind = "meter", v2 = true, uses = 0, cooldown = 0.2,
		range = 22, coneDot = 0.72, gustMax = 17, gustMin = 9, lift = 0.12, pulse = 0.45,
		action = "act_wind", ui = { action = "act_wind", rarity = "Common", verb = "hold to blow people back" },
		color = Color3.fromRGB(110, 200, 235),
		desc = "Hold to blow: everyone in front of you is pushed back in steady gusts. 3 s of wind.",
		anims = { idle = "HoldShared", use = "HoldShared", equip = "HoldSharedEquip" },
		sounds = { use = "Wind", equip = "Equip" },
		bot = { use = "gust", range = 15, hold = { 1.0, 1.6 } },
	},
	-- 10. SWAP BLASTER: v229 Swapper. Shielded target = fizzle, charge kept.
	SwapBlaster = {
		tool = "Swap Blaster", kind = "target", uses = 1, cooldown = 0.5, range = 120, coneDeg = 9,
		action = "act_aim", ui = { action = "act_aim", rarity = "Epic", verb = "swap places with who you aim at" },
		color = Color3.fromRGB(175, 120, 255),
		desc = "Aim at someone and click to swap places with them.",
		anims = { idle = "HoldShared", use = "GunFire", equip = "HoldSharedEquip" },
		sounds = { use = "Swap", equip = "Equip" },
		bot = { range = 110 },
	},
	-- 11. TURBO SODA: v229 Energy Drink (effect "energy"): 8 s of speed x1.35 and jump x1.5. Sprint pauses during it.
	TurboSoda = {
		tool = "Turbo Soda", kind = "self", effect = "energy", uses = 1, cooldown = 0.5, useTime = 0.75,
		duration = 8, speedMult = 1.35, jumpMult = 1.5,
		action = "act_drink", ui = { action = "act_drink", rarity = "Common", verb = "run faster and jump higher for 8 s" },
		color = Color3.fromRGB(140, 235, 70),
		desc = "Drink it: run 35% faster and jump 50% higher for 8 s.",
		anims = { idle = "HoldShared", use = "Drink", equip = "HoldSharedEquip" },
		sounds = { use = "Drink", open = "CanOpen", done = "PowerUp", equip = "Equip" },
		bot = {},
	},
	-- 12. BLACK HOLE BOMB: v229 Gravity Bomb. Pull 16 studs for 1.1 s, then pop 20-36. Owner immune (was "blast").
	BlackHoleBomb = {
		tool = "Black Hole Bomb", kind = "throw", uses = 1, cooldown = 0.8, chargeTime = 0.55, minCharge = 0.4,
		proj = { speedMin = 45, speedMax = 90, gravity = 60, radius = 0.7, life = 3.5, visual = "GravityBomb",
			onHit = "gravity", pullRadius = 16, pullTime = 1.1, pullSpeed = 21, blastRadius = 9, blastMax = 36, blastMin = 20, lift = 0.6,
			trail = Color3.fromRGB(170, 110, 255), glow = Color3.fromRGB(150, 80, 255) },
		action = "act_throw", ui = { action = "act_throw", rarity = "Epic", verb = "pulls everyone in, then pops them out" },
		color = Color3.fromRGB(140, 80, 230),
		desc = "Throw it: a mini black hole PULLS everyone nearby in for a second, then pops them all out.",
		anims = { idle = "HoldShared", charge = "ThrowCharge", fire = "ThrowRelease", equip = "HoldSharedEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Pow", equip = "Equip", hum = "GravHum" },
		bot = { range = 75, min = 19, minCharge = 0.55, maxCharge = 1.0 },
	},
	-- 13. BANANA PEEL: v229 numbers, owner immune (was "grace").
	-- v329 (the owner: "you should be able to throw the banana and if it hits someone it knocks them back just a little though but
	-- if it doesn't it just hits the floor"): THROWN like the Fireball. Hits someone = a SMALL knock (14, lift 0.2: the Sword is
	-- 40, the Slam Hammer 38) and the peel is used up; misses = it lands and is the same slip trap there (same v328 model), set
	-- down 1.5x bigger (3.31 -> 4.97 studs wide) with the slip area scaled the same (radius 2.0 -> 3.0). Slip numbers unchanged.
	-- Bots still drop it ahead (phase "use").
	BananaPeel = {
		tool = "Banana Peel", kind = "throw", uses = 2, cooldown = 0.6, useTime = 0.25, chargeTime = 0.5, minCharge = 0.4,
		proj = { speedMin = 40, speedMax = 85, gravity = 60, radius = 0.6, life = 3.5, visual = "BananaPeelThrown", spin = 540,
			onHit = "peel", knock = 14, lift = 0.2, trail = Color3.fromRGB(255, 210, 30) },
		place = { kind = "banana", ahead = 3, armTime = 0.5, life = 30, radius = 3.0, slip = 38, lift = 0.15, stun = 0.9, maxPerOwner = 2,
			scale = 3.823, scaleY = 2.2 }, -- v330: the new 1.3-stud model is scaled to the same 4.97-wide placed peel (2 studs tall)
		action = "act_throw", ui = { action = "act_throw", rarity = "Common", verb = "small knock, or a slip trap where it lands" },
		color = Color3.fromRGB(250, 220, 70),
		desc = "Throw it (2 peels). Hit someone = a small knock back. Miss = it lands as a slip trap: whoever steps on it slides away. Never you.",
		anims = { idle = "HoldShared", charge = "ThrowCharge", fire = "ThrowRelease", use = "ThrowRelease", equip = "HoldSharedEquip" },
		sounds = { fire = "Throw", use = "Throw", hit = "Whoosh", equip = "Equip" },
		bot = { use = "self" },
	},
	-- 14. FREEZE RAY: v229 numbers. Frozen 1.5 s; the next hit shatters the ice (x1.4). Shielded = fizzle, charge kept.
	FreezeRay = {
		tool = "Freeze Ray", kind = "target", effect = "freeze", uses = 2, cooldown = 1.5, range = 45, coneDeg = 12,
		duration = 1.5, shatter = 1.4,
		action = "act_aim", ui = { action = "act_aim", rarity = "Rare", verb = "freeze them, then shatter the ice" },
		color = Color3.fromRGB(120, 220, 255),
		desc = "Freeze someone in a block of ice for 1.5 s. Hit the ice and it shatters, sending them flying - and their fresh cracks need a moment before ice can hold them again! 2 zaps.",
		anims = { idle = "HoldShared", use = "GunFire", equip = "HoldSharedEquip" },
		sounds = { use = "Zap", equip = "Equip" },
		bot = { use = "zap", range = 42 },
	},
}

-- v194 flight tables (same numbers as v229 for each ancestor): merged into Items[id].proj below, so the server
-- (authoritative hits), the aim arc, every client's projectile visual and the bots all fly the same numbers.
Defs.Ballistics = {
	Hookshot = { speedMin = 125, speedMax = 150, gravity = 0, assist = 1, cat = "straight", why = "Claw fired on a cable: straight line to the spot you point at." },
	Longbow = { speedMin = 60, speedMax = 175, gravity = 12, assist = 1, cat = "precise", why = "Arrow: fast and fin-stabilised. Slight visible arc, fully corrected." },
	Fireball = { speedMin = 45, speedMax = 95, gravity = 18, assist = 1, cat = "precise", why = "Magic fireball: magic carries it, a gentle sag that is fully corrected." },
	BlackHoleBomb = { speedMin = 45, speedMax = 90, gravity = 60, assist = 0.4, cat = "lob", why = "Grenade-style bomb: real grenade arc." },
	BananaPeel = { speedMin = 40, speedMax = 85, gravity = 60, assist = 0.4, cat = "lob", why = "v329 thrown peel: a soft lob like the bomb." },
	LaunchPad = { speedMin = 35, speedMax = 75, gravity = 65, assist = 0.4, cat = "lob", why = "v329 thrown pad: a heavier lob." },
}
for id, b in pairs(Defs.Ballistics) do
	local it = Defs.Items[id]
	local p = it and it.proj
	if p then
		p.speedMin, p.speedMax, p.gravity, p.assist, p.aimCat = b.speedMin, b.speedMax, b.gravity, b.assist, b.cat
	end
end

Defs.ByTool = {}
for id, d in pairs(Defs.Items) do
	d.id = id
	Defs.ByTool[d.tool] = id
end

function Defs.get(id) return Defs.Items[id] end
function Defs.idForTool(tool)
	if not tool then return nil end
	local a = tool:GetAttribute("ItemId")
	if a and Defs.Items[a] then return a end
	return Defs.ByTool[tool.Name]
end

Defs.Sounds = { -- every id checked live in this place (AssetTypeId 3, PreloadAsync Success, TimeLength > 0)
	Equip = { id = "rbxassetid://17208323435", vol = 0.45 },
	Unsheath = { id = "rbxassetid://9119742750", vol = 0.4 },
	BowDraw = { id = "rbxassetid://9125405369", vol = 0.35 },
	BowFire = { id = "rbxassetid://9114000974", vol = 0.55 },
	ArrowHit = { id = "rbxassetid://9113162463", vol = 0.6 },
	SwordSwing = { id = "rbxassetid://9120742729", vol = 0.5 },
	SwordHit = { id = "rbxassetid://9119746598", vol = 0.6 },
	CanOpen = { id = "rbxassetid://6315580910", vol = 0.55 },
	Drink = { id = "rbxassetid://9114172109", vol = 0.5 },
	PowerUp = { id = "rbxassetid://9116422213", vol = 0.45 },
	ShieldUp = { id = "rbxassetid://9116418035", vol = 0.4 },
	ShieldBlock = { id = "rbxassetid://9119072674", vol = 0.5 },
	Swap = { id = "rbxassetid://9116421550", vol = 0.55 },
	HitMarker = { id = "rbxassetid://87437544236708", vol = 0.3 },
	Whoosh = { id = "rbxassetid://9126229490", vol = 0.4 },
	Punch = { id = "rbxassetid://9117969687", vol = 0.6 },
	Pow = { id = "rbxassetid://9117969892", vol = 0.6 },
	Throw = { id = "rbxassetid://9126229490", vol = 0.45 },
	SnowHit = { id = "rbxassetid://9119312304", vol = 0.6 },
	Fire = { id = "rbxassetid://9114446852", vol = 0.5 },
	Boom = { id = "rbxassetid://9117982785", vol = 0.55 },
	Fuse = { id = "rbxassetid://9119165650", vol = 0.4 },
	TrapSnap = { id = "rbxassetid://121048689086757", vol = 0.6 },
	Flap = { id = "rbxassetid://9120776015", vol = 0.45 },
	Sling = { id = "rbxassetid://9119215650", vol = 0.55 },
	Warp = { id = "rbxassetid://9125648137", vol = 0.5 },
	Rocket = { id = "rbxassetid://12222065", vol = 0.5 },
	Pan = { id = "rbxassetid://9125782644", vol = 0.6 },
	BatHit = { id = "rbxassetid://9125380872", vol = 0.6 },
	Pickup = { id = "rbxassetid://17208319162", vol = 0.4 },
	ArrowWhoosh = { id = "rbxassetid://9113166206", vol = 0.35 },
	-- v107 (checked live in this place: AssetTypeId 3, PreloadAsync Success; loudness measured)
	Squeak = { id = "rbxassetid://9125994570", vol = 0.5 }, -- ProSoundEffects squeeze toy, 0.5 s
	Boing = { id = "rbxassetid://2772396665", vol = 0.38 }, -- cartoon jump boing, 0.8 s
	Reel = { id = "rbxassetid://9114452629", vol = 0.6 }, -- ProSoundEffects fishing reel, 1.3 s
	-- v111 (ProSoundEffects, checked live in this place: AssetTypeId 3, PreloadAsync Success)
	Chain = { id = "rbxassetid://9113763590", vol = 0.45 }, -- chain rattle, 0.9 s (grapple)
	Bubbles = { id = "rbxassetid://9112872239", vol = 0.5 }, -- small bubbles pop, 0.8 s
	BubblePop = { id = "rbxassetid://9113263647", vol = 0.45 }, -- balloon pop, 0.5 s
	Wind = { id = "rbxassetid://9114374049", vol = 0.5 }, -- airy whooshes, 2.2 s
	GravHum = { id = "rbxassetid://9125550012", vol = 0.4 }, -- slow pulsing energy hum (stopped when the well pops)
	Zap = { id = "rbxassetid://9114237487", vol = 0.45 }, -- v112 electric arcing (Lightning Staff)
	Thunder = { id = "rbxassetid://9126082854", vol = 0.35 }, -- v112 synth thunder crack
	Whip = { id = "rbxassetid://9113611449", vol = 0.5 }, -- v113 light whip crack (Lasso)
	Splat = { id = "rbxassetid://9117283181", vol = 0.55 }, -- v113 watery splat (Glue Bomb)
	Shrink = { id = "rbxassetid://9117869243", vol = 0.5 }, -- v113 power down (Shrink Ray)
	Drum = { id = "rbxassetid://9125514370", vol = 0.35, speed = 0.9 }, -- v113 tom drum single hit, -10 LUFS peak (Thunder Drum)
}

Defs.Anims = {
	R6 = {
		BatSwing = "rbxassetid://97756526655747",
		BowDraw = "rbxassetid://114205185379393",
		BowEquip = "rbxassetid://73413276146504",
		BowFire = "rbxassetid://126057539544937",
		BowIdle = "rbxassetid://84818351078376",
		BoxIdle = "rbxassetid://99341584175309",
		Drink = "rbxassetid://111889892023887",
		FeatherUse = "rbxassetid://85823298184446",
		GunEquip = "rbxassetid://95659442714361",
		GunFire = "rbxassetid://86895644613558",
		GunIdle = "rbxassetid://86409604307242",
		HammerSlam = "rbxassetid://131566131220537",
		HoldEquip = "rbxassetid://116284602648909",
		HoldIdle = "rbxassetid://99102198505126",
		LBowDraw = "rbxassetid://116936649256584",
		LBowEquip = "rbxassetid://103897330877436",
		LBowFire = "rbxassetid://108886293338625",
		LBowIdle = "rbxassetid://123584864271717",
		LSlingDraw = "rbxassetid://74697180944556",
		LSlingEquip = "rbxassetid://131684113063779",
		LSlingFire = "rbxassetid://137612276608781",
		LSlingIdle = "rbxassetid://77104442528547",
		Punch = "rbxassetid://134346064154728",
		ShieldBlock = "rbxassetid://113520980641499",
		ShieldEquip = "rbxassetid://103764976381160",
		ShieldIdle = "rbxassetid://106660350106837",
		SpearIdle = "rbxassetid://97088117549244",
		SpearThrust = "rbxassetid://135569406444629",
		SwordEquip = "rbxassetid://139698509123743",
		SwordIdle = "rbxassetid://106947771345217",
		SwordSlash1 = "rbxassetid://133036783858316",
		SwordSlash2 = "rbxassetid://93294264712633",
		ThrowCharge = "rbxassetid://139665218779670",
		ThrowEquip = "rbxassetid://98078565840178",
		ThrowIdle = "rbxassetid://73917839781222",
		ThrowRelease = "rbxassetid://137534543761710",
		HoldShared = "rbxassetid://90561316656933", -- v326 (the owner Oct 18): ONE shared item hold, keys ONLY the right shoulder (Action, loop)
		HoldSharedEquip = "rbxassetid://105768628908554", -- v326: its 0.3 s raise (Action2, right shoulder only)
	},
	R15 = {
		BatSwing = "rbxassetid://100194392427498",
		BowDraw = "rbxassetid://73430009201432",
		BowEquip = "rbxassetid://115805305186887",
		BowFire = "rbxassetid://110752903287156",
		BowIdle = "rbxassetid://104960996395535",
		BoxIdle = "rbxassetid://94968178337669",
		Drink = "rbxassetid://73808426274908",
		FeatherUse = "rbxassetid://126477690203894",
		GunEquip = "rbxassetid://102964363182835",
		GunFire = "rbxassetid://125909131951950",
		GunIdle = "rbxassetid://140502715542680",
		HammerSlam = "rbxassetid://114993850618247",
		HoldEquip = "rbxassetid://101880291586314",
		HoldIdle = "rbxassetid://110555180261912",
		LBowDraw = "rbxassetid://108814945239666",
		LBowEquip = "rbxassetid://79883811049932",
		LBowFire = "rbxassetid://94498829118503",
		LBowIdle = "rbxassetid://124093300934869",
		LSlingDraw = "rbxassetid://123496476127542",
		LSlingEquip = "rbxassetid://96924022542945",
		LSlingFire = "rbxassetid://134652239028077",
		LSlingIdle = "rbxassetid://138759861750269",
		Punch = "rbxassetid://83016303915761",
		ShieldBlock = "rbxassetid://104350781607690",
		ShieldEquip = "rbxassetid://96074295898778",
		ShieldIdle = "rbxassetid://114624412729470",
		SpearIdle = "rbxassetid://76519316906783",
		SpearThrust = "rbxassetid://72605161886030",
		SwordEquip = "rbxassetid://87901736652688",
		SwordIdle = "rbxassetid://133551626001931",
		SwordSlash1 = "rbxassetid://104993169141017",
		SwordSlash2 = "rbxassetid://107278817280429",
		ThrowCharge = "rbxassetid://91900084482488",
		ThrowEquip = "rbxassetid://82215949422261",
		ThrowIdle = "rbxassetid://76970815065310",
		ThrowRelease = "rbxassetid://109822983715711",
		HoldShared = "rbxassetid://110555180261912", -- v326: R15 stand-in (the game runs R6; the shared hold is authored for R6)
		HoldSharedEquip = "rbxassetid://101880291586314", -- v326
	},
}


-- ===================== [ItemsLab] the lab weapons (Tab items lab, lane B, Oct 15 2026) =====================
-- Six weapons from the owner's low-poly weapon pack, each with its own mechanic. kind = "lab": ItemClient leaves their input
-- alone (LabItemsClient drives them), v2 = true routes the server action to ItemHandler.v2Perform -> LabItemsServer.
-- Numbers are in each entry's `lab` table. Pushes go through ItemHandler.push (the game's knockback, untouched).
do
	local LAB = {
		ThunderBat = {
			-- v286 (the owner 4:05 PM Oct 15): a "crazy" melee keeps ammo and EVERY swing costs one, hit or miss (LabItemsServer)
			tool = "Thunder Bat", kind = "lab", v2 = true, uses = 6, cooldown = 1.0,
			action = "act_sword", ui = { action = "act_sword", rarity = "Epic", verb = "hold to charge, let go to SMASH" },
			color = Color3.fromRGB(255, 214, 40),
			desc = "Hold to charge, let go to swing. A full charge calls lightning on whoever you hit, with a shockwave and a chain to the next enemy. 6 swings, hit or miss.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", charge = "LabBatCharge", swing = { "LabBatSwing" } },
			sounds = { equip = "Equip" },
			lab = { mech = "thunderbat", chargeTime = 0.9, cooldown = 1.0, impact = 0.1, range = 9, arcDot = 0.15,
				knockMin = 30, knockMax = 56, liftMin = 0.4, liftMax = 0.6, ringRadius = 7, ringKnock = 26, chainRange = 14, chainKnock = 34 },
			bot = { use = "melee", range = 8 },
		},
		FrostAxe = {
			tool = "Frost Axe", kind = "lab", v2 = true, uses = 4, cooldown = 0.4,
			action = "act_throw", ui = { action = "act_throw", rarity = "Rare", verb = "throw it: it freezes, then comes back" },
			color = Color3.fromRGB(140, 215, 255),
			desc = "Throw it and it spins out and boomerangs back. On the way out it FREEZES whoever it hits for 1 s; on the way back it smashes them. 4 throws.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "LabAxeThrow" } },
			sounds = { equip = "Equip" },
			lab = { mech = "frostaxe", speedOut = 72, outTime = 0.5, speedBack = 80, maxFlight = 1.9, catchRadius = 3.5, catchCooldown = 0.35,
				hitRadius = 3.2, freeze = 1.0, shatter = 1.35, backKnock = 30, backLift = 0.35 },
			bot = { use = "melee", range = 30 },
		},
		ShadowKnife = {
			-- v286 (the owner 4:05 PM Oct 15): a "crazy" melee keeps ammo; the miss (the shadow dash) costs one too (LabItemsServer)
			tool = "Shadow Knife", kind = "lab", v2 = true, uses = 4, cooldown = 1.4,
			action = "act_dash", ui = { action = "act_dash", rarity = "Epic", verb = "blink behind someone and stab" },
			color = Color3.fromRGB(176, 92, 255),
			desc = "Click: blink BEHIND the nearest enemy in front of you and stab them back the way you came. Nobody close? A quick shadow dash. 4 uses (a dash counts).",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "LabKnifeStab" } },
			sounds = { equip = "Unsheath" },
			lab = { mech = "shadowknife", range = 24, coneDot = 0.55, behind = 3, stabDelay = 0.1, knock = 46, lift = 0.4, cooldown = 1.4,
				dashSpeed = 62, dashTime = 0.18, dashCooldown = 0.9 },
			bot = { use = "melee", range = 18 },
		},
		MagmaWrench = {
			tool = "Magma Wrench", kind = "lab", v2 = true, uses = 3, cooldown = 1.8,
			action = "act_slam", ui = { action = "act_slam", rarity = "Epic", verb = "SLAM: a line of fire geysers" },
			color = Color3.fromRGB(255, 110, 30),
			desc = "Wind up and SLAM: a line of 4 fire geysers bursts out in front of you and pops everyone it catches up into the air. 3 slams.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "LabWrenchSlam" } },
			sounds = { equip = "Equip" },
			lab = { mech = "magmawrench", windup = 0.38, count = 4, first = 4.5, gap = 4.6, step = 0.08, radius = 4.2, height = 9,
				knock = 34, lift = 0.95, cooldown = 1.8 },
			bot = { use = "melee", range = 14 },
		},
		-- (v360) CYCLONE MACHETE left the roster: a never-ending copy of the Slam Hammer's blast all around you.
		WindSword = {
			-- v286 (the owner 4:05 PM Oct 15): a basic melee = NO ammo, only its cooldown (was uses = 6); never runs out
			tool = "Wind Sword", kind = "lab", v2 = true, uses = 0, cooldown = 0.9,
			action = "act_wind", ui = { action = "act_wind", rarity = "Rare", verb = "slash a wind wave forward" },
			color = Color3.fromRGB(110, 235, 205),
			desc = "Slash: hits close up AND sends a wide wind wave forward that shoves everyone it passes. No ammo: just a cooldown.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "LabSwordSlash" } },
			sounds = { equip = "Unsheath" },
			lab = { mech = "windsword", impact = 0.08, range = 8, arcDot = 0.3, maxTargets = 3, knock = 34, lift = 0.4, cooldown = 0.9,
				waveSpeed = 70, waveRange = 42, waveHalfWidth = 5.5, waveHeight = 6, waveKnock = 30, waveLift = 0.3 },
			bot = { use = "melee", range = 16 },
		},
	}
	-- animations: the lab's own (uploaded R6 + R15 KeyframeSequences); until an id exists, a close existing one stands in
	local ANIM = {
		R6 = { LabBatIdle = "SwordIdle", LabBatCharge = "BatSwing", LabBatSwing = "BatSwing", LabAxeIdle = "SwordIdle", LabAxeThrow = "ThrowRelease",
			LabKnifeIdle = "SwordIdle", LabKnifeStab = "SpearThrust", LabWrenchIdle = "SwordIdle", LabWrenchSlam = "HammerSlam",
			LabSwordIdle = "SwordIdle", LabSwordSlash = "SwordSlash1", LabMacheteIdle = "SwordIdle", LabMacheteSpin = "SwordSlash1" },
	}
	ANIM.R15 = ANIM.R6
	local LAB_ANIM_IDS = { -- the lab's own KeyframeSequences (anims_spec_lab.json), uploaded + Approved Oct 15 2026
		R6 = { LabAxeIdle = "rbxassetid://89219471618534", LabAxeThrow = "rbxassetid://80893648294656", LabBatCharge = "rbxassetid://105453346201293", LabBatIdle = "rbxassetid://83635439612834", LabBatSwing = "rbxassetid://111466433028058", LabKnifeIdle = "rbxassetid://82957710528744", LabKnifeStab = "rbxassetid://109889176796481", LabMacheteIdle = "rbxassetid://115327758763962", LabMacheteSpin = "rbxassetid://102335050254715", LabSwordIdle = "rbxassetid://129254054314297", LabSwordSlash = "rbxassetid://132404485940502", LabWrenchIdle = "rbxassetid://138878629788734", LabWrenchSlam = "rbxassetid://120652649285973" },
		R15 = { LabAxeIdle = "rbxassetid://133781072694753", LabAxeThrow = "rbxassetid://93118975602294", LabBatCharge = "rbxassetid://123787586571611", LabBatIdle = "rbxassetid://130837138686870", LabBatSwing = "rbxassetid://138057186705635", LabKnifeIdle = "rbxassetid://99173019136387", LabKnifeStab = "rbxassetid://95982043239686", LabMacheteIdle = "rbxassetid://129594120313427", LabMacheteSpin = "rbxassetid://108463735494394", LabSwordIdle = "rbxassetid://93681942543567", LabSwordSlash = "rbxassetid://73418473661349", LabWrenchIdle = "rbxassetid://109318877669439", LabWrenchSlam = "rbxassetid://113702686938970" },
	}
	for rig, map in pairs(ANIM) do
		Defs.Anims[rig] = Defs.Anims[rig] or {}
		for name, stand in pairs(map) do
			if not Defs.Anims[rig][name] then Defs.Anims[rig][name] = LAB_ANIM_IDS[rig][name] or Defs.Anims[rig][stand] end
		end
	end
	Defs.Sounds = Defs.Sounds or {}
	local SND = {
		LabSwing = { id = "rbxassetid://9120742729", vol = 0.55 }, LabBatWhack = { id = "rbxassetid://9125380872", vol = 0.6 },
		LabZap = { id = "rbxassetid://9114277757", vol = 0.55 }, LabThunder = { id = "rbxassetid://9126082854", vol = 0.5 },
		LabArc = { id = "rbxassetid://9114237705", vol = 0.35 }, LabThrow = { id = "rbxassetid://9126229490", vol = 0.35 },
		LabFreeze = { id = "rbxassetid://9125611419", vol = 0.6 }, LabIceCrack = { id = "rbxassetid://9114858583", vol = 0.55 },
		LabBlink = { id = "rbxassetid://9125648137", vol = 0.45 }, LabStab = { id = "rbxassetid://9116197517", vol = 0.7 },
		LabClang = { id = "rbxassetid://9125672562", vol = 0.45 }, LabFire = { id = "rbxassetid://9117985933", vol = 0.55 },
		LabWind = { id = "rbxassetid://9120769331", vol = 0.45 }, LabWhirl = { id = "rbxassetid://9120769331", vol = 0.55 }, LabPow = { id = "rbxassetid://9117969892", vol = 0.45 },
	}
	for k, v in pairs(SND) do if not Defs.Sounds[k] then Defs.Sounds[k] = v end end
	Defs.LabOrder = { "ThunderBat", "FrostAxe", "ShadowKnife", "MagmaWrench", "WindSword" }
	for _, id in ipairs(Defs.LabOrder) do
		local d = LAB[id]
		d.id = id
		Defs.Items[id] = d
		Defs.ByTool[d.tool] = id
		local seen = false
		for _, o in ipairs(Defs.Order) do if o == id then seen = true end end
		if not seen then table.insert(Defs.Order, id) end
	end
end
-- ===================== [/ItemsLab] =====================
-- ===================== [ItemsLabR4] lab weapons, round 4 (Tab items lab, lane B, Oct 15 2026) =====================
-- Three more lab items in the same framework (kind = "lab", v2 = true): LabItemsR4Server adds their mechanics to
-- LabItemsServer's handler table, LabItemsR4Client drives them through LabItemsClient's extension hooks.
do
	local LAB4 = {
		BubbleWand = {
			tool = "Bubble Wand", kind = "lab", v2 = true, uses = 3, cooldown = 1.5,
			action = "act_aim", ui = { action = "act_aim", rarity = "Epic", verb = "blow a bubble that traps them and floats off" },
			color = Color3.fromRGB(255, 122, 217),
			desc = "Blow a big wobbly bubble. Whoever it touches gets trapped inside, lifted up and floated away for 1.5 s, then POP! They can wiggle the drift a little while they float. 3 bubbles.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "LabWandCast" } },
			sounds = { equip = "Equip" },
			lab = { mech = "bubblewand", castDelay = 0.15, speed = 30, range = 40, hitRadius = 3.4, trapTime = 1.5, rise = 7, riseTime = 0.5,
				drift = 6.5, escape = 5, popKnock = 24, popLift = 0.3, cooldown = 1.5 },
			bot = { use = "melee", range = 26 },
		},
		CometGauntlet = {
			tool = "Comet Gauntlet", kind = "lab", v2 = true, uses = 3, cooldown = 2.0,
			action = "act_slam", ui = { action = "act_slam", rarity = "Epic", verb = "LEAP to a pillar and crash down like a comet" },
			color = Color3.fromRGB(255, 150, 40),
			desc = "Leap high toward where you aim and crash down like a comet: a shockwave blasts everyone around where you land. Never jumps you into the water if there's ground ahead. 3 leaps.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "LabGauntletLeap" }, slam = "LabGauntletSlam" },
			sounds = { equip = "Equip" },
			lab = { mech = "comet", maxDist = 26, minDist = 6, stepDist = 2, upTol = 9, downTol = 14, flight = 0.55, flightPerStud = 0.012,
				apex = 7, apexPerStud = 0.15, maxFlight = 1.3, radius = 9, height = 7, knock = 36, lift = 0.55, cooldown = 2.0 },
			bot = { use = "melee", range = 16 },
		},
		SpringGlove = {
			-- v286 (the owner 4:05 PM Oct 15): a basic melee = NO ammo, only its cooldown (was uses = 5); never runs out
			tool = "Spring Glove", kind = "lab", v2 = true, uses = 0, cooldown = 1.1,
			action = "act_sword", ui = { action = "act_sword", rarity = "Rare", verb = "punch across the gap with a spring glove" },
			color = Color3.fromRGB(255, 70, 70),
			desc = "Click: a boxing glove shoots out on a spring and KAPOWs whoever is in its path, up to 16 studs away, even across the gap to the next pillar. No ammo: just a cooldown.",
			anims = { idle = "HoldShared", equip = "HoldSharedEquip", swing = { "LabGlovePunch" } },
			sounds = { equip = "Equip" },
			lab = { mech = "springglove", reach = 16, width = 2.6, outTime = 0.11, holdTime = 0.06, backTime = 0.18, maxTargets = 2,
				knock = 44, knock2 = 34, lift = 0.35, cooldown = 1.1 },
			bot = { use = "melee", range = 14 },
		},
	}
	local ANIM4 = { R6 = { LabWandIdle = "SwordIdle", LabWandCast = "ThrowRelease", LabGauntletIdle = "SwordIdle", LabGauntletLeap = "HammerSlam",
		LabGauntletSlam = "HammerSlam", LabGloveIdle = "SwordIdle", LabGlovePunch = "SpearThrust" } }
	ANIM4.R15 = ANIM4.R6
	local LAB4_ANIM_IDS = {
		R6 = { LabGauntletIdle = "rbxassetid://95428203383414", LabGauntletLeap = "rbxassetid://136644127967379", LabGauntletSlam = "rbxassetid://134428393253217", LabGloveIdle = "rbxassetid://73794377484213", LabGlovePunch = "rbxassetid://122884645686549", LabWandCast = "rbxassetid://109693751421492", LabWandIdle = "rbxassetid://128690542808031" },
		R15 = { LabGauntletIdle = "rbxassetid://74336269231475", LabGauntletLeap = "rbxassetid://122096684850468", LabGauntletSlam = "rbxassetid://110162765695524", LabGloveIdle = "rbxassetid://116062229217076", LabGlovePunch = "rbxassetid://131961200600966", LabWandCast = "rbxassetid://119983138606369", LabWandIdle = "rbxassetid://87845267118704" },
	}
	for rig, map in pairs(ANIM4) do
		Defs.Anims[rig] = Defs.Anims[rig] or {}
		for name, stand in pairs(map) do
			if not Defs.Anims[rig][name] then Defs.Anims[rig][name] = LAB4_ANIM_IDS[rig][name] or Defs.Anims[rig][stand] end
		end
	end
	Defs.LabOrderR4 = { "BubbleWand", "CometGauntlet", "SpringGlove" }
	Defs.LabOrder = Defs.LabOrder or {}
	for _, id in ipairs(Defs.LabOrderR4) do
		local d = LAB4[id]
		d.id = id
		Defs.Items[id] = d
		Defs.ByTool[d.tool] = id
		local seen, seenL = false, false
		for _, o in ipairs(Defs.Order) do if o == id then seen = true end end
		if not seen then table.insert(Defs.Order, id) end
		for _, o in ipairs(Defs.LabOrder) do if o == id then seenL = true end end
		if not seenL then table.insert(Defs.LabOrder, id) end
	end
end
-- ===================== [/ItemsLabR4] =====================
-- SHORT one-line descriptions (BackpackUI hover tooltip; the ItemsV2 receive card shows ui.verb).
Defs.ShortDesc = {}
for id, d in pairs(Defs.Items) do
	local v = d.ui and d.ui.verb or ""
	Defs.ShortDesc[id] = (v:sub(1, 1):upper() .. v:sub(2))
end

-- Owner safety (ITEMS-REBUILD rule 7): NO item ever affects its owner. v229 had Fireball / Gravity Bomb as "blast" and
-- Banana Peel as "grace"; the rebuild drops them all. (The Launch Pad still launches its owner if they CHOOSE to step on it:
-- that is the pad itself, not an AOE.) CombatUtil reads these through ItemDefs.
Defs.SelfGrace = 1.0
Defs.SelfAffect = {}
Defs.SelfLeaveR = {}

-- ===================== [ItemRevamp] the existing items' new look (Tab items lab, item revamp, Oct 15 2026) =====================
-- VISUALS ONLY: new use animations for the revamped items and the RevampFX look table. No mechanic, damage, knockback,
-- cooldown or uses value is touched (test_revamp.luau compares every item field before/after).
do
	local RVIDS = { ["R15"] = { ["RvDrink"] = "rbxassetid://120262538595665", ["RvGunFire"] = "rbxassetid://89208590539902", ["RvHammerSlam"] = "rbxassetid://72618405171062", ["RvHammerSlamB"] = "rbxassetid://93788066132284", ["RvLBowFire"] = "rbxassetid://105021582029660", ["RvPlace"] = "rbxassetid://74879330019939", ["RvSwordSlash1"] = "rbxassetid://115260769163984", ["RvSwordSlash2"] = "rbxassetid://123357418257026", ["RvThrowCharge"] = "rbxassetid://72389198730794", ["RvThrowRelease"] = "rbxassetid://120077489330316" }, ["R6"] = { ["RvDrink"] = "rbxassetid://82348952423984", ["RvGunFire"] = "rbxassetid://90016182554204", ["RvHammerSlam"] = "rbxassetid://139792576581415", ["RvHammerSlamB"] = "rbxassetid://85326216946440", ["RvLBowFire"] = "rbxassetid://120824558637419", ["RvPlace"] = "rbxassetid://138328884251830", ["RvSwordSlash1"] = "rbxassetid://98564309425304", ["RvSwordSlash2"] = "rbxassetid://78554426086757", ["RvThrowCharge"] = "rbxassetid://118747453949161", ["RvThrowRelease"] = "rbxassetid://96339958263064" } }
	local REMAP = { ["BananaPeel"] = { ["use"] = "RvPlace", ["charge"] = "RvThrowCharge", ["fire"] = "RvThrowRelease" }, ["BlackHoleBomb"] = { ["charge"] = "RvThrowCharge", ["fire"] = "RvThrowRelease" }, ["Fireball"] = { ["charge"] = "RvThrowCharge", ["fire"] = "RvThrowRelease" }, ["FreezeRay"] = { ["use"] = "RvGunFire" }, ["Hookshot"] = { ["fire"] = "RvGunFire" }, ["LaunchPad"] = { ["use"] = "RvPlace", ["charge"] = "RvThrowCharge", ["fire"] = "RvThrowRelease" }, ["Longbow"] = { ["fire"] = "RvLBowFire" }, ["SlamHammer"] = { ["swing"] = { "RvHammerSlamB" } }, ["SwapBlaster"] = { ["use"] = "RvGunFire" }, ["Sword"] = { ["swing"] = { "RvSwordSlash1", "RvSwordSlash2" } }, ["TurboSoda"] = { ["use"] = "RvDrink" } }
	for rig, t in pairs(RVIDS) do
		Defs.Anims[rig] = Defs.Anims[rig] or {}
		for n, idv in pairs(t) do Defs.Anims[rig][n] = idv end
	end
	for id, m in pairs(REMAP) do
		local d = Defs.Items[id]
		if d and d.anims then
			for k, v in pairs(m) do
				local names = type(v) == "table" and v or { v }
				local ok = true
				for _, n in ipairs(names) do if not (RVIDS.R6[n] and RVIDS.R15[n]) then ok = false end end
				if ok then d.anims[k] = v end
			end
		end
	end
	local C = Color3.fromRGB
	Defs.Revamp = {
		Sword = { color = C(53, 238, 255), hot = C(220, 255, 255), word = "SLASH!", tex = "streak", n = 12 },
		SlamHammer = { color = C(255, 138, 30), hot = C(255, 224, 122), word = "BONK!", tex = "glow", n = 16, bigAt = 30,
			slam = { color = C(255, 138, 30), hot = C(255, 224, 122), r = 8, at = 0.45, word = "SLAM!" },
			trailAnims = { "RvHammerSlamB" }, trailDur = 0.6 },
		Longbow = { color = C(107, 255, 142), hot = C(232, 255, 232), word = "THWACK!", tex = "star", n = 12, bigAt = 45 },
		Fireball = { color = C(255, 122, 26), hot = C(255, 224, 112), word = "BURN!", tex = "glow", n = 14,
			boom = { color = C(255, 106, 18), hot = C(255, 224, 112), word = "KABOOM!", tex = "glow" } },
		FreezeRay = { color = C(92, 242, 255), hot = C(232, 255, 255), word = "FROZEN!", tex = "snow", n = 14,
			zap = { color = C(92, 242, 255), hot = C(232, 255, 255), tex = "snow" } },
		Hookshot = { color = C(71, 240, 255), hot = C(232, 255, 255), word = "YOINK!", tex = "star", n = 12,
			grapple = { color = C(71, 240, 255), hot = C(255, 197, 49) } },
		SwapBlaster = { color = C(255, 72, 210), hot = C(255, 216, 244), word = "SWAP!", tex = "star", n = 12,
			swap = { color = C(255, 72, 210), color2 = C(71, 240, 255), word = "SWAP!" } },
		BlackHoleBomb = { color = C(162, 75, 255), hot = C(255, 184, 240), word = "SHLOOP!", tex = "glow", n = 14,
			gravity = { color = C(162, 75, 255), hot = C(255, 72, 210), word = "SHLOOP!" },
			boom = { color = C(162, 75, 255), hot = C(255, 156, 242), word = "BOOM!", tex = "glow", smoke = C(40, 20, 60) } },
		BananaPeel = { color = C(255, 214, 40), hot = C(255, 246, 200), word = "SLIP!", tex = "star", n = 10, placed = true },
		LaunchPad = { color = C(45, 245, 200), hot = C(224, 255, 246), word = "BOING!", tex = "star", n = 10, placed = true, pad = true },
		Shield = { color = C(71, 240, 255), hot = C(232, 255, 255), word = "BLOCKED!", tex = "star", n = 12, block = true },
		PhoenixFeather = { color = C(255, 130, 30), hot = C(255, 224, 112), word = "FLAP!", tex = "glow", n = 10, flap = true },
		GustFan = { color = C(140, 240, 255), hot = C(240, 255, 255), word = "WHOOSH!", tex = "streak", n = 10, gust = true },
		TurboSoda = { color = C(46, 200, 90), hot = C(184, 255, 200), word = "TURBO!", tex = "glow", n = 10, energy = true },
	}
end
-- ===================== [/ItemRevamp] =====================
-- ===================== [ItemOverhaul v360] the owner's overnight order (Oct 19 2026, 10:46 PM) =====================
-- "some lame items gotta go ... the sword was a good placeholder but now it's gonna be removed ... many items just are either
-- too overpowered or too weak ... I don't want it to lock on players". Plan: files/game/overnight-oct20/DESIGN-PLAN.md.
-- One block on top of the tables above (the numbers here win). Removed items leave the roster and their Tools go to
-- ServerStorage.SOPv360_Removed (kept whole, never deleted). Items are not saved anywhere, so no save changes.
do
	Defs.RemovedIds = { "Sword", "CycloneMachete" } -- v360: out of the roster (entries above removed; kept in SOPv360_Removed)
	local I = Defs.Items
	-- SPRING GLOVE: v360 made it the starter (everyone got it at GO). v367 (the owner 7:53 AM Oct 20: "nobody should start off with
	-- a weapon"): NO starter any more; it is a normal Common drop (weight 10) and counts in the 6-item cap. Unlimited, so it stays medium:
	-- knock 44 (+34 on a 2nd person) at 16 studs every 1.1 s -> 30 on ONE person at 13 studs every 1.3 s.
	local g = I.SpringGlove
	if g then
		g.starter = nil -- v367: nobody gets an item at GO (ItemsV2Server.giveStarter finds no starter and gives nothing)
		g.ui.rarity = "Common" -- v367: a normal drop (was "Starter", outside the drop pool)
		g.cooldown = 1.3
		g.lab.cooldown, g.lab.reach, g.lab.maxTargets, g.lab.knock, g.lab.knock2, g.lab.lift = 1.3, 13, 1, 30, 30, 0.3
		g.desc = "Click: a boxing glove shoots out on a spring and KAPOWs the first person in front of you, up to 13 studs away (even across a small gap). No ammo: just a cooldown."
		g.ui.verb = "punch them with a spring glove"
	end
	-- LONGBOW: the best single hit in the game was a Common with 5 arrows -> Rare, 4 arrows, 20-50
	local b = I.Longbow
	if b then
		b.uses = 4
		b.ui.rarity = "Rare"
		b.proj.knockMin, b.proj.knockMax = 20, 50
		b.desc = "Hold to draw, release to shoot. 4 arrows; a full draw flies far and hits hard."
	end
	-- FIREBALL: small nerf (a Common's blast was almost a blessing's): 24-50 -> 22-44
	if I.Fireball then I.Fireball.proj.blastMin, I.Fireball.proj.blastMax = 22, 44 end
	-- BLACK HOLE BOMB: an Epic's pop was weaker than a Common Fireball: 20-36 -> 24-42
	if I.BlackHoleBomb then I.BlackHoleBomb.proj.blastMin, I.BlackHoleBomb.proj.blastMax = 24, 42 end
	-- GUST FAN: too weak to push anyone off: gusts 9-17 -> 12-20, 3 s -> 4 s of wind (SOPMeterItem)
	local f = I.GustFan
	if f then
		f.gustMin, f.gustMax = 12, 20
		f.desc = "Hold to blow: everyone in front of you is pushed back in steady gusts. 4 s of wind."
	end
	-- THUNDER BAT: 56 + a 26 ring + a 34 chain, 6 times -> 4 swings, 28-46, no ring (Slam Hammer owns the ring), chain 26
	local t = I.ThunderBat
	if t then
		t.uses = 4
		t.lab.knockMin, t.lab.knockMax, t.lab.ringKnock, t.lab.ringRadius, t.lab.chainKnock = 28, 46, 0, 0, 26
		t.desc = "Hold to charge, let go to swing. A full charge calls lightning on whoever you hit and it jumps to the next enemy close to them. 4 swings, hit or miss."
		t.ui.verb = "hold to charge: lightning jumps to the next enemy"
	end
	-- SWAP BLASTER: no more auto-pick in a 9 deg cone (lock-on). It fires a slow purple orb; whoever it HITS swaps with you.
	local s = I.SwapBlaster
	if s then
		s.kind, s.chargeTime, s.minCharge, s.cooldown = "charge", 0.1, 1, 0.5
		s.range, s.coneDeg = nil, nil
		s.proj = { speedMin = 110, speedMax = 110, gravity = 0, assist = 1, aimCat = "straight", radius = 1.2, life = 1.0,
			ball = 1.5, ballColor = Color3.fromRGB(205, 120, 255), onHit = "swapshot",
			trail = Color3.fromRGB(71, 240, 255), glow = Color3.fromRGB(190, 90, 255) }
		s.anims.charge, s.anims.fire = s.anims.use, s.anims.use
		s.sounds.fire = s.sounds.use
		s.desc = "Aim and fire a swap orb: whoever it hits swaps places with you. You have to hit it! 1 shot."
		s.ui.verb = "shoot an orb: whoever it hits swaps with you"
		s.bot = { range = 90, minCharge = 1, maxCharge = 1 }
	end
	-- FREEZE RAY: no more auto-pick in a 12 deg cone. It fires a fast ice bolt; the first person it touches freezes
	-- (1.2 s, was 1.5), and their next hit shatters the ice (x1.4). The only freeze in the game.
	local z = I.FreezeRay
	if z then
		z.kind, z.chargeTime, z.minCharge = "charge", 0.1, 1
		z.range, z.coneDeg = nil, nil
		z.effect = nil
		z.duration = 1.2
		z.proj = { speedMin = 160, speedMax = 160, gravity = 0, assist = 1, aimCat = "straight", radius = 1.0, life = 55 / 160,
			ball = 0.9, ballColor = Color3.fromRGB(170, 240, 255), onHit = "freezebolt",
			trail = Color3.fromRGB(150, 235, 255), glow = Color3.fromRGB(120, 220, 255) }
		z.anims.charge, z.anims.fire = z.anims.use, z.anims.use
		z.sounds.fire = z.sounds.use
		z.desc = "Aim and zap an ice bolt: the first person it hits is frozen for 1.2 s, and their next hit shatters the ice and sends them flying. 2 zaps."
		z.ui.verb = "zap an ice bolt: frozen, then shatter"
		z.bot = { use = "zap", range = 50, minCharge = 1, maxCharge = 1 }
	end
	for _, id in ipairs({ "SwapBlaster", "FreezeRay" }) do
		local p = I[id] and I[id].proj
		if p then Defs.Ballistics[id] = { speedMin = p.speedMin, speedMax = p.speedMax, gravity = 0, assist = 1, cat = "straight", why = "v360 aimed shot (no lock-on)" } end
	end
	for id, d in pairs(I) do
		local v = d.ui and d.ui.verb or ""
		if Defs.ShortDesc then Defs.ShortDesc[id] = (v:sub(1, 1):upper() .. v:sub(2)) end
	end
	Defs.OverhaulVersion = 360
end
-- ===================== [/ItemOverhaul v360] =====================

-- ===================== [ItemOverhaul v361] reworks: every melee its own skill, no auto-target =====================
-- Plan: files/game/overnight-oct20/DESIGN-PLAN.md (Shadow Kunai, Comet Gauntlet, Wind Sword, Frost Axe).
do
	local I = Defs.Items
	-- SHADOW KUNAI (was Shadow Knife, which blinked behind the nearest enemy in a cone by itself = a lock-on). Now you AIM:
	-- throw a kunai; press again within 2.5 s to blink to it (behind whoever it hit, with a stab). The Judas blessing keeps
	-- "teleport behind who you aim at".
	local k = I.ShadowKnife
	if k then
		k.uses, k.cooldown = 3, 1.4
		k.action = "act_throw"
		k.ui.action, k.ui.verb = "act_throw", "throw a kunai, press again to blink to it"
		k.desc = "Throw a kunai straight where you aim (a small hit). Press again within 2.5 s to BLINK to it: behind whoever it hit, with a stab. 3 kunai."
		k.lab = { mech = "shadowknife", kunai = true, speed = 140, range = 50, hitRadius = 2.4, knock = 24, lift = 0.25, window = 2.5,
			behind = 3, stabDelay = 0.1, stabKnock = 30, stabLift = 0.4, cooldown = 1.4, rearm = 0.12, maxY = 0.35 }
		k.aim = { type = "shortfat", width = 0.34, length = 50, color = Color3.fromRGB(190, 120, 255) }
		k.bot = { use = "melee", range = 34 }
	end
	-- COMET GAUNTLET: the leap + landing blast was the Tank's Belly Flop blessing -> a COMET DASH: rocket up to 22 studs in a
	-- straight line (0.35 s); the first person you crash into is punched away (40); a small shockwave where you stop (r5, 18).
	-- Stops on the last ground ahead, so it never throws you into the water.
	local c = I.CometGauntlet
	if c then
		c.ui.verb = "DASH like a comet and punch whoever you hit"
		c.desc = "Rocket forward up to 22 studs like a comet: the first person you crash into gets punched away, and a small shockwave pops where you stop. Stops on the last ground ahead, never off into the water. 3 dashes."
		local L = c.lab
		L.dash = true
		L.maxDist, L.minDist, L.stepDist, L.upTol, L.downTol = 22, 3, 1, 4, 8
		L.flight, L.flightPerStud, L.apex, L.apexPerStud, L.maxFlight = 0.12, 0.0105, 0.8, 0.02, 0.6
		L.radius, L.height, L.knock, L.lift = 5, 5, 18, 0.3
		L.punchRadius, L.punchKnock, L.punchLift = 3.6, 40, 0.45
		c.aim = { type = "dash", width = 3, radius = 2.2, color = Color3.fromRGB(255, 170, 70) }
		c.bot = { use = "melee", range = 20 }
	end
	-- WIND SWORD: PARRY. Tap for a 0.35 s guard: anything that hits you then is cancelled and the attacker is blown away
	-- instead (shots too). Shield = hold to block; this = timing. Ready again in 0.8 s after a parry, 2.5 s after a whiff.
	local w = I.WindSword
	if w then
		w.cooldown = 2.5
		w.ui.verb = "PARRY: time it and the hit bounces back"
		w.desc = "Tap to PARRY: for a split second any item hit on you is cancelled and the attacker gets blasted away instead, even shots! Nail it and it's ready again fast; miss and wait 2.5 s. No ammo."
		w.lab = { mech = "windsword", parry = true, window = 0.35, reflectKnock = 40, reflectLift = 0.45, cooldown = 2.5, parryCooldown = 0.8 }
		w.bot = { use = "melee", range = 12 }
	end
	-- FROST AXE: a pure BOOMERANG (Freeze Ray is the only freeze now). Out: knock 20 + CHILL (40 % slower for 1.5 s);
	-- back: smash 30. 3 throws, 0.8 s.
	local a = I.FrostAxe
	if a then
		a.uses, a.cooldown = 3, 0.8
		a.lab.catchCooldown = 0.8
		a.lab.freeze, a.lab.shatter = 0, nil
		a.lab.outKnock, a.lab.outLift, a.lab.chill, a.lab.chillTime = 20, 0.15, 0.4, 1.5
		a.lab.backKnock, a.lab.backLift = 30, 0.35
		a.ui.verb = "throw it: it hits going out AND coming back"
		a.desc = "Throw it and it boomerangs: on the way out it knocks and CHILLS whoever it hits (slower for 1.5 s), and on the way back it smashes them again. 3 throws."
	end
	for id, d in pairs(I) do
		local v = d.ui and d.ui.verb or ""
		if Defs.ShortDesc then Defs.ShortDesc[id] = (v:sub(1, 1):upper() .. v:sub(2)) end
	end
	Defs.OverhaulVersion = 361
end
-- ===================== [/ItemOverhaul v361] =====================
-- ===================== [ItemOverhaul v362] new items: Firework Rocket + Rubber Ball =====================
-- DESIGN-PLAN batch 5. Both are aimed shots (no lock-on): what you see on the ground is where it goes.
do
	local I = Defs.Items
	-- FIREWORK ROCKET (Rare): fire a rocket straight ahead; at the end of its flight (or on a hit) it bursts into a
	-- 5-arm STAR of sparks. Everyone on an arm is knocked out along it. 3 rockets, 1.0 s.
	local sb = I.SwapBlaster
	I.FireworkRocket = {
		tool = "Firework Rocket", kind = "charge", uses = 3, cooldown = 1.0, chargeTime = 0.1, minCharge = 1,
		proj = { speedMin = 90, speedMax = 90, gravity = 0, assist = 1, aimCat = "straight", radius = 0.8, life = 45 / 90,
			visual = "FireworkRocketV362", onHit = "starburst", knockMin = 18, knockMax = 18, lift = 0.35,
			arms = 5, armLen = 8, armWidth = 1.7, armKnock = 22, armLift = 0.35, burstRadius = 2.4, burstHeight = 6,
			trail = Color3.fromRGB(255, 214, 90), glow = Color3.fromRGB(255, 120, 60) },
		action = "act_aim", ui = { action = "act_aim", rarity = "Rare", verb = "fire a rocket: it bursts into a 5-arm star" },
		color = Color3.fromRGB(255, 80, 70),
		desc = "Fire a rocket straight where you aim. At the end of its flight (or when it hits someone) it bursts into a 5-arm STAR of sparks that knocks everyone on the arms. 3 rockets.",
		anims = sb and table.clone(sb.anims) or { idle = "HoldShared", equip = "HoldSharedEquip" },
		sounds = { fire = "Rocket", hit = "Boom", equip = "Equip" },
		bot = { range = 44, min = 6, minCharge = 1, maxCharge = 1 },
	}
	-- RUBBER BALL (Common): a bouncy ball that bounces off pillars and the ground up to 3 times; every bounce before
	-- it hits someone makes the hit harder (26, +6 a bounce, max 44). Keeps 80 % of its speed per bounce. 3 balls, 0.7 s.
	local fb = I.Fireball
	I.RubberBall = {
		tool = "Rubber Ball", kind = "charge", uses = 3, cooldown = 0.7, chargeTime = 0.1, minCharge = 1,
		proj = { speedMin = 85 * 0.8 ^ 3, speedMax = 85, gravity = 0, assist = 1, aimCat = "straight", radius = 0.6, life = 0.6,
			visual = "RubberBallV362", onHit = "ricochet", bounces = 3, keep = 0.8, knockMin = 26, knockMax = 44, perBounce = 6, lift = 0.4,
			trail = Color3.fromRGB(255, 90, 160), glow = Color3.fromRGB(255, 120, 200) },
		action = "act_throw", ui = { action = "act_throw", rarity = "Common", verb = "bounce it off walls: trick shots hit harder" },
		color = Color3.fromRGB(255, 90, 160),
		desc = "Throw a bouncy ball: it bounces off pillars and the ground up to 3 times. Every NEW surface it banks off makes the hit harder - find fresh angles! 3 balls.",
		anims = fb and table.clone(fb.anims) or { idle = "HoldShared", equip = "HoldSharedEquip" },
		sounds = { fire = "Throw", hit = "Boing", equip = "Equip" },
		bot = { range = 50, min = 4, minCharge = 1, maxCharge = 1 },
	}
	-- this block runs after the tables above were built, so the two register themselves the same way
	for _, id in ipairs({ "FireworkRocket", "RubberBall" }) do
		local d = I[id]
		d.id = id
		Defs.ByTool[d.tool] = id
		local seen = false
		for _, o in ipairs(Defs.Order) do if o == id then seen = true end end
		if not seen then table.insert(Defs.Order, id) end
		Defs.Ballistics[id] = { speedMin = d.proj.speedMin, speedMax = d.proj.speedMax, gravity = 0, assist = 1, cat = "straight",
			why = id == "RubberBall" and "v362 bouncy ball: flies straight; full speed on the throw, 80 % kept per bounce." or "v362 rocket: flies straight to the burst point." }
		if Defs.ShortDesc then
			local v = d.ui.verb
			Defs.ShortDesc[id] = (v:sub(1, 1):upper() .. v:sub(2))
		end
	end
	Defs.OverhaulVersion = 362
end
-- ===================== [/ItemOverhaul v362] =====================
-- ===================== [ItemOverhaul v363] new items: Jelly Wall + Mirror Decoy =====================
-- DESIGN-PLAN batch 6 (placeables). Both are thrown (lob arc + what they become where they land); no lock-on.
do
	local I = Defs.Items
	local bp = I.BananaPeel
	local throwAnims = bp and table.clone(bp.anims) or { idle = "HoldShared", charge = "ThrowCharge", fire = "ThrowRelease", use = "ThrowRelease", equip = "HoldSharedEquip" }
	-- JELLY WALL (Rare): throw a jelly cube; where it lands a wobbly jelly WALL (8 wide x 6 tall) pops up across your throw for 6 s.
	-- It blocks shots, and anyone who runs or flies into it BOINGS back the way they came (saves you from a knock; traps others).
	I.JellyWall = {
		tool = "Jelly Wall", kind = "throw", uses = 2, cooldown = 1.0, useTime = 0.25, chargeTime = 0.5, minCharge = 0.4,
		proj = { speedMin = 30, speedMax = 62, gravity = 65, radius = 0.7, life = 3.5, visual = "JellyWallV363", spin = 240,
			onHit = "jelly", wallW = 8, wallH = 6, wallD = 1.4, wallTime = 6, bounceKnock = 30, bounceLift = 0.3, rebounce = 0.6,
			maxPerOwner = 2, trail = Color3.fromRGB(110, 255, 170) },
		action = "act_throw", ui = { action = "act_throw", rarity = "Rare", verb = "throw it: a jelly wall that blocks shots and bounces people back" },
		color = Color3.fromRGB(110, 255, 170),
		desc = "Throw it: a wobbly jelly wall pops up where it lands, across your throw, for 6 s. It blocks shots, and anyone who runs or flies into it bounces back the way they came. 2 walls.",
		anims = throwAnims,
		sounds = { fire = "Throw", use = "Throw", hit = "Boing", equip = "Equip" },
		bot = { range = 28, min = 6, minCharge = 0.5, maxCharge = 0.9 },
	}
	-- MIRROR DECOY (Rare): throw a hand mirror; where it lands a shiny mirror COPY of you appears and runs on the way you threw
	-- for 4 s. The first enemy to touch or hit it makes it POP: a confetti blast (r6) that knocks everyone near it (30). Never you.
	I.MirrorDecoy = {
		tool = "Mirror Decoy", kind = "throw", uses = 1, cooldown = 1.0, useTime = 0.25, chargeTime = 0.45, minCharge = 0.4,
		proj = { speedMin = 30, speedMax = 60, gravity = 65, radius = 0.6, life = 3.5, visual = "MirrorDecoyV363", spin = 360,
			onHit = "decoy", runTime = 4, runSpeed = 14, touch = 3.6, popRadius = 6, popKnock = 30, popLift = 0.4,
			trail = Color3.fromRGB(170, 230, 255) },
		action = "act_dash", ui = { action = "act_dash", rarity = "Rare", verb = "throw it: a mirror copy of you runs off and pops on whoever hits it" },
		color = Color3.fromRGB(170, 230, 255),
		desc = "Throw the mirror: a shiny copy of you appears where it lands and runs the path you just took for 4 s. The first enemy to touch or hit it makes it pop in a confetti blast that knocks everyone near it back. Never you.",
		anims = throwAnims,
		sounds = { fire = "Throw", use = "Throw", hit = "BubblePop", equip = "Equip" },
		bot = { range = 30, min = 8, minCharge = 0.5, maxCharge = 0.9 },
	}
	for _, id in ipairs({ "JellyWall", "MirrorDecoy" }) do
		local d = I[id]
		d.id = id
		Defs.ByTool[d.tool] = id
		local seen = false
		for _, o in ipairs(Defs.Order) do if o == id then seen = true end end
		if not seen then table.insert(Defs.Order, id) end
		Defs.Ballistics[id] = { speedMin = d.proj.speedMin, speedMax = d.proj.speedMax, gravity = d.proj.gravity, assist = 0.4, cat = "lob",
			why = id == "JellyWall" and "v363 jelly cube: a short heavy lob; the wall stands where it lands." or "v363 hand mirror: a short lob; the copy appears where it lands." }
		d.proj.assist, d.proj.aimCat = 0.4, "lob"
		if Defs.ShortDesc then
			local v = d.ui.verb
			Defs.ShortDesc[id] = (v:sub(1, 1):upper() .. v:sub(2))
		end
	end
	Defs.OverhaulVersion = 363
end
-- ===================== [/ItemOverhaul v363] =====================
-- ===================== [Overnight Nov 2 2026, job B] ExtraDefs hook =====================
-- New items register from their own ModuleScripts next to this one: every ModuleScript child of ItemSystem whose name starts
-- with "ExtraDefs_" returns function(Defs) that adds its entries the same way the blocks above do (Items, ByTool, Order,
-- Ballistics, ShortDesc). A broken extra module is skipped (warn) so the core roster always loads.
do
	-- ovnB qa2: on a client the extra modules could in theory replicate after the first require; wait briefly for the known ones.
	if game:GetService("RunService"):IsClient() then
		for _, n in ipairs({ "ExtraDefs_Combat", "ExtraDefs_Movement" }) do
			if not script.Parent:FindFirstChild(n) then pcall(function() script.Parent:WaitForChild(n, 3) end) end
		end
	end
	local ok, kids = pcall(function() return script.Parent:GetChildren() end)
	if ok and kids then
		table.sort(kids, function(a, b) return a.Name < b.Name end)
		for _, m in ipairs(kids) do
			if m:IsA("ModuleScript") and string.sub(m.Name, 1, 10) == "ExtraDefs_" then
				local okR, reg = pcall(require, m)
				if okR and type(reg) == "function" then
					local okC, err = pcall(reg, Defs)
					if not okC then warn("[ItemDefs] " .. m.Name .. " failed: " .. tostring(err)) end
				else
					warn("[ItemDefs] " .. m.Name .. " did not load: " .. tostring(reg))
				end
			end
		end
	end
end
-- ===================== [/ExtraDefs hook] =====================
-- Nov 12 (Tab, overnight lead): the OG Shield is a FORWARD BARRIER while ReplicatedStorage.ShieldBarrierNov12 is true (MeterItemServer,
-- CombatUtil.barrierBlocks). Its words say exactly what the code does: front only, durability, shatters, recharges.
do
	local ok, sw = pcall(function() return game:GetService("ReplicatedStorage"):FindFirstChild("ShieldBarrierNov12") end)
	local s = Defs.Items and Defs.Items.Shield
	if ok and sw and sw:IsA("BoolValue") and sw.Value and s then
		s.ui.verb = "hold to block hits from the front"
		s.desc = "Hold to raise a big see-through wall in front of you. It blocks hits and shots from the front; hits from behind or the side still get you. It cracks as it blocks and shatters at 0, then recharges. You move slower while it's up."
		s.bot = { use = "defend", hold = { 1.6, 2.8 }, minMeter = 45 }
	end
end
return Defs
````

## s0056-part-1

Path: `ReplicatedStorage/ItemSystem/ItemFXNov11.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `2cb11b16fcf068253ad6b2a2f3ba034a992ee46d5ab71c06bfea3791cb77196d`.

````lua
-- ItemFXNov11 (Tab, Nov 11 2026, SOP Test): the polished look + sound for the five Nov 11 item models
-- (Soap Bar, Hover Board, Decoy Duck, Bridge Roll, Rolling Log). Behind ReplicatedStorage.ItemFXNov11 (BoolValue):
-- true = these effects; false = every caller falls back to its own v1044 code, exactly.
-- Called from the item clients (PillarItemsNov9Client, MovementItemsClient, PillarItems11CClient, PillarItems11DClient) and
-- from ItemFXNov11Client (held-item equip pop + idle bob). LOOK + SOUND ONLY: no gameplay value is read or changed here.
-- Built only from textures already in the place (bubble, feather, burst, ring, foam ring, sparkle, puff, glow, streak),
-- plain parts, and the game's own sound library (ItemDefs.Sounds). Short, chunky, sunny: low LightEmission so colours stay
-- clean under the arena's bright light, ZOffset kept small so nothing sits over the damage % tags.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local IS = RS:WaitForChild("ItemSystem")
local FX = require(IS:WaitForChild("LabFX"))

local M = {}
local C = Color3.fromRGB
local WHITE, NAVY, GOLD, PEARL = Color3.new(1, 1, 1), C(30, 42, 74), C(245, 183, 59), C(243, 246, 251)
local AQUA, AQUA2, CYAN, CYANHOT = C(170, 236, 242), C(120, 214, 232), C(54, 214, 231), C(205, 250, 255)
local WOOD, WOOD2, WOODLT, BARK, DUST, DUST2 = C(176, 120, 72), C(140, 92, 56), C(236, 206, 152), C(120, 78, 46), C(244, 234, 214), C(214, 196, 168)
M.TEX = {
	glow = "rbxassetid://115262059642167", streak = "rbxassetid://97065097549905", smoke = "rbxassetid://96133699881625",
	bubble = "rbxassetid://81434648127336", feather = "rbxassetid://93624976240149", burst = "rbxassetid://122297289894991",
	ring = "rbxassetid://96543115647296", star4 = "rbxassetid://99065666106233", softglow = "rbxassetid://92572439839617",
	foamring = "rbxassetid://99331804061302", ripple = "rbxassetid://108341852418180", sparkle = "rbxassetid://112381050041303",
	drop = "rbxassetid://102205518711597",
}
local T = M.TEX
M.stats = { fx = {} }

function M.on()
	local v = RS:FindFirstChild("ItemFXNov11")
	return v ~= nil and v:IsA("BoolValue") and v.Value == true
end
local function low() return FX.lowFx and FX.lowFx() or false end
local function now() return os.clock() end
local function count(k) M.stats.fx[k] = (M.stats.fx[k] or 0) + 1 end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude > 0.05 then return f.Unit end return fb or Vector3.new(0, 0, -1) end
local function sound(name, at, vol, pitch, len) pcall(FX.sound, name, at, vol, pitch, len) end
local function tw(o, t, props, style, dir, rep, rev)
	local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out, rep or 0, rev or false), props)
	x:Play()
	return x
end
local function folder() local ok, f = pcall(FX.folder) if ok and f then return f end return Workspace end
local function NS(...)
	local a = { ... }
	if #a == 2 then return NumberSequence.new({ NumberSequenceKeypoint.new(0, a[1]), NumberSequenceKeypoint.new(1, a[2]) }) end
	local k = {}
	for i = 1, #a, 2 do table.insert(k, NumberSequenceKeypoint.new(a[i], a[i + 1])) end
	return NumberSequence.new(k)
end
local function CS(a, b) return ColorSequence.new(a, b or a) end
local function P(props)
	local p = Instance.new("Part")
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	local ball = props.Shape == Enum.PartType.Ball
	for k, v in pairs(props) do if k ~= "Parent" and not (ball and k == "Shape") then p[k] = v end end
	if ball then local sm = Instance.new("SpecialMesh") sm.MeshType = Enum.MeshType.Sphere sm.Parent = p end
	p.Parent = props.Parent or folder()
	return p
end
M.P = P

-- one particle emitter, configured from a small table; emits n at once (or keeps a rate when o.rate is given)
local function emitter(parent, o)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = o.tex or T.glow
	pe.Color = o.cs or CS(o.c1 or WHITE, o.c2 or o.c1 or WHITE)
	pe.LightEmission = o.light or 0
	pe.LightInfluence = o.inf or 0
	pe.Size = o.size or NS(o.s0 or 1, o.s1 or 0)
	pe.Transparency = o.tr or NS(o.t0 or 0, 1)
	local life = o.life or 0.5
	pe.Lifetime = NumberRange.new(life * 0.7, life * 1.3)
	local sp = o.speed or 10
	pe.Speed = NumberRange.new(sp * (o.spMin or 0.45), sp)
	pe.SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180)
	pe.Acceleration = o.accel or Vector3.zero
	pe.Drag = o.drag or 3
	pe.Rotation = o.rot or NumberRange.new(0, 360)
	pe.RotSpeed = o.rotSpeed or NumberRange.new(-120, 120)
	pe.EmissionDirection = o.dir or Enum.NormalId.Top
	pe.ZOffset = o.z or 0.3
	if o.orient then pe.Orientation = o.orient end
	if o.squash then pe.Squash = o.squash end
	if o.locked then pe.LockedToPart = true end
	if o.shape then pe.Shape = o.shape end
	pe.Rate = 0
	pe.Enabled = false
	pe.Parent = parent
	if o.rate then pe.Rate = low() and o.rate * 0.4 or o.rate pe.Enabled = true end
	return pe
end
M.emitter = emitter
-- a one-shot burst at a point (Vector3 or CFrame)
local function burst(at, o)
	o = o or {}
	local n = o.n or 10
	if low() then n = math.max(1, math.ceil(n * 0.4)) end
	local a = Instance.new("Attachment")
	if typeof(at) == "CFrame" then a.WorldCFrame = at else a.WorldPosition = at end
	a.Parent = Workspace.Terrain
	local pe = emitter(a, o)
	if n > 0 then pe:Emit(n) end
	Debris:AddItem(a, (o.life or 0.5) * 1.4 + 0.3)
	return a
end
M.burst = burst
-- a flat textured ring on the ground that grows and fades (one particle, so it is always round and soft-edged)
local function groundRing(pos, o)
	o = o or {}
	local a = Instance.new("Attachment")
	a.WorldPosition = pos + Vector3.new(0, 0.12, 0)
	a.Parent = Workspace.Terrain
	local pe = emitter(a, { tex = o.tex or T.ring, c1 = o.c or WHITE, size = NS(0, o.r0 or 1, 1, o.r1 or 6), tr = NS(0, o.t0 or 0.15, 0.6, o.t0 and math.min(1, o.t0 + 0.25) or 0.4, 1, 1),
		life = o.life or 0.35, speed = 0, spread = 0, drag = 0, rot = NumberRange.new(0, 360), rotSpeed = NumberRange.new(0, 0), light = o.light or 0, z = 0 })
	pe.Lifetime = NumberRange.new(o.life or 0.35)
	pe.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	pe.Speed = NumberRange.new(0.001)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.SpreadAngle = Vector2.new(0, 0)
	pe:Emit(1)
	Debris:AddItem(a, (o.life or 0.35) + 0.3)
end
M.groundRing = groundRing
local function light(pos, color, bright, range, dur)
	local a = Instance.new("Attachment")
	a.WorldPosition = pos
	a.Parent = Workspace.Terrain
	local l = Instance.new("PointLight")
	l.Color = color l.Brightness = bright l.Range = range l.Shadows = false
	l.Parent = a
	tw(l, dur, { Brightness = 0 })
	Debris:AddItem(a, dur + 0.05)
end
M.light = light
-- a puff of chunky cartoon dust (the place's puff texture), soft and sunlit
local function dust(pos, k, c1, c2, n)
	k = k or 1
	burst(pos, { tex = T.smoke, c1 = c1 or DUST, c2 = c2 or DUST2, n = n or 6, size = NS(0, 1.2 * k, 0.4, 2.6 * k, 1, 3.4 * k), tr = NS(0, 0.15, 0.6, 0.45, 1, 1),
		life = 0.65, speed = 9 * k, spread = 75, drag = 4, accel = Vector3.new(0, 3, 0), inf = 0.35, rotSpeed = NumberRange.new(-40, 40), z = 0 })
end
M.dust = dust
-- small wood chips: a few tiny local parts tossed by physics (client-only, gone in under a second)
local chipsAlive = 0
local function chips(pos, dir, n, color)
	if low() then n = math.ceil(n * 0.4) end
	for _ = 1, n do
		if chipsAlive > 24 then return end
		chipsAlive += 1
		local s = 0.18 + math.random() * 0.22
		local p = Instance.new("Part")
		p.Size = Vector3.new(s * 1.8, s * 0.5, s)
		p.Color = (math.random() < 0.5) and (color or WOOD) or WOODLT
		p.Material = Enum.Material.SmoothPlastic
		p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false p.Massless = true
		p.CFrame = CFrame.new(pos) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
		p.Parent = folder()
		local side = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 14
		p.AssemblyLinearVelocity = (dir or Vector3.zero) * 6 + side + Vector3.new(0, 14 + math.random() * 10, 0)
		p.AssemblyAngularVelocity = Vector3.new(math.random(-15, 15), math.random(-15, 15), math.random(-15, 15))
		task.delay(0.55, function() if p.Parent then tw(p, 0.2, { Transparency = 1, Size = p.Size * 0.4 }) end end)
		task.delay(0.8, function() chipsAlive -= 1 if p.Parent then p:Destroy() end end)
	end
end
M.chips = chips
local function sparkles(pos, c, n, r)
	burst(pos, { tex = T.star4, c1 = WHITE, c2 = c or GOLD, n = n or 5, size = NS(0, 0.2, 0.25, (r or 1) * 0.9, 1, 0), tr = NS(0, 0, 0.7, 0.1, 1, 1), life = 0.45, speed = 9 * (r or 1), spread = 180, drag = 5, rotSpeed = NumberRange.new(-60, 60), light = 0.15, z = 0.4 })
end
M.sparkles = sparkles

-- ===================== SOAP BAR =====================
-- held -> thrown: a spinning soap with a stream of real-looking bubbles and a soft aqua glint behind it; on landing a sudsy
-- splash (bubbles + foam puffs + a foam ring) and a squishy squeak. The soapy pillar: a glossy aqua puddle with a foam rim
-- that wobbles, bubbles rising off it, a sparkle glint now and then; it blinks out at the end.
local function soapMesh()
	local lib = RS:FindFirstChild("N9Meshes")
	local src = lib and lib:FindFirstChild("soap")
	if src and src:IsA("MeshPart") then
		local ok, m = pcall(function() return src:Clone() end)
		if ok and m then
			m.Anchored = true m.CanCollide = false m.CanQuery = false m.CanTouch = false m.CastShadow = false
			m.Parent = folder()
			return m, src:GetAttribute("Off") or Vector3.zero
		end
	end
	local p = P({ Size = Vector3.new(1.5, 0.9, 1.1), Color = AQUA, Shape = Enum.PartType.Ball })
	return p, Vector3.zero
end
function M.soapThrow(char, from, land, Tt)
	count("soapThrow")
	local bar, off = soapMesh()
	local s0 = bar.Size
	local g = Workspace.Gravity
	local v0 = Vector3.new((land.X - from.X) / Tt, (land.Y + 0.6 - from.Y + 0.5 * g * Tt * Tt) / Tt, (land.Z - from.Z) / Tt)
	local t0 = now()
	local me = char == Players.LocalPlayer.Character
	sound("Throw", from, me and 0.7 or 0.9, 1.15)
	sound("Squeak", from, 0.35, 1.5)
	-- bubbles stream off the bar (LockedToPart off, so they hang in the air behind it)
	local a = Instance.new("Attachment") a.Parent = bar
	local trailBub = emitter(a, { tex = T.bubble, c1 = WHITE, c2 = AQUA, size = NS(0, 0.25, 0.3, 0.55, 1, 0.1), tr = NS(0, 0.05, 0.75, 0.15, 1, 1), life = 0.55, speed = 2.5, spread = 180, drag = 2,
		accel = Vector3.new(0, 3, 0), rotSpeed = NumberRange.new(-30, 30), rate = 26, z = 0.2 })
	local a2 = Instance.new("Attachment") a2.Parent = bar
	local glint = emitter(a2, { tex = T.softglow, c1 = AQUA, size = NS(1.5, 0.5), tr = NS(0.55, 1), life = 0.18, speed = 0, spread = 0, rate = 30, light = 0.25, z = -0.2 })
	burst(from, { tex = T.bubble, c1 = WHITE, c2 = AQUA, n = 5, size = NS(0, 0.3, 0.4, 0.5, 1, 0.1), tr = NS(0, 0.05, 0.8, 0.2, 1, 1), life = 0.45, speed = 8, spread = 60, drag = 3 })
	local cn
	cn = RunService.RenderStepped:Connect(function()
		local t = math.min(now() - t0, Tt)
		local p = from + v0 * t - Vector3.new(0, 0.5 * g * t * t, 0)
		local k = t / Tt
		-- squash-and-stretch along the flight: stretched leaving the hand, round at the top, stretched again coming down
		local st = 1 + 0.18 * math.abs(math.cos(k * math.pi))
		bar.Size = Vector3.new(s0.X * st, s0.Y / st, s0.Z / math.sqrt(st))
		bar.CFrame = CFrame.new(p) * CFrame.Angles(t * 13, t * 8, 0) * CFrame.new(off) * CFrame.Angles(0, math.pi, 0)
		if now() - t0 >= Tt then
			cn:Disconnect()
			trailBub.Enabled = false glint.Enabled = false
			bar.Transparency = 1
			a.Parent = Workspace.Terrain a.WorldPosition = p a2:Destroy()
			Debris:AddItem(a, 1)
			Debris:AddItem(bar, 0.05)
			M.soapSplash(land)
		end
	end)
end
function M.soapSplash(land)
	local at = land + Vector3.new(0, 0.4, 0)
	sound("Splat", land, 0.85, 1.25)
	sound("Bubbles", land, 0.9, 1.1)
	burst(at, { tex = T.bubble, c1 = WHITE, c2 = AQUA, n = 16, size = NS(0, 0.35, 0.25, 0.9, 1, 0.2), tr = NS(0, 0, 0.8, 0.2, 1, 1), life = 0.8, speed = 22, spread = 70, drag = 4, accel = Vector3.new(0, -10, 0), rotSpeed = NumberRange.new(-30, 30) })
	burst(at, { tex = T.smoke, c1 = WHITE, c2 = AQUA, n = 7, size = NS(0, 1.0, 0.35, 2.4, 1, 2.8), tr = NS(0, 0.05, 0.6, 0.35, 1, 1), life = 0.5, speed = 14, spread = 85, drag = 6, inf = 0.2, rotSpeed = NumberRange.new(-40, 40) })
	groundRing(land, { tex = T.foamring, c = WHITE, r0 = 2, r1 = 9, life = 0.45 })
	sparkles(at + Vector3.new(0, 0.6, 0), AQUA, 4, 1.1)
end
local soapFx = {}
function M.soap(model, center, r, life)
	count("soap")
	if soapFx[model] then soapFx[model]() end
	local top = center + Vector3.new(0, 0.09, 0)
	local rr = math.max(2, r - 0.6)
	local dead = false
	local parts = {}
	-- the puddle: a pale aqua film + a glossy sheen on top (it catches the sun), wiped open from the middle
	local disc = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.14, 2, 2), CFrame = CFrame.new(top) * CFrame.Angles(0, 0, math.rad(90)), Color = C(214, 246, 250), Material = Enum.Material.SmoothPlastic, Transparency = 0.32, Reflectance = 0.15 })
	local gloss = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.16, 1.6, 1.6), CFrame = CFrame.new(top + Vector3.new(0, 0.02, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = WHITE, Material = Enum.Material.Glass, Transparency = 0.55, Reflectance = 0.3 })
	table.insert(parts, disc) table.insert(parts, gloss)
	tw(disc, 0.35, { Size = Vector3.new(0.14, rr * 2, rr * 2) }, Enum.EasingStyle.Back)
	tw(gloss, 0.4, { Size = Vector3.new(0.16, rr * 1.7, rr * 1.7) }, Enum.EasingStyle.Back)
	-- the foam rim: chunky white suds blobs around the edge (they bounce in, then breathe gently)
	local n = low() and 8 or 14
	for k = 1, n do
		local ang = k / n * math.pi * 2 + math.random() * 0.2
		local q = center + Vector3.new(math.cos(ang) * (rr - 0.4), 0.35, math.sin(ang) * (rr - 0.4))
		local s = 0.9 + math.random() * 0.7
		local b = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.1, 0.1, 0.1), CFrame = CFrame.new(q), Color = (k % 3 == 0) and C(226, 248, 252) or WHITE, Material = Enum.Material.SmoothPlastic })
		table.insert(parts, b)
		task.delay(k * 0.012, function()
			if dead then return end
			tw(b, 0.35, { Size = Vector3.new(1.9, 1.05, 1.9) * s }, Enum.EasingStyle.Back).Completed:Connect(function()
				if dead then return end
				tw(b, 0.9 + math.random() * 0.4, { Size = Vector3.new(1.7, 1.2, 1.7) * s }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
			end)
		end)
	end
	-- bubbles rising off the puddle + a sparkle glint now and then
	local emitPart = P({ Size = Vector3.new(rr * 1.6, 0.1, rr * 1.6), CFrame = CFrame.new(top + Vector3.new(0, 0.25, 0)), Transparency = 1 })
	table.insert(parts, emitPart)
	local bub = emitter(emitPart, { tex = T.bubble, c1 = WHITE, c2 = AQUA, size = NS(0, 0.15, 0.2, 0.6, 0.85, 0.75, 1, 0), tr = NS(0, 0.05, 0.85, 0.15, 1, 1), life = 1.3, speed = 2.2, spread = 25, drag = 0.6,
		accel = Vector3.new(0, 2.2, 0), rotSpeed = NumberRange.new(-20, 20), rate = 9, z = 0.1 })
	local glints = emitter(emitPart, { tex = T.star4, c1 = WHITE, size = NS(0, 0, 0.5, 0.7, 1, 0), tr = NS(0, 0), life = 0.35, speed = 0, spread = 0, rate = 2.5, rotSpeed = NumberRange.new(0, 0), z = 0.2 })
	sound("Bubbles", center, 1.1, 0.85)
	groundRing(center, { tex = T.ripple, c = WHITE, r0 = 2, r1 = rr * 2.1, life = 0.5, t0 = 0.2 })
	local function stop()
		if dead then return end
		dead = true
		soapFx[model] = nil
		bub.Enabled = false glints.Enabled = false
		for _, x in ipairs(parts) do
			if x ~= emitPart then tw(x, 0.35, { Transparency = 1, Size = x.Size * Vector3.new(1, 0.3, 1) }) end
			Debris:AddItem(x, 1.4)
		end
		burst(center + Vector3.new(0, 0.5, 0), { tex = T.bubble, c1 = WHITE, c2 = AQUA, n = 8, size = NS(0, 0.4, 1, 0), tr = NS(0.1, 1), life = 0.5, speed = 10, spread = 70, drag = 3 })
		sound("BubblePop", center, 0.4, 1.4)
	end
	soapFx[model] = stop
	-- the last 1.2 s: the film blinks so players can see it is about to dry up
	task.delay(math.max(0, life - 1.2), function()
		for k = 1, 6 do
			if dead then return end
			disc.Transparency = (k % 2 == 1) and 0.7 or 0.32
			gloss.Transparency = (k % 2 == 1) and 0.85 or 0.55
			task.wait(0.2)
		end
	end)
	task.delay(life, stop)
end
-- while you slide on soap: a few bubbles + a suds puff at your feet (replaces the generic glow dot)
function M.slide(pos)
	burst(pos, { tex = T.bubble, c1 = WHITE, c2 = AQUA, n = 2, size = NS(0, 0.25, 0.3, 0.45, 1, 0.1), tr = NS(0, 0.1, 0.8, 0.2, 1, 1), life = 0.55, speed = 4, spread = 60, drag = 2, accel = Vector3.new(0, 3, 0) })
end

-- ===================== HOVER BOARD (ridden) =====================
-- the old blue glow rings + cores sat in the middle of the new board's thruster pods (and poked through its sides), so with
-- this switch on they are hidden; each pod gets a clean cyan nozzle glow, a short downward thrust jet and a soft halo; wind
-- streaks + a cyan ribbon trail show speed; hop-on is a burst (ring + puff + sparkles + a brief light), hop-off a puff.
function M.boardRide(m, char, root, dur, parts, glows, shimmer, bm)
	count("boardRide")
	local deck = parts[1] and parts[1].p
	if not deck then return end
	-- hide the old rings/cores and their shimmer
	local hide = {}
	for _, g in ipairs(glows or {}) do hide[g] = true end
	for _, q in ipairs(parts) do if hide[q.p] then q.tr = 1 q.p.Transparency = 1 end end
	for _, pe in ipairs(shimmer or {}) do pe.Enabled = false pe:Destroy() end
	if shimmer then table.clear(shimmer) end
	local lowfx = low()
	local yN = bm and -1.24 or -0.55 -- just under the new mesh's thruster pods (their bottoms sit ~1.2 below the deck line)
	local live = {}
	for _, z in ipairs({ -1.55, 1.55 }) do
		-- nozzle glow disc (rides with the board through the shared parts list)
		local d = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.06, 0.95, 0.95), Color = CYANHOT, Material = Enum.Material.Neon, Transparency = 1, Parent = m })
		table.insert(parts, { p = d, off = CFrame.new(0, yN, z) * CFrame.Angles(0, 0, math.rad(90)), tr = 0.08 })
		local ring2 = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.05, 1.25, 1.25), Color = CYAN, Material = Enum.Material.Neon, Transparency = 1, Parent = m })
		table.insert(parts, { p = ring2, off = CFrame.new(0, yN + 0.02, z) * CFrame.Angles(0, 0, math.rad(90)), tr = 0.45 })
		-- thrust jet: a short soft cone of cyan light pushed straight down, plus a halo (both locked to the nozzle)
		local jet = emitter(d, { tex = T.glow, cs = ColorSequence.new({ ColorSequenceKeypoint.new(0, CYANHOT), ColorSequenceKeypoint.new(1, CYAN) }), size = NS(0, 0.75, 1, 0.1), tr = NS(0, 0.15, 1, 1),
			life = 0.16, speed = 11, spread = 6, drag = 0, light = 0.6, rate = lowfx and 0 or 38, z = 0 })
		jet.EmissionDirection = Enum.NormalId.Left -- the disc's axis points down after the 90 deg turn
		local halo = emitter(d, { tex = T.softglow, c1 = CYAN, size = NS(2.1, 1.6), tr = NS(0.62, 1), life = 0.12, speed = 0, spread = 0, rate = 24, light = 0.35, locked = true, z = -0.3, rotSpeed = NumberRange.new(0, 0) })
		table.insert(live, jet) table.insert(live, halo)
	end
	-- wind streaks (speed lines): a box of space around the rider that leaves short white streaks flying backwards
	local box = P({ Size = Vector3.new(4.5, 3.5, 3), Transparency = 1, Parent = m })
	table.insert(parts, { p = box, off = CFrame.new(0, 2.6, -0.5), tr = 1 })
	local wind = emitter(box, { tex = T.streak, c1 = WHITE, size = NS(0, 0.55, 1, 0.3), tr = NS(0, 1, 0.25, 0.5, 1, 1), life = 0.22, speed = 18, spMin = 0.8, spread = 2, drag = 0, z = 0.1,
		orient = Enum.ParticleOrientation.VelocityParallel, rotSpeed = NumberRange.new(0, 0), rot = NumberRange.new(0, 0) })
	wind.EmissionDirection = Enum.NormalId.Back
	-- cyan ribbon off the tail (one trail, wider and cleaner than the two thin ones)
	local t0a = Instance.new("Attachment") local t1a = Instance.new("Attachment")
	t0a.Parent = deck t1a.Parent = deck
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = t0a, t1a
	tr.Color = ColorSequence.new(CYANHOT, CYAN)
	tr.Transparency = NS(0, 0.35, 1, 1)
	tr.WidthScale = NS(1, 0.2)
	tr.Lifetime = 0.32 tr.LightEmission = 0.35 tr.LightInfluence = 0 tr.FaceCamera = false tr.MinLength = 0.05
	tr.Enabled = false
	tr.Parent = deck
	-- the trail spans the board's width at its tail (in the deck's own space: the shared loop moves the deck)
	local tailOff
	for _, q in ipairs(parts) do if q.p == deck then tailOff = q.off end end
	local function place()
		local inv = (tailOff or CFrame.new()):Inverse()
		t0a.CFrame = inv * CFrame.new(-0.9, -0.55, 2.7)
		t1a.CFrame = inv * CFrame.new(0.9, -0.55, 2.7)
	end
	place()
	-- hop on
	task.defer(function()
		local p = deck.Position
		groundRing(p - Vector3.new(0, 0.9, 0), { tex = T.ring, c = CYAN, r0 = 1.5, r1 = 10, life = 0.35, light = 0.2 })
		burst(p, { tex = T.smoke, c1 = WHITE, c2 = C(214, 240, 248), n = 6, size = NS(0, 1, 0.4, 2.3, 1, 2.8), tr = NS(0, 0.2, 0.6, 0.5, 1, 1), life = 0.45, speed = 12, spread = 80, drag = 5, inf = 0.2 })
		sparkles(p + Vector3.new(0, 0.6, 0), CYAN, 6, 1.4)
		light(p, CYAN, 3, 12, 0.35)
		sound("Warp", p, 0.45, 1.6)
	end)
	local t0 = now()
	local last = deck.Position
	local cn
	cn = RunService.Heartbeat:Connect(function(dt)
		if not (m.Parent and deck.Parent) then cn:Disconnect() return end
		local t = now() - t0
		local fading = deck.Transparency > 0.5
		local spd = flat(deck.Position - last).Magnitude / math.max(dt, 1 / 240)
		last = deck.Position
		local on = not fading and t > 0.15
		tr.Enabled = on and spd > 8
		wind.Rate = (on and spd > 18 and not lowfx) and math.min(26, (spd - 18) * 1.3) or 0
		wind.Enabled = wind.Rate > 0
		for _, e in ipairs(live) do e.Enabled = on end
	end)
	m.Destroying:Connect(function() if cn then cn:Disconnect() end end)
	-- hop off: a soft puff where the board was (the board's own loop fades it)
	local function off()
		if deck.Parent then
			local p = deck.Position
			burst(p, { tex = T.smoke, c1 = WHITE, c2 = C(214, 240, 248), n = 5, size = NS(0, 0.8, 0.5, 2, 1, 2.4), tr = NS(0, 0.25, 1, 1), life = 0.4, speed = 8, spread = 90, drag = 5, inf = 0.2 })
			sound("Whoosh", p, 0.45, 1.3)
		end
	end
	task.delay((dur or 6) - 0.05, off)
end

-- ===================== DECOY DUCK =====================
-- it plops down with a squash-and-stretch, a puff ring + a few feathers; it wobbles side to side while it stands; when it
-- pops it swells for a beat, then bursts into a comic pop burst, feathers in the duck's colour, confetti-sparkles and a ring.
local ducks = {}
local function duckMesh(m) return m and (m:FindFirstChild("DuckMesh") or m.PrimaryPart) end
local function feathers(at, color, n, k)
	burst(at, { tex = T.feather, cs = ColorSequence.new(WHITE, (color or WHITE):Lerp(WHITE, 0.45)), n = n, size = NS(0, 0.55 * k, 1, 0.45 * k), tr = NS(0, 0, 0.75, 0, 1, 1), life = 1.1, speed = 16 * k, spread = 180, drag = 3.5,
		accel = Vector3.new(0, -6, 0), rotSpeed = NumberRange.new(-160, 160), z = 0.1 })
end
function M.duck(m, spot, Tt)
	count("duck")
	local dm = duckMesh(m)
	sound("Boing", spot, 0.7, 1.05)
	sound("Squeak", spot, 0.9, 0.75)
	groundRing(spot, { tex = T.ring, c = WHITE, r0 = 1, r1 = 8, life = 0.35, t0 = 0.1 })
	dust(spot + Vector3.new(0, 0.4, 0), 0.8, WHITE, DUST, 6)
	local col = dm and dm.Color or GOLD
	feathers(spot + Vector3.new(0, 2.5, 0), col, 4, 1)
	sparkles(spot + Vector3.new(0, 3, 0), GOLD, 4, 1.2)
	if not (dm and dm:IsA("BasePart") and dm.Name == "DuckMesh") then return end
	local base = dm.Size
	local H = base.Y
	local t0 = now()
	local st = { m = m, dm = dm, alive = true, baseCf = dm.CFrame, lastSet = dm.CFrame }
	ducks[m] = st
	local cn
	cn = RunService.RenderStepped:Connect(function()
		if not (m.Parent and dm.Parent and st.alive) then cn:Disconnect() return end
		-- the server moves the duck only when its pillar moves: take its new spot (mesh centre at full height)
		if (dm.CFrame.Position - st.lastSet.Position).Magnitude > 0.002 then st.baseCf = dm.CFrame end
		local t = now() - t0
		local sx, sy = 1, 1
		if t < 0.55 then
			-- drop in: tiny -> stretched -> squashed -> settled (an elastic plop)
			local k = t / 0.55
			local e = 1 - (1 - k) ^ 3
			local w = math.sin(k * math.pi * 2.6) * (1 - k)
			sy = (0.2 + 0.8 * e) * (1 + 0.28 * w)
			sx = (0.2 + 0.8 * e) * (1 - 0.18 * w)
		end
		local u = math.max(0, t - 0.55)
		local wob = (t >= 0.55) and math.sin(u * 4.2) * math.rad(5) * math.min(1, u * 3) or 0
		local br = (t >= 0.55) and (1 + 0.03 * math.sin(u * 8.4)) or 1
		dm.Size = Vector3.new(base.X * sx / math.sqrt(br), base.Y * sy * br, base.Z * sx / math.sqrt(br))
		-- feet stay on the pillar: rock and squash around the bottom, not the middle
		dm.CFrame = st.baseCf * CFrame.new(0, -H / 2, 0) * CFrame.Angles(0, 0, wob) * CFrame.new(0, dm.Size.Y / 2, 0)
		st.lastSet = dm.CFrame
	end)
	st.cn = cn
end
function M.duckPop(m, at, why)
	count("duckPop")
	local st = ducks[m]
	ducks[m] = nil
	local dm = (st and st.dm) or duckMesh(m)
	local col = (dm and dm:IsA("BasePart")) and dm.Color or GOLD
	if st then st.alive = false if st.cn then st.cn:Disconnect() end end
	local big = (why == "bonk" or why == "bee")
	-- a local stand-in swells then vanishes into the pop (the server removes the real one right away)
	if dm and dm:IsA("BasePart") and dm.Name == "DuckMesh" then
		local ok, ghost = pcall(function() return dm:Clone() end)
		if ok and ghost then
			ghost.Anchored = true ghost.CanCollide = false ghost.CanQuery = false ghost.CanTouch = false
			ghost.Parent = folder()
			local s = ghost.Size
			tw(ghost, big and 0.1 or 0.14, { Size = s * Vector3.new(1.18, 1.22, 1.18) }, Enum.EasingStyle.Back)
			task.delay(big and 0.1 or 0.14, function()
				if ghost.Parent then
					tw(ghost, 0.08, { Size = s * 0.2, Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
					Debris:AddItem(ghost, 0.1)
				end
			end)
		end
	end
	local delay = big and 0.1 or 0.14
	task.delay(delay, function()
		if typeof(at) ~= "Vector3" then return end
		local c = at + Vector3.new(0, 1.2, 0)
		if big then
			sound("BubblePop", at, 1.1, 0.8)
			sound("Squeak", at, 0.9, 0.5)
			burst(c, { tex = T.burst, c1 = WHITE, size = NS(0, 1.5, 0.35, 6.5, 1, 7.5), tr = NS(0, 0, 0.55, 0.05, 1, 1), life = 0.22, speed = 0, spread = 0, n = 1, rot = NumberRange.new(-15, 15), rotSpeed = NumberRange.new(0, 0), z = 0 })
			feathers(c, col, 14, 1.25)
			burst(c, { tex = T.star4, cs = ColorSequence.new({ ColorSequenceKeypoint.new(0, GOLD), ColorSequenceKeypoint.new(0.5, C(255, 120, 160)), ColorSequenceKeypoint.new(1, C(90, 180, 255)) }), n = 14,
				size = NS(0, 0.5, 1, 0.2), tr = NS(0, 0, 0.7, 0, 1, 1), life = 0.7, speed = 30, spread = 180, drag = 4, accel = Vector3.new(0, -16, 0), z = 0.2 })
			groundRing(at, { tex = T.ring, c = WHITE, r0 = 2, r1 = 11, life = 0.32 })
			light(c, C(255, 230, 160), 2, 12, 0.25)
		else
			sound("BubblePop", at, 0.75, 1.1)
			feathers(c, col, 8, 1)
			groundRing(at, { tex = T.ring, c = WHITE, r0 = 1.5, r1 = 7, life = 0.3, t0 = 0.2 })
		end
		dust(at + Vector3.new(0, 0.6, 0), 1, WHITE, PEARL, 5)
	end)
end
function M.duckClear() for m, st in pairs(ducks) do st.alive = false if st.cn then st.cn:Disconnect() end ducks[m] = nil end end

-- ===================== BRIDGE ROLL =====================
-- the rolled-up bridge (the item's own model) tumbles out from your pillar to the target and unrolls as it goes: each plank
-- lands with a wood thunk, a dust puff off both edges and a few chips; the rope snaps taut at the far end with a puff and a
-- shine sweep; the planks shiver before they crumble; the crumble is a dusty plank shower.
local function bridgeMesh()
	local lib = RS:FindFirstChild("ItemFXNov11Lib")
	local src = lib and lib:FindFirstChild("BridgeRoll")
	if src and src:IsA("MeshPart") then
		local ok, m = pcall(function() return src:Clone() end)
		if ok and m then m.Anchored = true m.CanCollide = false m.CanQuery = false m.CanTouch = false m.CastShadow = false m.Parent = folder() return m end
	end
	return nil
end
function M.bridge(m, A, B, rollT, life, width)
	count("bridge")
	local span = B - A
	local len = span.Magnitude
	local fwd = span.Unit
	local right = fwd:Cross(Vector3.new(0, 1, 0))
	if right.Magnitude < 0.1 then right = Vector3.new(1, 0, 0) end
	right = right.Unit
	width = width or 7
	sound("Whoosh", A, 0.6, 0.9)
	sound("Chain", A, 0.35, 1.5)
	dust(A + Vector3.new(0, 0.6, 0), 1, DUST, DUST2, 5)
	-- the roll itself
	local roll = bridgeMesh()
	local s0 = roll and roll.Size
	local t0 = now()
	local nSteps = math.max(4, math.min(12, math.ceil(len / 4.2)))
	local done = 0
	local cn
	cn = RunService.RenderStepped:Connect(function()
		local t = now() - t0
		local k = math.clamp(t / rollT, 0, 1)
		if roll then
			local sc = 1.35 - 0.75 * k
			roll.Size = s0 * sc
			local radius = s0.Y * sc * 0.5
			local p = A + span * k + Vector3.new(0, radius + 0.15, 0)
			roll.CFrame = CFrame.fromMatrix(p, right, Vector3.new(0, 1, 0)) * CFrame.Angles(-k * len / math.max(radius, 0.5), 0, 0) * CFrame.Angles(0, math.rad(90), 0)
		end
		while done < math.floor(k * nSteps + 1e-6) do
			done += 1
			local q = A + span * (done / nSteps)
			local side = right * (width / 2)
			dust(q + side + Vector3.new(0, 0.3, 0), 0.6, DUST, DUST2, 2)
			dust(q - side + Vector3.new(0, 0.3, 0), 0.6, DUST, DUST2, 2)
			if done % 2 == 1 then chips(q + Vector3.new(0, 0.4, 0), fwd, 3, WOOD) end
			if done % 2 == 0 or done == nSteps then sound("Drum", q, 0.55, 1.15 + done * 0.05) end
		end
		if k >= 1 then
			cn:Disconnect()
			if roll then
				tw(roll, 0.12, { Size = s0 * 0.1, Transparency = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
				Debris:AddItem(roll, 0.15)
			end
		end
	end)
	task.delay(rollT + 0.05, function()
		-- the rope goes taut: a snap, a puff at the far end, a quick shine sweeping back along the deck
		sound("Whip", B, 0.45, 1.25)
		sound("PowerUp", B, 0.35, 1.5)
		dust(B + Vector3.new(0, 0.6, 0), 1.1, DUST, DUST2, 6)
		sparkles(B + Vector3.new(0, 2.2, 0), GOLD, 5, 1.2)
		local mid = A + span / 2
		local sheen = P({ Size = Vector3.new(width * 0.95, 0.06, 1.2), CFrame = CFrame.lookAt(B + Vector3.new(0, 0.05, 0), B + Vector3.new(0, 0.05, 0) - fwd) , Color = C(255, 236, 190), Material = Enum.Material.Neon, Transparency = 0.45 })
		tw(sheen, 0.32, { CFrame = CFrame.lookAt(A + Vector3.new(0, 0.05, 0), A + Vector3.new(0, 0.05, 0) - fwd), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(sheen, 0.35)
		local _ = mid
	end)
	-- the last 1.5 s: the planks shiver (crumble warning), same timing as before
	task.delay(math.max(0, life - 1.5), function()
		if not m or not m.Parent then return end
		for k = 1, 6 do
			if not m.Parent then return end
			for _, p in ipairs(m:GetChildren()) do if p:IsA("BasePart") and p.Name == "Plank" then p.LocalTransparencyModifier = (k % 2 == 1) and 0.35 or 0 end end
			if k == 1 then sound("Drum", A:Lerp(B, 0.5), 0.35, 0.7) end
			task.wait(0.25)
		end
	end)
end
function M.bridgeBreak(A, B)
	count("bridgeBreak")
	sound("SnowHit", A:Lerp(B, 0.5), 0.9, 0.75)
	sound("BatHit", A:Lerp(B, 0.5), 0.35, 0.65)
	local n = 5
	for k = 0, n do
		local q = A:Lerp(B, k / n)
		dust(q, 1.1, DUST, DUST2, 4)
		if k % 2 == 0 then chips(q, Vector3.zero, 3, WOOD) end
	end
end

-- ===================== ROLLING LOG =====================
-- warning: the shadow stripe plus a low rumble and dust kicking up at the start edge; the log itself is wood (bark body,
-- pale end caps with growth rings and a thin dark rim, like the item model's outline); while it rolls: a rolling thump,
-- a dust cloud dragging behind it, wood chips spitting off, a puff where it drops off the far edge.
function M.logStyle(st)
	count("log")
	local shadow, log, cl, cr = st.parts[1], st.parts[2], st.parts[3], st.parts[4]
	if not (shadow and log and cl and cr) then return end
	local dia = st.dia or 3
	log.Color = C(150, 100, 60) log.Material = Enum.Material.Wood
	shadow.Color = NAVY
	for _, c in ipairs({ cl, cr }) do
		c.Color = WOODLT c.Material = Enum.Material.SmoothPlastic
		c.Size = Vector3.new(0.34, dia * 0.94, dia * 0.94)
		-- growth rings + a dark rim (welded to the cap, so they ride its CFrame)
		local function deco(sz, color, xo)
			local d = P({ Shape = Enum.PartType.Cylinder, Size = sz, Color = color, Transparency = 1, Parent = c })
			d.Anchored = false d.Massless = true
			d.CFrame = c.CFrame * CFrame.new(xo, 0, 0)
			local w = Instance.new("WeldConstraint") w.Part0 = c w.Part1 = d w.Parent = d
			table.insert(st.extra, d)
			return d
		end
		st.extra = st.extra or {}
		deco(Vector3.new(0.3, dia * 1.0, dia * 1.0), C(46, 34, 30), 0)
		deco(Vector3.new(0.38, dia * 0.62, dia * 0.62), C(214, 168, 112), 0)
		deco(Vector3.new(0.4, dia * 0.3, dia * 0.3), C(196, 146, 92), 0)
	end
	-- bark stripes: a few darker rings along the body so the spin reads
	st.extra = st.extra or {}
	local half = st.half or 5
	local nb = math.max(2, math.floor(half * 2 / 3.2))
	for i = 1, nb do
		local x = -half + (i - 0.5) * (half * 2 / nb)
		local b = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.35, dia * 1.03, dia * 1.03), Color = BARK, Material = Enum.Material.Wood, Transparency = 1, Parent = log })
		b.Anchored = false b.Massless = true
		b.CFrame = log.CFrame * CFrame.new(x, 0, 0)
		local w = Instance.new("WeldConstraint") w.Part0 = log w.Part1 = b w.Parent = b
		table.insert(st.extra, b)
	end
	-- dust off the contact line (emits from the moving shadow strip, which does not spin)
	st.dustPe = emitter(shadow, { tex = T.smoke, c1 = DUST, c2 = DUST2, size = NS(0, 1.1, 0.5, 2.6, 1, 3.2), tr = NS(0, 0.3, 0.6, 0.55, 1, 1), life = 0.7, speed = 5, spread = 60, drag = 3,
		accel = Vector3.new(0, 4, 0), inf = 0.35, rotSpeed = NumberRange.new(-40, 40), z = 0 })
	st.n11 = { last = 0, thump = 0, chip = 0, rolled = false, warned = false, ended = false }
	-- watch the log for its whole (short) life: the 11C loop moves the parts, this adds the life around them
	local t0 = now()
	local cn
	cn = RunService.Heartbeat:Connect(function()
		local t = now() - t0
		local s = st.n11
		local gone = not (log.Parent and st.cap and st.cap.Parent)
		if gone or t > (st.warn or 0.8) + (st.time or 4) + 0.3 then
			cn:Disconnect()
			if st.dustPe then st.dustPe.Enabled = false end
			if not s.ended and s.rolled and s.lastPos then
				-- it tumbles off the far edge: one dusty puff + a soft thud where it was last seen
				s.ended = true
				dust(s.lastPos - Vector3.new(0, dia * 0.3, 0), 1.3, DUST, DUST2, 6)
				sound("SnowHit", s.lastPos, 0.5, 0.7)
			end
			for _, x in ipairs(st.extra or {}) do if x.Parent then x:Destroy() end end
			return
		end
		local inRoll = log.Transparency < 0.5
		for _, x in ipairs(st.extra or {}) do x.Transparency = inRoll and 0 or 1 end
		if not inRoll then
			if not s.warned then
				s.warned = true
				sound("Drum", shadow.Position, 0.5, 0.45)
			end
			if t - s.chip > 0.2 then
				s.chip = t
				local edge = shadow.CFrame * CFrame.new((math.random() - 0.5) * shadow.Size.X, 0.2, 0)
				dust(edge.Position, 0.45, DUST, DUST2, 1)
			end
			return
		end
		s.lastPos = log.Position
		if not s.rolled then
			s.rolled = true
			st.dustPe.Rate = low() and 8 or 22 st.dustPe.Enabled = true
			dust(log.Position - Vector3.new(0, dia * 0.4, 0), 1.2, DUST, DUST2, 6)
		end
		if t - s.thump > 0.42 then
			s.thump = t
			sound("Drum", log.Position, 0.45, 0.5 + math.random() * 0.06)
		end
		if t - s.chip > 0.16 then
			s.chip = t
			local q = log.Position - Vector3.new(0, dia * 0.45, 0) + (log.CFrame.RightVector * (math.random() - 0.5) * (st.half or 5) * 1.6)
			chips(q, Vector3.zero, 1, C(150, 100, 60))
		end
	end)
end

M.ready = true
return M
````

## s0057-part-1

Path: `ReplicatedStorage/ItemSystem/ItemFXNov12.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `4022c3d6ecb0e952fd19805ac1c342c8572fe2082b97c22918926dc8f988c276`.

````lua
-- ItemFXNov12 (Tab, Nov 12 2026 overnight, SOP Test): one clear, chunky VFX language for the kept items, built from
-- Blender-made effect shapes (ReplicatedStorage.ItemFXNov12Lib: Ring, Star4 flare, Puff, Star5, Swoosh, Shard; uploaded as
-- plain untextured meshes) plus the place's own particle textures and its own sound list. the owner Nov 11: "VFX + ANIMATIONS + SFX
-- WORKING TOGETHER ... one clear sequence per item ... no huge effect hiding the hit ... budget for several players on a phone".
-- Lessons from his reference clips (bbstudios: a 1-frame white flash, a sharp 4-point flare, a thin ring, cube shards, all gone in
-- ~1 s; EgorV: readable timing beats particle count) are applied here:
--   * every effect is short (<= ~0.6 s), sharp-edged (flare / ring / shard / swoosh), two hues + white, low LightEmission
--     (the arena has almost no bloom);
--   * a ring is drawn at the REAL reach of the server's action (Shockwave radius, star landing radius), so what you see = what hits;
--   * hit feedback only comes from the server's hit event (n9hit), never from the client's own input;
--   * a live-part budget (70, Low Detail 28) drops decoration first; the flash/ring that tell you a hit landed always play.
-- Behind ReplicatedStorage.ItemFXNov12 (BoolValue). false / missing = every caller keeps its own previous look, exactly.
-- LOOK + SOUND ONLY: nothing here sends to the server or reads/changes a gameplay value.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local IS = RS:WaitForChild("ItemSystem")
local FX = require(IS:WaitForChild("LabFX"))

local M = { ready = true, stats = { fx = {}, skipped = 0, live = 0 } }
local C = Color3.fromRGB
local WHITE, NAVY, GOLD, PEARL, SKY = Color3.new(1, 1, 1), C(30, 42, 74), C(255, 196, 46), C(243, 246, 251), C(150, 214, 255)
local CYAN, CREAM, BLUE, LILAC = C(84, 206, 236), C(255, 244, 205), C(76, 150, 255), C(176, 128, 255)
M.COL = { WHITE = WHITE, NAVY = NAVY, GOLD = GOLD, PEARL = PEARL, SKY = SKY, CYAN = CYAN, CREAM = CREAM, BLUE = BLUE, LILAC = LILAC }
local TEX = {
	glow = "rbxassetid://115262059642167", streak = "rbxassetid://97065097549905", smoke = "rbxassetid://96133699881625",
	feather = "rbxassetid://93624976240149", star4 = "rbxassetid://99065666106233", sparkle = "rbxassetid://112381050041303",
	ring = "rbxassetid://96543115647296",
}
M.TEX = TEX
local player = Players.LocalPlayer

function M.on()
	local v = RS:FindFirstChild("ItemFXNov12")
	return v ~= nil and v:IsA("BoolValue") and v.Value == true
end
local function low() return FX.lowFx and FX.lowFx() or false end
M.low = low
local function now() return os.clock() end
local function count(k) M.stats.fx[k] = (M.stats.fx[k] or 0) + 1 end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude > 0.05 then return f.Unit end return fb or Vector3.new(0, 0, -1) end
local function sound(name, at, vol, pitch, len) pcall(FX.sound, name, at, vol, pitch, len) end
M.sound = sound
local function tw(o, t, props, style, dir)
	local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	x:Play()
	return x
end
local function folder() local ok, f = pcall(FX.folder) if ok and f then return f end return Workspace end
local function NS(a, b) return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) }) end
local function rootOf(m) return m and m:FindFirstChild("HumanoidRootPart") end
local function isMe(m) return m ~= nil and m == player.Character end

-- ===== the budget: decoration is dropped first, the essential cue (flash / reach ring) always plays =====
local CAP_HI, CAP_LO = 70, 28
local function room(n, essential)
	if essential then return true end
	local cap = low() and CAP_LO or CAP_HI
	if M.stats.live + (n or 1) > cap then M.stats.skipped += 1 return false end
	return true
end
M.room = room
local function libPart(name)
	local f = RS:FindFirstChild("ItemFXNov12Lib")
	local p = f and f:FindFirstChild(name)
	if p and p:IsA("BasePart") then return p:Clone() end
	return nil
end
-- one effect piece: a Blender shape when the lib has it (else a plain part of that size), anchored, no collisions, auto-removed
local FALLBACK = { Ring = Vector3.new(2, 0.13, 2), Star4 = Vector3.new(2, 2, 0.12), Puff = Vector3.new(1.2, 1.1, 1.1),
	Star5 = Vector3.new(1.85, 0.64, 1.76), Swoosh = Vector3.new(0.84, 1.94, 0.12), Shard = Vector3.new(0.39, 0.68, 0.38) }
local function piece(name, cf, size, color, transp, life)
	local p = libPart(name)
	if not p then
		p = Instance.new("Part")
		if name == "Puff" or name == "Star5" then p.Shape = Enum.PartType.Ball end
	end
	p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = color or WHITE
	p.Transparency = transp or 0
	p.Size = size or p.Size
	p.CFrame = cf
	p.Parent = folder()
	M.stats.live += 1
	local gone = false
	local function done() if gone then return end gone = true M.stats.live -= 1 if p.Parent then p:Destroy() end end
	task.delay(life or 1, done)
	return p
end
M.piece = piece
local function scaled(name, k)
	local s = FALLBACK[name]
	if name == "Swoosh" and not (RS:FindFirstChild("ItemFXNov12Lib") and RS.ItemFXNov12Lib:FindFirstChild("Swoosh")) then
		s = Vector3.new(0.14, 1.94, 0.14) -- no crescent shape in the lib: a thin wind streak instead of a flat card
	end
	return Vector3.new(s.X * k, s.Y * k, s.Z * k)
end
local function camPos() local cam = Workspace.CurrentCamera return cam and cam.CFrame.Position or Vector3.new(0, 50, 0) end

-- ===== building blocks =====
-- Keep the existing public hit timing, but share the target's pooled paint so a
-- confirmed attacker's red contour cannot be covered by a second white Highlight.
function M.flash(model, color)
	if not model then return nil end
	local Feel = require(IS:WaitForChild("ItemFeel"))
	return Feel.flash(model, color or WHITE, 0.07, 0.05, { outlineColor = WHITE, outlineTransparency = 0 })
end
-- a sharp 4-point flare facing the camera: big -> small, quick (the "hit" frame)
function M.flare(pos, size, color, dur, essential)
	if not room(1, essential) then return end
	dur = dur or 0.2
	local k = (size or 6) / 2
	local base = CFrame.lookAt(pos, camPos()) * CFrame.Angles(0, 0, math.rad(math.random(-12, 12)))
	local p = piece("Star4", base, scaled("Star4", k), color or WHITE, 0, dur + 0.05)
	tw(p, dur, { Size = scaled("Star4", k * 0.25), Transparency = 0.15, CFrame = base * CFrame.Angles(0, 0, math.rad(25)) }, Enum.EasingStyle.Quart)
	-- a cream echo slightly bigger and behind (the soft edge of the flare)
	if not low() and room(1) then
		local q = piece("Star4", base * CFrame.new(0, 0, 0.2) * CFrame.Angles(0, 0, math.rad(45)), scaled("Star4", k * 0.7), CREAM, 0.35, dur + 0.05)
		tw(q, dur, { Size = scaled("Star4", k * 0.15), Transparency = 1 }, Enum.EasingStyle.Quart)
	end
end
-- a chunky ring that grows to exactly radius r (the real reach), flat unless cf is given
function M.ring(pos, r, color, dur, cf, essential, thick)
	if not room(1, essential) then return end
	dur = dur or 0.3
	local base = cf or CFrame.new(pos)
	local th = thick or 1
	local p = piece("Ring", base, Vector3.new(0.4, 0.13 * th * 1.4, 0.4), color or WHITE, 0, dur + 0.05)
	tw(p, dur, { Size = Vector3.new(r * 2, 0.13 * th * 0.5, r * 2), Transparency = 1 }, Enum.EasingStyle.Quart)
	return p
end
-- cartoon dust puffs: pop up with a little overshoot, drift, shrink away
function M.puffs(pos, n, color, size, spread, dur, up)
	n = low() and math.min(n, 2) or n
	for i = 1, n do
		if not room(1) then return end
		local a = math.rad(i * 360 / n + math.random(-15, 15))
		local off = Vector3.new(math.cos(a), 0, math.sin(a)) * (spread or 1.5)
		local s = (size or 1.6) * (0.75 + math.random() * 0.5)
		local p = piece("Puff", CFrame.new(pos + off * 0.3) * CFrame.Angles(0, math.random() * 6.28, 0), scaled("Puff", s * 0.3), color or PEARL, 0.05, (dur or 0.55) + 0.1)
		tw(p, 0.12, { Size = scaled("Puff", s) }, Enum.EasingStyle.Back)
		task.delay(0.12, function()
			if p.Parent then tw(p, (dur or 0.55) - 0.1, { Size = scaled("Puff", s * 0.2), Transparency = 0.6, CFrame = CFrame.new(pos + off + Vector3.new(0, up or 1.2, 0)) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
		end)
	end
end
-- crystal shards flying out and dropping (the "debris" layer)
function M.shards(pos, n, color, speed, dur, dirBias)
	n = low() and 0 or n
	for i = 1, n do
		if not room(1) then return end
		local d = Vector3.new(math.random() - 0.5, math.random() * 0.8 + 0.2, math.random() - 0.5)
		if dirBias then d = d + dirBias * 0.8 end
		d = d.Unit
		local T = (dur or 0.45) * (0.8 + math.random() * 0.4)
		local to = pos + d * (speed or 9) * T + Vector3.new(0, -4 * T, 0)
		local s = 0.7 + math.random() * 0.6
		local p = piece("Shard", CFrame.new(pos) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), scaled("Shard", s), color or WHITE, 0, T + 0.05)
		tw(p, T, { CFrame = CFrame.new(to) * CFrame.Angles(math.random() * 9, math.random() * 9, math.random() * 9), Size = scaled("Shard", s * 0.3) }, Enum.EasingStyle.Quad)
	end
end
-- a crescent wind swoosh that sweeps round and fades (Big Gust / Leaf Blower / Swap / Boomerang)
function M.swoosh(cf, size, color, dur, turn, essential)
	if not room(1, essential) then return end
	dur = dur or 0.3
	local k = size or 2
	local p = piece("Swoosh", cf, scaled("Swoosh", k * 0.8), color or WHITE, 0.1, dur + 0.05)
	tw(p, dur, { CFrame = cf * CFrame.Angles(0, 0, math.rad(turn or 70)) , Size = scaled("Swoosh", k * 1.15), Transparency = 1 }, Enum.EasingStyle.Quad)
	return p
end
-- a flat ground disc that fades (shows the area for a moment)
function M.disc(pos, r, color, dur, transp)
	if not room(1) then return end
	local p = Instance.new("Part") p.Shape = Enum.PartType.Cylinder
	p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic p.Color = color or WHITE p.Transparency = transp or 0.45
	p.Size = Vector3.new(0.1, r * 2, r * 2) p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)) p.Parent = folder()
	M.stats.live += 1
	tw(p, dur or 0.4, { Transparency = 1 })
	task.delay((dur or 0.4) + 0.05, function() M.stats.live -= 1 p:Destroy() end)
end
local function emitOnce(pos, o)
	if not room(1, o.essential) then return end
	local a = Instance.new("Attachment") a.Parent = Workspace.Terrain a.WorldPosition = pos
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = o.tex or TEX.glow pe.Color = o.seq or ColorSequence.new(o.c1 or WHITE, o.c2 or o.c1 or WHITE)
	pe.LightEmission = o.le or 0.15 pe.LightInfluence = o.li or 0.3 pe.Size = o.size or NS(o.s0 or 0.8, o.s1 or 0)
	pe.Transparency = o.tr or NS(0, 1) pe.Lifetime = NumberRange.new((o.life or 0.4) * 0.7, o.life or 0.4)
	pe.Speed = NumberRange.new((o.speed or 10) * 0.6, o.speed or 10) pe.SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180)
	pe.Drag = o.drag or 3 pe.RotSpeed = NumberRange.new(-(o.rot or 120), o.rot or 120) pe.Rotation = NumberRange.new(0, 360)
	pe.Acceleration = o.accel or Vector3.zero pe.Rate = 0 pe.Parent = a
	if o.dir then a.WorldCFrame = CFrame.lookAt(pos, pos + o.dir) pe.EmissionDirection = Enum.NormalId.Front end
	M.stats.live += 1
	pe:Emit(low() and math.ceil((o.n or 10) * 0.4) or (o.n or 10))
	task.delay((o.life or 0.4) + 0.3, function() M.stats.live -= 1 a:Destroy() end)
end
M.emit = emitOnce

-- ===== the shared hit look (every server-confirmed knock, n9hit) =====
-- before: 3 particle bursts (~40 sprites) + 2 neon rings + a 22-stud light per hit. Now: a flare on the contact point, one ring
-- squashed along the knock direction (it reads WHICH way they fly), 3 shards, one puff behind; under 8 pieces per hit.
local recent = {}
function M.hitLook(model, p, dir, col, big)
	count("hit")
	local t = now()
	for i = #recent, 1, -1 do if t - recent[i] > 0.15 then table.remove(recent, i) end end
	table.insert(recent, t)
	local crowd = #recent > 3 -- several hits in the same instant (a shockwave into a crowd): essentials only
	dir = typeof(dir) == "Vector3" and dir.Magnitude > 0.05 and dir.Unit or Vector3.new(0, 0, -1)
	local face = unitFlat(dir)
	M.flare(p - face * 0.6 + Vector3.new(0, 0.4, 0), big and 7.5 or 5.5, WHITE, big and 0.2 or 0.16, true)
	local cf = CFrame.lookAt(p, p + dir) * CFrame.Angles(math.rad(90), 0, 0)
	M.ring(p, big and 4.6 or 3.4, col or WHITE, 0.24, cf, true, 1.2)
	if crowd then return end
	M.shards(p, big and 5 or 3, col or WHITE, big and 16 or 12, 0.4, face)
	M.puffs(p - face * 1.2 - Vector3.new(0, 1.2, 0), 1, PEARL, big and 2.2 or 1.6, 0.4, 0.45, 0.6)
end

-- ===== SHOCKWAVE ORB (server n9shock: char, pos, radius) =====
-- before: a ForceField dome blown up to 2.1x the reach, a 60-stud neon column, ~80 sprites, a 50-stud light (it hid the hits and
-- did not show the real reach). Now: flash on the slammer, a flare at the orb, a thick white ring that stops EXACTLY at the
-- reach (radius) with a cyan ring under it, dust puffs standing on that edge, a ground disc, shards. Gone in ~0.5 s.
function M.shock(char, pos, radius)
	count("shock")
	local g = pos - Vector3.new(0, 2.8, 0)
	sound("Boom", pos, 1.5, 0.75) sound("Thunder", pos, 1.0, 1.35) sound("Wind", pos, 0.7, 0.8)
	if char then M.flash(char) end
	M.flare(pos, 10, WHITE, 0.22, true)
	M.ring(g + Vector3.new(0, 0.25, 0), radius, WHITE, 0.3, nil, true, 2.2)
	task.delay(0.04, function() M.ring(g + Vector3.new(0, 0.12, 0), radius * 0.97, CYAN, 0.36, nil, true, 1.4) end)
	M.disc(g + Vector3.new(0, 0.06, 0), radius, CYAN, 0.35, 0.55)
	-- dust standing on the reach edge (where the push stops)
	task.delay(0.16, function()
		local n = low() and 4 or 8
		for i = 1, n do
			local a = math.rad(i * 360 / n)
			M.puffs(g + Vector3.new(math.cos(a), 0, math.sin(a)) * radius + Vector3.new(0, 0.6, 0), 1, PEARL, 2.2, 0.3, 0.5, 1.4)
		end
	end)
	M.shards(pos, 8, WHITE, 18, 0.5)
	emitOnce(pos, { tex = TEX.star4, c1 = WHITE, c2 = CYAN, n = 10, speed = 40, life = 0.3, s0 = 1.2, s1 = 0, spread = 180, drag = 6 })
	local r = rootOf(player.Character)
	if r then
		local d = (r.Position - pos).Magnitude
		if d < 70 then pcall(FX.shake, 8 * (1 - d / 70) + (isMe(char) and 2 or 0), 0.4) end
	end
end

-- ===== STAR SHOWER: each star is a chunky gold Blender star that spins down a short trail and lands with a flare + reach ring =====
function M.starPart()
	local p = libPart("Star5")
	if not p then return nil end
	p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic p.Color = GOLD p.Transparency = 1
	p.Size = scaled("Star5", 1.35)
	p.Parent = folder()
	if not low() then
		local a0 = Instance.new("Attachment") a0.Position = Vector3.new(0.7, 0, 0) a0.Parent = p
		local a1 = Instance.new("Attachment") a1.Position = Vector3.new(-0.7, 0, 0) a1.Parent = p
		local tr = Instance.new("Trail") tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Lifetime = 0.22 tr.MinLength = 0.1
		tr.Color = ColorSequence.new(CREAM, GOLD) tr.Transparency = NS(0.2, 1) tr.LightEmission = 0.2 tr.FaceCamera = true
		tr.WidthScale = NS(1, 0.1) tr.Parent = p
	end
	return p
end
function M.starLand(pos, radius)
	count("starLand")
	M.flare(pos + Vector3.new(0, 1.2, 0), 6, WHITE, 0.18, true)
	M.ring(pos + Vector3.new(0, 0.2, 0), radius, GOLD, 0.28, nil, true, 1.6)
	M.shards(pos + Vector3.new(0, 0.6, 0), 4, GOLD, 12, 0.4)
	M.puffs(pos + Vector3.new(0, 0.4, 0), 3, CREAM, 1.5, radius * 0.6, 0.45, 0.8)
	sound("Boom", pos, 0.5, 1.6)
end

-- ===== BIG GUST: while the wind blows, swooshes stream past the local player along the wind (what pushes you is visible) =====
local gustTok = nil
function M.gust(dir, time)
	count("gust")
	local tok = {}
	gustTok = tok
	dir = unitFlat(dir)
	local side = Vector3.new(0, 1, 0):Cross(dir)
	task.spawn(function()
		local t0 = now()
		while gustTok == tok and now() - t0 < (time or 3) do
			local r = rootOf(player.Character)
			local c = r and r.Position or camPos()
			for _ = 1, low() and 1 or 2 do
				local at = c - dir * 14 + side * math.random(-14, 14) + Vector3.new(0, math.random(-2, 6), 0)
				local cf = CFrame.lookAt(at, at + dir) * CFrame.Angles(0, math.rad(90), math.rad(math.random(-20, 20)))
				local p = M.swoosh(cf, 2.2 + math.random() * 1.2, math.random() < 0.5 and WHITE or SKY, 0.5, 30)
				if p then tw(p, 0.5, { CFrame = cf + dir * 22, Transparency = 1 }, Enum.EasingStyle.Linear) end
			end
			task.wait(0.12)
		end
	end)
end
function M.gustEnd() gustTok = nil end

-- ===== SNOW GLOBE: the snow falls around YOU (the old emitter sat at the world origin) =====
local snow = nil
function M.snowOn(tex)
	M.snowOff()
	if low() then return end
	local p = Instance.new("Part") p.Name = "N12Snow" p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false
	p.Transparency = 1 p.Size = Vector3.new(70, 1, 70) p.Parent = folder()
	local pe = Instance.new("ParticleEmitter") pe.Texture = tex or TEX.glow pe.Rate = 45 pe.Lifetime = NumberRange.new(2.5, 3.5)
	pe.Speed = NumberRange.new(5, 9) pe.SpreadAngle = Vector2.new(15, 15) pe.Size = NS(0.45, 0.3) pe.Color = ColorSequence.new(WHITE)
	pe.LightEmission = 0.1 pe.LightInfluence = 0.6 pe.EmissionDirection = Enum.NormalId.Bottom pe.RotSpeed = NumberRange.new(-60, 60)
	pe.Acceleration = Vector3.new(1.5, 0, 0) pe.Parent = p
	local cn = RunService.RenderStepped:Connect(function()
		local c = camPos()
		local r = rootOf(player.Character)
		local at = r and r.Position or c
		p.CFrame = CFrame.new(at.X, math.max(at.Y, c.Y) + 22, at.Z)
	end)
	snow = { p = p, cn = cn }
end
function M.snowOff()
	if snow then snow.cn:Disconnect() if snow.p.Parent then snow.p:Destroy() end snow = nil end
end
function M.iceFlash(pos, r)
	M.ring(pos + Vector3.new(0, 0.15, 0), r, C(200, 240, 255), 0.4, nil, true, 1.2)
	M.flare(pos + Vector3.new(0, 1, 0), 4, WHITE, 0.16)
end

-- ===== SHUFFLE: a flash on each body that is moved, a lilac swoosh where it left, a flare where it lands =====
function M.shuffled(model, from, to)
	if typeof(from) == "Vector3" then
		M.swoosh(CFrame.new(from) * CFrame.Angles(math.rad(90), 0, 0), 2.6, LILAC, 0.3, 120, true)
		M.puffs(from - Vector3.new(0, 1.5, 0), 2, LILAC, 1.4, 1.2, 0.4, 0.6)
	end
	if typeof(to) == "Vector3" then
		M.flare(to, 5, WHITE, 0.18, true)
		M.ring(to - Vector3.new(0, 2.7, 0), 3.2, GOLD, 0.28, nil, true)
	end
	if model then M.flash(model, C(235, 220, 255)) end
end

-- ===== SWAP: both bodies flash, a swoosh swirl at each spot, a flare where each lands =====
function M.swapGo(pa, pb)
	for _, p in ipairs({ pa, pb }) do
		if typeof(p) == "Vector3" then
			M.swoosh(CFrame.new(p) * CFrame.Angles(math.rad(90), 0, 0), 2.4, BLUE, 0.22, 160, true)
			M.swoosh(CFrame.new(p) * CFrame.Angles(math.rad(90), math.rad(180), 0), 2.0, WHITE, 0.22, 160)
		end
	end
end
function M.swapped(a, b, pa, pb)
	for _, m in ipairs({ a, b }) do if m then M.flash(m, C(220, 236, 255)) end end
	for _, p in ipairs({ pa, pb }) do
		if typeof(p) == "Vector3" then
			M.flare(p, 5, WHITE, 0.18, true)
			M.ring(p - Vector3.new(0, 2.7, 0), 3.4, BLUE, 0.26, nil, true)
			M.puffs(p - Vector3.new(0, 2.2, 0), 3, PEARL, 1.4, 1.6, 0.4, 0.6)
		end
	end
end

-- ===== BOOMERANG: a ribbon trail on the flying toy (its path reads), and a quieter whirr =====
function M.boomTrail(part)
	if not part or low() then return end
	local a0 = Instance.new("Attachment") a0.Position = Vector3.new(0, 0.35, 0) a0.Parent = part
	local a1 = Instance.new("Attachment") a1.Position = Vector3.new(0, -0.35, 0) a1.Parent = part
	-- on the hub (it spins in place): a thin ribbon that draws the flight path, not a spinning smear
	local tr = Instance.new("Trail") tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Lifetime = 0.3 tr.MinLength = 0.05
	tr.Color = ColorSequence.new(WHITE, SKY) tr.Transparency = NS(0.25, 1) tr.LightEmission = 0.1 tr.FaceCamera = true
	tr.WidthScale = NS(1, 0.2)
	tr.Parent = part
end

-- ===== LEAF BLOWER: leaves (not gold stars) ride the wind lane, and a swoosh pulses down the REAL push lane =====
function M.blowLeaves(pe2)
	if not pe2 then return end
	pe2.Texture = TEX.feather
	pe2.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C(255, 170, 60)), ColorSequenceKeypoint.new(0.5, C(240, 110, 60)), ColorSequenceKeypoint.new(1, C(255, 210, 80)) })
	pe2.LightEmission = 0 pe2.LightInfluence = 0.8 pe2.Size = NS(0.55, 0.4) pe2.RotSpeed = NumberRange.new(-400, 400)
	pe2.Rotation = NumberRange.new(0, 360)
end
function M.blowPulse(root, look, len)
	if not root or not root.Parent then return end
	local from = root.Position + Vector3.new(0, 0.3, 0) + look * 2.5
	local cf = CFrame.lookAt(from, from + look) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(0, math.rad(90), 0)
	local p = M.swoosh(cf, 1.6, WHITE, 0.35, 0)
	if p then tw(p, 0.35, { CFrame = cf + look * math.min(len or 20, 22), Transparency = 1 }, Enum.EasingStyle.Linear) end
end

-- ===== GRAPPLE PLUNGER: the stick point pops (flare + red ring + a puff) =====
function M.plungerStick(pos, from)
	M.flare(pos, 3.5, WHITE, 0.14, true)
	M.ring(pos, 2.2, C(235, 70, 80), 0.22, CFrame.lookAt(pos, from) * CFrame.Angles(math.rad(90), 0, 0), true)
	M.puffs(pos, 2, PEARL, 1.2, 0.8, 0.4, 0.4)
end

-- ===== holding the pose through the used-up break =====
-- A one-use item's Tool is removed ~0.4 s after the use, and the client's unequip stops every item track: the Leaf Blower's
-- 2.6 s braced hold (and the moments' summon) were cut at 0.4 s, so the stream came out of an empty, dropped hand. Here, on your
-- own character only (your Animator replicates to everyone): if one of these use clips is stopped early because its tool left your
-- hand, the same clip carries on from where it was on a private track, and fades out at its end. For the Leaf Blower a copy of the
-- blower stays in your hand for the stream's time.
M.keepClips = {} -- [animation id number] = true (filled by ItemFXNov12Client from Defs)
local resumed = setmetatable({}, { __mode = "k" })
local function legacyWatchTrack(track, animator, tool)
	if not (track and animator) then return end
	local okN, n = pcall(function() return tonumber(string.match(track.Animation.AnimationId, "%d+")) end)
	if not (okN and n and M.keepClips[n]) or resumed[track] then return end
	local t0 = now()
	track.Stopped:Once(function()
		if not M.on() then return end
		local len = track.Length
		local el = now() - t0
		if not (len and len > 0) or el >= len - 0.12 then return end
		if tool and tool:IsDescendantOf(game) then return end -- a real unequip / switch: the item still exists, leave it stopped
		local hum = animator.Parent
		if not (hum and hum:IsA("Humanoid") and hum.Health > 0) then return end
		local a = Instance.new("Animation") a.AnimationId = track.Animation.AnimationId
		local ok, t2 = pcall(function() return animator:LoadAnimation(a) end)
		if not (ok and t2) then return end
		resumed[t2] = true
		t2:Play(0, 1, 1)
		t2.TimePosition = math.min(el, len - 0.05)
		count("resume")
		task.delay(math.max(0, len - el - 0.2), function() if t2.IsPlaying then t2:Stop(0.2) end end)
	end)
end
-- Candidate consumption tails extend the existing owner, never another held Tool or its use budget.
local tailWatches=setmetatable({},{__mode="k"})
local tailOwned={}
local function tailOn()local f=RS:FindFirstChild("ItemFeelCandidate")return f and f.Value==true end
local function tailValid(row)
 local char=row.char;local hum=row.hum
 return tailOn()and M.on()and player:GetAttribute("InRound")==true and player.Character==char and char.Parent and hum.Parent==char and hum.Health>0 and hum:FindFirstChildOfClass("Animator")==row.animator and not char:FindFirstChildOfClass("Tool")
end
local function tailDrop(track)
 tailOwned[track]=nil
 pcall(function()track:Stop(0.04);track:Destroy()end)
end
RunService.Heartbeat:Connect(function()
 for track,row in pairs(tailOwned)do
  if not tailValid(row)or now()>=row.untilT or not track.IsPlaying then tailDrop(track)end
 end
end)
function M.watchTrack(track,animator,tool)
 if not tailOn()then return legacyWatchTrack(track,animator,tool)end
 if not(track and animator and tool)or tailOwned[track]then return end
 local ok,id=pcall(function()return track.Animation.AnimationId end)
 local num=ok and tonumber(string.match(id,"%d+"))
 if not num or not M.keepClips[num]then return end
 local hum=animator.Parent;local char=hum and hum.Parent
 if not(hum and char and char==player.Character and hum.Health>0)then return end
 local old=tailWatches[track]
 if old then old:Disconnect()end
 local at=now();local speed=track.Speed;local weight=track.WeightCurrent;local priority=track.Priority
 local connection
 connection=track.Stopped:Once(function()
  if tailWatches[track]~=connection then return end
  tailWatches[track]=nil
  local row={hum=hum,char=char,animator=animator}
  if not tailValid(row)then return end
  -- Destruction alone is not consumption: round cleanup also destroys Tools. Require the actual server UsedUp bit.
  if tool:GetAttribute("UsedUp")~=true or tool:IsDescendantOf(game)then return end
  local len=track.Length
  speed=type(speed)=="number"and speed>0 and speed or 1
  local elapsed=(now()-at)*speed
  if type(len)~="number"or len<=0 or elapsed>=len-.12 then return end
  local a=Instance.new("Animation");a.AnimationId=id
  local loaded,t=pcall(function()return animator:LoadAnimation(a)end);a:Destroy()
  if not loaded or not t then return end
  row.untilT=now()+(len-elapsed)/speed+.05;tailOwned[t]=row
  t.Priority=priority;t.Looped=false
  t:Play(0,type(weight)=="number"and weight>0 and weight or 1,speed)
  t.TimePosition=math.clamp(elapsed,0,len-.01)
  count("resume")
 end)
 tailWatches[track]=connection
end

-- a local stand-in of a held item (all its visible parts, welded to the arm) for `dur` seconds after the Tool is gone
local function legacyKeepInHand(char, tool, dur)
	if not (char and tool) then return end
	local arm = char:FindFirstChild("Right Arm") or char:FindFirstChild("RightHand")
	if not arm then return end
	local copies = {}
	for _, d in ipairs(tool:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 0.95 then
			local ok, c = pcall(function() return d:Clone() end)
			if ok and c then
				for _, k in ipairs(c:GetChildren()) do if not (k:IsA("SpecialMesh") or k:IsA("Decal") or k:IsA("Texture") or k:IsA("SurfaceAppearance")) then k:Destroy() end end
				c.Anchored = false c.CanCollide = false c.CanTouch = false c.CanQuery = false c.Massless = true
				local want = c.Transparency
				c.Transparency = 1
				local wc = Instance.new("WeldConstraint")
				c.CFrame = d.CFrame
				c.Parent = folder()
				wc.Part0 = arm wc.Part1 = c wc.Parent = c
				table.insert(copies, { p = c, want = want, src = d })
			end
		end
	end
	local shown = false
	local function show()
		if shown then return end
		shown = true
		for _, e in ipairs(copies) do if e.p.Parent then e.p.Transparency = e.want end end
	end
	tool.AncestryChanged:Connect(function() if not tool:IsDescendantOf(char) then show() end end)
	task.delay(dur, function() for _, e in ipairs(copies) do if e.p.Parent then e.p:Destroy() end end end)
end

-- Own only the existing cosmetic blower stand-in; never a usable Tool or new effect audience.
local heldOwned={}
local function heldDrop(g)
 if g.closed then return end
 g.closed=true;heldOwned[g.char]=nil
 if g.connection then g.connection:Disconnect();g.connection=nil end
 for _,e in ipairs(g.parts)do e.p:Destroy()end
 table.clear(g.parts)
end
local function heldValid(g)
 return tailOn()and M.on()and g.char.Parent and g.hum.Parent==g.char and g.hum.Health>0 and g.arm.Parent==g.char and (not g.owner or(g.owner.Character==g.char and g.owner:GetAttribute("InRound")==true))and now()<g.untilT
end
local function heldUpdate(g)
 if g.closed then return end
 if not heldValid(g)then heldDrop(g);return end
 local current=g.char:FindFirstChildOfClass("Tool")
 if current and current~=g.tool then heldDrop(g);return end
 if not g.tool:IsDescendantOf(g.char)then
  -- An unequipped but existing Tool is not consumed, even if its last use was accepted.
  if g.tool:GetAttribute("UsedUp")~=true or g.tool:IsDescendantOf(game)then heldDrop(g);return end
  if not g.shown then
   g.shown=true
   for _,e in ipairs(g.parts)do if e.p.Parent then e.p.Transparency=e.want end end
  end
 end
end
RunService.Heartbeat:Connect(function()for _,g in pairs(heldOwned)do heldUpdate(g)end end)
function M.keepInHand(char,tool,dur)
 if not tailOn()then return legacyKeepInHand(char,tool,dur)end
 if not(char and tool and type(dur)=="number"and dur==dur and dur>0 and dur<=4 and tool:IsDescendantOf(char))then return end
 local hum=char:FindFirstChildOfClass("Humanoid")
 local arm=char:FindFirstChild("Right Arm")or char:FindFirstChild("RightHand")
 if not(hum and arm and hum.Health>0)then return end
 local prior=heldOwned[char];if prior then heldDrop(prior)end
 local g={char=char,hum=hum,arm=arm,tool=tool,owner=Players:GetPlayerFromCharacter(char),untilT=now()+dur,parts={}}
 if not heldValid(g)then return end
 local ok=pcall(function()
  for _,d in ipairs(tool:GetDescendants())do
   if #g.parts>=24 then break end
   if d:IsA("BasePart")and d.Transparency<.95 then
    local c=d:Clone()
    if c then
     table.insert(g.parts,{p=c,want=d.Transparency})
     for _,k in ipairs(c:GetDescendants())do if not(k:IsA("SpecialMesh")or k:IsA("Decal")or k:IsA("Texture")or k:IsA("SurfaceAppearance"))then k:Destroy()end end
     c.Anchored=false;c.CanCollide=false;c.CanTouch=false;c.CanQuery=false;c.Massless=true;c.Transparency=1
     c.CFrame=d.CFrame;c.Parent=folder()
     local wc=Instance.new("WeldConstraint");wc.Part0=arm;wc.Part1=c;wc.Parent=c
    end
   end
  end
 end)
 if not ok or #g.parts==0 then heldDrop(g);return end
 heldOwned[char]=g
 g.connection=tool.AncestryChanged:Connect(function()heldUpdate(g)end)
 heldUpdate(g)
end

function M.stopHeld(char)
 local g=heldOwned[char];if g then heldDrop(g)end
end

return M
````
