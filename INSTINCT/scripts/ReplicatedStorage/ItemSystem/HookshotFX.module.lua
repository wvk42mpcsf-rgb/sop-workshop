-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: ReplicatedStorage.ItemSystem.HookshotFX (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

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
local watchedCore = {}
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
