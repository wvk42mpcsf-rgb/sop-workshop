-- PillarExtrasServer (assistant, Nov 7 2026 afternoon, SOP Test). The server side of the two Nov 7 movement items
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
	-- Nov 8 (assistant, late-round items): a Lily Pad lasts 1.5x as long while the water is high (ItemSystem.ItemCounters.Late)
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
-- v772 (assistant, Nov 7 evening; owner: "add and improve items just keep working"): BUBBLE SHIELD + SHORT DASH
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
