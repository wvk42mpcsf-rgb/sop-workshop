-- LabItemsNov15Client (StarterPlayerScripts LocalScript, Nov 15 2026 overnight, content lane): client side of the
-- 30 ExtraDefs_OvernightNov15 items. Plugs into LabItemsClient through _G.SOPLabClient.ext (input/aim, keyed by
-- def.lab.mech) and adds one dispatcher to the shared FX table (Lab.H["n15"]; ServerScriptService.LabItemsNov15Server
-- fires LabItemsFX with kind "n15"). Look-only: every hit is decided on the server. Every clip/sound played here is an
-- EXISTING uploaded asset referenced by the def (no new uploads); all geometry is client-side primitive parts, cut by
-- Low Detail / Visual Effects Off / Particles Low, calmed by Reduced-Motion. No core/shared source edited.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local IS = RS:WaitForChild("ItemSystem")
local Defs = require(IS:WaitForChild("ItemDefs"))
local FX = require(IS:WaitForChild("LabFX"))
local Sh = require(IS:WaitForChild("N15Shared"))

local Lab = _G.SOPLabClient
for _ = 1, 600 do
	if Lab and Lab.H and Lab.api and Lab.api.send then break end
	task.wait(0.1)
	Lab = _G.SOPLabClient
end
if not (Lab and Lab.H and Lab.api and Lab.api.send) then warn("[LabItemsNov15Client] LabItemsClient is not running") return nil end
local api, H = Lab.api, Lab.H

local selfMoves = {} -- [conn] = true: live self-motion connections (balloon ride, dashMove); cancelled by clearLocalFx
local N15C = { projs = {}, tethers = {}, zones = {}, walls = {}, selfMoves = selfMoves, version = 1 }
_G.SOPLabNov15Client = N15C -- test handle
local function now() return os.clock() end
local function calm() return player:GetAttribute("ReducedMotion") == true end
local function fewer() return FX.lowFx() or player:GetAttribute("ParticleQuality") == "Low" end
local function myChar() return player.Character end
local rootOf, isMe, handleOf, flat = api.rootOf, api.isMe, api.handleOf, api.flat
local function defOf(id) return Defs.Items and Defs.Items[id] end
local function colOf(id)
	local d = defOf(id)
	return (d and d.color) or Color3.fromRGB(255, 255, 255)
end
local function camGroundSpot(maxDist)
	local cam = Workspace.CurrentCamera
	if not cam then return nil end
	local u = cam.CFrame.LookVector
	local r = Workspace:Raycast(cam.CFrame.Position, u * (maxDist or 120))
	if r and r.Normal.Y > 0.5 then return r.Position end
	return nil
end

-- ===================== input: one single-press "use" for every Nov 15 item =====================
-- thunderbat is the only charge mech in LabItemsClient; all 30 of ours are single-press (a design choice recorded in
-- the delivery notes). fire plays the def's EXISTING swing clip + swing sound instantly (the feel), then sends.
local function n15fire(c)
	api.playSwing(c)
	local snd = c.def.sounds and c.def.sounds.swing
	if snd then FX.sound(snd, handleOf(c.tool), 0.9) end
	api.send(c.id, { phase = "use", dir = api.camLook() })
end

-- aim helper parts (only you see them): a thin line and a flat ring
local aimFolder = nil
local aimCache = {}
local function aimPart(name, shape)
	if not aimFolder or not aimFolder.Parent then
		aimFolder = Instance.new("Folder")
		aimFolder.Name = "N15AimHelpers"
		aimFolder.Parent = Workspace.CurrentCamera
	end
	local p = aimCache[name]
	if not p then
		p = Instance.new("Part")
		p.Name = name
		p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = Color3.new(1, 1, 1)
		p.Transparency = 1
		p.Shape = shape or Enum.PartType.Block
		p.Parent = aimFolder
		aimCache[name] = p
	end
	return p
end
local function hideAim()
	for _, p in pairs(aimCache) do p.Transparency = 1 end
	if api.aimHide then api.aimHide() end
end
local function aimLook(root)
	local look = flat(api.camLook())
	if look.Magnitude < 0.1 then look = flat(root.CFrame.LookVector) end
	return look.Magnitude > 0.01 and look.Unit or Vector3.new(0, 0, -1)
end
local function lineAim(c, root, ok, len)
	local look = aimLook(root)
	local line = aimPart("N15Line")
	line.Shape = Enum.PartType.Block
	line.Size = Vector3.new(0.18, 0.05, len)
	local a = root.Position - Vector3.new(0, 2.9, 0) + look * (len / 2 + 1)
	line.CFrame = CFrame.lookAt(a, a + look)
	line.Transparency = ok and 0.55 or 0.85
end
local aimRayParams = nil
local function aimParams()
	if not aimRayParams then
		aimRayParams = RaycastParams.new()
		aimRayParams.FilterType = Enum.RaycastFilterType.Exclude
	end
	-- mirrors the server's rayExcl(char): every player character + bots/FX folders + own char
	local ex = {}
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(ex, pl.Character) end end
	for _, n in ipairs({ "Bots", "LabFX", "MovementItems", "Nov9Items", "B1Items", "R11CItems", "N12Items" }) do
		local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end
	end
	local ch = myChar() if ch then table.insert(ex, ch) end
	aimRayParams.FilterDescendantsInstances = ex
	return aimRayParams
