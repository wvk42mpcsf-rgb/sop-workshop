-- ProjectileFX (assistant, v96): draws projectiles on every client along the shared Ballistics path. The server decides hits;
-- this only shows them. The shooter's own shot appears instantly (local nonce) and is linked to the server's copy.
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local Ballistics = require(script.Parent:WaitForChild("Ballistics"))
local Defs = require(script.Parent:WaitForChild("ItemDefs"))

local ProjectileFX = {}
-- v284 (items FX match the rev3 look): the thrown Black Hole Bomb's trail + glow were the old purple; the rev3 bomb is gunmetal
-- with CYAN neon. Look only: ItemDefs (and every hit number in it) is untouched; ItemClient's boom flash reads this too.
ProjectileFX.REV3 = {
	BlackHoleBomb = { trail = Color3.fromRGB(120, 245, 255), glow = Color3.fromRGB(43, 240, 255) },
	Hookshot = { trail = Color3.fromRGB(255, 214, 120) }, -- v285: brass claw (was a grey trail)
	-- v389c: the Swap Blaster and Freeze Ray bolts are plain balls (no model); they now glow in their own colour with a trail
	SwapBlaster = { trail = Color3.fromRGB(205, 120, 255), glow = Color3.fromRGB(190, 110, 255), neon = true },
	FreezeRay = { trail = Color3.fromRGB(170, 240, 255), glow = Color3.fromRGB(120, 220, 255), neon = true },
}
-- v285 Hookshot rework: the claw's look + feel live in HookshotFX (found lazily, so this module still loads without it)
local hookFX = nil
local function HF()
	if hookFX == nil then
		local ok, m = pcall(function() local s = script.Parent:FindFirstChild("HookshotFX") return s and require(s) end)
		hookFX = (ok and m) or false
	end
	return hookFX or nil
end
ProjectileFX.hookFX = HF
function ProjectileFX.trailColor(itemId)
	local r = ProjectileFX.REV3[itemId]
	local d = Defs.Items[itemId]
	return (r and r.trail) or (d and d.proj and d.proj.trail)
end
function ProjectileFX.glowColor(itemId)
	local r = ProjectileFX.REV3[itemId]
	local d = Defs.Items[itemId]
	return (r and r.glow) or (d and d.proj and d.proj.glow)
end
local live = {}        -- [key] = { model, origin, v0, g, t0, life, ended }
ProjectileFX._live = live -- SOP v391: Chronos's Temporal Stasis holds projectiles in the air on every screen (StarterPlayerScripts.TemporalStasis holds their t0)
local byServer = {}    -- server id -> key
local byNonce = {}     -- local nonce -> key
local fxFolder

local function folder()
	if fxFolder and fxFolder.Parent then return fxFolder end
	fxFolder = Workspace:FindFirstChild("SOPItemFX")
	if not fxFolder then
		fxFolder = Instance.new("Folder")
		fxFolder.Name = "SOPItemFX"
		fxFolder.Parent = Workspace
	end
	return fxFolder
end
ProjectileFX.folder = folder

local function prep(m)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then d.Anchored = true d.CanCollide = false d.CanQuery = false d.CanTouch = false d.CastShadow = false end
	end
	if m:IsA("BasePart") then m.Anchored = true m.CanCollide = false m.CanQuery = false m.CanTouch = false end
end

local function fallback(itemId)
	local d = Defs.Items[itemId]
	local p = Instance.new("Part")
	if d and d.proj and d.proj.ball then -- pebbles etc.
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.new(d.proj.ball, d.proj.ball, d.proj.ball)
		p.Material = Enum.Material.SmoothPlastic
		p.Color = d.proj.ballColor or d.color
		return p
	end
	p.Size = Vector3.new(0.18, 0.18, 2.4)
	p.Material = Enum.Material.SmoothPlastic
	p.Color = d and d.color or Color3.new(1, 1, 1)
	return p
end

