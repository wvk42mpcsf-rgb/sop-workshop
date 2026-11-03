-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterPlayer.StarterPlayerScripts.RevampFX (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- RevampFX (LocalScript, StarterPlayer.StarterPlayerScripts) — Tab items lab, ITEM REVAMP package (Oct 15 2026).
-- LOOK-ONLY juice for the game's existing items (the owner: "the animations and effects aren't good either ... revamp every
-- single item"). It listens to the server's existing broadcast (ReplicatedStorage.ItemRemotes.ItemFX) and draws, per item
-- (ItemDefs.Revamp): a white hit FLASH on the victim, an impact POP, a particle burst + a spray out the far side, a ring,
-- the item's impact WORD and a tiny camera shake for the attacker/victim; plus finishers (Fireball KABOOM, Slam Hammer
-- SLAM ring, Freeze Ray frost) and the held weapon's trail/glow while its use animation plays. It sends nothing to the
-- server and changes no number. Everything it makes lives in Workspace.LabFX and is removed by Debris.
-- Uses ReplicatedStorage.ItemSystem.LabFX (installed by apply_items). ROLLBACK: delete this LocalScript.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local player = Players.LocalPlayer
local IS = RS:WaitForChild("ItemSystem")
local Defs = require(IS:WaitForChild("ItemDefs"))
local FX = require(IS:WaitForChild("LabFX"))
local fxEv = RS:WaitForChild("ItemRemotes"):WaitForChild("ItemFX")
-- v284 (items FX match the rev3 look): the rev3 models (v282) gave every item its OWN material (steel + gold sword,
-- brass hookshot, teal/orange blaster, hazard-yellow pad, gunmetal + cyan-neon Black Hole Bomb ...), but these effects were
-- still the old neon palette (a cyan sword, a purple bomb). REV3 re-colours each item's effects to its rev3 colours (look
-- only). `rest` = the held item's idle glow: 0 = none (neon glow is kept for the rare Black Hole Bomb, the fire items, and
-- the placed traps' soft glow so you can spot them on the floor). Items not listed (Fireball, Phoenix Feather) are unchanged.
local REV3 = {
	Sword = { color = Color3.fromRGB(255, 179, 26), hot = Color3.fromRGB(242, 247, 252), rest = 0 },
	SlamHammer = { color = Color3.fromRGB(214, 122, 58), hot = Color3.fromRGB(255, 214, 160), rest = 0 },
	Longbow = { color = Color3.fromRGB(70, 190, 110), hot = Color3.fromRGB(235, 255, 225), rest = 0 },
	FreezeRay = { color = Color3.fromRGB(159, 227, 255), hot = Color3.fromRGB(240, 252, 255), rest = 0 },
	Hookshot = { color = Color3.fromRGB(230, 161, 36), hot = Color3.fromRGB(255, 236, 190), rest = 0 },
	SwapBlaster = { color = Color3.fromRGB(20, 194, 180), hot = Color3.fromRGB(220, 255, 250), color2 = Color3.fromRGB(255, 106, 26), rest = 0 },
	BlackHoleBomb = { color = Color3.fromRGB(43, 240, 255), hot = Color3.fromRGB(225, 255, 255), rest = 0.8 },
	BananaPeel = { color = Color3.fromRGB(255, 210, 30), hot = Color3.fromRGB(255, 246, 200), rest = 0.4 },
	LaunchPad = { color = Color3.fromRGB(255, 194, 26), hot = Color3.fromRGB(255, 246, 200), rest = 0.8 },
	Shield = { color = Color3.fromRGB(255, 179, 26), hot = Color3.fromRGB(255, 246, 220), rest = 0 },
	GustFan = { color = Color3.fromRGB(60, 200, 150), hot = Color3.fromRGB(232, 250, 240), rest = 0 },
	TurboSoda = { color = Color3.fromRGB(140, 242, 26), hot = Color3.fromRGB(228, 255, 196), rest = 0 },
}
local function rev3(id, c)
	local r = REV3[id]
	if not r or type(c) ~= "table" then return c end
	local o = table.clone(c)
	o.color, o.hot = r.color, r.hot
	for _, k in ipairs({ "slam", "zap", "grapple", "swap", "gravity", "boom" }) do
		if type(c[k]) == "table" then
			local s = table.clone(c[k])
			s.color, s.hot = r.color, r.hot
			if k == "swap" then s.color2 = r.color2 or s.color2 end
			if k == "boom" and s.smoke then s.smoke = Color3.fromRGB(18, 24, 34) end
			o[k] = s
		end
	end
	return o