end
local function ringAim(c, root, ok, r, maxDist)
	-- mirrors the server's pickSpot EXACTLY: ray from the character's HEAD along the aim (Normal.Y > 0.6), then the
	-- same flat-walk fallback (probes from +4, 30 down, steps of -4). No spot -> ring hides (server would refuse).
	local range = maxDist or 120
	local look3 = api.camLook()
	if look3.Magnitude < 0.1 then look3 = root.CFrame.LookVector end
	look3 = look3.Unit -- the server's a.dir: real 3D aim, pitch included
	local look = flat(look3)
	look = look.Magnitude > 0.01 and look.Unit or Vector3.new(0, 0, -1) -- server's unitFlat fallback
	local ch = myChar()
	local head = ch and ch:FindFirstChild("Head")
	local origin = (head and head.Position) or (root.Position + Vector3.new(0, 1.5, 0))
	local spot = nil
	local direct = Workspace:Raycast(origin, look3 * range, aimParams())
	if direct and direct.Normal.Y > 0.6 then spot = direct.Position end
	if not spot then
		for d = range, 10, -4 do -- server's groundAt: probe from +4 down 30, ANY surface counts (slopes included)
			local probe = root.Position + look * d + Vector3.new(0, 4, 0)
			local hit = Workspace:Raycast(probe, Vector3.new(0, -30, 0), aimParams())
			if hit then spot = hit.Position break end
		end
	end
	local ring = aimPart("N15Ring", Enum.PartType.Cylinder)
	if not spot then ring.Transparency = 1 return end
	ring.Size = Vector3.new(0.12, r * 2, r * 2)
	ring.CFrame = CFrame.new(spot + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Transparency = ok and 0.6 or 0.88
end
local aimRayParams = nil
local function arcAim(c, root, ok)
	-- the server's own throw: N15Shared.solveV0 origin + velocity + gravity, walked in steps, stopped by a raycast
	-- where the real shot would stop. Direction + real path only: no landing marker is promised.
	local T = c.def.lab
	local ch = myChar()
	local head = ch and ch:FindFirstChild("Head")
	-- the server's spawnProj: aimOf HEAD origin -> Sh.solveV0(origin, dir, speed); rayExcl filter. Sampled path of the
	-- same v0/gravity family, segment-walked with the same style of LOS ray: direction and honest path, not a landing promise.
	local origin, v0 = Sh.solveV0((head and head.Position) or (root.Position + Vector3.new(0, 1.5, 0)), api.camLook(), T.speed or 55)
	local grav = T.grav or 60
	local pos, stoppedAt = origin, nil
	local step = 0.09
	local dots = 8
	for i = 1, dots do
		local dot = aimPart("N15Arc" .. i, Enum.PartType.Ball)
		if stoppedAt then
			dot.Transparency = 1
		else
			local nextPos = origin + v0 * (step * i) + Vector3.new(0, -0.5 * grav * (step * i) ^ 2, 0)
			local hit = Workspace:Raycast(pos, nextPos - pos, aimParams())
			if hit then stoppedAt = hit.Position nextPos = hit.Position end
			dot.Size = Vector3.new(0.35, 0.35, 0.35)
			dot.CFrame = CFrame.new(nextPos)
			dot.Transparency = ok and (0.35 + i * 0.07) or 0.9
			pos = nextPos
		end
	end
end
local function selfRingAim(c, root, ok, r)
	local ring = aimPart("N15Ring", Enum.PartType.Cylinder)
	ring.Size = Vector3.new(0.12, r * 2, r * 2)
	ring.CFrame = CFrame.new(root.Position - Vector3.new(0, 2.8, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Transparency = ok and 0.7 or 0.9
end

-- per-mech aim: what you see while the item is in hand (matches the server's real shape)
local AIM = {
	n15_foambat = function(c, root, ok) lineAim(c, root, ok, c.def.lab.range or 6.5) end,
	n15_meteormitt = function(c, root, ok) lineAim(c, root, ok, (c.def.lab.dash or 7) + (c.def.lab.reach or 5.5)) end,
	n15_tidetrident = function(c, root, ok) lineAim(c, root, ok, c.def.lab.range or 7.5) end,
	n15_stormrod = function(c, root, ok) selfRingAim(c, root, ok, c.def.lab.range or 18) end,
	n15_snowball = function(c, root, ok) lineAim(c, root, ok, 20) end,
	n15_dash = function(c, root, ok) lineAim(c, root, ok, c.def.lab.dist or 12) end,
	n15_web = function(c, root, ok) lineAim(c, root, ok, c.def.lab.range or 22) end,
	n15_magnet = function(c, root, ok) selfRingAim(c, root, ok, c.def.lab.range or 18) end,
	n15_comet = function(c, root, ok) ringAim(c, root, ok, c.def.lab.blastR or 7, c.def.lab.range or 60) end,
	n15_geyser = function(c, root, ok) ringAim(c, root, ok, c.def.lab.r or 5, c.def.lab.range or 45) end,
	n15_boombox = function(c, root, ok) selfRingAim(c, root, ok, c.def.lab.blastR or 8) end,
	n15_party = function(c, root, ok) selfRingAim(c, root, ok, c.def.lab.blastR or 5) end,
	n15_slime = function(c, root, ok) arcAim(c, root, ok) end,
	n15_smoke = function(c, root, ok) arcAim(c, root, ok) end,
	n15_totem = function(c, root, ok) selfRingAim(c, root, ok, c.def.lab.zoneR or 7) end,
	n15_echo = function(c, root, ok) hideAim() end, -- the bell marks where you stand: nothing to aim
	n15_spring = function(c, root, ok) hideAim() end,
	n15_balloon = function(c, root, ok) hideAim() end,
	n15_pogo = function(c, root, ok) selfRingAim(c, root, ok, c.def.lab.shockR or 5) end,
}
-- everything else (the throwers) gets the arc preview by default
local EXT = {}
for id, d in pairs(Defs.Items or {}) do
	if d.nov15 and d.kind == "lab" and d.lab and d.lab.mech then
		local mech = d.lab.mech
		if not EXT[mech] then
			EXT[mech] = {
				fire = n15fire,
				aim = function(c, root, ok)
					local f = AIM[mech]
					if f then f(c, root, ok) else arcAim(c, root, ok) end
				end,
				unequip = hideAim,
			}
		end
	end
end
for k, v in pairs(EXT) do Lab.ext[k] = v end
N15C.EXT = EXT

-- ===================== effects everyone sees (fired by the server with kind "n15") =====================
local function snd(name, at, vol, pitch) if name then FX.sound(name, at, vol or 0.8, pitch) end end
local function hitSound(id, at)
	local d = defOf(id)
	snd(d and d.sounds and d.sounds.hit or "Pow", at, 0.9)
end
local projs = N15C.projs -- list of { part, pos, vel, grav, til, id, token, tracked }
local projsByToken = {}
local function dropProj(i)
	local p = projs[i]
	if p.token then projsByToken[p.token] = nil end
	if p.part.Parent then p.part:Destroy() end
	table.remove(projs, i)
end
local function flyProj(id, pos, vel, grav, life, radius, token, scaleMul)
	if fewer() and #projs > 24 then return end
	local size = math.clamp((radius or 0.7) * 2 * (scaleMul or 1), 0.3, 2.2)
	local b = FX.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(size, size, size), Color = colOf(id), Parent = FX.folder() })
	b.Material = Enum.Material.Neon
	b.CFrame = CFrame.new(pos)
	local entry = { part = b, pos = pos, vel = vel, grav = grav or 60, til = now() + math.min(life or 3, 5) + 0.4, id = id, token = token, size = size }
	table.insert(projs, entry)
	if token then projsByToken[token] = entry end
	Debris:AddItem(b, math.min(life or 3, 5) + 0.7)
end
local function popAt(id, pos, r, soundName, big)
	local col = colOf(id)
	FX.burst(pos, { color = col, n = fewer() and 8 or math.clamp(10 + r * 2, 10, 30), speed = 10 + r * 2, life = 0.4 })
	FX.ring(pos, col, 0.5, r or 4, 0.35)
	if big then FX.pop(pos, col, (r or 4) * 0.8, 0.3) end
	snd(soundName, pos, 0.9)
end
local strikeMarks = {} -- [token] = warning model, so a cancelled strike can drop the ring early
local function markAt(id, pos, r, dur, label, token)
	-- the pre-strike warning ring (same thin white dashed language as the wrench's geyser marks)
	local col = colOf(id)
	local n = fewer() and 10 or 18
	local model = Instance.new("Model")
	model.Name = "N15Mark"
	for k = 1, n do
		local a = (k - 0.5) / n * math.pi * 2
		local p = FX.part({ Size = Vector3.new(0.14, 0.04, (2 * math.pi * r / n) * 0.6), Color = col, Parent = model })
		local q = pos + Vector3.new(math.cos(a) * r, 0.06, math.sin(a) * r)
		p.CFrame = CFrame.lookAt(q, q + Vector3.new(-math.sin(a), 0, math.cos(a)))
		p.Transparency = 0.35
	end
	model.Parent = FX.folder()
	if type(token) == "string" then
		strikeMarks[token] = model
		task.delay(dur + 0.2, function()
			if strikeMarks[token] == model then strikeMarks[token] = nil end
		end)
	end
	Debris:AddItem(model, dur + 0.1)
	task.delay(math.max(dur - 0.25, 0.05), function()
		for _, p in ipairs(model:GetChildren()) do FX.tween(p, 0.25, { Transparency = 1 }) end
	end)
	if label and not calm() then FX.ring(pos, col, r * 0.4, r, math.min(dur, 0.8)) end
end
local tethers = N15C.tethers -- [token] = { beam, a0, a1 }
local function tetherBeam(id, charA, charB, time, token)
	local ra, rb = rootOf(charA), rootOf(charB)
	if not (ra and rb) then return end
	tetherBeamEnd(id)
	local a0 = Instance.new("Attachment") a0.Parent = ra
	local a1 = Instance.new("Attachment") a1.Parent = rb
	local beam = Instance.new("Beam")
	beam.Color = ColorSequence.new(colOf(id))
	beam.Width0, beam.Width1 = 0.25, 0.25
	beam.FaceCamera = true
	beam.Attachment0, beam.Attachment1 = a0, a1
	beam.Parent = ra
	tethers[token or id] = { beam = beam, a0 = a0, a1 = a1 }
	task.delay(time or 4, function() tetherBeamEnd(token or id) end)
end
function tetherBeamEnd(token)
	local t = tethers[token]
	if not t then return end
	tethers[token] = nil
	for _, o in ipairs({ t.beam, t.a0, t.a1 }) do if o and o.Parent then o:Destroy() end end
end
local zones = N15C.zones -- list of { model, til }
-- round end / character removal: every local effect drops with no pop, self-movement cancels. The server's
-- RoundStateEvent clears server state; RoundUIEvent (Winner/ResetToLobby/Intermission/RoundStart) is the client signal.
local roundLive = true -- a round may already be live when this script starts; RoundStart/Winner/etc. correct it
local charRemoving = false
local cleanupHooks = {} -- late-bound cleaners (held-motion lives below clearLocalFx)
local function clearLocalFx()
	for _, f in ipairs(cleanupHooks) do f() end
	for i = #projs, 1, -1 do -- backward: safe removal; destroys the ACTUAL part, clears the token map
		local p = projs[i]
		if p.token then projsByToken[p.token] = nil end
		if p.part and p.part.Parent then p.part:Destroy() end
		table.remove(projs, i)
	end
	for token in pairs(tethers) do tetherBeamEnd(token) end
	for i = #zones, 1, -1 do
		local z = zones[i]
		if z.model and z.model.Parent then z.model:Destroy() end
		table.remove(zones, i)
	end
	for token, model in pairs(strikeMarks) do
		strikeMarks[token] = nil
		if model and model.Parent then model:Destroy() end
	end
	for conn in pairs(selfMoves) do if conn.Connected then conn:Disconnect() end selfMoves[conn] = nil end
	for _, p in pairs(aimCache) do p.Transparency = 1 end -- the aim helpers hide; nothing is orphaned
	if api.aimHide then api.aimHide() end
end
local roundUI = RS:FindFirstChild("RoundUIEvent")
if roundUI and roundUI:IsA("RemoteEvent") then
	roundUI.OnClientEvent:Connect(function(kind)
		-- round-live latch, grounded in the 1155 client handler (RoundUILocalScript): RoundStart opens;
		-- Intermission/ResetToLobby/Winner close. EVERY other kind (AliveCount, TimerUpdate, TimerWarning,
		-- WaterLevel, KillFeed, SuddenDeath, Countdown, RoundBanner, WaterRising, Beep, Whoosh) leaves it alone.
		if kind == "RoundStart" then roundLive = true
		elseif kind == "Intermission" or kind == "Winner" or kind == "ResetToLobby" then roundLive = false end
		if kind == "Intermission" or kind == "Winner" or kind == "ResetToLobby" or kind == "RoundStart" then clearLocalFx() end
	end)
end
player.CharacterRemoving:Connect(function()
	charRemoving = true -- latched: the old char can stay "current" with the Tool parented; no held restart until respawn
	clearLocalFx()
end)
-- the item switch is a REPLICATED BoolValue (ReplicatedStorage.NewItemsNov15, owned by NewItemsNov15ToolsBoot):
-- the same source the server's liveOn() reads. OFF clears local FX/held motion immediately. The value can be
-- created AFTER this script loads or REPLACED, so bind the current one and watch for the next.
local function switchOff()
	local sw = RS:FindFirstChild("NewItemsNov15")
	return sw ~= nil and sw.Value == false -- nil-tolerant, exactly like the server's liveOn(): missing = on
end
local boundSwitch = nil
local function bindSwitch(sw)
	if boundSwitch == sw then return end
	boundSwitch = sw
	sw:GetPropertyChangedSignal("Value"):Connect(function()
		if sw.Value == false then clearLocalFx() end
	end)
	if sw.Value == false then clearLocalFx() end -- bound late or replaced while already OFF: clear now
end
do
	local sw0 = RS:FindFirstChild("NewItemsNov15")
	if sw0 then bindSwitch(sw0) end
	RS.ChildAdded:Connect(function(c)
		if c.Name == "NewItemsNov15" and c:IsA("BoolValue") then bindSwitch(c) end
	end)
end
player:GetAttributeChangedSignal("InRound"):Connect(function()
	if player:GetAttribute("InRound") ~= true then clearLocalFx() end -- the server's charActive reads the same attribute
end)
local function hookDeath(ch)
	local hum = ch:WaitForChild("Humanoid", 5)
	if hum then hum.Died:Connect(function() clearLocalFx() end) end
end
if player.Character then task.spawn(hookDeath, player.Character) end
player.CharacterAdded:Connect(function(char) charRemoving = false hookDeath(char) end)
local function pruneZones()
	local t = now()
	for i = #zones, 1, -1 do
		local z = zones[i]
		if (z.til and t > z.til) or not (z.model and z.model.Parent) then
			if z.model and z.model.Parent then z.model:Destroy() end
			table.remove(zones, i)
		end
	end
end
local function zoneFx(kind2, id, pos, r, life)
	pruneZones()
	-- no id-level dedupe: every cast (any player's, same item or not) gets its own zone visual; one insert per call
	local col = colOf(id)
	local disc = FX.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, r * 2, r * 2), Color = col, Parent = FX.folder() })
	disc.CFrame = CFrame.new(pos + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90))
	disc.Transparency = 1
	disc.Material = Enum.Material.Neon
	if kind2 == "smoke" and not fewer() then
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = FX.TEX.glow
		pe.Color = ColorSequence.new(col)
		pe.Size = NumberSequence.new(2.5, 4)
		pe.Transparency = NumberSequence.new(0.6, 1)
		pe.Lifetime = NumberRange.new(0.8, 1.4)
		pe.Rate = 14
		pe.Speed = NumberRange.new(1, 3)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Parent = disc
	end
	Debris:AddItem(disc, life + 0.2)
	FX.tween(disc, 0.25, { Transparency = kind2 == "smoke" and 0.82 or 0.6 })
	table.insert(zones, { model = disc, til = now() + life, id = id, base = disc.CFrame })
	task.delay(math.max(life - 0.3, 0.1), function()
		if disc.Parent then FX.tween(disc, 0.3, { Transparency = 1 }) end
	end)