local function makeVisual(itemId)
	local d = Defs.Items[itemId]
	local assets = script.Parent:FindFirstChild("Assets")
	local tpl = d and d.proj and d.proj.visual and assets and assets:FindFirstChild(d.proj.visual) -- v389c: Swap Blaster / Freeze Ray shots have no visual name (ball only) -> nil lookup threw here
	local m = tpl and tpl:Clone() or fallback(itemId)
	local r3 = ProjectileFX.REV3[itemId]
	if not tpl and r3 and r3.neon and m:IsA("BasePart") then m.Material = Enum.Material.Neon end -- v389c
	prep(m)
	-- a faint white trail behind every projectile
	local main = m:IsA("BasePart") and m or m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)
	if main then
		local ta = Instance.new("Attachment") ta.Position = Vector3.new(0, 0.07, 0.6) ta.Parent = main
		local tb = Instance.new("Attachment") tb.Position = Vector3.new(0, -0.07, 0.6) tb.Parent = main
		local tr = Instance.new("Trail")
		tr.Attachment0 = ta tr.Attachment1 = tb
		tr.Lifetime = 0.18
		tr.LightEmission = 1
		tr.FaceCamera = true
		tr.Color = ColorSequence.new(ProjectileFX.trailColor(itemId) or Color3.new(1, 1, 1))
		tr.Transparency = NumberSequence.new(0.55, 1)
		tr.WidthScale = NumberSequence.new(1, 0)
		tr.Parent = main
	end
	local glowC = ProjectileFX.glowColor(itemId)
	if main and glowC then
		local l = Instance.new("PointLight")
		l.Color = glowC l.Range = 10 l.Brightness = 2.5 l.Shadows = false
		l.Parent = main
		local fa = Instance.new("Attachment") fa.Parent = main
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Rate = 40 pe.Lifetime = NumberRange.new(0.2, 0.35) pe.Speed = NumberRange.new(0.5, 1.5)
		pe.LightEmission = 1 pe.Color = ColorSequence.new(glowC)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		pe.Parent = fa
	end
	m.Parent = folder()
	return m
end

local function place(m, cf, rotDeg)
	if rotDeg then cf = cf * CFrame.Angles(math.rad(rotDeg), 0, 0) end
	if m:IsA("BasePart") then m.CFrame = cf else m:PivotTo(cf) end
end
local function rotOf(itemId) local d = Defs.Items[itemId] return d and d.proj and d.proj.visualRot end

-- v107: a boomerang flies flat and spins about the vertical (its flat side faces up), centred on its balance point
local function boomerangCF(pos, t, proj)
	return CFrame.new(pos) * CFrame.Angles(0, -math.rad(proj.spinY or 1080) * t, 0) * CFrame.Angles(math.rad(-90), 0, 0)