end
local RV = {}
for id, c in pairs(Defs.Revamp or {}) do RV[id] = rev3(id, c) end
local REST = -1 -- toolFx(tool, x, REST): back to the item's own idle glow (0 = no glow when idle)
local function restGlow(tool)
	local r = tool and REV3[tool:GetAttribute("ItemId")]
	return r and r.rest or 0.8
end
local WHITE = Color3.new(1, 1, 1)
local Revamp = { hits = 0, booms = 0, slams = 0, zaps = 0, trails = 0, words = 0 }
_G.SOPRevampFX = Revamp
Revamp.REV3, Revamp.RV = REV3, RV
local lastWord = setmetatable({}, { __mode = "k" })

local function rootOf(m) return m and m:FindFirstChild("HumanoidRootPart") end
local function anchorAt(pos, life)
	local p = Instance.new("Part")
	p.Name = "RevampWordAnchor"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.CFrame = CFrame.new(pos)
	p.Parent = FX.folder()
	Debris:AddItem(p, life or 1.4)
	return p
end
local function word(adornee, model, text, color, big)
	if not text or not adornee then return end
	local key = model or adornee
	local t = os.clock()
	if lastWord[key] and t - lastWord[key] < 0.3 then return end
	lastWord[key] = t
	Revamp.words += 1
	FX.word(adornee, text, color, big)
end
local function shakeNear(pos, radius, mag, dur)
	local r = rootOf(player.Character)
	if r and (r.Position - pos).Magnitude <= radius then FX.shake(mag, dur) end
end
-- the held tool's own glow/trail (named Revamp* by apply_revamp)
local function toolFx(tool, trailOn, glow)
	if not tool then return end
	for _, d in ipairs(tool:GetDescendants()) do
		if d.Name == "RevampTrail" and d:IsA("Trail") then
			if trailOn ~= nil then d.Enabled = trailOn and not (FX.lowFx and FX.lowFx()) end -- (Low Detail / Visual Effects Off: no trail; lane A bug sweep v274)
		elseif d.Name == "RevampGlow" and d:IsA("PointLight") and glow then
			d.Brightness = glow == REST and restGlow(tool) or glow
		end
	end
end
Revamp.toolFx = toolFx

-- 1. every hit of a revamped item
local function onHit(id, pos, model, ownerId, power)
	local c = RV[id]
	if not c or typeof(pos) ~= "Vector3" then return end
	Revamp.hits += 1
	local col, hot = c.color or WHITE, c.hot or WHITE
	FX.flash(model, hot, 0.16)
	FX.pop(pos, hot, c.pop or 3, 0.14)
	FX.burst(pos, { n = c.n or 14, tex = c.tex or "star", color = hot, color2 = col, size = c.size or 0.9, speed = 34, life = 0.35 })
	local ownerPlr = ownerId and Players:GetPlayerByUserId(ownerId)
	local ar = ownerPlr and rootOf(ownerPlr.Character)
	if ar then
		local d = pos - ar.Position
		d = Vector3.new(d.X, 0, d.Z)
		if d.Magnitude > 0.1 then
			d = d.Unit
			local cf = CFrame.lookAt(pos, pos + d)
			FX.burst(pos, { n = 8, tex = "streak", color = hot, color2 = col, size = 1.2, speed = 48, life = 0.28, spread = 25, cf = cf })
			FX.ring(pos, col, 0.6, c.ring or 3.4, 0.25, cf * CFrame.Angles(math.rad(90), 0, 0), 0.3)
		end
	end
	local head = model and (model:FindFirstChild("Head") or rootOf(model))
	word(head, model, c.word, col, (power or 0) >= (c.bigAt or 40))
	if (ownerPlr and ownerPlr == player) or model == player.Character then FX.shake(c.shake or 1.2, 0.12) end