end
local function charFlash(id, model, soundName)
	local r = rootOf(model)
	if r then FX.burst(r.Position, { color = colOf(id), n = fewer() and 6 or 12, speed = 12, life = 0.3 }) end
	hitSound(id, r and r.Position or nil)
end

local A = {}
A.shot = function(id, pos, vel, grav, life, radius, token) flyProj(id, pos, vel, grav, life, radius, token) end
A.mini = function(id, pos, vel, grav, life, token) flyProj(id, pos, vel, grav, life, 0.35, token, 1) end
A.shotEnd = function(token, pos, why)
	-- the server's authoritative impact/expire: the visual pops HERE, never flies on past a real collision
	local p = token and projsByToken[token]
	if not p then return end
	for i, q in ipairs(projs) do if q == p then dropProj(i) break end end
	if typeof(pos) == "Vector3" and why ~= "round" and why ~= "gone" then
		FX.burst(pos, { color = colOf(p.id), n = fewer() and 4 or 8, speed = 8, life = 0.25 })
	end
end
A.shotPos = function(token, pos, size)
	-- steered/grounded shots (bee, snowball): the SERVER owns the path; the visual follows, growing as told
	local p = token and projsByToken[token]
	if not p or not p.part.Parent then return end
	p.tracked = true
	if typeof(pos) == "Vector3" then p.pos = pos p.vel = Vector3.new() end
	if type(size) == "number" then
		p.size = math.clamp(size, 0.3, 4)
		p.part.Size = Vector3.new(p.size, p.size, p.size)
	end