end
-- v107 Fishing Rod: the line runs from the rod tip of whoever cast it to the bobber
local function attachLine(m, shooter, proj)
	local tool = shooter and shooter:FindFirstChildOfClass("Tool")
	local tip = tool and tool:FindFirstChild("RodTip", true)
	local main = m:IsA("BasePart") and m or m.PrimaryPart
	if not (tip and tip:IsA("Attachment") and main) then return end
	local eye = Instance.new("Attachment")
	eye.Name = "LineEye"
	local pivot = m:IsA("Model") and m:GetPivot() or main.CFrame
	eye.Position = main.CFrame:PointToObjectSpace(pivot:PointToWorldSpace((proj and proj.lineEye) or Vector3.new(0, 0.47, 0))) -- v111: + lineEye (grapple claw's rope loop)
	eye.Parent = main
	local b = Instance.new("Beam")
	b.Name = "FishingLine"
	b.Attachment0 = tip
	b.Attachment1 = eye
	b.Width0 = 0.05 b.Width1 = 0.05
	b.FaceCamera = true
	b.Segments = 2
	b.LightEmission = 0.3
	b.Color = ColorSequence.new((proj and proj.lineColor) or Color3.fromRGB(245, 245, 245))
	if proj and proj.lineWidth then b.Width0 = proj.lineWidth b.Width1 = proj.lineWidth end
	b.Transparency = NumberSequence.new(0.1)
	b.Parent = main
end

local seq = 0
function ProjectileFX.spawn(itemId, origin, v0, gravity, life, shooter)
	seq += 1
	local key = seq
	local m = makeVisual(itemId)
	local d = Defs.Items[itemId]
	local proj = (d and d.proj) or { gravity = gravity }
	if proj.path then life = Ballistics.pathLife(proj, v0) end
	live[key] = { model = m, origin = origin, v0 = v0, g = gravity, t0 = os.clock(), life = life or 3, itemId = itemId, proj = proj }
	if proj.path == "boomerang" then place(m, boomerangCF(origin, 0, proj)) else place(m, CFrame.lookAt(origin, origin + v0), rotOf(itemId)) end
	if proj.line then pcall(attachLine, m, shooter, proj) end
	live[key].shooter = shooter
	local hf = HF()
	if hf and itemId == hf.ID then pcall(hf.onSpawn, m, shooter, proj) end
	return key
end

-- v731: snap a flying visual onto the server's authoritative path. Origin/v0/gravity change only when they really
-- differ (the server clamped a quick draw's charge or snapped the muzzle to the head); the clock always shifts by the
-- trip time so the visual's t matches the server's t and hits land exactly when they appear to.
function ProjectileFX.reseed(key, origin, v0, gravity, elapsed)
	local p = live[key]
	if not p or p.ended then return end
	if typeof(origin) == "Vector3" and typeof(v0) == "Vector3" then
		if (p.v0 - v0).Magnitude > 0.05 or (p.origin - origin).Magnitude > 0.05 then
			p.origin, p.v0 = origin, v0
			if type(gravity) == "number" then p.g = gravity end
			if p.proj and p.proj.path then p.life = Ballistics.pathLife(p.proj, v0) end
		end
	end
	if type(elapsed) == "number" and elapsed == elapsed and elapsed > 0 then p.t0 = os.clock() - math.min(elapsed, 2) end
end
function ProjectileFX.linkServer(serverId, key) byServer[serverId] = key end
function ProjectileFX.linkNonce(nonce, key) byNonce[nonce] = key end
function ProjectileFX.keyForNonce(nonce) return byNonce[nonce] end
function ProjectileFX.keyForServer(id) return byServer[id] end
function ProjectileFX.itemOf(key) local p = live[key] return p and p.itemId end

-- stop a projectile at pos; arrows stick in what they hit for a moment
function ProjectileFX.finish(key, pos, how, what)
	local p = live[key]
	if not p or p.ended then return end
	p.ended = true
	live[key] = nil
	for k2, v in pairs(byServer) do if v == key then byServer[k2] = nil end end
	for k2, v in pairs(byNonce) do if v == key then byNonce[k2] = nil end end
	local hf = HF()
	if hf and p.itemId == hf.ID then -- v285: the claw bites / rides / reels home instead of vanishing
		local ok, took = pcall(hf.onFinish, p.model, pos, how, p.shooter, what)
		if ok and took then return end
	end
	local d = Defs.Items[p.itemId]
	local stick = d and d.proj and d.proj.stick and (how == "world")
	if stick and pos then
		local t = math.min(os.clock() - p.t0, p.life)
		local vel = p.proj and Ballistics.pathVel(p.proj, p.origin, p.v0, t) or Ballistics.velocity(p.v0, p.g, t)
		place(p.model, CFrame.lookAt(pos, pos + vel) * CFrame.new(0, 0, 0.5))
		Debris:AddItem(p.model, 2.5)
	else
		p.model:Destroy()
	end
end

RunService.RenderStepped:Connect(function()
	local now = os.clock()
	for key, p in pairs(live) do
		local t = now - p.t0
		if t > p.life + 0.5 then
			p.model:Destroy()
			live[key] = nil
			for k2, v in pairs(byServer) do if v == key then byServer[k2] = nil end end
			for k2, v in pairs(byNonce) do if v == key then byNonce[k2] = nil end end
		elseif p.proj and p.proj.path == "boomerang" then
			place(p.model, boomerangCF(Ballistics.pathPos(p.proj, p.origin, p.v0, math.min(t, p.life)), t, p.proj))
		else
			local pos = Ballistics.position(p.origin, p.v0, p.g, t)
			local vel = Ballistics.velocity(p.v0, p.g, t)
			if vel.Magnitude > 0.01 then
				local d = Defs.Items[p.itemId]
				local spin = d and d.proj and d.proj.spin -- v103: tumbling throwables (Throwing Axe)
				place(p.model, CFrame.lookAt(pos, pos + vel), spin and ((rotOf(p.itemId) or 0) - spin * t) or rotOf(p.itemId))
			end
		end
	end
end)

return ProjectileFX