end

-- 2. explosions (Fireball, ...)
local function onBoom(id, pos, R, ownerId, hits)
	local c = RV[id]
	local b = c and c.boom
	if not b or typeof(pos) ~= "Vector3" then return end
	Revamp.booms += 1
	R = tonumber(R) or 8
	FX.pop(pos, b.hot, R * 0.9, 0.22)
	FX.light(pos, b.color, 6, R * 3, 0.4)
	FX.ring(pos, b.color, 1, R * 1.15, 0.4, nil, 0.6)
	FX.ring(pos + Vector3.new(0, 0.4, 0), b.hot, 0.5, R * 0.8, 0.3, nil, 0.3)
	FX.burst(pos, { n = 26, tex = b.tex or "glow", color = b.hot, color2 = b.color, size = 2.2, speed = 40, life = 0.5, accel = Vector3.new(0, 12, 0) })
	FX.burst(pos, { n = 12, tex = "smoke", color = b.smoke or Color3.fromRGB(90, 80, 80), size = 3.4, speed = 14, life = 1.1, light = 0, accel = Vector3.new(0, 6, 0) })
	word(anchorAt(pos + Vector3.new(0, 2, 0)), nil, b.word, b.color, true)
	shakeNear(pos, R * 3, b.shake or 3, 0.25)
end

-- 3. the Slam Hammer: its runes heat up through the wind-up, then the ground ring lands on the slam
local function onSwing(id, char)
	local c = RV[id]
	local s = c and c.slam
	local r = rootOf(char)
	if not s or not r then return end
	local tool = char:FindFirstChildOfClass("Tool")
	toolFx(tool, true, 3)
	task.delay(s.at or 0.45, function()
		toolFx(tool, nil, REST)
		task.delay(0.25, function() toolFx(tool, false) end)
		if not r.Parent then return end
		Revamp.slams += 1
		local g = r.Position - Vector3.new(0, 2.8, 0)
		FX.ring(g, s.color, 1, (s.r or 8) * 1.1, 0.35, nil, 0.7)
		FX.ring(g + Vector3.new(0, 0.2, 0), s.hot, 0.5, (s.r or 8) * 0.7, 0.25, nil, 0.35)
		FX.burst(g, { n = 18, tex = "smoke", color = Color3.fromRGB(205, 195, 175), size = 2.6, speed = 26, life = 0.7, light = 0, accel = Vector3.new(0, 8, 0) })
		FX.burst(g, { n = 14, tex = "glow", color = s.hot, color2 = s.color, size = 1.2, speed = 30, life = 0.4 })
		FX.light(g, s.color, 5, 20, 0.3)
		word(r, char, s.word, s.color, true)
		shakeNear(g, 16, 2.5, 0.2)
	end)
end