end
A.blast = function(id, pos, r) popAt(id, pos, r or 6, "Boom", true) end
A.crater = function(id, pos, r) popAt(id, pos, r, "Pow", true) end
A.splash = function(id, pos) popAt(id, pos, 3, "Splat") end
A.fizzle = function(id, pos) FX.burst(pos, { color = colOf(id), n = 5, speed = 6, life = 0.25 }) snd("Splat", pos, 0.5, 0.8) end
A.snowBreak = function(id, pos, size) popAt(id, pos, size or 2, "SnowHit") end
A.miniPop = function(id, pos) popAt(id, pos, 1.5, "Pow") end
A.totemPop = function(id, pos, r) popAt(id, pos, r, "Wind", true) end
A.bassDrop = function(id, pos, r) popAt(id, pos, r, "Drum", true) if not calm() then FX.shake(1.2, 0.2) end end
A.cometHit = function(id, pos, r) popAt(id, pos, r, "Boom", true) FX.light(pos, colOf(id), 4, (r or 6) * 2, 0.4) end
A.geyser = function(id, pos, r)
	popAt(id, pos, r, "Splash", true)
	if not fewer() then
		for i = 1, 3 do
			local jet = FX.part({ Size = Vector3.new(r * 0.5, r * (1 + i * 0.5), r * 0.5), Color = colOf(id), Parent = FX.folder() })
			jet.Material = Enum.Material.Neon
			jet.Transparency = 0.4
			jet.CFrame = CFrame.new(pos + Vector3.new(0, r * (1 + i * 0.5) / 2, 0))
			FX.tween(jet, 0.4 + i * 0.1, { Transparency = 1, Size = Vector3.new(r * 0.7, 0.5, r * 0.7) })
			Debris:AddItem(jet, 0.6 + i * 0.1)
		end
	end