-- 4. ray items (Freeze Ray): a muzzle flash and frost where the ray ends
local function onZap(id, pts, char)
	local c = RV[id]
	local z = c and c.zap
	if not z or type(pts) ~= "table" or #pts < 1 then return end
	Revamp.zaps += 1
	local tool = char and char:FindFirstChildOfClass("Tool")
	local tip = tool and tool:FindFirstChild("RodTip", true)
	local a = (tip and tip:IsA("Attachment") and tip.WorldPosition) or pts[1]
	local e = pts[#pts]
	if typeof(a) == "Vector3" then
		FX.pop(a, z.hot, 1.6, 0.12)
		FX.burst(a, { n = 8, tex = z.tex or "snow", color = z.hot, color2 = z.color, size = 0.6, speed = 16, life = 0.3 })
		FX.light(a, z.color, 3, 10, 0.15)
	end
	if typeof(e) == "Vector3" then
		FX.burst(e, { n = 16, tex = z.tex or "snow", color = z.hot, color2 = z.color, size = 0.8, speed = 22, life = 0.45 })
		FX.ring(e, z.color, 0.4, 3, 0.3)
	end
end

-- 4b. beam items (Freeze Ray): "ray"(id, from, to, char) -> muzzle flash, frost burst + ring on the target, the word
local function onRay(id, from, to, char)
	local c = RV[id]
	local z = c and c.zap
	if not z or typeof(to) ~= "Vector3" then return end
	Revamp.zaps += 1
	if typeof(from) == "Vector3" then
		FX.pop(from, z.hot, 1.6, 0.12)
		FX.burst(from, { n = 8, tex = z.tex or "snow", color = z.hot, color2 = z.color, size = 0.6, speed = 16, life = 0.3 })
		FX.light(from, z.color, 3, 10, 0.15)
	end
	FX.pop(to, z.hot, 3, 0.16)
	FX.burst(to, { n = 18, tex = z.tex or "snow", color = z.hot, color2 = z.color, size = 0.9, speed = 24, life = 0.5 })
	FX.ring(to, z.color, 0.6, 3.6, 0.3, nil, 0.3)
	FX.light(to, z.color, 4, 14, 0.3)
	word(anchorAt(to + Vector3.new(0, 2.2, 0)), nil, c.word, c.color, true)
	local r = rootOf(player.Character)
	if r and ((r.Position - to).Magnitude < 3 or char == player.Character) then FX.shake(1.4, 0.12) end
end

-- 6. batch 2 finishers
local function onGrapple(char, dest, pos, dur) -- the Hookshot claw bites a spot
	local g = RV.Hookshot and RV.Hookshot.grapple
	if not g or typeof(pos) ~= "Vector3" then return end
	Revamp.grapples = (Revamp.grapples or 0) + 1
	FX.pop(pos, g.hot, 1.8, 0.14)
	FX.burst(pos, { n = 12, tex = "star", color = g.hot, color2 = g.color, size = 0.7, speed = 26, life = 0.35 })
	FX.ring(pos, g.color, 0.4, 2.6, 0.25, nil, 0.25)
	FX.light(pos, g.color, 3, 10, 0.2)
end
local function onSwap(myPos, theirPos, char, model) -- the Swap Blaster: a portal flash at both ends
	local s = RV.SwapBlaster and RV.SwapBlaster.swap
	if not s then return end
	Revamp.swaps = (Revamp.swaps or 0) + 1
	for i, p in ipairs({ myPos, theirPos }) do
		if typeof(p) == "Vector3" then
			local col = i == 1 and s.color or s.color2
			FX.pop(p, Color3.new(1, 1, 1), 4, 0.18)
			FX.ring(p, col, 0.6, 4, 0.35, CFrame.new(p) * CFrame.Angles(0, 0, math.rad(90)), 0.35)
			FX.ring(p - Vector3.new(0, 2.6, 0), col, 0.5, 3.4, 0.35, nil, 0.3)
			FX.burst(p, { n = 16, tex = "star", color = Color3.new(1, 1, 1), color2 = col, size = 0.8, speed = 22, life = 0.45 })
			FX.light(p, col, 4, 14, 0.3)
		end
	end
	word(rootOf(char) or (typeof(myPos) == "Vector3" and anchorAt(myPos)), char, s.word, s.color, true)
	if model then word(model:FindFirstChild("Head") or rootOf(model), model, s.word, s.color2, true) end
	if char == player.Character or model == player.Character then FX.shake(1.6, 0.15) end
end
local function onGravity(id, spot, radius, t) -- the Black Hole Bomb: rings collapse into the hole
	local c = RV[id]
	local g = c and c.gravity
	if not g or typeof(spot) ~= "Vector3" then return end
	Revamp.gravities = (Revamp.gravities or 0) + 1
	radius = tonumber(radius) or 16
	t = tonumber(t) or 1.1
	FX.pop(spot, g.hot, 3, 0.2)
	for k = 0, 2 do
		task.delay(k * t / 3, function()
			FX.ring(spot, k % 2 == 0 and g.color or g.hot, radius * 0.9, 0.6, t / 3 + 0.1, nil, 0.4)
			FX.burst(spot, { n = 10, tex = "glow", color = g.hot, color2 = g.color, size = 0.9, speed = 10, life = 0.45 })
		end)
	end
	FX.light(spot, g.color, 4, radius * 1.5, t)
	word(anchorAt(spot + Vector3.new(0, 3, 0), t + 1), nil, g.word, g.color, true)
end
-- v292 (bug lab): the v281 placed glow was only added if the placed model's parts were already on this client when the
-- "placed" event arrived. With StreamingEnabled the parts (or the model itself) can land a moment later, and then the
-- placed Launch Pad / Banana Peel stayed plain for good. placedGlow returns false until there is a part to light;
-- watchPlaced retries as parts arrive, and every placed model in Workspace.SOPPlaced is watched (also late joiners).
local function placedGlow(m, c)
	if m:FindFirstChild("RevampPlacedGlow", true) then return true end
	local big, rim
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then
			if not big or p.Size.Magnitude > big.Size.Magnitude then big = p end
			if string.find(p.Name, "_rim_", 1, true) then rim = p end
		end
	end
	if not big then return false end
	do
		local gl = Instance.new("PointLight")
		gl.Name = "RevampPlacedGlow"
		gl.Color = c.color gl.Brightness = c.pad and 0.8 or 0.4 gl.Range = 7 gl.Shadows = false
		gl.Parent = big
		if c.pad and not FX.lowFx() then
			local pe = Instance.new("ParticleEmitter")
			pe.Name = "RevampPlacedAura"
			pe.Texture = FX.TEX.star
			pe.Color = ColorSequence.new(WHITE, c.color)
			pe.LightEmission = 1 pe.LightInfluence = 0
			pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0) })
			pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
			pe.Lifetime = NumberRange.new(0.5, 0.9)
			pe.Speed = NumberRange.new(0.6, 1.4)
			pe.SpreadAngle = Vector2.new(180, 180)
			pe.Rate = 1.5
			pe.Parent = rim or big
		end
	end
	return true
end
local function watchPlaced(m, c)
	if placedGlow(m, c) then return end
	local conn
	conn = m.ChildAdded:Connect(function(ch)
		if not ch:IsA("BasePart") then return end
		task.defer(function() if conn and m.Parent and placedGlow(m, c) then conn:Disconnect() conn = nil end end)
	end)
	task.delay(5, function() if conn then conn:Disconnect() conn = nil end end)
end
local function onPlaced(id, spot, m) -- Banana Peel / Launch Pad set down
	local c = RV[id]
	if not c or not c.placed or typeof(spot) ~= "Vector3" then return end
	Revamp.placed = (Revamp.placed or 0) + 1
	FX.pop(spot, c.hot, 1.6, 0.14)
	FX.ring(spot, c.color, 0.3, 2.4, 0.3, nil, 0.25)
	FX.burst(spot, { n = 8, tex = c.tex or "star", color = c.hot, color2 = c.color, size = 0.5, speed = 12, life = 0.35 })
	-- v281: the server's placed copy is built from the tool's parts but drops their glow/sparkles, so the placed peel/pad
	-- looked flat next to the one in your hand. Give the placed copy the same soft glow (+ the pad's sparkles) locally.
	if typeof(m) == "Instance" and m:IsA("Model") then watchPlaced(m, c) end -- v292: retries until the parts are here
end
local function onSlip(model) -- someone stepped on a banana
	local c = RV.BananaPeel
	local r = rootOf(model)
	if not c or not r then return end
	Revamp.slips = (Revamp.slips or 0) + 1
	FX.burst(r.Position + Vector3.new(0, 1.5, 0), { n = 12, tex = "star", color = c.hot, color2 = c.color, size = 0.8, speed = 14, life = 0.6 })
	FX.ring(r.Position - Vector3.new(0, 2.6, 0), c.color, 0.5, 3, 0.3, nil, 0.25)
	word(model:FindFirstChild("Head") or r, model, c.word, c.color, true)
	if model == player.Character then FX.shake(1.2, 0.12) end
end
local function onPad(id, pos, model, padModel) -- a Launch Pad fires someone
	local c = RV[id]
	if not c or not c.pad or typeof(pos) ~= "Vector3" then return end
	Revamp.pads = (Revamp.pads or 0) + 1
	FX.ring(pos, c.color, 0.8, 4.2, 0.3, nil, 0.4)
	FX.burst(pos, { n = 14, tex = "streak", color = c.hot, color2 = c.color, size = 1.2, speed = 40, life = 0.35, spread = 20, cf = CFrame.new(pos) * CFrame.Angles(math.rad(90), 0, 0) })
	FX.light(pos, c.color, 4, 14, 0.25)
	if model then word(model:FindFirstChild("Head") or rootOf(model), model, c.word, c.color, true) end
end
-- 7. batch 3: Shield / Phoenix Feather / Gust Fan / Turbo Soda
local function heldId(char)
	local t = char and char:FindFirstChildOfClass("Tool")
	return t and t:GetAttribute("ItemId"), t
end
local function onBlock(pos, model) -- something bounced off a raised Shield
	local c = RV.Shield
	local id = heldId(model)
	if not c or id ~= "Shield" or typeof(pos) ~= "Vector3" then return end
	Revamp.blocks = (Revamp.blocks or 0) + 1
	FX.pop(pos, c.hot, 3.2, 0.16)
	FX.ring(pos, c.color, 0.8, 4, 0.3, CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), 0.3)
	FX.burst(pos, { n = 14, tex = "star", color = c.hot, color2 = c.color, size = 0.7, speed = 30, life = 0.3 })
	FX.light(pos, c.color, 4, 12, 0.2)
	word(model:FindFirstChild("Head") or rootOf(model), model, c.word, c.color, false)
	if model == player.Character then FX.shake(1, 0.1) end