end
A.confetti = function(id, pos, r)
	popAt(id, pos, r, "Pow")
	if not fewer() then
		for i = 1, 4 do
			local col = Color3.fromHSV(i / 4, 0.85, 1)
			FX.burst(pos + Vector3.new(0, i * 0.4, 0), { color = col, n = 8, speed = 16, life = 0.6 })
		end
	end
end
A.melee = function(id, char, victim) charFlash(id, victim) end
A.sting = function(id, model, pos) charFlash(id, model) snd("Zap", pos, 0.6, 1.4) end
A.spring = function(id, pos, model) charFlash(id, model) snd("Boing", pos, 0.9) end
A.snap = function(id, pos, model, time) charFlash(id, model) snd("TrapSnap", pos, 0.9) FX.ring(pos, colOf(id), 0.5, 3, 0.3) end
A.thrust = function(id, char, look, range)
	local r = rootOf(char)
	if r and typeof(look) == "Vector3" then FX.bolt(r.Position + Vector3.new(0, 1.5, 0), r.Position + Vector3.new(0, 1.5, 0) + look.Unit * (range or 7), colOf(id), 0.3, 3) end
	snd("Whoosh", r and r.Position or nil, 0.7, 1.2)
end
A.zap = function(id, a, b, model)
	if typeof(a) == "Vector3" and typeof(b) == "Vector3" then FX.bolt(a, b, colOf(id), 0.25, 4) end
	snd("Zap", b, 0.8)