end
local function onFlap(char, took) -- a Phoenix Feather flap: a burst of fire feathers under you
	local c = RV.PhoenixFeather
	local r = rootOf(char)
	if not c or not r then return end
	Revamp.flaps = (Revamp.flaps or 0) + 1
	local g = r.Position - Vector3.new(0, 2.6, 0)
	FX.ring(g, c.color, 0.6, 4, 0.3, nil, 0.35)
	FX.burst(g, { n = 16, tex = "glow", color = c.hot, color2 = c.color, size = 0.9, speed = 18, life = 0.45, accel = Vector3.new(0, -20, 0) })
	FX.light(g, c.color, 3, 12, 0.25)
	local _, tool = heldId(char)
	toolFx(tool, true, 2)
	task.delay(0.35, function() toolFx(tool, false, REST) end)
end
local function onGlide(char, on) -- gliding: the feather's trail stays on
	local id, tool = heldId(char)
	if id ~= "PhoenixFeather" then return end
	Revamp.glides = (Revamp.glides or 0) + 1
	toolFx(tool, on == true)
end
local gusting = setmetatable({}, { __mode = "k" })
local function onGust(id, char, dur, range) -- Gust Fan: wind streaks pour out of the fan while it blows
	local c = RV[id]
	local r = rootOf(char)
	if not c or not c.gust or not r then return end
	Revamp.gusts = (Revamp.gusts or 0) + 1
	local token = {}
	gusting[char] = token
	local untilT = os.clock() + math.min(tonumber(dur) or 2, 4)
	local function puff()
		if gusting[char] ~= token or os.clock() > untilT or not r.Parent then return end
		local look = r.CFrame.LookVector
		local at = r.Position + look * 2.5 + Vector3.new(0, 0.5, 0)
		FX.burst(at, { n = 6, tex = "streak", color = c.hot, color2 = c.color, size = 1.4, speed = (tonumber(range) or 14) * 3, life = 0.3, spread = 18, cf = CFrame.lookAt(at, at + look) })
		task.delay(0.2, puff)
	end
	puff()
end
local function onGustEnd(id, char) gusting[char] = nil end
local function onEnergy(char, dur) -- Turbo Soda kicks in
	local c = RV.TurboSoda
	local r = rootOf(char)
	if not c or not r then return end
	Revamp.energies = (Revamp.energies or 0) + 1
	FX.flash(char, c.color, 0.4)
	FX.ring(r.Position - Vector3.new(0, 2.6, 0), c.color, 0.5, 5, 0.35, nil, 0.4)
	FX.burst(r.Position, { n = 20, tex = "glow", color = c.hot, color2 = c.color, size = 0.8, speed = 20, life = 0.5, accel = Vector3.new(0, 14, 0) })
	FX.light(r.Position, c.color, 4, 14, 0.4)
	word(char:FindFirstChild("Head") or r, char, c.word, c.color, true)