end
A.dash = function(char, look, dist, id)
	local r = rootOf(char)
	if not r then return end
	if not fewer() and typeof(look) == "Vector3" then
		local strip = FX.part({ Size = Vector3.new(0.6, 0.1, dist or 10), Color = colOf(id), Parent = FX.folder() })
		strip.Material = Enum.Material.Neon
		strip.Transparency = 0.5
		local mid = r.Position - Vector3.new(0, 2.5, 0) + look.Unit * (dist or 10) / 2
		strip.CFrame = CFrame.lookAt(mid, mid + look.Unit)
		FX.tween(strip, 0.3, { Transparency = 1 })
		Debris:AddItem(strip, 0.35)
	end
	if isMe(char) then snd("Whoosh", nil, 0.8, 1.3) if not calm() then FX.shake(0.7, 0.15) end end
end
A.pogo = function(char, up)
	local r = rootOf(char)
	if r then FX.ring(r.Position - Vector3.new(0, 2.5, 0), colOf("N15_PogoStick"), 0.5, 4, 0.3) end
	snd("Boing", r and r.Position or nil, 0.9)
	if isMe(char) and not calm() then FX.shake(0.6, 0.15) end
end
A.buff = function(id, char, time)
	local r = rootOf(char)
	if r then FX.burst(r.Position, { color = colOf(id), n = 10, speed = 8, life = 0.5 }) end
	snd("PowerUp", r and r.Position or nil, 0.7)
end
A.balloonUp = function(char, time)
	local r = rootOf(char)
	if r then FX.burst(r.Position, { color = colOf("N15_BalloonBuddy"), n = 8, speed = 6, life = 0.5 }) end
	snd("Bubbles", r and r.Position or nil, 0.6, 1.3)
end
A.magnet = function(id, char, from)
	local r = rootOf(char)
	if r and typeof(from) == "Vector3" then FX.bolt(from, r.Position, colOf(id), 0.2, 4) end
	snd("Pickup", r and r.Position or nil, 0.8)
end
A.web = function(id, origin, pos, model, time)
	if typeof(origin) == "Vector3" and typeof(pos) == "Vector3" then FX.bolt(origin, pos, Color3.new(1, 1, 1), 0.3, 5) end
	charFlash(id, model)
	snd("Splat", pos, 0.7, 0.8)
end
A.gum = function(id, model, time) charFlash(id, model) snd("Splat", nil, 0.7, 0.7) end
A.freeze = function(id, model, time) charFlash(id, model) snd("SnowHit", nil, 0.8) end
A.wallUp = function(id, base, axis, life)
	if typeof(base) == "Vector3" then FX.ring(base, colOf(id), 0.5, 6, 0.4) FX.burst(base, { color = colOf(id), n = 10, speed = 10, life = 0.4 }) end
	snd("SnowHit", base, 0.8, 0.8)
end
A.whiff = function(id, char) snd("Whoosh", rootOf(char) and rootOf(char).Position or nil, 0.5, 0.8) end
A.place = function(id, spot) snd("Equip", spot, 0.7) FX.ring(spot, colOf(id), 0.3, 2, 0.3) end
A.zone = function(kind2, id, pos, r, life) zoneFx(kind2, id, pos, r, life) end
A.tetherStart = function(id, charA, charB, time, token) tetherBeam(id, charA, charB, time, token) snd("Chain", rootOf(charA) and rootOf(charA).Position or nil, 0.7) end
A.tetherEnd = function(id, token) tetherBeamEnd(token or id) end
A.anchorSet = function(char, pos, time)
	snd("Chain", pos, 0.8)
	if typeof(pos) == "Vector3" then FX.ring(pos, colOf("N15_AnchorLine"), 0.3, 2.5, 0.4) end
end
A.anchorSave = function(char, pos)
	local r = rootOf(char)
	snd("Warp", pos, 0.9)
	if r and typeof(pos) == "Vector3" then FX.bolt(r.Position, pos, colOf("N15_AnchorLine"), 0.3, 4) end
	if isMe(char) and not calm() then FX.shake(1, 0.25) end
end
A.anchorGone = function(char) if isMe(char) then snd("Splat", nil, 0.6, 0.7) end end
A.anchorFizzle = function(char, pos) snd("Splat", pos, 0.5, 0.7) end
A.echoMark = function(char, pos, window)
	snd("Warp", pos, 0.7, 1.2)
	if typeof(pos) == "Vector3" then FX.ring(pos, colOf("N15_EchoBell"), 0.4, 3, 0.5) end
end
A.echoBack = function(char, pos)
	local r = rootOf(char)
	snd("Warp", pos, 0.9)
	if r then FX.burst(r.Position, { color = colOf("N15_EchoBell"), n = 12, speed = 10, life = 0.4 }) end
end
A.echoFizzle = function(char) snd("Splat", rootOf(char) and rootOf(char).Position or nil, 0.5, 0.7) end
A.cometMark = function(id, spot, r, delay, token) markAt(id, spot, r or 7, delay or 1.1, true, token) snd("Rocket", spot, 0.6, 0.8) end
A.geyserMark = function(id, spot, r, delay, token) markAt(id, spot, r or 5, delay or 0.9, true, token) end
A.strikeCancel = function(token)
	local model = type(token) == "string" and strikeMarks[token]
	if not model then return end
	strikeMarks[token] = nil
	if model.Parent then model:Destroy() end
end
A.boomboxSet = function(id, spot, delay) snd("Drum", spot, 0.7, 0.9) end
A.refuse = function(text) end -- the cooldown ring + deny toast already say it; keep the channel quiet

-- self-flight, asked of the owning client only (bots are flown by the server)
A.balloon = function(rise, time)
	-- the server's Player state + item switch are authoritative: a late packet after either closes never starts motion
	if player:GetAttribute("InRound") ~= true or switchOff() then return end
	local char = myChar()
	local r = rootOf(char)
	if not r then return end
	local t0 = now()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local out = player:GetAttribute("InRound") ~= true or switchOff() or (char ~= nil and char:GetAttribute("InRound") == false)
		if now() - t0 > (time or 2.5) or not r.Parent or out or (hum and hum.Health <= 0) then
			conn:Disconnect() selfMoves[conn] = nil return
		end
		local v = r.AssemblyLinearVelocity
		r.AssemblyLinearVelocity = Vector3.new(v.X * 0.7, rise or 14, v.Z * 0.7)
	end)
	selfMoves[conn] = true
end
A.dashMove = function(look, dist)
	-- the server asked THIS client to fly its own body: a short burst along the dash direction
	if player:GetAttribute("InRound") ~= true or switchOff() then return end -- late packet while out of round or switched off: refuse
	local char = myChar()
	local r = rootOf(char)
	if not r or typeof(look) ~= "Vector3" then return end
	local t0 = now()
	local dur = math.clamp((dist or 10) / 55, 0.12, 0.3)
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local out = player:GetAttribute("InRound") ~= true or switchOff() or (char ~= nil and char:GetAttribute("InRound") == false)
		if now() - t0 > dur or not r.Parent or out or (hum and hum.Health <= 0) then
			conn:Disconnect() selfMoves[conn] = nil return
		end
		local v = r.AssemblyLinearVelocity
		r.AssemblyLinearVelocity = Vector3.new(look.Unit.X * 55, v.Y * 0.4, look.Unit.Z * 55)
	end)
	selfMoves[conn] = true
end
A.hop = function(up)
	local r = rootOf(myChar())
	if not r then return end
	local v = r.AssemblyLinearVelocity
	r.AssemblyLinearVelocity = Vector3.new(v.X, up or 55, v.Z)
end
H["n15"] = function(action, ...)
	local f = A[action]
	if f then pcall(f, ...) end
end

-- projectile visuals fly on their own clock
RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt or 0.016, 0.05)
	for i = #projs, 1, -1 do
		local p = projs[i]
		if now() > p.til or not p.part.Parent then
			dropProj(i)
		elseif not p.tracked then -- tracked paths are placed by A.shotPos (the server's real position)
			p.vel = p.vel + Vector3.new(0, -p.grav * dt, 0)
			p.pos = p.pos + p.vel * dt
			p.part.CFrame = CFrame.new(p.pos)
		end
	end
end)

-- ===================== the manifests' motion field: named parts on the HELD tool + local FX =====================
-- Spec v2.1: motion = { { part, kind spin/bob/wobble, axis, speed | amp, hz } }. Two honest consumers:
-- (1) HELD TOOL: the NAMED welded part is animated client-side only. WeldConstraints preserve the placed relative
--     frame, so every Heartbeat (after the solver) the part is re-placed at handleRel * offset(mo, t); the weld's
--     snap-back lands between frames and is re-corrected on the next Heartbeat. Speed/amplitude clamped, Reduced-
--     Motion restores the placed frame and stills everything, unequip/death restores too. Server never animates.
-- (2) LOCAL FX: our single-part projectile/zone visuals take a simple generic spin/bob/wobble from the same
--     entries (first matching kind); that is generic FX motion, NOT the art's named-part animation.
local Models = nil
pcall(function() Models = require(IS:WaitForChild("Nov15ItemModels", 5)) end)
local motionById = {}
local motionByTool = {}
if type(Models) == "table" then
	for toolName, m in pairs(Models) do
		if type(m) == "table" and type(m.motion) == "table" then motionByTool[toolName] = m.motion end
	end
	for id, d in pairs(Defs.Items or {}) do
		if d.nov15 and d.tool and motionByTool[d.tool] then motionById[id] = motionByTool[d.tool] end
	end
end
local function motionOf(id, kind)
	for _, mo in ipairs(motionById[id] or {}) do if mo.kind == kind then return mo end end
	return nil
end
local heldAnim = {} -- [tool] = { handle, parts = { { orig, clone, rel, mo } } }
N15C.heldAnim = heldAnim -- fixture introspection, same pattern as selfMoves
local mtc = 0 for _ in pairs(motionByTool) do mtc += 1 end N15C.motionToolCount = mtc
-- HELD MOTION VIA CLIENT-VISUAL CLONES: direct CFrame writes on a WeldConstraint part move the WHOLE connected
-- assembly (official WeldConstraint repositioning behavior), so the physical tool is NEVER touched. For each
-- motion entry we clone the named part (Anchored, non-colliding, not in any weld assembly), hide the original
-- client-locally (LocalTransparencyModifier), and place the clone at handle.CFrame * rel * offset(mo, t) every
-- Heartbeat. The clone follows the hand through the handle's own CFrame. Cleanup restores/destroys everything.
local function heldStop(tool)
	local h = heldAnim[tool] if not h then return end
	for _, e in ipairs(h.parts) do
		if e.clone and e.clone.Parent then e.clone:Destroy() end
		if e.orig and e.orig.Parent then e.orig.LocalTransparencyModifier = e.oldLtm or 0 end -- the EXACT prior value
	end
	heldAnim[tool] = nil