end
Revamp.onBlock, Revamp.onFlap, Revamp.onGlide, Revamp.onGust, Revamp.onGustEnd, Revamp.onEnergy = onBlock, onFlap, onGlide, onGust, onGustEnd, onEnergy
Revamp.onGrapple, Revamp.onSwap, Revamp.onGravity, Revamp.onPlaced, Revamp.onSlip, Revamp.onPad = onGrapple, onSwap, onGravity, onPlaced, onSlip, onPad

-- v292: every placed peel/pad gets its glow, even when the "placed" event came before (or without) the model on this client
task.spawn(function()
	local folder = game:GetService("Workspace"):WaitForChild("SOPPlaced", 30)
	if not folder then return end
	local function seen(m)
		if not m:IsA("Model") then return end
		local id = string.match(m.Name, "^SOP(.+)$")
		local c = id and RV[id]
		if c and c.placed then watchPlaced(m, c) end
	end
	for _, m in ipairs(folder:GetChildren()) do seen(m) end
	folder.ChildAdded:Connect(seen)
end)
fxEv.OnClientEvent:Connect(function(kind, a, b, c, d, e)
	if kind == "hit" then onHit(a, b, c, d, e)
	elseif kind == "boom" then onBoom(a, b, c, d, e)
	elseif kind == "swing" then onSwing(a, b)
	elseif kind == "zap" then onZap(a, b, c)
	elseif kind == "ray" then onRay(a, b, c, d)
	elseif kind == "grapple" then onGrapple(a, b, c, d)
	elseif kind == "swap" then onSwap(a, b, c, d)
	elseif kind == "gravity" then onGravity(a, b, c, d)
	elseif kind == "placed" then onPlaced(a, b, c)
	elseif kind == "slip" then onSlip(a)
	elseif kind == "pad" then onPad(a, b, c, d)
	elseif kind == "block" then onBlock(a, b)
	elseif kind == "flap" then onFlap(a, b)
	elseif kind == "glide" then onGlide(a, b)
	elseif kind == "gust" then onGust(a, b, c, d)
	elseif kind == "gustEnd" then onGustEnd(a, b)
	elseif kind == "energy" then onEnergy(a, b)
	end
end)
Revamp.onHit, Revamp.onBoom, Revamp.onSwing, Revamp.onZap, Revamp.onRay = onHit, onBoom, onSwing, onZap, onRay

-- 5. a weapon's trail while its revamped use animation plays (any character, so everyone sees it)
local animItem = {}
for id, c in pairs(RV) do
	for _, n in ipairs(c.trailAnims or {}) do
		for _, rig in ipairs({ "R6", "R15" }) do
			local v = Defs.Anims and Defs.Anims[rig] and Defs.Anims[rig][n]
			local num = v and tonumber(string.match(tostring(v), "%d+"))
			if num then animItem[num] = { id = id, dur = c.trailDur or 0.35 } end
		end
	end
end
local hooked = setmetatable({}, { __mode = "k" })
local function hookHum(hum)
	if hooked[hum] then return end
	local animator = hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 5)
	if not animator then return end
	hooked[hum] = true
	animator.AnimationPlayed:Connect(function(track)
		local an = track and track.Animation
		local num = an and tonumber(string.match(tostring(an.AnimationId), "%d+"))
		local e = num and animItem[num]
		if not e then return end
		local char = hum.Parent
		local tool = char and char:FindFirstChildOfClass("Tool")
		if not tool or tool:GetAttribute("ItemId") ~= e.id then return end
		Revamp.trails += 1
		toolFx(tool, true)
		task.delay(e.dur, function() toolFx(tool, false) end)
	end)
end
Revamp.hookHum = hookHum
local function hookChar(ch)
	if not ch then return end
	local hum = ch:FindFirstChildOfClass("Humanoid") or ch:WaitForChild("Humanoid", 5)
	if hum then hookHum(hum) end
end
local function hookPlayer(p)
	p.CharacterAdded:Connect(function(ch) task.spawn(hookChar, ch) end)
	if p.Character then task.spawn(hookChar, p.Character) end
end
Players.PlayerAdded:Connect(hookPlayer)
for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