end
local function heldStart(tool)
	if heldAnim[tool] then return end
	local list = motionByTool[tool.Name] if not list then return end
	local handle = tool:FindFirstChild("Handle") if not handle then return end
	local parts = {}
	for _, mo in ipairs(list) do
		local orig = type(mo.part) == "string" and tool:FindFirstChild(mo.part, true)
		if orig and orig:IsA("BasePart") and orig ~= handle then
			local clone = orig:Clone()
			for _, d in ipairs(clone:GetDescendants()) do -- strip joints/scripts: the clone joins NO assembly
				if d:IsA("WeldConstraint") or d:IsA("Weld") or d:IsA("Motor6D") or d:IsA("Snap")
					or d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ModuleScript") then d:Destroy() end
			end
			clone.Anchored = true clone.CanCollide = false clone.CanQuery = false clone.CanTouch = false
			clone.CFrame = orig.CFrame
			clone.Parent = FX.folder()
			local oldLtm = orig.LocalTransparencyModifier
			orig.LocalTransparencyModifier = 1
			table.insert(parts, { orig = orig, clone = clone, rel = handle.CFrame:Inverse() * orig.CFrame, mo = mo, oldLtm = oldLtm })
		end
	end
	if #parts > 0 then heldAnim[tool] = { handle = handle, parts = parts } end
end
local function heldEligible(char)
	-- every condition required before held motion starts or continues. The switch IS client-readable:
	-- ReplicatedStorage.NewItemsNov15 (BoolValue, owned by NewItemsNov15ToolsBoot), the same source the server's
	-- liveOn() reads - nil-tolerant exactly like liveOn (missing switch = on).
	if charRemoving or not roundLive then return false end
	if switchOff() then return false end
	if player:GetAttribute("InRound") ~= true then return false end
	if player:GetAttribute("ReducedMotion") == true then return false end
	if not char or not char.Parent then return false end -- char comes from myChar(): it IS the current character
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return false end
	return true
end
N15C.eligDbg = function()
	local char = myChar()
	return { removing = charRemoving, live = roundLive, inRound = player:GetAttribute("InRound"),
		rm = player:GetAttribute("ReducedMotion"), hasChar = char ~= nil, parented = char ~= nil and char.Parent ~= nil,
		isCurrent = char == player.Character, toolChild = char ~= nil and char:FindFirstChild("Balloon Buddy") ~= nil }
end
local function heldScan()
	local char = myChar()
	for tool in pairs(heldAnim) do if tool.Parent ~= char then heldStop(tool) end end
	if not heldEligible(char) then return end
	for _, ch in ipairs(char:GetChildren()) do
		if ch:IsA("Tool") and motionByTool[ch.Name] then heldStart(ch) end
	end
end
table.insert(cleanupHooks, function() for tool in pairs(heldAnim) do heldStop(tool) end end) -- round/InRound/death clean up too
local function heldMotionTick(t)
	if not heldEligible(myChar()) then for tool in pairs(heldAnim) do heldStop(tool) end return end -- ineligible: stop, never restart
	heldScan()
	for _, h in pairs(heldAnim) do
		if h.handle.Parent then
			for _, e in ipairs(h.parts) do
				if e.clone.Parent and e.orig.Parent then
					local mo, off = e.mo, CFrame.new()
					if mo.kind == "spin" then
						local a = math.clamp(mo.speed or 2, -6, 6) * t
						if mo.axis == "x" then off = CFrame.Angles(a, 0, 0)
						elseif mo.axis == "z" then off = CFrame.Angles(0, 0, a)
						else off = CFrame.Angles(0, a, 0) end
					elseif mo.kind == "bob" then
						off = CFrame.new(0, math.clamp(mo.amp or 0.1, 0, 0.5) * math.sin((mo.hz or 1) * 6.28318 * t), 0)
					elseif mo.kind == "wobble" then
						local a = math.clamp(mo.amp or 0.05, 0, 0.4) * math.sin((mo.hz or 3) * 6.28318 * t)
						off = CFrame.Angles(a, 0, a)
					end
					e.clone.CFrame = h.handle.CFrame * e.rel * off
				end
			end
		end
	end
end
RunService.Heartbeat:Connect(function()
	if calm() then for tool in pairs(heldAnim) do heldStop(tool) end return end
	local t = now()
	heldMotionTick(t)
	for _, p in ipairs(projs) do
		if p.part.Parent then
			local sp = motionOf(p.id, "spin")
			local bo = motionOf(p.id, "bob")
			local cf = CFrame.new(p.pos)
			if sp then
				local a = (sp.speed or 2) * t
				if sp.axis == "x" then cf = cf * CFrame.Angles(a, 0, 0)
				elseif sp.axis == "z" then cf = cf * CFrame.Angles(0, 0, a)
				else cf = cf * CFrame.Angles(0, a, 0) end
			end
			if bo then cf = cf + Vector3.new(0, (bo.amp or 0.1) * math.sin((bo.hz or 1) * 6.28318 * t), 0) end
			p.part.CFrame = cf
		end
	end
	for _, z in ipairs(zones) do
		if z.model.Parent then
			local wb = motionOf(z.id, "wobble")
			if wb then
				local a = (wb.amp or 0.05) * math.sin((wb.hz or 3) * 6.28318 * t)
				z.model.CFrame = z.base * CFrame.Angles(a, 0, a)
			end
		end
	end
end)

print("[LabItemsNov15Client] 30 overnight items wired (input, aim, FX, ground-tool motion)")
