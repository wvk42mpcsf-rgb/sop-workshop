# v1398 source pack 49

Dated Nov 29, 2026 reference, exported Nov 29. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0492-part-1

Path: `StarterPlayer/StarterPlayerScripts/RevampFX.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `6d54fb4f52d5b100e54daa3424b1ddf04daba2c6d807b3123fffb2eff82259b0`.

````lua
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
````

## s0493-part-1

Path: `StarterPlayer/StarterPlayerScripts/Roster20Client.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `f4a2cb05f03718a77b9fd4c827ba92492c8936fb1c42e9ee4299db232b053342`.

````lua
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
local DeployablePlacement = require(IS:WaitForChild("DeployablePlacement"))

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
	-- Movement is not a visual effect. Preserve its legacy handler even when the packet carries a roster identity.
	if action == "dashMove" then
		if prev then return prev(action, ...) end
		return
	end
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
local Combat = require(IS:WaitForChild("ItemCombat"))
local gloveProbe
local gloveRay = RaycastParams.new()
gloveRay.FilterType = Enum.RaycastFilterType.Exclude
local gloveOverlap = OverlapParams.new()
gloveOverlap.FilterType = Enum.RaycastFilterType.Exclude
local glovePreview = { at = -math.huge }
-- Local current-cover estimate only. Characters are not promised targets; server combat is unchanged.
local function gloveCoverDistance(c, root, look, range)
 local t=os.clock()
 if glovePreview.char==c.char and glovePreview.range==range and t-glovePreview.at<1/30 then
  return glovePreview.distance,glovePreview.blocked
 end
 local origin=root.Position+Vector3.new(0,1.2,0)
 local camera=Workspace.CurrentCamera
 if not camera then return 0 end
 if not gloveProbe or not gloveProbe.Parent then
  gloveProbe=Instance.new("Part") gloveProbe.Name="R20GloveAimProbe"
  gloveProbe.Shape=Enum.PartType.Ball gloveProbe.Size=Vector3.one*(Combat.GLOVE_RADIUS*2)
  gloveProbe.Anchored=true gloveProbe.CanCollide=false gloveProbe.CanTouch=false gloveProbe.CanQuery=false
  gloveProbe.Transparency=1 gloveProbe.CastShadow=false gloveProbe.Parent=camera
 end
 gloveProbe.CFrame=CFrame.new(origin)
 local exclude={camera,c.char}
 for _,p in ipairs(Players:GetPlayers())do if p.Character and p.Character~=c.char then exclude[#exclude+1]=p.Character end end
 for _,name in ipairs({"Bots","Roster20World","Roster20FX"})do
  local folder=Workspace:FindFirstChild(name) if folder then exclude[#exclude+1]=folder end
 end
 gloveRay.FilterDescendantsInstances=exclude
 gloveOverlap.FilterDescendantsInstances=exclude
 local distance,blocked=range,false
 if #Workspace:GetPartsInPart(gloveProbe,gloveOverlap)>0 then distance=0 blocked=true
 else
  local result=Workspace:Spherecast(origin,Combat.GLOVE_RADIUS,look*range,gloveRay)
  if result then distance=math.clamp(result.Distance,0,range) blocked=true end
 end
 glovePreview={at=t,char=c.char,range=range,distance=distance,blocked=blocked}
 return distance,blocked
end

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
 local v = api.camLook()
 local finite = typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z
  and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
 local dir = (finite and v.Magnitude > 0.3) and v.Unit or root.CFrame.LookVector
 local f = Vector3.new(dir.X, 0, dir.Z)
 if f.Magnitude > 0.05 then return f.Unit end
 return Vector3.new(0, 0, -1)
end

-- Match the server ground ray, excluding local camera-only presentation as well.
local placementParams=RaycastParams.new()
placementParams.FilterType=Enum.RaycastFilterType.Exclude
local function placementRay(char, origin, delta)
 local excluded={}
 for _,p in ipairs(Players:GetPlayers())do if p.Character then excluded[#excluded+1]=p.Character end end
 for _,name in ipairs({"Bots","Roster20World"})do
  local folder=Workspace:FindFirstChild(name)
  if folder then excluded[#excluded+1]=folder end
 end
 if char then excluded[#excluded+1]=char end
 if Workspace.CurrentCamera then excluded[#excluded+1]=Workspace.CurrentCamera end
 placementParams.FilterDescendantsInstances=excluded
 return Workspace:Raycast(origin,delta,placementParams)
end

-- Advisory grapple ray: same head origin, full camera direction and query exclusions as server.
local grappleParams = RaycastParams.new()
grappleParams.FilterType = Enum.RaycastFilterType.Exclude
local function grappleAim(c, root)
 local head = c.char and c.char:FindFirstChild("Head")
 local origin = head and head.Position or (root.Position + Vector3.new(0, 1.5, 0))
 local dir = api.camLook()
 local finite = typeof(dir) == "Vector3" and dir.X == dir.X and dir.Y == dir.Y and dir.Z == dir.Z
  and math.abs(dir.X) < 1e6 and math.abs(dir.Y) < 1e6 and math.abs(dir.Z) < 1e6
 dir = (finite and dir.Magnitude > 0.3) and dir.Unit or root.CFrame.LookVector
 local range = c.def.lab.range or 180
 local excluded = {}
 if c.char then excluded[#excluded + 1] = c.char end
 for _, name in ipairs({ "Roster20World", "Roster20FX" }) do
  local folder = Workspace:FindFirstChild(name)
  if folder then excluded[#excluded + 1] = folder end
 end
 if Workspace.CurrentCamera then excluded[#excluded + 1] = Workspace.CurrentCamera end
 grappleParams.FilterDescendantsInstances = excluded
 local hit = Workspace:Raycast(origin, dir * range, grappleParams)
 local distance = hit and math.clamp((hit.Position - origin).Magnitude, 0, range) or range
 return origin, dir, distance
end

-- The existing Blink stops2.5studs before cover. Its floor cue must stop there too.
local function blinkAim(c, root)
 local dir = api.camLook()
 local finite = typeof(dir) == "Vector3" and dir.X == dir.X and dir.Y == dir.Y and dir.Z == dir.Z
  and math.abs(dir.X) < 1e6 and math.abs(dir.Y) < 1e6 and math.abs(dir.Z) < 1e6
 dir = (finite and dir.Magnitude > 0.3) and dir.Unit or root.CFrame.LookVector
 local f = Vector3.new(dir.X, 0, dir.Z)
 local look = f.Magnitude > 0.05 and f.Unit or Vector3.new(0, 0, -1)
 local distance = c.def.lab.dist or 18
 local hit = placementRay(c.char, root.Position, look * distance)
 local travel = hit and math.max(0, (hit.Position - root.Position).Magnitude - 2.5) or distance
 return look, travel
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
	if c.def.lab.mech == "r20_grapple" then
  local origin, dir, distance = grappleAim(c, root)
  if distance < 0.05 then return end
  local line = aimPart("Line")
  line.Color = col
  line.Size = Vector3.new(0.16, 0.05, distance)
  local mid = origin + dir * (distance * 0.5)
  line.CFrame = CFrame.lookAt(mid, mid + dir)
  line.Transparency = fade
 elseif c.def.lab.mech == "r20_blink" then
  local look, travel = blinkAim(c, root)
  local length = travel - 1.5
  if length < 0.05 then return end
  local line = aimPart("Line")
  line.Color = col
  line.Size = Vector3.new(0.16, 0.05, length)
  local mid = root.Position - Vector3.new(0, 2.6, 0) + look * (length * 0.5 + 1.5)
  line.CFrame = CFrame.lookAt(mid, mid + look)
  line.Transparency = fade
 elseif kind == "line" then
		local look = flatLook(root)
  -- Existing floor line starts 1.5 ahead; its far end is the range, not range+1.5.
  local reach = math.clamp(card.range or card.dist or card.length or 18, 8, 40)
  local len = reach - 1.5
		if c.def.lab.mech == "r20_glove" then
   local range=math.max(card.range or 18,16)
   local distance,blocked=gloveCoverDistance(c,root,look,range)
   -- The clear path ends at fist-center travel too, with the same start as cover cases.
   len=math.max(0,distance-1.5)
   if len<0.05 then return end
  end
		local line = aimPart("Line")
		line.Color = col
		line.Size = Vector3.new(0.16, 0.05, len)
		local mid = root.Position - Vector3.new(0, 2.6, 0) + look * (len * 0.5 + 1.5)
		line.CFrame = CFrame.lookAt(mid, mid + look)
		line.Transparency = fade
	elseif c.def.lab.mech == "r20_wall" then
		local look = flatLook(root)
		local ahead = card.ahead or 4.5
		local ghost = aimPart("Wall")
		ghost.Color = col
		ghost.Material = Enum.Material.Ice
		ghost.Size = Vector3.new(card.width or 10, card.height or 6.5, card.thick or 1.3)
		local aheadPos = root.Position + look * ahead + Vector3.new(0, 4, 0)
		local ground = placementRay(c.char, aheadPos, Vector3.new(0, -16, 0))
		local spot = ground and ground.Position or (root.Position + look * ahead)
		ghost.CFrame = CFrame.new(spot + Vector3.new(0, ghost.Size.Y * 0.5, 0), spot + look)
		ghost.Transparency = 0.45
	elseif kind == "ground" or kind == "self" then
		local look = flatLook(root)
		local ahead = kind == "self" and 0 or (card.ahead or 6)
		local radius = DeployablePlacement.radius(card.mech,card) or card.radius or card.blastR or card.trig or 3.2
		local ring = aimPart("Ring", Enum.PartType.Cylinder)
		ring.Color = col
		ring.Size = Vector3.new(0.1, radius * 2, radius * 2)
		local spot = DeployablePlacement.plan(card.mech,root.Position,look,function(origin,delta)
            return placementRay(c.char,origin,delta)
        end)
        if spot then spot += Vector3.new(0,0.08,0)
        else spot = root.Position + look * ahead - Vector3.new(0, 2.7, 0) end
		ring.CFrame = CFrame.new(spot) * CFrame.Angles(0, 0, math.rad(90))
		ring.Transparency = fade
	elseif kind == "arc" then
		local head = c.char and c.char:FindFirstChild("Head")
		local origin = head and head.Position or (root.Position + Vector3.new(0, 1.5, 0))
		local look = api.camLook()
		if look.Magnitude < 0.1 then
			look = root.CFrame.LookVector
		end
		look = look.Unit
		local speed = card.speed or 46
		local grav = card.grav or 70
        local previous = origin + look * 1.2
		for i = 1, 6 do
			local t = i * 0.12
			local pos = origin + look * 1.2 + (look * speed + Vector3.new(0, speed * 0.45, 0)) * t + Vector3.new(0, -0.5 * grav * t * t, 0)
            local hit = placementRay(c.char, previous, pos - previous)
            -- Initial-flight cue only. Current server bounces on floors/sides, not downward-facing ceilings.
            local blocked = hit and hit.Normal.Y >= -0.45
            if blocked then pos = hit.Position end
            local length = (pos - previous).Magnitude
            if length > 0.001 then
                local line = aimPart("Arc" .. i)
                line.Color = col
                line.Size = Vector3.new(0.10, 0.10, length)
                line.CFrame = CFrame.lookAt((previous + pos) * 0.5, pos)
                line.Transparency = fade
            end
            if blocked then break end
            previous = pos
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
				unequip = function()
     hide()
     glovePreview={at=-math.huge}
     if gloveProbe then gloveProbe:Destroy() gloveProbe=nil end
    end,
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

-- POLISH (the owner, playtest clip): the black equip text box above the head is gone. The item name and verb live in the
-- hotbar tooltip / long-press card only. The cooldown shows only as the radial sweep on the hotbar slot.
local function clearLegacyShout(char)
	local head = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
	local old = head and head:FindFirstChild("R20Shout")
	if old then old:Destroy() end
end

if Players.LocalPlayer then
	Players.LocalPlayer.CharacterAdded:Connect(clearLegacyShout)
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
````

## s0494-part-1

Path: `StarterPlayer/StarterPlayerScripts/RoundPodium.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `dce1feb9355b2750e72b523feb85a756fe25ecc918c0bf2309a7dad98c9406f4`.

````lua
-- v336 (Tab): the VICTORY podium sits under the ROUND STARTING card (was covering the #1 pillar top); see V336 below.
-- v334 (Tab worker 3fff780a, Oct 19 2026; real Roblox app, v333 DRAW screen at 800x600: the kill feed drew over the box's right side,
-- your own in-world YOU tag over the DRAW pill, the ROUND STARTING card over the title). While this result screen (DRAW or podium) is
-- up the kill feed is hidden and comes back after (new lines still land in it), the player gets attribute SOPResultScreen = true
-- (OwnPillarMarker keeps the YOU tag off while it is), and the DRAW box sits under the intermission card. Look only.
-- v333 (Tab worker 54a19786, Oct 19 2026; the owner 9:15 PM): a DRAW shows its own DRAW! / NO VICTORY screen with every survivor's card
-- in a self-sizing grid (see "v333 DRAW SCREEN" below) instead of a podium with two #1 blocks. Non-draw rounds: the podium, unchanged.
-- RoundPodium (Tab, lane A, SOP Test v303, Oct 17 2026; the owner: "a PODIUM vibe", look = mockup v303c). Look-only LocalScript.
-- v305 RESKIN (the owner approved mockup v304c, Oct 17): the blocks are cartoon PILLARS shaped like the arena's own (gold /
-- silver / bronze, 1st tallest), headshot rings, name pills, WINNER / YOU tags, ROUND OVER pill, panel, result strip and
-- X are our own art (files/game/mockups/v304c/assets, uploaded as images), names / #1-#3 / stats stay FredokaOne text.
-- NO blessing / kit text on the podium any more (the approved design drops it). Logic (who is where, headshots, bots'
-- 3D headshot, draw / fewer than 3, timing 8 s / X / next 3-2-1) unchanged. Fits PC and phone, kept out of the chat.
-- At the end of every round a PODIUM: 2nd left (silver), 1st centre and tallest (gold, WINNER tag), 3rd right (bronze), each
-- with that player's avatar headshot, name and blessing (its name in its rarity colour), "#1 / #2 / #3" on the block face.
-- Under it a slim strip with YOUR result if you fought this round: YOUR PLACE #N of M (gold / silver / bronze / white),
-- KNOCK-OFFS, SURVIVED, COINS (+N, yellow). White boxes + black outline, Fredoka, no icons. Says "blessing", never "power".
-- Who is where comes from what RoundSystem already sends to EVERY client (nothing is sent, nothing on the server changes):
--   #1 = Winner "<Name> won the round!", #2 = the last one eliminated, #3 = the one before (KillFeed "<Name> was eliminated!",
--   WaterDeath "<Name> drowned!", in the order they arrive). DRAW: no WINNER tag; the last two eliminated share #1 (centre
--   and left), the one before is #3. Fewer than 3 players: the empty blocks stay plain. "Round ended early": no podium.
--   Players: Roblox headshot (Players:GetUserThumbnailAsync; names / ids / blessings noted at RoundStart so a player who
--   left still shows). Bots: a live 3D headshot of the bot's own body (ViewportFrame), blessing line blank.
--   Your strip: place = the alive count when you went out (or 1 for the winner), M = the round's first AliveCount,
--   knock-offs = Eliminations attribute minus its RoundStart value, survived = RoundStart -> out / round end, coins =
--   leaderstats.Coins minus its RoundStart value (live while the podium is up).
-- When: right after the VICTORY win screen (WinScreenV2) closes (or ~1 s after Winner if it never opens); stays 8 s, or until
-- its X, or the next round's 3-2-1 / RoundStart. Players knocked out earlier see it too, with their own strip.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local UIS = game:GetService("UserInputService")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local ev = RS:WaitForChild("RoundUIEvent", 30)
if not ev then return end
local okBC, BC = pcall(function() return require(RS:WaitForChild("BlessingCatalog", 10)) end)
if not okBC then BC = nil end
local okDP, DP = pcall(function() return require(RS:WaitForChild("DeviceProfile", 10)) end)
if not okDP then DP = nil end

local INK = Color3.fromRGB(17, 17, 21)
local WHITE = Color3.fromRGB(255, 255, 255)
local LABEL = Color3.fromRGB(128, 130, 140)
local COIN = Color3.fromRGB(255, 214, 10)
local GOLD, SILVER, BRONZE = Color3.fromRGB(255, 200, 50), Color3.fromRGB(205, 212, 222), Color3.fromRGB(214, 134, 70)
local PLACECOL = { [1] = GOLD, [2] = SILVER, [3] = BRONZE }
local FONT = Enum.Font.FredokaOne
local SHOW_FOR = 8
local WIN_WAIT = 1.0   -- s to see whether the win screen opens
local WIN_MAX = 9      -- s at most behind the win screen

---------------------------------------------------------------- helpers
local function new(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function corner(o, r) return new("UICorner", { CornerRadius = r }, o) end
local function border(o, t) return new("UIStroke", { Thickness = t, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o) end
local function tstroke(o, t) return new("UIStroke", { Thickness = t, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, o) end
local function text(props, parent)
	local base = { BackgroundTransparency = 1, Font = FONT, TextColor3 = INK, TextSize = 16 }
	for k, v in pairs(props) do base[k] = v end
	return new("TextLabel", base, parent)
end
local function lighter(c, f) return Color3.new(c.R + (1 - c.R) * f, c.G + (1 - c.G) * f, c.B + (1 - c.B) * f) end
local function darker(c, f) return Color3.new(c.R * f, c.G * f, c.B * f) end
local function rarityColor(kit)
	if BC and BC.List and kit then
		for _, e in ipairs(BC.List) do
			if e.name == kit then return BC.RarityColors and BC.RarityColors[e.rarity] end
		end
	end
	return nil
end
local function playerByName(name)
	for _, p in Players:GetPlayers() do if p.Name == name then return p end end
	return nil
end
local function botModel(name)
	local bots = Workspace:FindFirstChild("Bots")
	if not bots then return nil end
	for _, b in bots:GetChildren() do
		if b.Name == name or b:GetAttribute("BotName") == name then return b end
	end
	return nil
end
local function fmtTime(s)
	s = math.max(0, math.floor(s + 0.5))
	return string.format("%d:%02d", s // 60, s % 60)
end

---------------------------------------------------------------- art (v305: the approved v304c design, our own PNGs uploaded as images)
local IMG = {
	panel = "rbxassetid://124851814093255",
	pillar = { [1] = "rbxassetid://72423792933753", [2] = "rbxassetid://112513446096369", [3] = "rbxassetid://116066103827506" },
	ring = { [1] = "rbxassetid://97870889496164", [2] = "rbxassetid://129330497820367", [3] = "rbxassetid://101244435110283" },
	namePill = "rbxassetid://129975861562355",
	badge = { [1] = "rbxassetid://95238397959630", [2] = "rbxassetid://92982065119944", [3] = "rbxassetid://90662263931026", white = "rbxassetid://87097729711496" },
	winner = "rbxassetid://95135830001582",
	you = "rbxassetid://83432644493479",
	titlePill = "rbxassetid://126169643648445",
	strip = "rbxassetid://94324040760416",
	close = "rbxassetid://104129504727623",
}
local DIVIDER = Color3.fromRGB(214, 220, 230)
local HEADBG = Color3.fromRGB(226, 240, 255)
local SEGLABEL = Color3.fromHex("5A6785")
local function image(props, parent)
	local base = { BackgroundTransparency = 1, BorderSizePixel = 0, ScaleType = Enum.ScaleType.Stretch }
	for k, v in pairs(props) do base[k] = v end
	return new("ImageLabel", base, parent)
end

---------------------------------------------------------------- UI (design size 440 x 414 = mockup v304c at scale 1; UIScale fits the screen)
local W, PH, FLOOR = 440, 340, 320 -- panel width / height, the pillars' floor line
local gui = new("ScreenGui", { Name = "SOPRoundPodium", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 45,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false }, pg)
-- v305: the approved look keeps the game visible behind the podium (no dark screen)
local dim = new("Frame", { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1,
	BorderSizePixel = 0 }, gui)
local root = new("Frame", { Name = "Podium", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.128, 0), Size = UDim2.fromOffset(W, PH + 74),
	BackgroundTransparency = 1 }, gui)
local uiScale = new("UIScale", { Scale = 1 }, root)
local pShadow = new("Frame", { Name = "Shadow", Position = UDim2.fromOffset(4, 5), Size = UDim2.fromOffset(W, PH), BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 0.73, BorderSizePixel = 0, ZIndex = 1 }, root)
corner(pShadow, UDim.new(0, 18))
local panel = image({ Name = "Panel", Size = UDim2.fromOffset(W, PH), Image = IMG.panel, ImageTransparency = 1, BackgroundTransparency = 0, BackgroundColor3 = WHITE, ZIndex = 2 }, root)
corner(panel, UDim.new(0, 22)) border(panel, 5)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromHex("EEF1F8")) }, panel)
local titlePill = image({ Name = "TitlePill", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(W / 2, 26), Size = UDim2.fromOffset(176, 36),
	Image = IMG.titlePill, ImageTransparency = 1, BackgroundTransparency = 0, BackgroundColor3 = GOLD, ZIndex = 8 }, root)
corner(titlePill, UDim.new(0, 14)) border(titlePill, 3)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("FFD43B"), Color3.fromHex("FF8A0A")) }, titlePill)
local title = text({ Name = "Title", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(W / 2, 26), Size = UDim2.fromOffset(176, 36),
	TextColor3 = WHITE, TextSize = 20, Text = "ROUND OVER", ZIndex = 9 }, root)
tstroke(title, 3)
local closeBtn = new("ImageButton", { Name = "Close", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(W - 22, 22), Size = UDim2.fromOffset(36, 36),
	BackgroundTransparency = 1, Image = IMG.close, ZIndex = 9 }, root)

local SLOT = {
	[1] = { x = W / 2, w = 96, h = 184, r = 36, ts = 26, col = GOLD, label = "#1" },
	[2] = { x = W / 2 - 130, w = 88, h = 140, r = 31, ts = 22, col = SILVER, label = "#2" },
	[3] = { x = W / 2 + 130, w = 88, h = 114, r = 31, ts = 22, col = BRONZE, label = "#3" },
}
local slots = {}
for _, i in { 2, 3, 1 } do
	local S = SLOT[i]
	local top = FLOOR - S.h
	local block = image({ Name = "Block" .. i, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(S.x, top), Size = UDim2.fromOffset(S.w, S.h),
		Image = IMG.pillar[i], BackgroundColor3 = S.col, ZIndex = 3 }, root) -- BackgroundColor3 = its metal (not drawn: the art is the pillar)
	local num = text({ Name = "Place", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, -2, 0, (40 + S.h - 28) / 2 + 6), Size = UDim2.new(1, 0, 0, 34),
		TextSize = S.ts, TextColor3 = WHITE, Text = S.label, ZIndex = 4 }, block)
	tstroke(num, 3)
	local hc = top - S.r + 3
	local ring = new("Frame", { Name = "Head", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(S.x, hc), Size = UDim2.fromOffset(2 * S.r, 2 * S.r),
		BackgroundTransparency = 1, BackgroundColor3 = S.col, ZIndex = 4 }, root)
	local d = math.floor(2 * S.r * 0.8 + 0.5)
	local inner = new("Frame", { Name = "Inner", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(d, d),
		BackgroundColor3 = HEADBG, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 4 }, ring)
	corner(inner, UDim.new(0.5, 0))
	local img = new("ImageLabel", { Name = "Headshot", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = "", ZIndex = 5 }, inner)
	corner(img, UDim.new(0.5, 0))
	image({ Name = "Ring", Size = UDim2.fromScale(1, 1), Image = IMG.ring[i], ZIndex = 6 }, ring)
	local ribbon = nil
	if i == 1 then
		ribbon = image({ Name = "WinnerTag", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(S.x, hc - S.r - 2), Size = UDim2.fromOffset(76, 22),
			Image = IMG.winner, ZIndex = 8 }, root)
	end
	local ny = hc + S.r * 0.92
	local pill = image({ Name = "NamePill", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(S.x, ny), Size = UDim2.fromOffset(64, 22),
		Image = IMG.namePill, ImageTransparency = 1, BackgroundTransparency = 0, BackgroundColor3 = WHITE, ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(44, 40, 212, 48), SliceScale = 0.25, Visible = false, ZIndex = 6 }, root)
	corner(pill, UDim.new(0, 10)) border(pill, 2.5)
	local name = text({ Name = "Name", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(S.x, ny + 0.5), Size = UDim2.fromOffset(56, 22),
		TextSize = 13, Text = "", TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 7 }, root)
	local you = image({ Name = "YouTag", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(S.x - 34, ny - 12), Size = UDim2.fromOffset(38, 18),
		Image = IMG.you, Visible = false, ZIndex = 8 }, root)
	slots[i] = { block = block, num = num, ring = ring, inner = inner, img = img, name = name, pill = pill, you = you, ny = ny, ribbon = ribbon, viewport = nil }
end
-- your strip (white box + black outline art, no caption: "#5 of 8" says it)
local SY, SH = PH + 12, 62
local sShadow = new("Frame", { Name = "StripShadow", Position = UDim2.fromOffset(4, SY + 5), Size = UDim2.fromOffset(W, SH), BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 0.73, BorderSizePixel = 0, ZIndex = 1 }, root)
corner(sShadow, UDim.new(0, 14))
local strip = image({ Name = "YourStrip", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(W / 2, SY), Size = UDim2.fromOffset(W, SH),
	Image = IMG.strip, ImageTransparency = 1, BackgroundTransparency = 0, BackgroundColor3 = WHITE, ZIndex = 2 }, root)
corner(strip, UDim.new(0, 16)) border(strip, 4)
strip:GetPropertyChangedSignal("Visible"):Connect(function() sShadow.Visible = strip.Visible end)
local sBadge = image({ Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(9 + 56, SH / 2), Size = UDim2.fromOffset(112, 44),
	Image = IMG.badge.white, BackgroundColor3 = WHITE, ZIndex = 3 }, strip) -- BackgroundColor3 = the place's colour (not drawn: the art is the badge)
local sPlace = text({ Name = "Place", Position = UDim2.fromOffset(0, 0), Size = UDim2.new(0.55, 0, 1, 0), TextSize = 24, TextColor3 = WHITE, Text = "#1",
	TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 4 }, sBadge)
tstroke(sPlace, 3)
local sOf = text({ Name = "Of", Position = UDim2.new(0.55, 5, 0, 2), Size = UDim2.new(0.45, -5, 1, 0), TextSize = 14, Text = "of 8",
	TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4 }, sBadge)
local segs = {}
local SX = 9 + 112 + 8
local SW = (W - 10 - SX) / 3
for i, lab in { "KNOCK-OFFS", "SURVIVED", "COINS" } do
	local seg = new("Frame", { Name = "Seg" .. i, Position = UDim2.fromOffset(SX + (i - 1) * SW, 0), Size = UDim2.fromOffset(SW, SH), BackgroundTransparency = 1, ZIndex = 3 }, strip)
	if i > 1 then new("Frame", { Name = "Div", Position = UDim2.fromOffset(0, 15), Size = UDim2.fromOffset(2, SH - 30), BackgroundColor3 = DIVIDER, BorderSizePixel = 0, ZIndex = 3 }, seg) end
	text({ Name = "Label", Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 0, 16), TextSize = 13, TextColor3 = SEGLABEL, Text = lab, ZIndex = 4 }, seg)
	local v = text({ Name = "Value", Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 30), TextSize = (i == 3) and 21 or 22, Text = "0",
		TextColor3 = (i == 3) and COIN or INK, ZIndex = 4 }, seg)
	if i == 3 then tstroke(v, 3) end
	segs[i] = v
end

-- the Roblox chat window's rect on screen (+ its invisible tabs row above it), or the usual top-left box on touch screens
local function chatRect(vp, touch)
	local ok, r = pcall(function()
		local cfg = game:GetService("TextChatService"):FindFirstChildOfClass("ChatWindowConfiguration")
		if not (cfg and cfg.Enabled) then return nil end
		local p, s = cfg.AbsolutePosition, cfg.AbsoluteSize
		if typeof(p) ~= "Vector2" or typeof(s) ~= "Vector2" or s.X < 20 or s.Y < 20 then return nil end
		return { x0 = p.X, y0 = p.Y - 48, x1 = p.X + s.X, y1 = p.Y + s.Y + 44 }
	end)
	if ok and r then return r end
	if touch then return { x0 = 0, y0 = 0, x1 = 310, y1 = 250 } end
	return nil
end

-- v336 (Tab, Oct 19 2026; real Roblox app s09, v334 at 800x600): the intermission card (RoundUI.IntermissionBar "ROUND STARTING!",
-- top centre) covered the top of the #1 pillar (the winner's headshot, WINNER ribbon and YOU tag). Like the v334 DRAW box, the podium
-- now starts UNDER that card while it is up (and shrinks only if it has to, to stay on screen); it re-fits when the card comes or goes.
local V336 = { fitBanner = nil }
-- v498 (the owner 9:57 AM Oct 25 "Fix all of the bugs", bug 5; real client v497: the "ROUND STARTING! Starting in 7... SKIP" card sat
-- over the top of this panel and the SPECTATE button showed through the gap under it). RoundUI drops the card in from above
-- again on EVERY countdown second (0.15 s), so a reading taken mid-drop put the podium too high. The card's bottom used now
-- is the lowest it reached in the last 1.5 s (its settled spot), and the SPECTATE button is hidden while this screen is up.
local V498 = { want = false, bb = nil, bbAt = 0 }
function V498.settle(raw)
	if raw == nil then V498.bb = nil return nil end
	local t = os.clock()
	if V498.bb == nil or raw >= V498.bb or t - V498.bbAt > 1.5 then V498.bb = raw V498.bbAt = t end
	return V498.bb
end
function V336.bannerBottom()
	local ru = pg:FindFirstChild("RoundUI")
	local bar = ru and ru.Enabled and ru:FindFirstChild("IntermissionBar")
	if not (bar and bar:IsA("GuiObject") and bar.Visible) then return V498.settle(nil) end
	local p, s = bar.AbsolutePosition, bar.AbsoluteSize
	-- v499 (real client v498: the podium still sat ~36 px too high, under the card): AbsolutePosition is measured from below
	-- Roblox's top bar even in a ScreenGui that ignores it, while this podium is placed in screen pixels from the very top.
	-- The card's bottom is turned into this ScreenGui's own pixels (both ignore the inset, so its offset is the same).
	local y0 = 0
	pcall(function() y0 = gui.AbsolutePosition.Y end)
	local bottom = p.Y + s.Y - y0
	if s.Y < 10 or bottom <= 0 then return V498.settle(nil) end -- tucked away above the screen (its hide tween)
	return V498.settle(math.floor(bottom + 0.5))
end

local function fit()
	local cam = Workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local touch = DP and DP.IsTouch
	if touch == nil then touch = UIS.TouchEnabled and not UIS.KeyboardEnabled end
	-- mockup v304c: PC 1.0 at 720 px tall (top at 12.8 %), phone 0.575 at 390 (top at 8.5 %)
	local s = math.clamp(vp.Y * (touch and 0.001474 or 0.00139), 0.45, 1.6)
	s = math.min(s, (vp.X - 20) / W)
	local topY = vp.Y * (touch and 0.085 or 0.128)
	-- Nov 10 journey QA (task b069d3e3): on phones the 0.575 fit made the podium's names 7.5 px and the KNOCK-OFFS / SURVIVED / COINS
	-- labels 6.4 px on an iPhone 15 (unreadable). Phones now fill ~90 % of the screen height (iPhone 15 landscape ~0.82, names ~10.7 px),
	-- same layout, centred. Switch: ReplicatedStorage BoolValue "NewPlayerPolish" false = the old phone size.
	do
		local pol = RS:FindFirstChild("NewPlayerPolish")
		if touch and not (pol and pol:IsA("BoolValue") and pol.Value == false) then
			local big = math.min(vp.Y * 0.9 / (PH + 74 + 18), 1.0)
			if big > s then
				s = math.min(big, (vp.X - 20) / W)
				topY = math.max(18 * s + 4, (vp.Y - (PH + 74) * s) / 2)
			end
		end
	end
	-- v336: keep the whole podium (title pill included, it hangs 18 px above the panel) under the intermission card
	local bb = V336.bannerBottom()
	V336.fitBanner = bb or -1
	if bb then
		local t2 = bb + 10 + 18 * s
		if t2 > topY then
			topY = t2
			s = math.max(0.4, math.min(s, (vp.Y - topY - 8) / (PH + 74)))
			topY = math.max(topY, bb + 10 + 18 * s)
		end
	end
	local cx = vp.X / 2
	-- keep out of the chat window (v301 rule): slide right of it, else shrink to the room beside it
	local cr = chatRect(vp, touch)
	if cr then
		local function hits(sc, x)
			local hw, y1 = W * sc / 2, topY + (PH + 74) * sc
			return x - hw < cr.x1 + 6 and x + hw > cr.x0 and topY - 18 * sc < cr.y1 and y1 > cr.y0
		end
		if hits(s, cx) then
			local x = cr.x1 + 8 + W * s / 2
			if x + W * s / 2 <= vp.X - 10 then
				cx = x
			else
				s = math.max(0.4, (vp.X - 18 - cr.x1) / W)
				cx = cr.x1 + 8 + W * s / 2
			end
		end
	end
	uiScale.Scale = s
	root.Position = UDim2.fromOffset(math.floor(cx + 0.5), math.floor(topY + 0.5))
	root:SetAttribute("SOPFit", string.format("%.3f@%d,%d", s, math.floor(cx + 0.5), math.floor(topY + 0.5)))
end

---------------------------------------------------------------- round record (read only)
local R = nil      -- { elims = {names}, info = {[name] = {display, userId, kit, bot}}, me = {...} or nil, of, alive, done }
local alive = nil
local seq = 0

local function coins()
	local ls = player:FindFirstChild("leaderstats")
	local c = ls and ls:FindFirstChild("Coins")
	return (c and type(c.Value) == "number") and c.Value or 0
end
local function noteInfo(name)
	if not R or not name then return end
	local inf = R.info[name] or {}
	local p = playerByName(name)
	if p then
		inf.display = p.DisplayName
		inf.userId = p.UserId
		local k = p:GetAttribute("CurrentKit") or p:GetAttribute("ActiveKit")
		if type(k) == "string" and k ~= "" then inf.kit = k end
	else
		local b = botModel(name)
		if b then
			inf.bot = true
			inf.display = b:GetAttribute("BotDisplayName") or b:GetAttribute("BotName") or inf.display or name
			-- a still copy of the bot's body for its headshot (its real body falls / is removed)
			if not inf.snap then
				local okC, c = pcall(function()
					local was = b.Archivable
					b.Archivable = true
					local cl = b:Clone()
					b.Archivable = was
					return cl
				end)
				if okC and c then
					for _, d in c:GetDescendants() do
						if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("BillboardGui") then pcall(function() d:Destroy() end) end
					end
					inf.snap = c
				end
			end
		end
	end
	inf.display = inf.display or name
	R.info[name] = inf
end
local function isMeName(name) return name == player.Name end

local function addElim(name)
	if not R or not name or name == "" then return end
	for _, n in R.elims do if n == name then return end end
	noteInfo(name)
	table.insert(R.elims, name)
	if R.me and not R.me.outAt and isMeName(name) then
		R.me.outAt = os.clock()
		R.me.place = alive or R.of
	end
	-- only the last few matter for the podium: drop older bot snapshots
	if #R.elims > 4 then
		local old = R.info[R.elims[#R.elims - 4]]
		if old and old.snap then pcall(function() old.snap:Destroy() end) old.snap = nil end
	end
end

local function clearSlot(sl)
	sl.img.Image = ""
	sl.img.Visible = true
	if sl.viewport then pcall(function() sl.viewport:Destroy() end) sl.viewport = nil end
	sl.name.Text = ""
	sl.name.Visible = false
	sl.pill.Visible = false
	sl.you.Visible = false
	sl.ring.Visible = false
end

local function pillWidth(s)
	local w = nil
	pcall(function()
		local v = game:GetService("TextService"):GetTextSize(s, 13, FONT, Vector2.new(1000, 40))
		if typeof(v) == "Vector2" and v.X > 0 then w = v.X end
	end)
	w = w or (#s * 7.4)
	return math.clamp(math.floor(w + 20 + 0.5), 64, 124)
end

local function fillSlot(i, name, label)
	local sl = slots[i]
	clearSlot(sl)
	sl.num.Text = label or SLOT[i].label
	if not name then return end
	local inf = (R and R.info[name]) or { display = name }
	sl.ring.Visible = true
	sl.name.Visible = true
	sl.name.Text = inf.display or name
	-- v305: name pill sized to the name; no blessing / kit text on the podium (approved v304c design)
	local pw = pillWidth(sl.name.Text)
	local x = SLOT[i].x
	sl.pill.Size = UDim2.fromOffset(pw, 22)
	sl.pill.Visible = true
	sl.name.Size = UDim2.fromOffset(pw - 12, 22)
	sl.you.Position = UDim2.fromOffset(x - pw / 2 - 2, sl.ny - 12)
	sl.you.Visible = isMeName(name)
	if inf.userId and inf.userId > 0 then
		local my = seq
		task.spawn(function()
			local ok, url = pcall(function() return Players:GetUserThumbnailAsync(inf.userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150) end)
			if ok and type(url) == "string" and my == seq then sl.img.Image = url end
		end)
	elseif inf.snap then
		pcall(function() -- never let a headshot stop the podium
		sl.img.Visible = false
		local vf = new("ViewportFrame", { Name = "BotHead", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(200, 200, 200),
			LightColor = Color3.fromRGB(255, 255, 255), LightDirection = Vector3.new(-0.4, -1, -0.6), ZIndex = 5 }, sl.inner)
		local model = inf.snap:Clone()
		model.Parent = vf
		local cam = new("Camera", { FieldOfView = 30 }, vf)
		pcall(function() vf.CurrentCamera = cam end)
		local head = model:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			local p = head.CFrame.Position
			local look = head.CFrame.LookVector
			cam.CFrame = CFrame.lookAt(p + look * 4.2 + Vector3.new(0, 0.25, 0), p)
		end
		sl.viewport = vf
		end)
	end
end

local DRAW = {} -- v333: the DRAW screen (built below); declared here so showPodium can hide it
-- v334: the intermission card (RoundUI.IntermissionBar: "ROUND STARTING! / Starting in 15... / SKIP", top centre) - its bottom edge on
-- screen while it is up, so the DRAW box can sit under it instead of under its title (nil when it is not up)
local V334 = {}
function V334.bannerBottom() return V336.bannerBottom() end -- v498: one reading (settled), see V498 above
local function showPodium(result)
	pcall(DRAW.hide) -- v333: the podium's own layout, not the draw screen's
	seq += 1
	local my = seq
	fit()
	title.Text = result.draw and "DRAW!" or "ROUND OVER"
	titlePill.Size = UDim2.fromOffset(result.draw and 120 or 160, 36)
	local e = R and R.elims or {}
	local n = #e
	if result.draw then
		pcall(fillSlot, 1, e[n], "#1")
		pcall(fillSlot, 2, e[n - 1], "#1")
		pcall(fillSlot, 3, e[n - 2], "#3")
		slots[1].ribbon.Visible = false
	else
		pcall(fillSlot, 1, result.winner, "#1")
		local second, third = nil, nil
		for k = n, 1, -1 do
			local nm = e[k]
			if nm ~= result.winner then
				if not second then second = nm elseif not third then third = nm break end
			end
		end
		pcall(fillSlot, 2, second, "#2")
		pcall(fillSlot, 3, third, "#3")
		slots[1].ribbon.Visible = result.winner ~= nil
	end
	-- your strip
	local me = R and R.me
	strip.Visible = me ~= nil
	if me then
		local place = me.place or 1
		if result.draw and not me.outAt then place = 1 end
		if not result.draw and result.winner == player.Name then place = 1 end
		local col = PLACECOL[place]
		sBadge.BackgroundColor3 = col or WHITE
		sBadge.Image = IMG.badge[place] or IMG.badge.white
		sPlace.Text = "#" .. tostring(place)
		sOf.Text = "of " .. tostring(R.of or "?")
		sOf.Visible = true
		segs[1].Text = tostring(math.max(0, (player:GetAttribute("Eliminations") or 0) - me.elim0))
		segs[2].Text = fmtTime((me.outAt or result.at) - me.t0)
		segs[3].Text = "+" .. tostring(math.max(0, coins() - me.coins0))
	end
	V498.want = true
	gui.Enabled = true
	local hideAt = os.clock() + SHOW_FOR
	task.spawn(function()
		while my == seq and V498.want do -- v498: runs its 8 s even while a cutscene / menu holds the screen off
			if os.clock() >= hideAt then
				if my == seq then V498.want = false gui.Enabled = false end
				break
			end
			if me then segs[3].Text = "+" .. tostring(math.max(0, coins() - me.coins0)) end
			-- v336: the intermission card came up (or went) while the podium is showing: fit it again
			local bb = V336.bannerBottom() or -1
			if root.Visible and V336.fitBanner ~= nil and math.abs(bb - V336.fitBanner) > 2 then pcall(fit) end
			task.wait(0.25)
		end
	end)
end

---------------------------------------------------------------- v333 DRAW SCREEN (the owner, Oct 18 9:15 PM: "it should just say draw no victory and
-- it should be a custom screen and format itself"; the two "#1" pedestals of the old draw podium were confusing). A DRAW no longer
-- shows the podium (and WinScreenV2 no longer shows its grey draw card): one screen, big "DRAW!" + "NO VICTORY", then everyone who
-- SURVIVED as a small card (headshot + name, YOU tag on yours) in a grid that sizes itself to the count (any number; past what
-- fits, the last card says "+N"). Who survived = the server's own alive list (ReplicatedStorage.SpectateFocusEvent "Alive",
-- published by SpectateFocus) at the moment the result arrives; "Draw / No Winner" (everyone went out together) = nobody.
-- Look only: the draw RULE (RoundSystem) is untouched, nothing is sent, nothing granted. Same art / font / X / 8 s / 3-2-1 close.
-- (DRAW is declared above showPodium: the podium hides the draw screen first)
do
	local DW, HEAD, PADX, GAP, GRID_H, CARD_MAX, CARD_MIN, FOOT = 520, 92, 18, 10, 272, 112, 56, 18
	local droot = new("Frame", { Name = "Draw", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.12, 0), Size = UDim2.fromOffset(DW, 200),
		BackgroundTransparency = 1, Visible = false }, gui)
	local dScale = new("UIScale", { Scale = 1 }, droot)
	local dShadow = new("Frame", { Name = "Shadow", Position = UDim2.fromOffset(4, 5), Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.73, BorderSizePixel = 0, ZIndex = 1 }, droot)
	corner(dShadow, UDim.new(0, 18))
	local dPanel = new("Frame", { Name = "Panel", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 2 }, droot)
	corner(dPanel, UDim.new(0, 18))
	border(dPanel, 3)
	local dPill = image({ Name = "TitlePill", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(210, 50),
		Image = IMG.titlePill, ZIndex = 8 }, droot)
	local dTitle = text({ Name = "Title", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 3), Size = UDim2.fromOffset(210, 50),
		TextColor3 = WHITE, TextSize = 34, Text = "DRAW!", ZIndex = 9 }, droot)
	tstroke(dTitle, 3.5)
	local dSub = text({ Name = "NoVictory", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 34), Size = UDim2.new(1, -40, 0, 30),
		TextColor3 = Color3.fromRGB(242, 66, 60), TextSize = 26, Text = "NO VICTORY", ZIndex = 4 }, droot)
	tstroke(dSub, 3)
	local dCount = text({ Name = "Survivors", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 66), Size = UDim2.new(1, -40, 0, 18),
		TextColor3 = LABEL, TextSize = 14, Text = "", ZIndex = 4 }, droot)
	local dClose = new("ImageButton", { Name = "Close", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -22, 0, 22), Size = UDim2.fromOffset(36, 36),
		BackgroundTransparency = 1, Image = IMG.close, ZIndex = 9 }, droot)
	local grid = new("Frame", { Name = "Grid", Position = UDim2.fromOffset(PADX, HEAD), Size = UDim2.fromOffset(DW - 2 * PADX, 100), BackgroundTransparency = 1,
		ZIndex = 3 }, droot)
	local empty = text({ Name = "Empty", Position = UDim2.fromOffset(PADX, HEAD), Size = UDim2.fromOffset(DW - 2 * PADX, 44), BackgroundTransparency = 0,
		BackgroundColor3 = Color3.fromRGB(240, 242, 246), TextColor3 = LABEL, TextSize = 18, Text = "EVERYONE WENT OUT TOGETHER", Visible = false, ZIndex = 3 }, droot)
	corner(empty, UDim.new(0, 12))
	border(empty, 2)
	DRAW.root, DRAW.close, DRAW.grid = droot, dClose, grid

	-- the best grid for n cards in the box: as big as possible (up to CARD_MAX), cards 1 : 1.22 tall; past CARD_MIN, cut + "+N"
	local function layout(n)
		local gw = DW - 2 * PADX
		local best = nil
		for cols = 1, math.max(1, n) do
			local rows = math.ceil(n / cols)
			local w = math.min(CARD_MAX, (gw - (cols - 1) * GAP) / cols, ((GRID_H - (rows - 1) * GAP) / rows) / 1.22)
			if not best or w > best.w + 0.01 then best = { cols = cols, rows = rows, w = w } end
		end
		local shown = n
		if best.w < CARD_MIN then -- too many to fit at a readable size: biggest grid at CARD_MIN, the last card says "+N"
			local cols = math.max(1, math.floor((gw + GAP) / (CARD_MIN + GAP)))
			local rows = math.max(1, math.floor((GRID_H + GAP) / (CARD_MIN * 1.22 + GAP)))
			shown = math.min(n, cols * rows)
			best = { cols = cols, rows = math.ceil(shown / cols), w = CARD_MIN }
		end
		best.w = math.floor(best.w)
		best.h = math.floor(best.w * 1.22)
		best.shown = shown
		return best
	end
	DRAW.layout = layout

	local function survivors(textMsg)
		local list = {}
		if textMsg == "Draw / No Winner" then return list end -- the server: everyone went out together, nobody left
		local ev2 = RS:FindFirstChild("SpectateFocusEvent")
		local raw = ev2 and ev2:GetAttribute("Alive")
		if type(raw) ~= "string" or raw == "" then raw = DRAW.lastAlive end -- v333: an empty list at the result = use the round's last one
		if type(raw) ~= "string" then return list end
		for _, line in ipairs(string.split(raw, "\n")) do
			local f = string.split(line, "\t")
			local key, nm = f[1], f[2]
			if key and key ~= "" then
				local e = { key = key, name = (nm and nm ~= "") and nm or key }
				if string.sub(key, 1, 1) == "P" then
					local uid = tonumber(string.sub(key, 2))
					local okP, p = pcall(function() return uid and Players:GetPlayerByUserId(uid) end)
					if not okP then p = nil end
					e.userId = uid
					e.me = uid ~= nil and uid == player.UserId
				else
					local bots = Workspace:FindFirstChild("Bots")
					local b = bots and bots:FindFirstChild(string.sub(key, 2))
					if not b then local dm = Workspace:FindFirstChild("Dummies") b = dm and dm:FindFirstChild(string.sub(key, 2)) end
					e.bot = b
				end
				table.insert(list, e)
			end
		end
		table.sort(list, function(a, b) if a.me ~= b.me then return a.me == true end return string.lower(a.name) < string.lower(b.name) end)
		return list
	end
	DRAW.survivors = survivors

	local function botHead(b, parent)
		pcall(function()
			local was = b.Archivable
			b.Archivable = true
			local model = b:Clone()
			b.Archivable = was
			for _, d in model:GetDescendants() do
				if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("BillboardGui") then pcall(function() d:Destroy() end) end
			end
			local vf = new("ViewportFrame", { Name = "BotHead", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(200, 200, 200),
				LightColor = Color3.fromRGB(255, 255, 255), LightDirection = Vector3.new(-0.4, -1, -0.6), ZIndex = 6 }, parent)
			model.Parent = vf
			local cam = new("Camera", { FieldOfView = 30 }, vf)
			pcall(function() vf.CurrentCamera = cam end)
			local head = model:FindFirstChild("Head")
			if head and head:IsA("BasePart") then
				local p = head.CFrame.Position
				cam.CFrame = CFrame.lookAt(p + head.CFrame.LookVector * 4.2 + Vector3.new(0, 0.25, 0), p)
			end
		end)
	end

	local function card(e, i, L, x, y, more)
		local c = new("Frame", { Name = "Card" .. i, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(L.w, L.h), BackgroundColor3 = WHITE,
			BorderSizePixel = 0, ZIndex = 4 }, grid)
		corner(c, UDim.new(0, math.floor(L.w * 0.14)))
		border(c, 2.5)
		if more then
			local t = text({ Name = "More", Size = UDim2.fromScale(1, 1), TextSize = math.floor(L.w * 0.3), Text = "+" .. more, ZIndex = 5 }, c)
			t.TextColor3 = INK
			return c
		end
		local d = math.floor(L.w * 0.66)
		local ring = new("Frame", { Name = "Head", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, math.floor(L.w * 0.1)), Size = UDim2.fromOffset(d, d),
			BackgroundColor3 = HEADBG, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 5 }, c)
		corner(ring, UDim.new(0.5, 0))
		border(ring, 2)
		if e.userId and e.userId > 0 then
			local im = new("ImageLabel", { Name = "Headshot", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 6,
				Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(e.userId) .. "&w=150&h=150" }, ring)
			corner(im, UDim.new(0.5, 0))
		elseif e.bot then
			botHead(e.bot, ring)
		end
		-- the name always fits its card: shrink from the card's size down to 9 px, then cut with "..." (FredokaOne ~0.62 em per letter)
		local ts = math.clamp(math.floor(L.w * 0.15), 10, 16)
		local room = L.w - 10
		local nmText = tostring(e.name)
		local len = math.max(1, utf8.len(nmText) or #nmText)
		local minTs = math.max(9, math.ceil(8 / math.max(0.3, dScale.Scale))) -- never under ~8 px on screen: cut the name instead
		ts = math.max(ts, minTs)
		ts = math.clamp(math.floor(room / (len * 0.62)), minTs, ts)
		local fitN = math.floor(room / (ts * 0.62))
		if len > fitN then
			local cut = utf8.offset(nmText, math.max(1, fitN - 1) + 1) or (#nmText + 1)
			nmText = string.sub(nmText, 1, cut - 1) .. "\u{2026}"
		end
		local nm = text({ Name = "Name", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -math.floor(L.w * 0.06)), Size = UDim2.new(1, -8, 0, ts + 6),
			TextSize = ts, Text = nmText, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 5 }, c)
		nm:SetAttribute("FullName", tostring(e.name))
		nm.TextColor3 = INK
		if e.me then
			image({ Name = "YouTag", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(38, 18),
				Image = IMG.you, ZIndex = 8 }, c)
		end
		return c
	end

	local function fitDraw(H)
		local cam = Workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		local touch = DP and DP.IsTouch
		if touch == nil then touch = UIS.TouchEnabled and not UIS.KeyboardEnabled end
		local topY = vp.Y * (touch and 0.085 or 0.11) + 26 * (touch and 0.6 or 1) -- the title pill hangs 25 px above the panel
		-- phones get a bigger box than the podium (0.8 at 390 px tall, up to 1.15 on tablets) so names stay readable with many cards
		local s = touch and math.clamp(vp.Y * 0.00205, 0.45, 1.15) or math.clamp(vp.Y * 0.00139, 0.45, 1.6)
		s = math.min(s, (vp.X - 20) / DW, (vp.Y - topY - 8) / H)
		-- v334: the intermission card stays readable: the title pill starts under it (shadow + outline + a gap)
		local bb = V334.bannerBottom()
		DRAW.fitBanner = bb or -1
		if bb then
			local t2 = bb + 10 + 26 * s
			if t2 > topY then
				topY = t2
				s = math.max(0.4, math.min(s, (vp.Y - topY - 8) / H))
			end
		end
		local cx = vp.X / 2
		local cr = chatRect(vp, touch)
		if cr then
			local hw = DW * s / 2
			if cx - hw < cr.x1 + 6 and cx + hw > cr.x0 and topY - 26 * s < cr.y1 and topY + H * s > cr.y0 then
				local x = cr.x1 + 8 + hw
				if x + hw <= vp.X - 10 then cx = x
				else
					s = math.max(0.4, math.min(s, (vp.X - 18 - cr.x1) / DW))
					cx = cr.x1 + 8 + DW * s / 2
				end
			end
		end
		-- Roblox's player list (top-right, ~320 px wide on PC; a button on phones) stays visible: on a narrow PC window where
		-- the box would run under it, the box drops below it (and shrinks if it must) instead of covering the corner
		if not touch and cx + DW * s / 2 > vp.X - 330 then
			local below = 160 + 26 * s
			if topY < below then
				topY = below
				s = math.max(0.4, math.min(s, (vp.Y - topY - 8) / H))
			end
		end
		dScale.Scale = s
		droot.Position = UDim2.fromOffset(math.floor(cx + 0.5), math.floor(topY + 0.5))
		droot:SetAttribute("SOPFit", string.format("%.3f@%d,%d", s, math.floor(cx + 0.5), math.floor(topY + 0.5)))
	end

	function DRAW.show(textMsg, keep)
		for _, ch in grid:GetChildren() do ch:Destroy() end
		local list = keep or survivors(textMsg)
		DRAW.lastMsg, DRAW.lastList = textMsg, list -- v334: a re-fit (the intermission card came / went) rebuilds the same cards
		local n = #list
		dCount.Text = n == 0 and "" or (n == 1 and "1 SURVIVOR" or (n .. " SURVIVORS"))
		-- no list from the server but it said survivors are left (a real draw): say how many, never "everyone went out"
		local real = textMsg ~= "Draw / No Winner"
		empty.Text = "EVERYONE WENT OUT TOGETHER"
		if n == 0 and real then
			empty.Text = "NOBODY WON THIS ROUND"
			if type(alive) == "number" and alive > 0 then dCount.Text = alive == 1 and "1 SURVIVOR" or (alive .. " SURVIVORS") end
		end
		local H
		if n == 0 then
			empty.Visible = true
			grid.Visible = false
			H = HEAD + 44 + FOOT
		else
			empty.Visible = false
			grid.Visible = true
			local L = layout(n)
			local gw = DW - 2 * PADX
			local rowW = L.cols * L.w + (L.cols - 1) * GAP
			local gh = L.rows * L.h + (L.rows - 1) * GAP
			grid.Size = UDim2.fromOffset(gw, gh)
			droot.Size = UDim2.fromOffset(DW, HEAD + gh + FOOT)
			fitDraw(HEAD + gh + FOOT) -- the scale first: the cards size their names for it
			for i = 1, L.shown do
				local r, c = (i - 1) // L.cols, (i - 1) % L.cols
				local inRow = math.min(L.cols, L.shown - r * L.cols) -- the last row is centred too
				local x0 = (gw - (inRow * L.w + (inRow - 1) * GAP)) / 2
				local more = (i == L.shown and L.shown < n) and (n - L.shown + 1) or nil
				pcall(card, list[i], i, L, math.floor(x0 + c * (L.w + GAP)), r * (L.h + GAP), more)
			end
			H = HEAD + gh + FOOT
			DRAW.lastLayout = L
		end
		droot.Size = UDim2.fromOffset(DW, H)
		fitDraw(H)
		root.Visible = false
		droot.Visible = true
		DRAW.count = n
	end
	function DRAW.hide()
		droot.Visible = false
		root.Visible = true
	end
	-- keep the server's last list from the live round (it is up to 0.5 s behind; read at the result, this is the fallback)
	task.spawn(function()
		local ev2 = RS:WaitForChild("SpectateFocusEvent", 30)
		if not ev2 then return end
		ev2:GetAttributeChangedSignal("Alive"):Connect(function()
			local v = ev2:GetAttribute("Alive")
			if type(v) == "string" and v ~= "" then DRAW.lastAlive = v end
		end)
	end)
end

local function hide()
	seq += 1
	V498.want = false
	gui.Enabled = false
	pcall(V334.sync)
end
-- v498 (bug 1): a panel manager that hid this screen while it was up (a cutscene, a menu) turns it back ON when it closes, even
-- if the podium closed in the meantime (that is how last round's ROUND OVER landed on the next round's 3-2-1). Anything that
-- turns it on when the podium itself does not want it up is switched straight back off.
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if gui.Enabled and not V498.want then gui.Enabled = false end
end)
closeBtn.MouseButton1Click:Connect(hide)
DRAW.close.MouseButton1Click:Connect(hide) -- v333

-- v334: while the result screen is up the kill feed (RoundUI.KillFeedContainer, top right) is hidden and your YOU tag stays off
-- (attribute SOPResultScreen, read by OwnPillarMarker); both come back the moment it closes (X, 8 s, the next round's 3-2-1)
function V334.sync()
	local up = gui.Enabled == true
	if up == V334.up then return end
	V334.up = up
	pcall(function() player:SetAttribute("SOPResultScreen", up) end)
	if up then
		local ru = pg:FindFirstChild("RoundUI")
		local kf = ru and ru:FindFirstChild("KillFeedContainer")
		if kf and kf.Visible then
			V334.feed = kf
			kf.Visible = false
		end
		pcall(V498.hideSpect)
	else
		if V334.feed then
			local kf = V334.feed
			V334.feed = nil
			pcall(function() kf.Visible = true end)
		end
		if V498.spect then -- v498
			local sp = V498.spect
			V498.spect = nil
			pcall(function() sp.Visible = true end)
		end
	end
end
function V498.hideSpect()
	local hud = pg:FindFirstChild("HUD")
	local icons = hud and hud:FindFirstChild("Icons")
	local sp = icons and icons:FindFirstChild("SpectateIconPanel")
	if sp and sp:IsA("GuiObject") and sp.Visible then
		V498.spect = sp
		sp.Visible = false
	end
end
gui:GetPropertyChangedSignal("Enabled"):Connect(function() pcall(V334.sync) end)
task.spawn(function() -- belt and braces (a RoundUI rebuilt while the screen is up, a missed signal)
	while true do
		task.wait(0.5)
		pcall(V334.sync)
		if V334.up then
			local ru = pg:FindFirstChild("RoundUI")
			local kf = ru and ru:FindFirstChild("KillFeedContainer")
			if kf and kf.Visible then V334.feed = kf kf.Visible = false end
			pcall(V498.hideSpect) -- v498
		end
	end
end)

-- v333: a DRAW gets the DRAW screen at once (no podium, no win screen in front of it), for everyone (also players who came in mid-round)
local lastDrawAt = -100
local function showDraw(msgText)
	if R then
		if R.done then return end
		R.done = true
	elseif os.clock() - lastDrawAt < 5 then
		return
	end
	lastDrawAt = os.clock()
	seq += 1
	local my = seq
	local okD, eD = pcall(DRAW.show, msgText)
	if not okD then warn("[RoundPodium] v333 draw screen: " .. tostring(eD)) pcall(DRAW.hide) return end
	V498.want = true
	gui.Enabled = true
	pcall(V334.sync)
	local hideAt = os.clock() + SHOW_FOR
	task.spawn(function()
		while my == seq and V498.want do -- v498: runs its 8 s even while a cutscene / menu holds the screen off
			if os.clock() >= hideAt then
				if my == seq then V498.want = false gui.Enabled = false end
				break
			end
			-- v334: the intermission card came up (or went) while the DRAW screen is showing: fit the box again, same cards
			local bb = V334.bannerBottom() or -1
			if DRAW.root.Visible and DRAW.fitBanner ~= nil and math.abs(bb - DRAW.fitBanner) > 2 then
				pcall(DRAW.show, DRAW.lastMsg, DRAW.lastList)
			end
			task.wait(0.25)
		end
	end)
end

local function roundOver(result)
	if not R or R.done then return end
	R.done = true
	result.at = os.clock()
	shared.SOP_PodiumAt = os.clock() -- v(Nov 11 polish): tells WinScreenV2 a podium is coming
	seq += 1
	local my = seq
	task.spawn(function()
		-- wait for the VICTORY win screen to come and go (it opens on the same Winner message)
		local t0 = os.clock()
		local seen = false
		while my == seq and os.clock() - t0 < WIN_MAX do
			local w = pg:FindFirstChild("WinScreenGUI")
			local on = w and w.Enabled
			if on then seen = true end
			if not on then
				if not seen and os.clock() - t0 >= WIN_WAIT then break end
				if seen then
					task.wait(0.4)
					local w2 = pg:FindFirstChild("WinScreenGUI")
					if not (w2 and w2.Enabled) then break end -- closed for good (not the respawn re-open)
				end
			end
			task.wait(0.1)
		end
		if my == seq then showPodium(result) end
	end)
end

ev.OnClientEvent:Connect(function(kind, msg)
	local t = tostring(msg or "")
	if kind == "RoundStart" then
		hide()
		alive = nil
		R = { elims = {}, info = {}, of = nil, done = false, me = nil }
		DRAW.lastAlive = nil -- v333: never show last round's survivors
		for _, p in Players:GetPlayers() do noteInfo(p.Name) end
		if player:GetAttribute("InRound") == true then
			R.me = { t0 = os.clock(), elim0 = player:GetAttribute("Eliminations") or 0, coins0 = coins() }
		end
	elseif kind == "AliveCount" then
		local n = tonumber(string.match(t, "^(%d+)"))
		if n then
			alive = n
			if R and not R.done and (R.of == nil or n > R.of) then R.of = n end
		end
	elseif kind == "KillFeed" then
		addElim(string.match(t, "^(.-) was eliminated!"))
	elseif kind == "WaterDeath" then
		addElim(string.match(t, "^(.-) drowned!"))
	elseif kind == "Winner" then
		if string.find(string.upper(t), "DRAW", 1, true) and not string.match(t, "^(.-) won the round!") then
			showDraw(t) -- v333
			return
		end
		if not R or R.done then return end
		local w = string.match(t, "^(.-) won the round!")
		if w then
			noteInfo(w)
			roundOver({ winner = w })
		elseif string.find(string.upper(t), "DRAW", 1, true) then
			roundOver({ draw = true })
		else
			R = nil -- "Round ended early": no podium
		end
	elseif kind == "Countdown" and (t == "3" or t == "2" or t == "1") then
		hide()
	end
end)
````

## s0495-part-1

Path: `StarterPlayer/StarterPlayerScripts/RoundPopupSkin.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `131a4d9a7bf0aefad8c200b6482c14961321e7a20408ff6197843ffb4a70cba5`.

````lua
-- RoundPopupSkin (Tab, Oct 10 2026, SOP Test v29): RoundUI's popups in the shop's look. LOOK-ONLY, simple.
-- RoundUILocalScript is untouched (it builds PlayerGui.RoundUI again on every respawn); this skins each build once, by name:
--  * kill feed: a gloss on each KillToast badge (v237: RoundUI draws the custom icons itself now; a skull only if one is missing)
--  * water bar: a water-drop icon on top of the bar
--  * winner modal: the shop's pattern, a gloss on the header (RoundUI's own crown icon stays), a trophy on VICTORY and
--    the Battle Pass ticket on PASS XP (both used the same placeholder icon before)
--  * FIX (display only): the winner modal is shown to EVERY player, and the reward cards (+1 WIN, +100 coins, +250 XP) showed
--    for everyone, even the players who lost. Now the cards only show for the winner, with the coins they actually get
--    (100, x2 with Double Coins, x1.5 with VIP, the same math as RoundSystem); everyone else sees "Better luck next round!".
-- ROLLBACK: StarterPlayerScripts.RoundPopupSkin.Disabled = true (applies on the next join / respawn).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local okK, K = pcall(function() return require(RS:WaitForChild("SopUI", 10)) end)
if not okK or not K then return end
local ART, INK, NAVY, WHITE, FONT, hex = K.Art, K.INK, K.NAVY, K.WHITE, K.FONT, K.hex
local GOLD = K.GOLD or Color3.fromRGB(255, 226, 58)
local frame, corner, stroke, new, img = K.frame, K.corner, K.stroke, K.new, K.img

-- custom icons uploaded Oct 10 2026 by Tab (files/game/gui_art/asset_ids.json, all Approved)
local ICON = {
	skull = "rbxassetid://96511182559515",
	water = "rbxassetid://135125776524771",
	trophy = "rbxassetid://77333775658942",
	pass = ART.ic_pass,
}
local function noInput(o) pcall(function() o.Active = false end) return o end

local function skinToast(t)
	if not (t:IsA("Frame") and t.Name == "KillToast") or t:GetAttribute("SopSkin") then return end
	t:SetAttribute("SopSkin", true)
	local badge, label
	for _, c in ipairs(t:GetChildren()) do
		if c:IsA("Frame") and c.Size.X.Offset == 34 then badge = c end
		if c:IsA("TextLabel") then label = c end
	end
	if badge then
		-- v237: RoundUI (v235+) draws its own custom icon (SopIcon) on every badge (knock, splash, gift, info); no emoji to find.
		-- Only a badge without one (an older RoundUI build) gets the skull here.
		if not badge:FindFirstChild("SopIcon") then
			for _, c in ipairs(badge:GetChildren()) do if c:IsA("TextLabel") then c.TextTransparency = 1 end end
			noInput(img(badge, ICON.skull, { Name = "SopIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(30, 30), ZIndex = badge.ZIndex + 2 }))
		end
		noInput(K.gloss(badge, 34, 10, badge.ZIndex))
	end
	if label then
		local c = label:FindFirstChildOfClass("UITextSizeConstraint")
		if c then c.MaxTextSize = 17 c.MinTextSize = 11 end
	end
end

local function rewardValueLabel(card)
	for _, c in ipairs(card:GetChildren()) do
		if c:IsA("TextLabel") and string.sub(c.Text, 1, 1) == "+" then return c end
	end
	return nil
end
local function cardIcon(card)
	for _, c in ipairs(card:GetChildren()) do
		if c:IsA("ImageLabel") and c.Size.X.Offset == 48 then return c end
	end
	return nil
end

local function skinWinner(ui)
	local modal = ui:FindFirstChild("WinnerModal")
	if not modal then return end
	local pat = img(modal, ART.pattern, { Name = "Pattern", Visible = false, --[[v292: plain outside the Shop]] Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(150, 150), ZIndex = modal.ZIndex })
	noInput(pat)
	new("UICorner", { CornerRadius = UDim.new(0, 24) }, pat)
	local header = modal:FindFirstChild("Header")
	if header then noInput(K.gloss(header, 76, 18, header.ZIndex)) end
	local show = modal:FindFirstChild("Showcase")
	-- v237: the winner crown is RoundUI's own custom icon now (SopCrown, v235); the old emoji-crown swap is gone.
	local row = modal:FindFirstChild("RewardsRow")
	local vic = row and row:FindFirstChild("Reward_VICTORY")
	local xp = row and row:FindFirstChild("Reward_PASS XP")
	local coins = row and row:FindFirstChild("Reward_COINS")
	if vic and cardIcon(vic) then cardIcon(vic).Image = ICON.trophy end
	if xp and cardIcon(xp) and ICON.pass then cardIcon(xp).Image = ICON.pass end
	-- "Better luck next round!" in the rewards row's place for everyone who didn't win
	local lose
	if row then
		lose = new("TextLabel", { Name = "SopNextTime", BackgroundTransparency = 1, Font = FONT, Text = "Better luck next round!",
			TextColor3 = WHITE, TextSize = 34, Position = row.Position, Size = row.Size, ZIndex = row.ZIndex + 2, Visible = false }, modal)
		new("UIStroke", { Thickness = 4, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, LineJoinMode = Enum.LineJoinMode.Round }, lose)
	end
	-- batch 162: the missed ×1.5 VIP multiplier. A small gold chip on the COINS card, only for a winner who owns
	-- neither coin pass (DoubleCoins is not buyable, so the honest upsell is VIP ×1.5, 399 R$). Tapping it opens
	-- the Shop on the Passes section (same OpenSection jump RollView's "+" uses). Dimmed gold: missed, not earned.
	local vipBadge
	if coins then
		vipBadge = new("TextButton", { Name = "SopVipBadge", AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -6, 0, 6), Size = UDim2.fromOffset(58, 26),
			BackgroundColor3 = GOLD, BackgroundTransparency = 0.15, BorderSizePixel = 0,
			Font = FONT, Text = "×1.5", TextColor3 = NAVY, TextSize = 17,
			AutoButtonColor = false, Visible = false, ZIndex = coins.ZIndex + 3 }, coins)
		new("UICorner", { CornerRadius = UDim.new(0, 13) }, vipBadge)
		new("UIStroke", { Thickness = 2.5, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, LineJoinMode = Enum.LineJoinMode.Round }, vipBadge)
		vipBadge.Activated:Connect(function()
			local shop = pg:FindFirstChild("ShopGui")
			if not shop then return end
			shop:SetAttribute("OpenSection", "passes")
			if not shop.Enabled then shop.Enabled = true end
		end)
	end
	local nameL = show and show:FindFirstChild("WinnerName")
	local function onShow()
		if not (modal.Visible and row and nameL) then return end
		local txt = nameL.Text or ""
		local mine = string.sub(txt, 1, #player.Name + 4) == player.Name .. " won"
		row.Visible = mine
		if lose then lose.Visible = not mine end
		if mine and coins then
			local n = 100
			if player:GetAttribute("Pass_DoubleCoins") then n *= 2 end
			if player:GetAttribute("Pass_VIPPass") then n = math.floor(n * 1.5) end
			local v = rewardValueLabel(coins)
			if v then v.Text = "+" .. n end
		end
		-- batch 162: show the missed-multiplier chip only to a winner who owns neither coin pass
		if vipBadge then vipBadge.Visible = mine and not player:GetAttribute("Pass_DoubleCoins") and not player:GetAttribute("Pass_VIPPass") end
	end
	modal:GetPropertyChangedSignal("Visible"):Connect(onShow)
	if nameL then nameL:GetPropertyChangedSignal("Text"):Connect(onShow) end
end

local function skin(ui)
	if not ui or ui:GetAttribute("SopPopupSkin") then return end
	ui:SetAttribute("SopPopupSkin", true)
	local feed = ui:WaitForChild("KillFeedContainer", 5)
	if feed then
		for _, c in ipairs(feed:GetChildren()) do skinToast(c) end
		feed.ChildAdded:Connect(function(c) task.defer(function() pcall(skinToast, c) end) end)
	end
	local wb = ui:FindFirstChild("WaterLevelBar")
	if wb then
		local w = K.shadowedImg(wb, ICON.water, 23 - 28, -44, 56, 56, wb.ZIndex + 4, 3, 0.55, "SopWaterIcon")
		noInput(w)
	end
	pcall(skinWinner, ui)
end

local function try(c)
	if c.Name == "RoundUI" and c:IsA("ScreenGui") then task.defer(function() pcall(skin, c) end) end
end
-- v80 (Tab): note every round result for RoundUILocalScript. That script is rebuilt on respawn, and a Kangaroo / Tank /
-- Seraph winner is respawned the moment the round ends, sometimes before the old build ran its own "Winner" handler.
-- The new build reads this note and shows the result card it would otherwise have lost.
task.spawn(function()
	local ev = RS:WaitForChild("RoundUIEvent", 30)
	if not ev then return end
	ev.OnClientEvent:Connect(function(action, text)
		if action ~= "Winner" then return end
		local m = shared.SOP_RoundMemo
		if type(m) ~= "table" then m = {} shared.SOP_RoundMemo = m end
		m.evWinnerAt = os.clock()
		m.evWinnerText = text
	end)
end)
pg.ChildAdded:Connect(try)
local cur = pg:FindFirstChild("RoundUI")
if cur then try(cur) end
````

## s0496-part-1

Path: `StarterPlayer/StarterPlayerScripts/RoundResults.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `d69b95aed1977e85d36e5e3291f8b09d1ca29295dd3cdf76a23b6c019c49a1ee`.

````lua
-- Cash return presentation only. No results card, payouts, saves or outbound remotes.
-- Nov 23 (batch 10: round-end earnings summary): at round end, a small pill shows what you earned this round
-- ("+N coins • +M XP • K KOs") — the win screen and the podium are both disabled in live, so the round used to end
-- with no summary at all; the coins counter just ticked up. Baseline captured at round start (Coins, BattlePassXP,
-- Eliminations attributes); the pill shows with the cash flight. Client look only; no payouts or saves change.
local Cash=(function()
-- Pure presentation state. Every target is an observed Coins value, never an inferred reward.
local Cash = {}
Cash.__index = Cash
local function valid(n) return type(n) == "number" and n == n and math.abs(n) < math.huge end
function Cash.new(value, now, inRound, loaded)
 assert(valid(value))
 return setmetatable({actual=value, shown=value, active=inRound, loaded=loaded, played=inRound and loaded,
  eligibleUntil=-math.huge, pending=false, lastGain=now, releaseAt=now, loadQuietUntil=now+3, cancelSerial=0}, Cash)
end
function Cash:snap()
 self.shown=self.actual;self.pending=false;self.pendingAt=nil;self.anim=nil;self.cancelSerial+=1
end
function Cash:setLoaded(loaded, now)
 if self.loaded==loaded then return end
 self.loaded=loaded;self:snap();self.loadQuietUntil=now+3
 if self.active then self.played=loaded end
end
function Cash:setRound(inRound, now)
 if inRound==self.active then return end
 self.active=inRound
 if inRound then
  self:snap();self.played=self.loaded;self.eligibleUntil=-math.huge
 elseif self.played then
  self.eligibleUntil=now+40;self.releaseAt=now+0.12
 end
end
function Cash:credit(value, now)
 if not valid(value) then return false end
 local delta=value-self.actual;self.actual=value
 if not self.loaded or now<self.loadQuietUntil or delta<0 then self:snap();return true end
 if delta==0 then return false end
 local roundGain=self.played and (self.active or now<=self.eligibleUntil)
 if self.active and not roundGain then self:snap();return true end
 self.lastGain=now
 if self.anim and not self.active then
  -- Merge late authoritative credits into the current count-up, without a second icon wave.
  self.anim={from=self.shown,target=value,start=math.max(now,self.anim.start),duration=0.45};return true
 end
 self.pending=true;self.pendingKind=roundGain and "round" or "normal";self.anim=nil
 self.pendingAt=self.pendingAt or now
 return true
end
function Cash:step(now, ready, motionOff)
 if not self.loaded or motionOff then
  if self.pending or self.anim or self.shown~=self.actual then self:snap() end
  return nil
 end
 if self.pending then
  if self.active then return nil end
  local stale=self.pendingKind=="round" and now>self.eligibleUntil or self.pendingKind=="normal" and now-(self.pendingAt or now)>8
  if stale then self:snap();self.pendingAt=nil;return nil end
  if not ready or now<self.releaseAt or now-self.lastGain<0.1 then return nil end
  self.pending=false;self.pendingAt=nil
  local wave=self.pendingKind=="round" and self.actual>self.shown
  self.anim={from=self.shown,target=self.actual,start=now+(wave and 0.28 or 0),duration=wave and 0.52 or 0.48}
  return wave and "flight" or "count"
 end
 if self.anim then
  if self.active or not ready then self:snap();return nil end
  local a=self.anim;local u=math.clamp((now-a.start)/a.duration,0,1);local ease=1-(1-u)^3
  self.shown=math.floor(a.from+(a.target-a.from)*ease+0.5)
  if u>=1 then self.shown=self.actual;self.anim=nil end
 end
 return nil
end
return Cash

end)()
-- End-of-round presentation: one cash-number writer, no results card.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local TweenService=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local player=Players.LocalPlayer
if not player then return end
local pg=player:WaitForChild("PlayerGui")
local ls=player:WaitForChild("leaderstats",60)
local coins=ls and ls:WaitForChild("Coins",60)
if not coins then return end
local function inRound() return player:GetAttribute("InRound")==true end
local function loaded() return player:GetAttribute("DataLoaded")==true end
local function motionOff() return player:GetAttribute("ReducedMotion")==true or player:GetAttribute("DisableVisualEffects")==true end
local state=Cash.new(coins.Value,os.clock(),inRound(),loaded())
-- Nov 23: round-start baseline for the earnings summary (captured when the round starts, read when it ends).
local earn0 = { coins = 0, xp = 0, elim = 0 }
local wasInRound = false
local summaryShown = false
local function captureBaseline()
	earn0.coins = coins.Value
	earn0.xp = player:GetAttribute("BattlePassXP") or 0
	earn0.elim = player:GetAttribute("Eliminations") or 0
	summaryShown = false
end
local alive=true
local connections={}
local panelHud=nil
-- Optional menu visibility helper must not delay the balance binding.
task.spawn(function()
 local module=RS:WaitForChild("PanelHud",5)
 if module then local ok,value=pcall(require,module);if ok then panelHud=value end end
end)
local function getCounter()
 local fallback
 for _,hud in ipairs(pg:GetChildren())do
  if hud.Name=="HUD" and hud:IsA("ScreenGui")then
   local cc=hud:FindFirstChild("CurrencyContainer")
   local bar=cc and cc:FindFirstChild("CashBar")
   local amount=bar and bar:FindFirstChild("Amount")
   if amount and amount:IsA("TextLabel")then
    if bar:GetAttribute("HudSkinned")==true then return hud,bar,amount end
    fallback={hud,bar,amount}
   end
  end
 end
 if fallback then return table.unpack(fallback) end
end
local function formatNumber(value)
 local n=math.floor(value);local sign=n<0 and "-" or ""
 local s=string.format("%.0f",math.abs(n)):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
 return sign..s
end
local lastLabel,lastText
local function renderBalance()
 local _,_,label=getCounter()
 if not label then return end
 -- Full digits feed HudSkin's existing Amount -> AmountView formatter and mirror.
 -- Writing 100K here would make that mirror strip the K and incorrectly display 100.
 local text=formatNumber(state.shown)
 if label~=lastLabel or text~=lastText or label.Text~=text then label.Text=text;lastLabel=label;lastText=text end
end
local function counterReady()
 local hud,bar,label=getCounter()
 if not hud or not hud.Enabled then return false end
 local node=bar
 while node and node~=hud do
  if node:IsA("GuiObject")and not node.Visible then return false end
  node=node.Parent
 end
 local view=bar:FindFirstChild("AmountView")or label
 if not view.Visible or view.TextTransparency>0.15 then return false end
 local size,pos=bar.AbsoluteSize,bar.AbsolutePosition
 local cam=workspace.CurrentCamera
 if not cam or size.X<10 or size.Y<10 then return false end
 local vp=cam.ViewportSize
 if pos.X+size.X<0 or pos.Y+size.Y<0 or pos.X>vp.X or pos.Y>vp.Y then return false end
 if panelHud and panelHud.state then local ok,s=pcall(panelHud.state);if ok and s and s.hidden~=nil then return false end end
 local ch=player.Character
 local hum=ch and ch:FindFirstChildOfClass("Humanoid")
 local root=ch and ch:FindFirstChild("HumanoidRootPart")
 -- Existing round code uses Y<300 for the arena; the lobby is above it.
 -- Wait for the living lobby body, not merely the earlier elimination attribute.
 if not hum or hum.Health<=0 or not root or root.Position.Y<300 then return false end
 return not inRound(),hud,bar
end
local layer=nil
local flying={}
local pulse=nil
local waveStarted=nil
local waveBumped=false
local function clearFX()
 for _,f in ipairs(flying)do if f.icon then f.icon:Destroy()end end
 table.clear(flying);waveStarted=nil
 if pulse and pulse.scale.Parent then pulse.scale.Scale=1 end
 pulse=nil
 if layer then layer:Destroy();layer=nil end
end
local function ensureLayer(hud)
 if layer and layer.Parent then return end
 layer=Instance.new("ScreenGui")
 layer.Name="CashFlightGUI";layer.ResetOnSpawn=false
 layer.DisplayOrder=hud.DisplayOrder+1;layer.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
 layer:SetAttribute("PanelHudKeep",true)
 pcall(function()layer.IgnoreGuiInset=hud.IgnoreGuiInset end)
 pcall(function()layer.ScreenInsets=hud.ScreenInsets end)
 layer.Parent=pg
end
local function beginFlight(now)
 local ready,hud,bar=counterReady()
 if not ready or motionOff()then return end
 clearFX();ensureLayer(hud)
 local saved=bar:FindFirstChild("CashIcon")
 local image=saved and saved:IsA("ImageLabel")and saved.Image or ""
 if image==""then image="rbxassetid://106254793390209"end
 local vp=workspace.CurrentCamera.ViewportSize
 local origin=Vector2.new(vp.X*0.52,vp.Y*0.62)
 local size=math.clamp(bar.AbsoluteSize.Y*0.5,20,32)
 local count=player:GetAttribute("LowDetailMode")==true and 4 or 7
 for i=1,count do
  local icon=Instance.new("ImageLabel")
  icon.Name="EarnedCash";icon.BackgroundTransparency=1;icon.BorderSizePixel=0;icon.Image=image;icon.ScaleType=Enum.ScaleType.Fit
  if saved and saved:IsA("ImageLabel")then icon.ImageColor3=saved.ImageColor3 end
  icon.AnchorPoint=Vector2.new(0.5,0.5);icon.Size=UDim2.fromOffset(size,size)
  icon.ZIndex=3;icon.Active=false
  local start=origin+Vector2.new((i-(count+1)/2)*size*0.8,((i%3)-1)*size*0.55)
  local localStart=start-layer.AbsolutePosition
  icon.Position=UDim2.fromOffset(localStart.X,localStart.Y);icon.Visible=false;icon.Parent=layer
  table.insert(flying,{icon=icon,start=start,born=now+(i-1)*0.035,duration=0.44+(i%3)*0.045})
 end
 waveStarted=now;waveBumped=false
end
local function bump(now,bar)
 if motionOff()then return end
 local view=bar:FindFirstChild("AmountView")or bar:FindFirstChild("Amount")
 if not view then return end
 local scale=view:FindFirstChild("CashFlightScale")
 if not scale then scale=Instance.new("UIScale");scale.Name="CashFlightScale";scale.Parent=view end
 pulse={scale=scale,born=now}
end
-- Nov 23: small round-end earnings pill. Same small-pill style as the KO reward (batch 9): brief, informative, not a big screen.
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold)
local INK = Color3.fromRGB(21, 19, 31)
local YELLOW = Color3.fromRGB(255, 190, 30)
local function showSummary()
	if summaryShown then return end
	summaryShown = true
	local c = coins.Value - earn0.coins
	local x = (player:GetAttribute("BattlePassXP") or 0) - earn0.xp
	local k = (player:GetAttribute("Eliminations") or 0) - earn0.elim
	if c <= 0 and x <= 0 and k <= 0 then return end
	local gui = Instance.new("ScreenGui")
	gui.Name = "RoundEarningsGUI"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true; gui.DisplayOrder = 26
	gui:SetAttribute("PanelHudKeep", true)
	gui.Parent = pg
	local lbl = Instance.new("TextLabel")
	lbl.Name = "Earnings"
	lbl.AnchorPoint = Vector2.new(0.5, 0.5)
	lbl.Position = UDim2.fromScale(0.5, 0.35)
	lbl.Size = UDim2.fromOffset(420, 44)
	lbl.BackgroundTransparency = 1
	lbl.Font = FONT
	lbl.TextScaled = true
	lbl.Text = "+" .. formatNumber(c) .. " coins  •  +" .. formatNumber(x) .. " XP  •  " .. k .. (k == 1 and " KO" or " KOs")
	lbl.TextColor3 = YELLOW
	lbl.Visible = true
	lbl.Parent = gui
	local st = Instance.new("UIStroke") st.Thickness = 4 st.Color = INK st.LineJoinMode = Enum.LineJoinMode.Round st.Parent = lbl
	local sc = Instance.new("UIScale") sc.Scale = 0.6 sc.Parent = lbl
	TweenService:Create(sc, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(2.5, function()
		TweenService:Create(lbl, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		TweenService:Create(st, TweenInfo.new(0.4), { Transparency = 1 }):Play()
	end)
	Debris:AddItem(gui, 3.0)
end

local function stepFX(now)
 if not waveStarted and not pulse then return end
 local ready,_,bar=counterReady()
 if not ready or motionOff()then clearFX();return end
 local targetIcon=bar:FindFirstChild("CashIcon")
 local target=targetIcon and targetIcon.AbsolutePosition+targetIcon.AbsoluteSize/2 or bar.AbsolutePosition+bar.AbsoluteSize/2
 local remaining=0
 for _,f in ipairs(flying)do
  if f.icon then
   local u=(now-f.born)/f.duration
   if u>=1 then
    f.icon:Destroy();f.icon=nil
    if not waveBumped then waveBumped=true;bump(now,bar)end
   elseif u>=0 then
    remaining+=1;f.icon.Visible=true
    local t=u*u*(3-2*u)
    local control=(f.start+target)/2+Vector2.new(0,-math.clamp((f.start-target).Magnitude*0.12,35,85))
    local p=f.start*((1-t)^2)+control*(2*(1-t)*t)+target*(t*t)
    local localPoint=p-layer.AbsolutePosition
    f.icon.Position=UDim2.fromOffset(localPoint.X,localPoint.Y);f.icon.ImageTransparency=math.max(0,(u-0.85)/0.15)*0.6
   else remaining+=1 end
  end
 end
 if pulse then
  local u=math.clamp((now-pulse.born)/0.26,0,1)
  if pulse.scale.Parent then pulse.scale.Scale=1+0.09*math.sin(math.pi*u)end
  if u>=1 then if pulse.scale.Parent then pulse.scale.Scale=1 end;pulse=nil end
 end
 if remaining==0 and not pulse then clearFX()end
end
local lastCancel=state.cancelSerial
local function synchronize()
 local now=os.clock();state:setLoaded(loaded(),now);state:setRound(inRound(),now)
 local inR = inRound()
 if inR and not wasInRound then captureBaseline() end -- Nov 23: round started, capture the earnings baseline
 wasInRound = inR
 state:credit(coins.Value,now)
 renderBalance()
end
connections[#connections+1]=coins.Changed:Connect(synchronize)
connections[#connections+1]=player:GetAttributeChangedSignal("InRound"):Connect(synchronize)
connections[#connections+1]=player:GetAttributeChangedSignal("DataLoaded"):Connect(synchronize)
for _,attr in ipairs({"ReducedMotion","DisableVisualEffects"})do
 connections[#connections+1]=player:GetAttributeChangedSignal(attr):Connect(function()
  if motionOff()then state:snap();clearFX();renderBalance()end
 end)
end
connections[#connections+1]=script.Destroying:Connect(function()
 alive=false;clearFX();for _,c in ipairs(connections)do c:Disconnect()end
end)
synchronize()
task.spawn(function()
 while alive and script.Parent do
  local now=os.clock();state:setLoaded(loaded(),now);state:setRound(inRound(),now)
  local ready=counterReady()
  local action=state:step(now,ready,motionOff())
  if state.cancelSerial~=lastCancel then clearFX();lastCancel=state.cancelSerial end
  if action=="flight"then beginFlight(now) showSummary() end -- Nov 23: round ended, show what you earned
  stepFX(now);renderBalance()
  task.wait((state.pending or state.anim or waveStarted or pulse)and 1/30 or 0.2)
 end
 clearFX()
end)
````

## s0497-part-1

Path: `StarterPlayer/StarterPlayerScripts/RoundUISkin.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `b2323a8b287fdefd1562dd289aaa44163fd7c6e05aff3d5b27f79a6ff872b0da`.

````lua
-- RoundUISkin (Tab, Oct 10 2026, SOP Test v28): the round banner, timer and players-left in the shop's look. LOOK-ONLY, simple.
-- RoundUILocalScript is untouched: it still builds PlayerGui.RoundUI, listens to RoundUIEvent and sets every text and state
-- colour. This script (StarterPlayerScripts) skins each RoundUI it builds (it rebuilds on respawn) ONCE, by name:
-- IntermissionBar (pattern, gloss, a pillar badge, centred navy message, a real drop shadow that follows the banner's own
-- scale), the timer and players-left cards (custom stopwatch / players icons in place of the emoji, gloss), the Skip pill untouched.
-- No per-frame work and no new inputs; KillFeedContainer / popups are left for v29.
-- ROLLBACK: StarterPlayerScripts.RoundUISkin.Disabled = true (applies on the next join / respawn).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local okK, K = pcall(function() return require(RS:WaitForChild("SopUI", 10)) end)
if not okK or not K then return end
local ART, INK, NAVY, WHITE, hex = K.Art, K.INK, K.NAVY, K.WHITE, K.hex
local frame, corner, stroke, new, img = K.frame, K.corner, K.stroke, K.new, K.img

-- custom icons uploaded Oct 10 2026 by Tab (files/game/gui_art/asset_ids.json, all Approved)
local ICON = {
	timer = "rbxassetid://76232892884210",
	players = "rbxassetid://72264860250174",
	pillar = "rbxassetid://104401689303931",
}

local function strokeOf(o, mode)
	for _, c in ipairs(o:GetChildren()) do
		if c:IsA("UIStroke") and (mode == nil or c.ApplyStrokeMode == mode) then return c end
	end
	return nil
end
local function noInput(o) pcall(function() o.Active = false end) return o end

local function skinCard(card, icon)
	if not card or card:GetAttribute("SopSkin") then return end
	card:SetAttribute("SopSkin", true)
	noInput(K.gloss(card, 52, 18, 0)) -- z 0: under the card text (z 1)
	-- the emoji icon -> a custom glossy icon on the same (state-coloured) plate
	for _, plate in ipairs(card:GetChildren()) do
		if plate:IsA("Frame") and plate.Size.X.Offset == 38 then
			local c = plate:FindFirstChildOfClass("UICorner")
			if c then c.CornerRadius = UDim.new(0, 14) end
			-- fix: the plate's own blue/green UIGradient multiplied the script's state colour (orange <=25 s, red <=10 s)
			-- into a muddy dark tile; a white->grey shade lets the state colour show as intended
			local pg2 = plate:FindFirstChildOfClass("UIGradient")
			if pg2 then pg2.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 200)) end
			for _, t in ipairs(plate:GetChildren()) do
				if t:IsA("TextLabel") then t.TextTransparency = 1 end
			end
			noInput(K.gloss(plate, 38, 14, plate.ZIndex))
			noInput(img(plate, icon, { Name = "SopIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(34, 34), ZIndex = plate.ZIndex + 2 }))
		end
	end
	for _, t in ipairs(card:GetChildren()) do
		if t:IsA("TextLabel") and (t.Name == "TimerText" or t.Name == "AliveText") then
			local s = strokeOf(t)
			if s then s.Thickness = 3 end
			if t.Name == "AliveText" then t.TextSize = 23 end
			t.Position = UDim2.new(0, 52, 0, 0)
			t.Size = UDim2.new(1, -60, 1, 0)
			t.TextScaled = true
			local limit = t:FindFirstChildOfClass("UITextSizeConstraint") or new("UITextSizeConstraint", {}, t)
			limit.MaxTextSize = t.Name == "AliveText" and 23 or 28
			limit.MinTextSize = 15
		end
	end
end

local function skin(ui)
	if not ui or ui:GetAttribute("SopSkin") then return end
	ui:SetAttribute("SopSkin", true)
	local bar = ui:WaitForChild("IntermissionBar", 5)
	local shadow = ui:FindFirstChild("BannerShadow")
	if bar then
		local header = bar:FindFirstChild("Header")
		local msg = bar:FindFirstChild("MsgText")
				local bscale = bar:FindFirstChildOfClass("UIScale")
		noInput(img(bar, ART.pattern, { Name = "Pattern", Visible = false, --[[v292: plain outside the Shop]] Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(150, 150),
			ZIndex = bar.ZIndex }))
		local pc = new("UICorner", { CornerRadius = UDim.new(0, 22) }, bar:FindFirstChild("Pattern"))
		if header then
			noInput(K.gloss(header, 36, 16, header.ZIndex))
		end
		if msg then
			msg.TextXAlignment = Enum.TextXAlignment.Center
			msg.TextColor3 = NAVY
			msg.Position = UDim2.new(0, 14, 0, 46)
			local c = msg:FindFirstChildOfClass("UITextSizeConstraint")
			if c then c.MaxTextSize = 26 end
			msg.TextSize = 26
		end
		-- the pillar badge on the banner's top-left corner
		local badge = K.shadowedImg(bar, ICON.pillar, -16, -16, 54, 54, bar.ZIndex + 6, 4, 0.55, "PillarBadge")
		badge.Rotation = -10
		noInput(badge)
		-- a real drop: the shadow takes the banner's size and follows its scale (event-driven, not per frame)
		if shadow then
			shadow.Size = UDim2.fromOffset(480, 140)
			shadow.BackgroundColor3 = hex("0A0A19")
			shadow.BackgroundTransparency = 0.7
			local sc = shadow:FindFirstChildOfClass("UIScale") or new("UIScale", { Name = "SopScale" }, shadow)
			if bscale then
				sc.Scale = bscale.Scale
				bscale:GetPropertyChangedSignal("Scale"):Connect(function() sc.Scale = bscale.Scale end)
			end
			local c = shadow:FindFirstChildOfClass("UICorner")
			if c then c.CornerRadius = UDim.new(0, 24) end
		end
	end
	local ms = ui:FindFirstChild("MatchStatusContainer")
	if ms then
		skinCard(ms:FindFirstChild("TimerCard"), ICON.timer)
		skinCard(ms:FindFirstChild("AliveCard"), ICON.players)
	end
end

local function try(c)
	if c.Name == "RoundUI" and c:IsA("ScreenGui") then task.defer(function() pcall(skin, c) end) end
end
pg.ChildAdded:Connect(try)
local cur = pg:FindFirstChild("RoundUI")
if cur then try(cur) end
````

## s0498-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPActionHUD.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `972ec0aaa409cd2b27338728182751ab875e5021d7fb7c8f607e2cc07af94168`.

````lua
local AimFeel=require(game:GetService("ReplicatedStorage"):WaitForChild("ItemSystem"):WaitForChild("AimFeelCore"))
-- v335 (Tab worker 3fff780a, Oct 19 2026; real Roblox app s07: a stray default "Label" text flashed by the ability button on the first
-- Super Jump): every TextLabel here now starts with Text = "" (Roblox's default text is "Label"). Look only.
-- SOPActionHUD (StarterPlayer.StarterPlayerScripts LocalScript) - Tab, lane C, Oct 14 2026.
-- v235 (Tab, lane A): layout avoids the BackpackUI hotbar (full 6-slot width) via SOPActionHUDCore.layout(..., avoid).
-- The BedWars-mobile style action buttons for touch screens, replacing ControlSystem's orange "ITEM" button and the
-- KitAbilityUI square on phones/tablets:
--   ITEM      big white disc left of the jump button; its 2D icon follows what you hold (sword / aim / shield / throw /
--             place / drink / ... from ItemDefs `action`, then name, then kind). Press/hold/release goes to the item system
--             exactly like the old button did (_G.SOPItemInput for new items, tool:Activate() for old tools).
--   BLESSING  above the jump button, rarity-coloured ring, radial cooldown wipe + seconds, soft "ready" ping.
--   SPRINT    small toggle further left; white runner when off, mint disc + speed lines when on, stamina arc around it,
--             shakes when the bar is empty. Calls _G.SOPSprint.toggle() (night/modules/Sprint).
-- Placed around Roblox's own jump button (DeviceProfile.jumpRect) inside the device safe area; re-laid out on rotate,
-- resize and when Roblox rebuilds its touch controls. Hidden unless the device has touch.
-- v257 (the owner 9:06 PM Oct 14): padlock is one image (closed on / open off); shift lock runs before the camera, re-adds
-- its offset if something resets it, works on any touch screen; the arc keeps 26 px (tablet) / 20 px (phone) between
-- every button INCLUDING the rarity ring, stamina arc and the "2" badge (SOPActionHUDCore.layout).
-- v254 (the owner 5:21 PM Oct 14): + SHIFT LOCK toggle (phones/tablets without a keyboard; jump-button look, padlock closes and
-- the ring brightens when on): while on, the character faces where the camera looks and the camera sits over the right
-- shoulder (Humanoid.CameraOffset +1.75 X), like Roblox's own shift lock. It pauses itself while flying, sitting,
-- spectating, frozen or dead, and is restored on the old character when you respawn (re-applied to the new one).
-- The four buttons now form one compact arc round the jump button with the same gap between every neighbour
-- (SOPActionHUDCore.arc), clear of the hotbar, the NEXT ITEM pill and the water meter. Hovering the ITEM button with a
-- mouse shows the item's name card (_G.SOPItemCard); the card no longer pops up on pickup.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
if not player then return end
local pg = player:WaitForChild("PlayerGui", 10)
if not pg then return end

local Core = require(RS:WaitForChild("SOPActionHUDCore"))
local Icons = require(RS:WaitForChild("SOPIcons"))
local C = Core.Config
local DP = nil
pcall(function() DP = require(RS:WaitForChild("DeviceProfile", 10)) end)
local ItemDefs = nil
pcall(function()
	local is = RS:FindFirstChild("ItemSystem")
	local m = is and is:FindFirstChild("ItemDefs")
	if m then ItemDefs = require(m) end
end)
local KitAbilities = {}
pcall(function() KitAbilities = require(RS:WaitForChild("KitAbilities", 10)) or {} end)
local rarityOf, rarityColor = {}, {}
pcall(function()
	local BC = require(RS:WaitForChild("BlessingCatalog", 5))
	for _, b in ipairs(BC.Blessings or BC.List or BC) do
		if type(b) == "table" and b.name then rarityOf[b.name] = b.rarity end
	end
	rarityColor = BC.RarityColors or {}
end)

-- one instance only (the script lives in PlayerScripts and runs once, but be safe on hot reloads)
for _, old in ipairs(pg:GetChildren()) do
	if old.Name == "SOPActionHUD" and old:IsA("ScreenGui") then old:Destroy() end
end
local screen = Instance.new("ScreenGui")
screen.Name = "SOPActionHUD"
screen.ResetOnSpawn = false
screen.IgnoreGuiInset = true -- same space as Roblox's TouchGui, so jumpRect lines up
screen.DisplayOrder = 221 -- above ControlSystem (220)
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screen.Enabled = UIS.TouchEnabled
screen.Parent = pg

-- ===== building blocks (Shop family: white disc, INK stroke 4, hard INK drop, FredokaOne) =====
local function circle(parent, name, color, z)
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.ZIndex = z or 1
	local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0.5, 0) c.Parent = f
	f.Parent = parent
	return f, c
end

-- two-half radial wipe (cooldown / stamina arc); returns a setter f(0..1)
local function radial(parent, name, color, transparency, z)
	local holder = Instance.new("Frame")
	holder.Name = name
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = z
	holder.Parent = parent
	local seq = {}
	for _, kp in ipairs(Core.RADIAL_TRANSPARENCY) do table.insert(seq, NumberSequenceKeypoint.new(kp[1], kp[2])) end
	local halves = {}
	for i, side in ipairs({ "R", "L" }) do
		local clip = Instance.new("Frame")
		clip.Name = "Half" .. side
		clip.BackgroundTransparency = 1
		clip.ClipsDescendants = true
		clip.Size = UDim2.fromScale(0.5, 1)
		clip.Position = UDim2.fromScale(side == "R" and 0.5 or 0, 0)
		clip.ZIndex = z
		clip.Parent = holder
		local disc = circle(clip, "Disc", color, z)
		disc.BackgroundTransparency = transparency
		disc.Size = UDim2.fromScale(2, 1)
		disc.Position = UDim2.fromScale(side == "R" and -1 or 0, 0)
		local g = Instance.new("UIGradient")
		g.Transparency = NumberSequence.new(seq)
		g.Parent = disc
		halves[i] = { clip = clip, grad = g }
	end
	local last = -1
	local function set(f)
		f = math.clamp(f or 0, 0, 1)
		if math.abs(f - last) < 0.002 then return end
		last = f
		local rr, lr, rOn, lOn = Core.radial(f)
		halves[1].grad.Rotation = rr
		halves[2].grad.Rotation = lr
		halves[1].clip.Visible = rOn
		halves[2].clip.Visible = lOn
		holder.Visible = f > 0
	end
	set(0)
	return set, holder
end

-- v253 (the owner: "same transparency as the Jump button"): Roblox default jump-button look. A see-through dark disc,
-- a thin white ring, no ink drop. State colours (pressed yellow, sprint mint) stay, just see-through.
local JUMP_BASE = Color3.fromRGB(21, 29, 41)
local JUMP_DIM = Color3.fromRGB(50, 62, 76)
local function discT(col)
	if col == JUMP_BASE then return 0.24 end
	if col == JUMP_DIM then return 0.62 end
	return 0.38
end
local function makeButton(name)
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundTransparency = 1
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Size = UDim2.fromOffset(70, 70)
	b.Visible = false
	b.ZIndex = 2
	b.Parent = screen
	local scale = Instance.new("UIScale") scale.Parent = b
	local drop = circle(b, "Drop", C.INK, 2)
	drop.BackgroundTransparency = 1 -- v253: no hard drop (jump-button look)
	drop.Visible = false
	drop.Size = UDim2.fromScale(1, 1)
	drop.Position = UDim2.fromOffset(0, C.Drop)
	local disc = circle(b, "Disc", JUMP_BASE, 4)
	disc.Size = UDim2.fromScale(1, 1)
	disc.BackgroundTransparency = discT(JUMP_BASE)
	local st = Instance.new("UIStroke") st.Thickness = 1.5 st.Color = Color3.fromRGB(181, 206, 226) st.Transparency = 0.21 st.Parent = disc
	local glyph = Instance.new("ImageLabel")
	glyph.Name = "Glyph"
	glyph.BackgroundTransparency = 1
	glyph.AnchorPoint = Vector2.new(0.5, 0.5)
	glyph.Position = UDim2.fromScale(0.5, 0.5)
	glyph.Size = UDim2.fromScale(C.GlyphScale, C.GlyphScale)
	glyph.ScaleType = Enum.ScaleType.Fit
	glyph.ZIndex = 6
	glyph.Parent = disc
	-- text fallback while an icon id is still 0 (never an emoji, never a default Roblox icon)
	local fb = Instance.new("TextLabel")
	fb.Name = "Fallback"
	fb.BackgroundTransparency = 1
	fb.AnchorPoint = Vector2.new(0.5, 0.5)
	fb.Position = UDim2.fromScale(0.5, 0.5)
	fb.Size = UDim2.fromScale(0.82, 0.4)
	fb.Font = Enum.Font.FredokaOne
	fb.TextScaled = true
	fb.TextColor3 = Color3.new(1, 1, 1)
	fb.Text = "" -- v335
	fb.ZIndex = 6
	fb.Parent = disc
	local o = { btn = b, scale = scale, disc = disc, stroke = st, glyph = glyph, fallback = fb, icon = nil, base = JUMP_BASE }
	function o.setIcon(nameIcon)
		if o.icon == nameIcon then return end
		o.icon = nameIcon
		local img = Icons.get(nameIcon)
		glyph.Image = img
		glyph.Visible = img ~= ""
		fb.Text = Core.label(nameIcon)
		fb.Visible = img == ""
	end
	function o.setBase(col)
		o.base = col
		if not o.pressed then disc.BackgroundColor3 = col disc.BackgroundTransparency = discT(col) end
	end
	function o.press(down)
		o.pressed = down
		disc.BackgroundColor3 = down and C.PRESS or o.base
		disc.BackgroundTransparency = discT(disc.BackgroundColor3)
		TweenService:Create(scale, TweenInfo.new(down and 0.06 or 0.1, down and Enum.EasingStyle.Quad or Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = down and 0.9 or 1 }):Play()
	end
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then o.press(true) end
	end)
	b.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then o.press(false) end
	end)
	b.MouseLeave:Connect(function() if o.pressed then o.press(false) end end)
	return o
end

local function badge(parent, color)
	local f = Instance.new("TextLabel")
	f.Name = "Badge"
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	-- v257: pulled in so it no longer reaches into the gap next to BLESSING (Core.Config.Badge; counted in every gap)
	local B = C.Badge or { x = 0.86, y = 0.14, size = 0.36 }
	f.Position = UDim2.fromScale(B.x, B.y)
	f.Size = UDim2.fromScale(B.size, B.size)
	f.BackgroundColor3 = color
	f.Font = Enum.Font.FredokaOne
	f.TextScaled = true
	f.TextColor3 = C.INK
	f.Text = "" -- v335
	f.ZIndex = 9
	f.Visible = false
	local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0.5, 0) c.Parent = f
	local s = Instance.new("UIStroke") s.Thickness = 2.5 s.Color = C.INK s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border s.Parent = f
	f.Parent = parent
	return f
end

-- ===== the three buttons =====
local item = makeButton("ItemButton")
local usesBadge = badge(item.btn, Color3.fromRGB(20, 28, 40)) -- Stormbreak: high-contrast charge badge, same location and state.
local function paintUses(n)
	local last = type(n) == "number" and n <= 1
	usesBadge.TextColor3 = last and Color3.fromRGB(255, 155, 146) or Color3.fromRGB(244, 247, 250)
	local s = usesBadge:FindFirstChildOfClass("UIStroke")
	if s then s.Color = last and Color3.fromRGB(255, 155, 146) or Color3.fromRGB(147, 171, 191) end
end

local bless = makeButton("BlessingButton")
bless.setIcon("act_blessing")
local ring = Instance.new("UIStroke") -- rarity ring just outside the ink stroke
ring.Name = "RarityRing"
ring.Thickness = 2.5
ring.Color = Color3.fromRGB(147, 171, 191)
local ringHolder = circle(bless.btn, "RingHolder", C.DISC, 3)
ringHolder.BackgroundTransparency = 1
ringHolder.AnchorPoint = Vector2.new(0.5, 0.5)
ringHolder.Position = UDim2.fromScale(0.5, 0.5)
ringHolder.Size = UDim2.new(1, 7, 1, 7)
ring.Parent = ringHolder
local setCooldown = radial(bless.disc, "Cooldown", Color3.fromRGB(9, 15, 25), 0.22, 7)
local cdText = Instance.new("TextLabel")
cdText.Name = "CooldownText"
cdText.BackgroundTransparency = 1
cdText.AnchorPoint = Vector2.new(0.5, 0.5)
cdText.Position = UDim2.fromScale(0.5, 0.5)
cdText.Size = UDim2.fromScale(0.6, 0.45)
cdText.Font = Enum.Font.FredokaOne
cdText.TextScaled = true
cdText.TextColor3 = Color3.new(1, 1, 1)
cdText.Text = ""
cdText.ZIndex = 8
local cdStroke = Instance.new("UIStroke") cdStroke.Thickness = 2.5 cdStroke.Color = C.INK cdStroke.Parent = cdText
cdText.Parent = bless.disc
local ping = circle(bless.btn, "ReadyPing", C.DISC, 1)
ping.BackgroundTransparency = 1
ping.AnchorPoint = Vector2.new(0.5, 0.5)
ping.Position = UDim2.fromScale(0.5, 0.5)
ping.Size = UDim2.fromScale(1, 1)
local pingStroke = Instance.new("UIStroke") pingStroke.Thickness = 3 pingStroke.Color = C.DISC pingStroke.Transparency = 1 pingStroke.Parent = ping
local toast = Instance.new("TextLabel")
toast.Name = "FailToast"
toast.AnchorPoint = Vector2.new(0.5, 1)
toast.Position = UDim2.new(0.5, 0, 0, -10)
toast.Size = UDim2.fromOffset(170, 26)
toast.BackgroundColor3 = Color3.fromRGB(21, 29, 41)
toast.BackgroundTransparency = 0.12
toast.Font = Enum.Font.FredokaOne
toast.TextColor3 = Color3.new(1, 1, 1)
toast.TextSize = 15
toast.Text = "" -- v335
toast.Visible = false
toast.ZIndex = 10
do local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 14) c.Parent = toast
	local s = Instance.new("UIStroke") s.Thickness = 3 s.Color = C.INK s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border s.Parent = toast end
toast.Parent = bless.btn

local sprint = makeButton("SprintButton")
sprint.setIcon("act_sprint_off")
local arcHolder = Instance.new("Frame") -- stamina arc: a radial disc 8 px larger than the button, behind it
arcHolder.Name = "StaminaArc"
arcHolder.BackgroundTransparency = 1
arcHolder.AnchorPoint = Vector2.new(0.5, 0.5)
arcHolder.Position = UDim2.fromScale(0.5, 0.5)
arcHolder.Size = UDim2.new(1, 10, 1, 10)
arcHolder.ZIndex = 1
arcHolder.Parent = sprint.btn
local setArc, arcDisc = radial(arcHolder, "Arc", C.SPRINT_ON, 0.15, 1)

-- v254: SHIFT LOCK toggle (mobile only). Same jump-button disc.
-- v257 (the owner 9:06 PM Oct 14, his iPad screenshot: the padlock was in two pieces): v254 drew the padlock from Frames and,
-- when OFF, moved the shackle ring 12% right and 16% up while its outline was a fixed-pixel stroke on a scaled frame, so at
-- iPad size the shackle floated detached above the body. Now the padlock is ONE image per state (white, black outline,
-- centred, shackle attached): CLOSED when on, OPEN when off. A clean Frame-built padlock (same shape) stands in only if
-- the image hasn't loaded after 5 s.
local LOCK_IMG = { on = "rbxassetid://79371348434073", off = "rbxassetid://92909842768347" } -- night/icons/act_shiftlock_on|off.png
local lock = makeButton("ShiftLockButton")
lock.glyph.Visible = false
lock.fallback.Visible = false
local lockImg = Instance.new("ImageLabel")
lockImg.Name = "PadlockImage"
lockImg.BackgroundTransparency = 1
lockImg.AnchorPoint = Vector2.new(0.5, 0.5)
lockImg.Position = UDim2.fromScale(0.5, 0.5)
lockImg.Size = UDim2.fromScale(C.GlyphScale + 0.04, C.GlyphScale + 0.04)
lockImg.ScaleType = Enum.ScaleType.Fit
lockImg.Image = LOCK_IMG.off
lockImg.ZIndex = 6
lockImg.Parent = lock.disc
-- fallback: a square box so nothing stretches; body + an upside-down U shackle (3 bars) whose legs go INTO the body
local lockIcon = Instance.new("Frame")
lockIcon.Name = "Padlock"
lockIcon.BackgroundTransparency = 1
lockIcon.AnchorPoint = Vector2.new(0.5, 0.5)
lockIcon.Position = UDim2.fromScale(0.5, 0.5)
lockIcon.Size = UDim2.fromScale(0.5, 0.5)
lockIcon.ZIndex = 6
lockIcon.Visible = false
lockIcon.Parent = lock.disc
do local ar = Instance.new("UIAspectRatioConstraint") ar.AspectRatio = 1 ar.Parent = lockIcon end
local function bar(name, x, y, w, h, z, parent)
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.BorderSizePixel = 0
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	f.ZIndex = z
	f.Parent = parent or lockIcon
	return f
end
local lockBody = bar("Body", 0.1, 0.46, 0.8, 0.54, 8)
do local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0.18, 0) c.Parent = lockBody end
local keyhole = bar("Keyhole", 0.43, 0.3, 0.14, 0.4, 9, lockBody)
keyhole.BackgroundColor3 = Color3.new(0, 0, 0)
keyhole.BackgroundTransparency = 0.35
do local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0.5, 0) c.Parent = keyhole end
local shackle = Instance.new("Frame") -- the U, moved as one piece
shackle.Name = "Shackle"
shackle.BackgroundTransparency = 1
shackle.Size = UDim2.fromScale(1, 1)
shackle.ZIndex = 7
shackle.Parent = lockIcon
local shTop = bar("Top", 0.24, 0.0, 0.52, 0.13, 7, shackle)
do local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0.5, 0) c.Parent = shTop end
local shL = bar("Left", 0.24, 0.05, 0.13, 0.6, 7, shackle) -- (long enough to stay inside the body when open)
local shR = bar("Right", 0.63, 0.05, 0.13, 0.5, 7, shackle)
local function lockLoaded()
	local ok, v = pcall(function() return lockImg.IsLoaded end)
	return (not ok) or v ~= false -- (no IsLoaded property = trust the image)
end
task.delay(5, function()
	if not lockLoaded() then lockImg.Visible = false lockIcon.Visible = true end
end)
local function drawLock(on)
	-- CLOSED padlock + bright ring when on; OPEN padlock (shackle up, right leg out of the body) + the usual ring when off
	lockImg.Image = on and LOCK_IMG.on or LOCK_IMG.off
	shackle.Position = on and UDim2.fromScale(0, 0) or UDim2.fromScale(0, -0.12)
	shR.Size = on and UDim2.fromScale(0.13, 0.5) or UDim2.fromScale(0.13, 0.3)
	lock.stroke.Transparency = on and 0 or 0.3
	lock.stroke.Thickness = on and 3 or 2
	lock.btn:SetAttribute("On", on == true)
end
drawLock(false)

-- meter items (Shield...): a thin arc around the ITEM button that follows the tool's MeterValue (MeterItem module)
local meterHolder = Instance.new("Frame")
meterHolder.Name = "MeterArc"
meterHolder.BackgroundTransparency = 1
meterHolder.AnchorPoint = Vector2.new(0.5, 0.5)
meterHolder.Position = UDim2.fromScale(0.5, 0.5)
meterHolder.Size = UDim2.new(1, 10, 1, 10)
meterHolder.ZIndex = 1
meterHolder.Visible = false
meterHolder.Parent = item.btn
local setMeterArc, meterDisc = radial(meterHolder, "Arc", Color3.fromRGB(59, 163, 255), 0.15, 1)
local function refreshMeterArc(tool)
	local v = tool and tool:GetAttribute("MeterValue")
	meterHolder.Visible = type(v) == "number"
	if type(v) ~= "number" then return end
	setMeterArc(math.clamp(v / 100, 0, 1))
	local st = tool:GetAttribute("MeterState")
	local col = (st == "broken" or v < 20) and Color3.fromRGB(242, 66, 60) or Color3.fromRGB(59, 163, 255)
	for _, half in ipairs(meterDisc:GetChildren()) do
		local d = half:FindFirstChild("Disc")
		if d then d.BackgroundColor3 = col end
	end
end

-- v253: a button never sits on top of the OPEN Quests drawer (iPad: Sprint covered the quest cards). Any button whose
-- box overlaps the open drawer steps aside (hidden) until the drawer closes; positions and sizes are unchanged.
local GuiService = game:GetService("GuiService")
local hookQuests -- v253, defined below
local function absRect(o, gui)
	local p, s = o.AbsolutePosition, o.AbsoluteSize
	if gui and not gui.IgnoreGuiInset then
		local okI, inset = pcall(function() return GuiService:GetGuiInset() end)
		if okI and inset then p = p + inset end
	end
	return p, s
end
local function underQuestsRaw(btn)
	local qg = pg:FindFirstChild("QuestsGUI")
	if not qg or not qg:IsA("ScreenGui") or not qg.Enabled or qg:GetAttribute("QuestsOpen") ~= true then return false end
	local c = qg:FindFirstChild("Container")
	local o = c and c:FindFirstChild("Outer")
	if not o then return false end
	local qp, qs = absRect(o, qg)
	local bp, bs = absRect(btn, screen)
	if qs.X <= 0 or bs.X <= 0 then return false end
	return bp.X < qp.X + qs.X and bp.X + bs.X > qp.X and bp.Y < qp.Y + qs.Y and bp.Y + bs.Y > qp.Y
end
local function underQuests(btn)
	local ok, r = pcall(underQuestsRaw, btn)
	return ok and r == true
end

-- ===== layout =====
local function localJump()
	local vp = (screen.AbsoluteSize and screen.AbsoluteSize.X > 0) and screen.AbsoluteSize
		or (DP and DP.Viewport) or (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(1280, 720)
	local jp, js
	if DP and DP.jumpRect then
		jp, js = DP.jumpRect()
		jp = DP.toLocal(screen, jp)
	else
		local small = math.min(vp.X, vp.Y) <= 500
		js = Vector2.new(small and 70 or 120, small and 70 or 120)
		jp = Vector2.new(vp.X - (small and 95 or 170), vp.Y - (small and 90 or 210))
	end
	return vp, jp, js
end

-- v235: the BackpackUI hotbar (bottom centre) is avoided at its FULL 6-slot width, so the buttons never sit on a hotbar
-- slot and never jump around as items come and go (reviewer: SPRINT covered slots 4-6 on phones)
-- v318: the hotbar draws 7 slots since v316 (the Sword + the 6-item cap) with 14 px gaps since v272. The cluster first tries
-- to keep clear of that full 7-slot width (so it never sits where the 7th slot appears and never jumps when the bag fills);
-- only where that cannot fit (the smallest phones with Hotbar Size Big) it keeps the old 6-slot reserve instead of giving up.
local HOTBAR_SLOTS, HOTBAR_SLOT, HOTBAR_PAD = 7, 76, 14
local HOTBAR_SLOTS_FALLBACK, HOTBAR_PAD_FALLBACK = 6, 12
local function hotbarAvoid(fallback)
	local bh = pg:FindFirstChild("BackpackHUD")
	local hb = bh and bh:FindFirstChild("Hotbar")
	if not (hb and hb:IsA("GuiObject")) then return nil end
	local ap, as = hb.AbsolutePosition, hb.AbsoluteSize
	if as.Y <= 4 then return nil end
	local s = as.Y / HOTBAR_SLOT -- the hotbar's own on-screen scale
	local w = math.max(as.X, (HOTBAR_SLOTS * HOTBAR_SLOT + (HOTBAR_SLOTS - 1) * HOTBAR_PAD) * s)
	if fallback then w = (HOTBAR_SLOTS_FALLBACK * HOTBAR_SLOT + (HOTBAR_SLOTS_FALLBACK - 1) * HOTBAR_PAD_FALLBACK) * s end -- v318
	local p = (DP and DP.toLocal) and DP.toLocal(screen, ap) or (ap - screen.AbsolutePosition)
	local cx = p.X + as.X / 2
	local list = { { cx - w / 2, p.Y, cx + w / 2, p.Y + as.Y } }
	-- v254: the NEXT ITEM pill (over the hotbar) and the water / air meters (KitAbilityUI, over the hotbar toggle)
	local function addRect(o)
		if not (o and o:IsA("GuiObject")) then return end
		local op, os_ = o.AbsolutePosition, o.AbsoluteSize
		if os_.X <= 4 or os_.Y <= 4 then return end
		local q = (DP and DP.toLocal) and DP.toLocal(screen, op) or (op - screen.AbsolutePosition)
		table.insert(list, { q.X, q.Y, q.X + os_.X, q.Y + os_.Y })
	end
	addRect(bh:FindFirstChild("NextItemTimer"))
	local ka = pg:FindFirstChild("KitAbilityUI")
	if ka then addRect(ka:FindFirstChild("WaterMeter")) addRect(ka:FindFirstChild("AirMeter")) end
	return list
end

local lastLayout = nil
local function layout()
	local vp, jp, js = localJump()
	local safe = (DP and DP.Safe) or { Left = 0, Top = 0, Right = 0, Bottom = 0 }
	local okA, avoid = pcall(hotbarAvoid)
	-- v266: Settings "Button Size" (Small / Normal / Big); the layout still steps down until everything fits
	local SIZE_K = { Small = 0.86, Normal = 1, Big = 1.14 }
	local L = Core.layout(vp, safe, jp, js, okA and avoid or nil, SIZE_K[player:GetAttribute("ButtonSize") or "Normal"] or 1)
	if okA and avoid and not L.fits then -- v318: no room beside the full 7-slot bar: keep the old 6-slot reserve
		local okB, avoidB = pcall(hotbarAvoid, true)
		if okB and avoidB then
			local L2 = Core.layout(vp, safe, jp, js, avoidB, SIZE_K[player:GetAttribute("ButtonSize") or "Normal"] or 1)
			if L2.fits then L = L2 end
		end
	end
	lastLayout = L
	for name, o in pairs({ item = item, blessing = bless, sprint = sprint, shiftlock = lock }) do
		local r = L[name]
		o.btn.Position = UDim2.fromOffset(math.floor(r.x + 0.5), math.floor(r.y + 0.5))
		o.btn.Size = UDim2.fromOffset(math.floor(r.s + 0.5), math.floor(r.s + 0.5))
	end
	return L
end

-- ===== ITEM =====
local function getTool(includeBackpack)
	local char = player.Character
	local tool = char and char:FindFirstChildOfClass("Tool")
	if not tool and includeBackpack then
		local bp = player:FindFirstChild("Backpack")
		tool = bp and bp:FindFirstChildOfClass("Tool")
	end
	return tool
end
local function heldItem()
	local t = getTool(false)
	return (t and t:GetAttribute("ItemId")) and t or nil
end
local function alive()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and (hum.Health or 0) > 0
end

local shownTool = nil
local itemCardTool = nil
local function hideItemButtonCard()
	itemCardTool = nil
	local api = _G.SOPItemCard
	if api and api.hide then pcall(api.hide, "ItemButton") end
end
local usesConn = nil
local meterConn = nil
local function refreshItem()
	local tool = getTool(true)
	local show = tool ~= nil and alive()
	local visible = show and not underQuests(item.btn)
	item.btn.Visible = visible
	if itemCardTool and (tool ~= itemCardTool or not visible or not screen.Enabled) then hideItemButtonCard() end
	if not show then shownTool = nil meterHolder.Visible = false return end
	item.setIcon(Core.actionFor(tool, ItemDefs))
	refreshMeterArc(tool)
	local u = Core.usesFor(tool, ItemDefs)
	usesBadge.Visible = u ~= nil
	if u then usesBadge.Text = tostring(u) paintUses(u) end
	if shownTool ~= tool then
		shownTool = tool
		if usesConn then usesConn:Disconnect() end
		if meterConn then meterConn:Disconnect() end
		meterConn = tool:GetAttributeChangedSignal("MeterValue"):Connect(function() if shownTool == tool then refreshMeterArc(tool) end end)
		usesConn = tool:GetAttributeChangedSignal("Uses"):Connect(function()
			if shownTool == tool then
				local n = Core.usesFor(tool, ItemDefs)
				usesBadge.Visible = n ~= nil
				if n then usesBadge.Text = tostring(n) paintUses(n) end
			end
		end)
		-- small pop so a new item is noticed (the owner: "I click it and I don't even know what happens")
		item.scale.Scale = 0.8
		TweenService:Create(item.scale, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
end

local itemDebounce = false
local function useItem()
	if itemDebounce then return end
	itemDebounce = true
	task.delay(0.35, function() itemDebounce = false end)
	local char = player.Character
	local tool = getTool(false)
	if not tool then
		tool = getTool(true)
		if tool and char then
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then hum:EquipTool(tool) end
		end
	end
	if tool then
		if tool:GetAttribute("ItemId") and _G.SOPItemInput then return end -- press/hold/release path below
		pcall(function() tool:Activate() end)
	end
end
local heldInput = nil
local function endItemHold(cancelled)
	local input = heldInput
	if not input then return end
	heldInput = nil
	local cancel = AimFeel.release(input) or cancelled
	if cancel and _G.SOPItemCancel then _G.SOPItemCancel() end
	if _G.SOPItemInput then _G.SOPItemInput(false) end
end
item.btn.InputBegan:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
	if heldInput then return end -- first pointer owns this hold through release
	if heldItem() and _G.SOPItemInput then
		heldInput = input
		AimFeel.begin(input, item.btn)
		_G.SOPItemInput(true)
	end
end)
UIS.InputEnded:Connect(function(input)
	if input == heldInput then endItemHold(false) end
end)
UIS.WindowFocusReleased:Connect(function() endItemHold(true) end)
item.btn:GetPropertyChangedSignal("Visible"):Connect(function()
	if not item.btn.Visible then endItemHold(true) if itemCardTool then hideItemButtonCard() end end
end)
screen:GetPropertyChangedSignal("Enabled"):Connect(function()
	if not screen.Enabled then endItemHold(true) if itemCardTool then hideItemButtonCard() end end
end)
player.CharacterRemoving:Connect(function()
	endItemHold(true)
	if itemCardTool then hideItemButtonCard() end
end)
item.btn.Activated:Connect(useItem)
-- v254: the item's name card shows only while a MOUSE hovers this button (a touch hold here still aims / blocks, so on
-- touch the card is read by press-and-holding the hotbar slot instead)
local function lastTouch()
	local ok, t = pcall(function() return UIS:GetLastInputType() end)
	return ok and t == Enum.UserInputType.Touch
end
item.btn.MouseEnter:Connect(function()
	if lastTouch() or not item.btn.Visible or not screen.Enabled or not alive() then return end
	local api = _G.SOPItemCard
	local tool = getTool(true)
	if tool and api and api.show then
		local ok, shown = pcall(api.show, tool, "ItemButton")
		if ok and shown then itemCardTool = tool end
	end
end)
item.btn.MouseLeave:Connect(hideItemButtonCard)

local refreshAll -- defined below
local bound = setmetatable({}, { __mode = "k" })
local function bindContainers()
	for _, c in ipairs({ player.Character, player:FindFirstChild("Backpack") }) do
		if c and not bound[c] then
			bound[c] = true
			c.ChildAdded:Connect(function(ch) if ch:IsA("Tool") then task.defer(refreshItem) end end)
			c.ChildRemoved:Connect(function(ch) if ch:IsA("Tool") then task.defer(refreshItem) end end)
		end
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and not bound[hum] then
		bound[hum] = true
		hum.Died:Connect(function()
			if heldInput then heldInput = nil if _G.SOPItemInput then _G.SOPItemInput(false) end end
			task.defer(refreshAll)
		end)
	end
end

-- ===== BLESSING =====
local abilityRemote = RS:WaitForChild("UseKitAbility", 10)
local cooldownUntil, cooldownDur = 0, 1
local cooldownLabel = nil -- v407: a word shown instead of the countdown on a full wipe
local currentKit = nil
local cooldownByKit = {}
local function selectKitCooldown(kit)
 local state = cooldownByKit[kit]
 cooldownUntil = state and state.untilTime or 0
 cooldownDur = state and state.duration or 1
 cooldownLabel = state and state.label or nil
 if cooldownUntil <= os.clock() then
  setCooldown(0)
  cdText.Text = ""
 end
end
local function refreshBless()
	local kit = player:GetAttribute("CurrentKit") or "Default"
	if currentKit ~= kit then selectKitCooldown(kit) end
	currentKit = kit
	local def = KitAbilities[kit]
	bless.btn.Visible = def ~= nil and player:GetAttribute("InRound") == true and alive() and not underQuests(bless.btn)
	local col = rarityColor[rarityOf[kit] or ""]
	ring.Color = typeof(col) == "Color3" and col or Color3.fromRGB(185, 192, 208)
end
local function useBlessing()
	if not currentKit or not KitAbilities[currentKit] then return end
	if os.clock() < cooldownUntil then return end
	local api = _G.SOPKitAbility
	if api and api.use then api.use() -- KitAbilityUI's own path (grapple aim, Judas target...)
	elseif abilityRemote then abilityRemote:FireServer() end
end
bless.btn.Activated:Connect(useBlessing)
local toastSeq = 0
local function showFail(msg)
	toastSeq += 1
	local my = toastSeq
	toast.Text = msg
	toast.Visible = true
	task.delay(1.6, function() if my == toastSeq then toast.Visible = false end end)
end
if abilityRemote then
	abilityRemote.OnClientEvent:Connect(function(kitName, duration, failMsg, label)
 local key = type(kitName) == "string" and kitName or currentKit
 if key then
  cooldownByKit[key] = {
   untilTime = os.clock() + (duration or 1),
   duration = math.max(duration or 1, 0.05),
   label = (type(label) == "string" and label ~= "") and label or nil,
  }
 end
 if key ~= currentKit then return end
		cooldownUntil = os.clock() + (duration or 1)
		cooldownDur = math.max(duration or 1, 0.05)
		cooldownLabel = (type(label) == "string" and label ~= "") and label or nil -- v407 (Chronos): "ACTIVE" while the cast runs
		-- v411 (bug #1, the "9" blip): the first frame of a new cooldown shows its own start (full wipe, starting number),
		-- never what the last cooldown left behind
		if (duration or 0) > 0 then
			setCooldown(1)
			cdText.Text = cooldownLabel or Core.cooldownText(duration)
		end
		if type(failMsg) == "string" and failMsg ~= "" then showFail(failMsg) end
	end)
end

-- ===== SPRINT =====
local SprintCfg = nil
pcall(function() SprintCfg = require(RS:WaitForChild("SOPSprint", 10)).Config end)
local function sprintAPI() return _G.SOPSprint end
local function refreshSprint()
	local api = sprintAPI()
	local allowed = SprintCfg == nil or SprintCfg.AllowInLobby or player:GetAttribute("InRound") == true
	sprint.btn.Visible = api ~= nil and allowed and alive() and not underQuests(sprint.btn)
	if not api then return end
	local on = api.isOn()
	sprint.setIcon(on and "act_sprint_on" or "act_sprint_off")
	sprint.setBase((player:GetAttribute("RoundFrozen") or api.winded()) and JUMP_DIM or (on and C.SPRINT_ON or JUMP_BASE))
	local s = api.stamina()
	setArc(s < 0.999 and s or 0) -- full bar = no arc (clean), draining = arc
	arcDisc.Visible = s < 0.999
	for _, h in ipairs(arcDisc:GetChildren()) do
		local d = h:FindFirstChild("Disc")
		if d then d.BackgroundColor3 = api.winded() and Color3.fromRGB(255, 77, 109) or (s < 0.25 and Color3.fromRGB(255, 176, 32) or C.SPRINT_ON) end
	end
end
local function shake()
	local b = sprint.btn
	local p0 = b.Position
	task.spawn(function()
		for _, dx in ipairs({ -6, 6, -4, 4, -2, 0 }) do
			b.Position = UDim2.new(p0.X.Scale, p0.X.Offset + dx, p0.Y.Scale, p0.Y.Offset)
			task.wait(0.03)
		end
		b.Position = p0
	end)
end
sprint.btn.Activated:Connect(function()
	local api = sprintAPI()
	if api then api.toggle() end
	task.defer(refreshSprint)
end)
local sprintHooked = false
local function hookSprint()
	local api = sprintAPI()
	if sprintHooked or not api then return end
	sprintHooked = true
	if api.Changed then api.Changed:Connect(function() refreshSprint() end) end
	if api.Exhausted then api.Exhausted:Connect(function() shake() refreshSprint() end) end
end

-- ===== SHIFT LOCK (v254) =====
-- Mobile only: a touch screen with no keyboard (a PC / touch laptop keeps Roblox's own Shift key option).
local SHIFT_OFFSET = Vector3.new(1.75, 0, 0) -- Roblox's own shift-lock shoulder offset
local shift = { on = false, hum = nil, offsetOn = false, rotOn = false, autoWas = nil }
-- v257: any touch screen (v254 also required "no keyboard", so an iPad with a keyboard case / Bluetooth keyboard, or a
-- device that reports one, got no button and shift lock switched itself off)
local function isMobile() return UIS.TouchEnabled == true end
local function myHum()
	local char = player.Character
	return char and char:FindFirstChildOfClass("Humanoid"), char
end
local function spectating(hum)
	local cam = workspace.CurrentCamera
	if not cam then return false end
	local subj = cam.CameraSubject
	if cam.CameraType ~= nil and cam.CameraType ~= Enum.CameraType.Custom then return true end -- kill cam / cutscenes
	return subj ~= nil and hum ~= nil and subj ~= hum and not (subj:IsA("BasePart") and subj:IsDescendantOf(player.Character))
end
local function shiftAllowed()
	return SprintCfg == nil or SprintCfg.AllowInLobby or player:GetAttribute("InRound") == true
end
-- the camera offset layer (kept while flying; KitMorph's own Y offset is preserved: we only add / remove our X)
local function setOffset(hum, want)
	if not hum or shift.offsetOn == want then return end
	shift.offsetOn = want
	local cur = hum.CameraOffset or Vector3.new(0, 0, 0)
	if want then
		hum.CameraOffset = cur + SHIFT_OFFSET
	elseif cur.X >= SHIFT_OFFSET.X - 0.05 then -- (still ours: a later reset by another script is left alone)
		hum.CameraOffset = cur - SHIFT_OFFSET
	end
end
-- the facing layer: AutoRotate off + face the camera's yaw. Flight owns AutoRotate while flying, so it pauses then.
local function setRotate(hum, want)
	if not hum or shift.rotOn == want then return end
	shift.rotOn = want
	if want then
		if shift.autoWas == nil then shift.autoWas = hum.AutoRotate end
		hum.AutoRotate = false
	else
		local char = hum.Parent
		local flying = char and char:GetAttribute("Flying") == true
		-- back to Roblox's default (true). While flying, Flight owns it and puts it back itself when you land.
		if not flying and hum.AutoRotate == false then hum.AutoRotate = true end
		shift.autoWas = nil
	end
end
local function releaseShift(hum)
	hum = hum or shift.hum
	if hum then
		setRotate(hum, false)
		setOffset(hum, false)
	end
	shift.offsetOn, shift.rotOn, shift.autoWas = false, false, nil
end
local function shiftStep()
	if not shift.on and not shift.offsetOn and not shift.rotOn and shift.hum == nil then return end -- idle: nothing to do
	local hum, char = myHum()
	if shift.hum and shift.hum ~= hum then releaseShift(shift.hum) shift.hum = nil end -- respawned / morphed
	if not hum or not char then return end
	shift.hum = hum
	local root = char:FindFirstChild("HumanoidRootPart")
	local live = (hum.Health or 0) > 0 and root ~= nil
	local wantOffset = shift.on and isMobile() and live and shiftAllowed() and not spectating(hum)
	local flying = char:GetAttribute("Flying") == true
	local wantRot = wantOffset and not flying and not hum.Sit and not hum.PlatformStand
		and not (root and root.Anchored) and player:GetAttribute("RoundFrozen") ~= true
	setOffset(hum, wantOffset)
	-- v257: if another script reset CameraOffset (KitMorph / a respawn tween), v254 still thought the offset was on and
	-- never put it back; now it is re-added the same frame
	if wantOffset and shift.offsetOn and (hum.CameraOffset or Vector3.new()).X < SHIFT_OFFSET.X - 0.05 then
		hum.CameraOffset = (hum.CameraOffset or Vector3.new()) + SHIFT_OFFSET
	end
	setRotate(hum, wantRot)
	if not shift.on and not shift.offsetOn and not shift.rotOn then shift.hum = nil end
	if wantRot then
		if hum.AutoRotate then hum.AutoRotate = false end -- (another script turned it back on: shift lock still owns facing)
		local cam = workspace.CurrentCamera
		local cf = cam and cam.CFrame
		local look = cf and cf.LookVector
		local flat = look and Vector3.new(look.X, 0, look.Z)
		if flat and flat.Magnitude > 0.05 then
			local u = flat.Unit
			root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, math.atan2(-u.X, -u.Z), 0)
		end
	end
end
local function setShift(on)
	shift.on = on == true
	drawLock(shift.on)
	if not shift.on then releaseShift() end
	shiftStep()
end
lock.btn.Activated:Connect(function() setShift(not shift.on) end)
local function refreshLock()
	local hum = myHum()
	lock.btn.Visible = isMobile() and alive() and shiftAllowed() and not spectating(hum) and not underQuests(lock.btn)
		and player:GetAttribute("ShiftLockButton") ~= false -- v266: Settings "Shift Lock Button" (nil = shown)
end
do -- v257: runs just BEFORE Roblox's camera (v254 ran just after it). The camera reads Humanoid.CameraOffset in the
	-- character's own facing, so turning the character after the camera had already been placed made the shoulder
	-- offset lag one frame behind every turn (the view wobbled / jittered while you swiped). Now: face the camera's
	-- direction first, then the camera places itself from that facing, all in the same frame.
	local okB = pcall(function()
		RunService:BindToRenderStep("SOPShiftLock", Enum.RenderPriority.Camera.Value - 1, function() shiftStep() end)
	end)
	if not okB then RunService.RenderStepped:Connect(function() shiftStep() end) end
end
player.CharacterRemoving:Connect(function() releaseShift() end)
-- v258: no shift lock in the lobby. Coming back to the lobby with it on switches it OFF (normal camera offset +
-- AutoRotate restored); it stays off until the player taps it again in a round.
local function lobbyShiftOff()
	if not shiftAllowed() and shift.on then setShift(false) end
end
player:GetAttributeChangedSignal("InRound"):Connect(lobbyShiftOff)
lobbyShiftOff()
-- v266: hiding the Shift Lock button in Settings also turns shift lock OFF (so it can't get stuck on with no button)
player:GetAttributeChangedSignal("ShiftLockButton"):Connect(function()
	if player:GetAttribute("ShiftLockButton") == false and shift.on then setShift(false) end
	refreshLock()
end)

-- ===== refresh / visibility =====
function refreshAll()
	screen.Enabled = UIS.TouchEnabled
	hookSprint()
	bindContainers()
	refreshItem()
	refreshBless()
	refreshSprint()
	refreshLock()
end
for _, a in ipairs({ "CurrentKit", "InRound", "RoundFrozen" }) do
	player:GetAttributeChangedSignal(a):Connect(refreshAll)
end
for _, a in ipairs({ "SprintOn", "SprintStamina", "SprintWinded", "Sprinting" }) do
	player:GetAttributeChangedSignal(a):Connect(refreshSprint)
end
player.CharacterAdded:Connect(function()
	heldInput = nil
	task.defer(refreshAll)
end)
player.ChildAdded:Connect(function(c) if c:IsA("Backpack") then task.defer(refreshAll) end end)
UIS:GetPropertyChangedSignal("TouchEnabled"):Connect(function() refreshAll() layout() end)
screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
-- v266: Settings "Button Size" / "Hotbar Size" re-lay the cluster (the hotbar rescales first, so wait a frame for it)
player:GetAttributeChangedSignal("ButtonSize"):Connect(function() layout() end)
player:GetAttributeChangedSignal("HotbarSize"):Connect(function() task.delay(0.3, layout) end)
if DP and DP.Changed then DP.Changed:Connect(layout) end
local hookedHotbar = nil
local function hookHotbar(d)
	if hookedHotbar == d or not d:IsA("GuiObject") then return end
	hookedHotbar = d
	task.defer(layout)
	d:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	d:GetPropertyChangedSignal("AbsolutePosition"):Connect(layout)
end
do local bh = pg:FindFirstChild("BackpackHUD") local hb = bh and bh:FindFirstChild("Hotbar") if hb then hookHotbar(hb) end end
pg.DescendantAdded:Connect(function(d)
	if d.Name == "Hotbar" and d.Parent and d.Parent.Name == "BackpackHUD" then hookHotbar(d) end
	-- v254: the NEXT ITEM pill and the water / air meters are kept clear too
	if (d.Name == "NextItemTimer" or d.Name == "WaterMeter" or d.Name == "AirMeter") and d:IsA("GuiObject") then
		task.defer(layout)
		d:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
		d:GetPropertyChangedSignal("AbsolutePosition"):Connect(layout)
	end
	if d.Name == "JumpButton" then
		task.defer(layout)
		if d:IsA("GuiObject") then
			d:GetPropertyChangedSignal("AbsolutePosition"):Connect(layout)
			d:GetPropertyChangedSignal("Visible"):Connect(layout)
		end
	end
end)

-- per frame: only the cooldown wipe and the ready ping (cheap: early-outs when idle or hidden)
local wasCooling, nextPing = false, 0
RunService.RenderStepped:Connect(function()
	if not screen.Enabled or not bless.btn.Visible then
		-- v411: a cooldown that ran out while the button was hidden (died / round over) is cleared now, so the button never
		-- comes back next round still showing its old number (e.g. a "9") for a frame
		if wasCooling and os.clock() >= cooldownUntil then
			wasCooling = false
			setCooldown(0)
			cdText.Text = ""
			bless.glyph.ImageTransparency = 0
			bless.fallback.TextTransparency = 0
		end
		return
	end
	local now = os.clock()
	local remain = cooldownUntil - now
	if remain > 0 then
		wasCooling = true
		setCooldown(cooldownLabel and 1 or remain / cooldownDur) -- v407: a label keeps the wipe full
		cdText.Text = cooldownLabel or Core.cooldownText(remain)
		bless.glyph.ImageTransparency = 0.45
		bless.fallback.TextTransparency = 0.45
	elseif wasCooling then
		wasCooling = false
		setCooldown(0)
		cdText.Text = ""
		bless.glyph.ImageTransparency = 0
		bless.fallback.TextTransparency = 0
		nextPing = 0
	end
	if remain <= 0 and now >= nextPing then
		nextPing = now + 4
		ping.Size = UDim2.fromScale(1, 1)
		pingStroke.Transparency = 0.1
		TweenService:Create(ping, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(1.35, 1.35) }):Play()
		TweenService:Create(pingStroke, TweenInfo.new(0.6), { Transparency = 1 }):Play()
	end
end)

-- v253: re-check when the Quests drawer opens/closes (and once more after its 0.15 s slide)
local hookedQuests = nil
hookQuests = function()
	local qg = pg:FindFirstChild("QuestsGUI")
	if not qg or qg == hookedQuests then return end
	hookedQuests = qg
	qg:GetAttributeChangedSignal("QuestsOpen"):Connect(function()
		refreshAll()
		task.delay(0.25, refreshAll)
	end)
end
hookQuests()

-- slow safety net (tools can arrive in odd orders; _G.SOPSprint may load after us)
task.spawn(function()
	while screen.Parent do
		task.wait(0.5)
		if screen.Enabled then
			hookSprint()
			local tool = getTool(true)
			if (tool ~= nil and alive() and not underQuests(item.btn)) ~= item.btn.Visible or (tool and tool ~= shownTool) then refreshItem() end
			if sprintAPI() and not sprint.btn.Visible and not underQuests(sprint.btn) then refreshSprint() end
			refreshLock() -- v254: spectate / lobby / drawer changes
			hookQuests()
		end
	end
end)

-- public: other GUIs / tests can read the layout and the current icon
_G.SOPActionHUD = {
	layout = layout,
	lastLayout = function() return lastLayout end,
	icon = function() return item.icon end,
	refresh = refreshAll,
	shiftLock = function() return shift.on end, -- v254
	setShiftLock = setShift,
	toast = function(msg) showFail(msg) end, -- v295 (bug lab): KitAbilityUI's own fail text (Web Shooter "Aim at a surface!") on the BLESSING button
}

layout()
refreshAll()
task.delay(2, layout) -- Roblox builds TouchGui a moment after spawn
````

## s0499-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPAfterFlood.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `ab47e3049c7d6469108185e86153d89990da5af68feeb3b5c708905a648844c5`.

````lua
-- SOPAfterFlood (Tab, SOP Test v315, Oct 18 2026, overnight). CLIENT ONLY, LOOKS ONLY: a rainbow after the flood.
-- the owner asked for "good and innovative stuff". When a round ends and the flood drains back to the sea, a soft rainbow fades
-- in over the sea for ~25 s, then fades away. A calm, happy beat between the danger of the rise and the next round.
-- Built from 7 soft see-through Beams (no parts, no collision, nothing clickable) in workspace.SOPAfterFlood on this screen
-- only. No remotes, no sound, no gameplay. Off with Low Detail / Disable Visual Effects.
-- ROLLBACK: StarterPlayer.StarterPlayerScripts.SOPAfterFlood.Disabled = true.
-- v320 (Oct 18 2026): stands in front of the LOBBY view (where everyone is when it shows), not behind / under the lobby.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer

local CX, CZ = 200, 0
-- v320: the rainbow shows on "ResetToLobby", when everyone has just been put in the LOBBY (Workspace.LobbyHub: a see-through
-- platform at Y ~480 straight above the arena). v315 stood it 540 studs NE of the arena, 430 tall: from the lobby that was BEHIND
-- the spawn's view and BELOW the lobby floor (emulator: 0 of 111 arch points on the default lobby camera's screen). It now stands
-- in front of the lobby spawn's view, out over the open sea past the arena, a round arch whose top sits in the sky above the
-- leaderboards (~22 deg above the lobby eye line) and whose feet reach the sea at the edges of a normal screen.
local VIEW_DIST = 598    -- horizontal distance from the lobby spawn to the middle of the rainbow
local SPAN = 736         -- half the width of the outer (red) band at the sea = its height
local BAND = 14          -- width of one colour band (studs; about v315's look)
local DIST = 540         -- (v315 fallback placement, used only if the lobby spawn cannot be found)
local SHOW_S, FADE_IN, FADE_OUT = 26, 3, 5
local PEAK_ALPHA = 0.5   -- most solid it gets (Beam transparency); soft, never a solid stripe
local BANDS = {
	Color3.fromRGB(255, 92, 92), Color3.fromRGB(255, 168, 72), Color3.fromRGB(255, 232, 96), Color3.fromRGB(110, 226, 120),
	Color3.fromRGB(96, 186, 255), Color3.fromRGB(120, 120, 255), Color3.fromRGB(196, 120, 255),
}

local old = workspace:FindFirstChild("SOPAfterFlood")
if old then old:Destroy() end
local folder = Instance.new("Folder")
folder.Name = "SOPAfterFlood"
if not pcall(function() folder.Parent = workspace end) then folder.Parent = workspace.Terrain end
folder:SetAttribute("Shows", 0)

local function fxOff() return player:GetAttribute("LowDetailMode") == true or player:GetAttribute("DisableVisualEffects") == true end

-- one invisible anchor holds the attachments (Beams need attachments in the world)
local anchor = Instance.new("Part")
anchor.Name = "RainbowAnchor"
anchor.Anchored = true
anchor.CanCollide = false
anchor.CanTouch = false
anchor.CanQuery = false
anchor.CastShadow = false
anchor.Transparency = 1
anchor.Size = Vector3.new(1, 1, 1)
anchor.CFrame = CFrame.new(CX, 0, CZ)
anchor.Parent = folder

-- where the rainbow stands (v320): straight ahead of the lobby spawn's look, VIEW_DIST out over the sea. Fallback (no spawn
-- found): the v315 spot, 540 studs north-east of the arena.
local rcx, rcz, sideX, sideZ = CX + math.cos(math.rad(35)) * DIST, CZ + math.sin(math.rad(35)) * DIST, -math.sin(math.rad(35)), math.cos(math.rad(35))
local span = 430
local band = 12
do
	local hub = workspace:FindFirstChild("LobbyHub")
	local sp = hub and hub:FindFirstChild("LobbySpawn")
	if sp and sp:IsA("BasePart") then
		local lv = sp.CFrame.LookVector
		local fx, fz = lv.X, lv.Z
		local m = math.sqrt(fx * fx + fz * fz)
		if m > 0.1 then
			fx, fz = fx / m, fz / m
			rcx, rcz = sp.Position.X + fx * VIEW_DIST, sp.Position.Z + fz * VIEW_DIST
			sideX, sideZ = -fz, fx -- across the view
			span, band = SPAN, BAND
		end
	end
end
folder:SetAttribute("Placement", (span == SPAN) and "lobby view" or "v315 fallback")
local beams = {}
for i, col in ipairs(BANDS) do
	local r = span - (i - 1) * band -- red outermost
	local cx, cz = rcx, rcz
	local a0 = Instance.new("Attachment")
	a0.Name = "Foot0_" .. i
	-- the attachment's X axis (its "Axis") points UP: the beam curves up out of each foot
	a0.CFrame = CFrame.fromMatrix(Vector3.new(cx + sideX * r - CX, -2, cz + sideZ * r - CZ), Vector3.new(0, 1, 0), Vector3.new(sideX, 0, sideZ)) -- (anchor sits at CX,0,CZ, unrotated)
	a0.Parent = anchor
	local a1 = Instance.new("Attachment")
	a1.Name = "Foot1_" .. i
	a1.CFrame = CFrame.fromMatrix(Vector3.new(cx - sideX * r - CX, -2, cz - sideZ * r - CZ), Vector3.new(0, -1, 0), Vector3.new(sideX, 0, sideZ))
	a1.Parent = anchor
	local b = Instance.new("Beam")
	b.Name = "Band" .. i
	b.Attachment0 = a0
	b.Attachment1 = a1
	b.CurveSize0 = r * 1.33 -- a cubic curve this tall peaks at ~r: a round arch
	b.CurveSize1 = r * 1.33
	b.Width0 = band + 1
	b.Width1 = band + 1
	b.FaceCamera = true
	b.Segments = 40
	b.LightEmission = 0.35
	b.LightInfluence = 0
	b.Color = ColorSequence.new(col)
	b.Transparency = NumberSequence.new(1)
	b.Enabled = false
	b.Parent = anchor
	beams[i] = b
end

local function setAlpha(a) -- a: 0 = hidden .. 1 = full
	local t = 1 - (1 - PEAK_ALPHA) * math.clamp(a, 0, 1)
	-- the feet fade into the sea haze, the arch is clearest high up
	local seq = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, math.min(1, t + 0.25)), NumberSequenceKeypoint.new(0.5, t),
		NumberSequenceKeypoint.new(0.88, math.min(1, t + 0.25)), NumberSequenceKeypoint.new(1, 1),
	})
	for _, b in ipairs(beams) do b.Transparency = seq b.Enabled = a > 0.001 end
end
setAlpha(0)

local showAt, shows = nil, 0
local function show()
	if fxOff() then return end
	showAt = os.clock()
	shows += 1
	folder:SetAttribute("Shows", shows)
end
local function hide() showAt = nil setAlpha(0) end

task.spawn(function()
	local event = RS:WaitForChild("RoundUIEvent", 10)
	if not event then return end
	local floodThisRound = false
	event.OnClientEvent:Connect(function(action)
		if action == "WaterRising" or action == "SuddenDeath" then floodThisRound = true hide()
		elseif action == "RoundStart" then hide()
		elseif action == "ResetToLobby" then
			-- the flood drains: rainbow (only after a round that actually flooded, so it stays special)
			if floodThisRound then show() end
			floodThisRound = false
		end
	end)
end)

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 1 / 20 then return end
	acc = 0
	if not showAt then return end
	if fxOff() then hide() return end
	local t = os.clock() - showAt
	local a
	if t < FADE_IN then a = t / FADE_IN
	elseif t < SHOW_S - FADE_OUT then a = 1
	elseif t < SHOW_S then a = (SHOW_S - t) / FADE_OUT
	else hide() return end
	setAlpha(a)
end)
````

## s0500-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPAnalyticsClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `6a6b229e0ae9b59e41d64084e1c7fd90701f3e0193738a041fdf805816ce2613`.

````lua
-- SOPAnalyticsClient (Tab, Nov 8 2026): the one client piece of SOPAnalytics (ServerScriptService). How to Play is a client-only panel
-- (HowToPlayView turns PlayerGui.HowToPlayGUI on/off; nothing reaches the server), so this tells the server ONCE when it closes, for
-- the onboarding funnel. Read-only: it never changes any GUI. It also prints "[SOPAnalytics] ..." lines a tester asked for with
-- /sopadebug (OFF by default). ROLLBACK: delete this + ServerScriptService.SOPAnalytics.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer

local remote = RS:WaitForChild("SOPAnalyticsRemote", 60)
if not (remote and remote:IsA("RemoteEvent")) then return end

remote.OnClientEvent:Connect(function(kind, msg)
	if kind == "dbg" then print("[SOPAnalytics] " .. tostring(msg)) end
end)

task.spawn(function()
	local pg = player:WaitForChild("PlayerGui", 60)
	local gui = pg and pg:WaitForChild("HowToPlayGUI", 120)
	if not (gui and gui:IsA("ScreenGui")) then return end
	local wasOpen, sent = gui.Enabled, false
	gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		local now = gui.Enabled
		if wasOpen and not now and not sent and player:GetAttribute("InRound") ~= true then
			sent = true
			pcall(function() remote:FireServer("htp_closed") end)
		end
		wasOpen = now
	end)
end)
````

## s0501-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPArenaHorizonNov10b.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `7f827154faf940f5d072f44b246f52a41e8c6df46a172dc285c67d802387c68e`.

````lua
-- SOPArenaHorizonNov10b (Tab, Nov 10 2026, v2). the owner 9:28 PM Nov 10: "I can still see the end portions of the water esp in the
-- opening cutscene of the game". CLIENT ONLY, LOOKS ONLY.
-- The real (terrain) sea stops 640 studs from the arena centre (SOPSeaRing). From high cameras (the round-start swoop starts ~300 up,
-- the lobby is ~480 up) you could see where it stopped. This lays a flat sea from that edge out to 6,784 studs, far into the haze,
-- so there is no end of the water from any camera: a see-through glassy surface (the same recipe as the flood sheet WaterRiseSurface
-- and SOPFloodSkirt use) over an opaque deep-water floor 6 studs under it. Colours are read from Terrain.WaterColor.
-- During the sudden-death flood the surface rides up with SOPFloodSkirt (same height and look), so the flood reaches the horizon too.
-- 96 anchored parts in workspace.SOPArenaHorizonNov10b on this screen only (2 layers x 4 slabs x 12 tiles; ~1,150 triangles):
-- no collision / touch / query / shadow, no terrain, no remotes, nothing replicates. Moved only while the flood height changes.
-- Off unless ReplicatedStorage.ArenaLookNov10 AND ArenaLookNov10b are true. ROLLBACK: ArenaLookNov10b = false.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local sw = RS:WaitForChild("ArenaLookNov10", 15)
if not (sw and sw:IsA("BoolValue") and sw.Value) then return end
local sw2 = RS:WaitForChild("ArenaLookNov10b", 15)
if not (sw2 and sw2:IsA("BoolValue") and sw2.Value) then return end

-- LookFixNov10d (Tab, Nov 10 2026 11:30 PM; the owner 11:29 PM: "you see where it fucking gaps off"): this flat part sea did not
-- look like the terrain water next to it (flatter, a different blue), and it started only 640 studs out, so from a pillar you could
-- see the line where the real sea stopped and this one began. With ReplicatedStorage.LookFixNov10d = true the REAL terrain water
-- goes on to 2,048 studs from the centre (SOPLookFixNov10d), and at normal sea level this part sea only starts THERE (2,048 ->
-- 6,784), 1,900+ studs from any player, deep in the haze, so it only fills the very far horizon (no bare sky under the horizon).
-- The 640 -> 2,048 ring of it is hidden at sea level and only shows during the sudden-death flood, riding up with SOPFloodSkirt
-- in the flood's own look (so the risen water still reaches the horizon), exactly like before. false -> v1014 exactly.
local lfd = RS:FindFirstChild("LookFixNov10d")
local LOOKD = lfd ~= nil and lfd:IsA("BoolValue") and lfd.Value == true
local NEAR_FAR = 2048 -- LookFixNov10d: where the terrain sea ends now
local CX, CZ = 200, 0
local IN, OUT = 640, 640 + 2048 * 3 -- inner = the terrain sea's edge (SOPSeaRing); outer = deep in the haze
local TILE = 2048
local SURF_Y, DEEP_Y = -0.05, -6
local SURF_T, SURF_R = 0.3, 0.25
local SLABS = { -- x0, x1, z0, z1 (offsets from the centre): a pinwheel around the terrain sea
	{ -IN, OUT, IN, OUT },
	{ IN, OUT, -OUT, IN },
	{ -OUT, IN, -OUT, -IN },
	{ -OUT, -IN, -IN, OUT },
}
local old = workspace:FindFirstChild("SOPArenaHorizonNov10b")
if old then old:Destroy() end
local folder = Instance.new("Folder")
folder.Name = "SOPArenaHorizonNov10b"
local surf, deep, surfXZ = {}, {}, {}
local nearRing = {} -- [part] = true: LookFixNov10d inner ring (640 -> 2,048), shown only during the flood
local function mk(name, sx, sz, x, y, z)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Massless = true
	p.Locked = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = Vector3.new(sx, 0.2, sz)
	p.CFrame = CFrame.new(x, y, z)
	p.Parent = folder
	return p
end
local function slabsFor(I, O)
	return { { -I, O, I, O }, { I, O, -O, I }, { -O, I, -O, -I }, { -O, -I, -I, O } }
end
local SETS = { { SLABS, false } }
if LOOKD then SETS = { { slabsFor(IN, NEAR_FAR), true }, { slabsFor(NEAR_FAR, OUT), false } } end
for _, set in ipairs(SETS) do
local isNear = set[2]
for _, s in ipairs(set[1]) do
	local w, d = s[2] - s[1], s[4] - s[3]
	local nx, nz = math.ceil(w / TILE), math.ceil(d / TILE)
	local tw, td = w / nx, d / nz
	for i = 0, nx - 1 do
		for j = 0, nz - 1 do
			local x = CX + s[1] + tw * (i + 0.5)
			local z = CZ + s[3] + td * (j + 0.5)
			local a = mk("Surface", tw, td, x, SURF_Y, z)
			a.Material = Enum.Material.Glass
			a.Transparency = SURF_T
			a.Reflectance = SURF_R
			table.insert(surf, a)
			table.insert(surfXZ, Vector2.new(x, z))
			local b = mk("Deep", tw, td, x, DEEP_Y, z)
			b.Material = Enum.Material.SmoothPlastic
			b.Reflectance = 0
			table.insert(deep, b)
			if isNear then nearRing[a] = true nearRing[b] = true end
		end
	end
end
end
local function seaLook()
	local c = workspace.Terrain.WaterColor
	for _, p in ipairs(surf) do
		p.Material = Enum.Material.Glass
		p.Color = c:Lerp(Color3.new(1, 1, 1), 0.06) -- same tint the flood sheet uses
		p.Transparency = nearRing[p] and 1 or SURF_T -- LookFixNov10d: the inner ring hides at sea level (terrain sea there)
		p.Reflectance = LOOKD and 0.3 or SURF_R -- LookFixNov10d: the terrain sea's own reflectance (.3)
	end
	for _, p in ipairs(deep) do p.Color = c p.Transparency = nearRing[p] and 1 or 0 end
end
seaLook()
folder.Parent = workspace
workspace.Terrain:GetPropertyChangedSignal("WaterColor"):Connect(seaLook)

-- ride the flood: copy SOPFloodSkirt's height and look while it shows
local skirt, nextLook, curY, flooded = nil, 0, SURF_Y, false
local cfs = table.create(#surf)
local function moveTo(y)
	if y == curY then return end
	curY = y
	for i, v in ipairs(surfXZ) do cfs[i] = CFrame.new(v.X, y, v.Y) end
	pcall(function() workspace:BulkMoveTo(surf, cfs, Enum.BulkMoveMode.FireCFrameChanged) end)
end
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	if (not skirt or not skirt.Parent) and now >= nextLook then
		local f = workspace:FindFirstChild("SOPFloodSkirt")
		skirt = f and f:FindFirstChild("Skirt1")
		nextLook = now + 1
	end
	local on = skirt ~= nil and skirt.Parent ~= nil and skirt.Transparency < 1
	if on then
		if not flooded then
			flooded = true
			for _, p in ipairs(surf) do
				p.Material = skirt.Material
				p.Color = skirt.Color
				p.Transparency = skirt.Transparency
				p.Reflectance = skirt.Reflectance
			end
		end
		moveTo(skirt.Position.Y)
	elseif flooded then
		flooded = false
		seaLook()
		moveTo(SURF_Y)
	end
end)
````

## s0502-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPArenaLookNov10Client.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `25803b5e23c0fba823c5cf7f375a599a7f65afd2e872147d5e38ced0ed0e6cdf`.

````lua
-- SOPArenaLookNov10Client (Tab, Nov 10 2026). Client half of SOPArenaLookNov10 (see that server script for the why).
-- Sets the water look on each screen (the place file's Terrain water values are what a screen starts with).
--   ArenaLookNov10 + ArenaLookNov10b on (v2, the owner 9:28 PM "a nice colorful blue but not too turquoise"):
--       WaterColor 30,124,200, T .3, R .3, plus the sea-stack rock colours. The place file carries these same v2 values.
--   only ArenaLookNov10 on (v1011): 16,72,122, T .2, R .25.
--   ArenaLookNov10 off (v1006): the v1006 place-file values 10,126,150, T .27, R .4 are put back.
-- LOOKS ONLY: the rise, the kill plane and drowning are untouched; WaterRiseSurface and SOPFloodSkirt copy Terrain.WaterColor, so
-- the flood follows. Settings "Low Detail" still turns reflections off (this only sets reflectance if it is above 0).
local RS = game:GetService("ReplicatedStorage")
local Terrain = workspace:WaitForChild("Terrain")
local sw = RS:WaitForChild("ArenaLookNov10", 15)
local on1 = (sw and sw:IsA("BoolValue") and sw.Value) == true
local sw2 = on1 and RS:WaitForChild("ArenaLookNov10b", 5) or nil
local on2 = on1 and (sw2 and sw2:IsA("BoolValue") and sw2.Value) == true
local COLOR, TRANSP, REFL
if on2 then
	COLOR, TRANSP, REFL = Color3.fromRGB(30, 124, 200), 0.3, 0.06
elseif on1 then
	COLOR, TRANSP, REFL = Color3.fromRGB(16, 72, 122), 0.2, 0.06
else
	COLOR, TRANSP, REFL = Color3.fromRGB(10, 126, 150), 0.27, 0.06
end
pcall(function()
	Terrain.WaterColor = COLOR
	Terrain.WaterTransparency = TRANSP
	if Terrain.WaterReflectance > 0 then Terrain.WaterReflectance = REFL end
end)
if on2 then
	pcall(function()
		Terrain:SetMaterialColor(Enum.Material.Limestone, Color3.fromRGB(226, 204, 170))
		Terrain:SetMaterialColor(Enum.Material.Sandstone, Color3.fromRGB(206, 150, 108))
		Terrain:SetMaterialColor(Enum.Material.Rock, Color3.fromRGB(132, 120, 110))
	end)
end
if not on1 then return end
-- keep the colour if anything resets it later on this screen (colour only; reflectance belongs to Settings)
Terrain:GetPropertyChangedSignal("WaterColor"):Connect(function()
	if Terrain.WaterColor ~= COLOR then Terrain.WaterColor = COLOR end
end)
````

## s0503-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPAudioDirector.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `1f2f743bc9b456732baa0776dfa9a97ee173317222041f0108e84dfba95e637d`.

````lua
-- SOPAudioDirector (StarterPlayerScripts, LocalScript) - Tab, v287 whole-game sound pass, Oct 15 2026.
-- The sounds no other script owns, all client-side and through ReplicatedStorage.SOPAudio's mix:
--  * button hover (mouse only, soft, 50 ms throttle)      * Shop open / close (SOUND ONLY: the Shop itself is untouched)
--  * purchase finished = a purchase chime (sound only; no purchase logic is read or changed)
--  * wind at pillar height (louder the higher you are above the water and the faster you fall; in a round only)
--  * a splash-out when you climb out of the water         * a soft cloth whoosh on jump, a thud on a real landing
--  * a coin jingle when your Coins go up (0.4 s throttle)
-- Settings: UI Sounds off = no hover / shop / purchase sounds; Ambience Muted = no wind; sliders via SOPAudio's groups.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local MPS = game:GetService("MarketplaceService")

local player = Players.LocalPlayer
local m = RS:WaitForChild("SOPAudio", 20)
if not m then return end
local okA, A = pcall(require, m)
if not okA or type(A) ~= "table" then return end
local Director = { hovered = 0, shop = 0, coins = 0, wind = 0 }
_G.SOPAudioDirector = Director -- (test handle)

-- ===== hover (mouse only) =====
local lastHover = 0
local function hookButton(b)
	if not b:IsA("GuiButton") or b:GetAttribute("SOPHover") then return end
	b:SetAttribute("SOPHover", true)
	b.MouseEnter:Connect(function()
		if not UIS.MouseEnabled or UIS.TouchEnabled and not UIS.KeyboardEnabled then return end
		local t = os.clock()
		if t - lastHover < 0.05 then return end
		lastHover = t
		Director.hovered += 1
		A.play("Hover", { kind = "UI", vol = 0.12, var = 0.04 })
	end)
end
local pg = player:WaitForChild("PlayerGui")
task.spawn(function()
	for _, d in ipairs(pg:GetDescendants()) do hookButton(d) end
	pg.DescendantAdded:Connect(hookButton)
end)

-- ===== Shop open / close (sound only) =====
local function hookShop(sg)
	if not sg:IsA("ScreenGui") or sg.Name ~= "ShopGui" then return end
	local was, last = sg.Enabled, 0
	sg:GetPropertyChangedSignal("Enabled"):Connect(function()
		if sg.Enabled == was then return end
		was = sg.Enabled
		local t = os.clock()
		if t - last < 0.25 then return end
		last = t
		Director.shop += 1
		A.play(sg.Enabled and "PanelOpen" or "PanelClose", { kind = "UI", vol = 0.32, var = 0.03 })
	end)
end
for _, c in ipairs(pg:GetChildren()) do hookShop(c) end
pg.ChildAdded:Connect(hookShop)

-- ===== purchase finished (sound only) =====
local function bought() A.play("Purchase", { kind = "UI", vol = 0.45, var = 0 }) end
pcall(function() MPS.PromptProductPurchaseFinished:Connect(function(uid, _, ok) if ok and uid == player.UserId then bought() end end) end)
pcall(function() MPS.PromptGamePassPurchaseFinished:Connect(function(p, _, ok) if ok and p == player then bought() end end) end)
pcall(function() MPS.PromptPurchaseFinished:Connect(function(p, _, ok) if ok and p == player then bought() end end) end)

-- ===== coins =====
local lastCoin = 0
task.spawn(function()
	local ls = player:WaitForChild("leaderstats", 30)
	local coins = ls and ls:WaitForChild("Coins", 30)
	if not (coins and coins:IsA("ValueBase")) then return end
	local prev = tonumber(coins.Value) or 0
	coins.Changed:Connect(function()
		local v = tonumber(coins.Value) or 0
		if v > prev and os.clock() - lastCoin >= 0.4 then
			lastCoin = os.clock()
			Director.coins += 1
			A.play("CoinJingle", { kind = "UI", vol = 0.3, var = 0.05 })
		end
		prev = v
	end)
end)

-- ===== character: jump / land / splash-out =====
local function hookChar(char)
	local hum = char:WaitForChild("Humanoid", 10)
	local root = char:WaitForChild("HumanoidRootPart", 10)
	if not (hum and root) then return end
	local lastLand = 0
	hum.StateChanged:Connect(function(old, new)
		if new == Enum.HumanoidStateType.Jumping then
			A.play("ClothWhoosh", { kind = "SFX", vol = 0.2, var = 0.07, at = root })
		elseif new == Enum.HumanoidStateType.Landed then
			local fall = -root.AssemblyLinearVelocity.Y
			if fall > 25 and os.clock() - lastLand > 0.3 then
				lastLand = os.clock()
				A.play("FallThud1", { kind = "SFX", vol = math.clamp(0.15 + fall / 200, 0.15, 0.4), var = 0.07, at = root })
			end
		elseif old == Enum.HumanoidStateType.Swimming and new ~= Enum.HumanoidStateType.Dead then
			A.play("SplashOut", { kind = "SFX", vol = 0.35, var = 0.06, at = root })
		end
	end)
end
if player.Character then task.spawn(hookChar, player.Character) end
player.CharacterAdded:Connect(hookChar)

-- ===== wind at height (in a round) =====
local wind = nil
local WaterHeight = require(game:GetService("ReplicatedStorage"):WaitForChild("SOPPresentationWaterHeight"))
local function waterY()
	return WaterHeight.get()
end
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.1 then return end
	local step = acc
	acc = 0
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local target = 0
	if root and player:GetAttribute("InRound") == true and player:GetAttribute("AmbienceMuted") ~= true then
		local h = root.Position.Y - waterY()
		local fall = math.max(0, -root.AssemblyLinearVelocity.Y)
		target = math.clamp((h - 12) / 70, 0, 1) * 0.25 + math.clamp((fall - 30) / 70, 0, 1) * 0.35
	end
	if target > 0.01 and not wind then
		wind = A.play("WindLoop", { kind = "Ambience", vol = 0, var = 0, looped = true })
	end
	if wind then
		local v = wind.Volume + (target - wind.Volume) * math.clamp(step * 3, 0, 1)
		wind.Volume = v
		Director.wind = v
		if target <= 0.01 and v < 0.01 then wind:Destroy() wind = nil end
	end
end)
````

## s0504-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPAudioExtras.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `27418319318dc21073896b3dfaa372a18c9916418a301efcb073ed00d0fa8919`.

````lua
-- SOPAudioExtras (StarterPlayerScripts, LocalScript) - Tab, v288, Oct 15 2026. CLIENT presentation only.
-- The v287 sound pass leftovers, through ReplicatedStorage.SOPAudio's mix (SOP_SFX / SOP_UI follow the Settings sliders):
--  * TOASTS: every little pop-up toast (a GuiObject named "Toast": the Shop family's SopUI toast, ShopView's, the item
--    "used up" toast) gives a soft notification tone when it appears or its message changes. Nothing in those scripts is
--    edited; this only watches the toast frames. Purchase toasts stay quiet (the v287 purchase chime already plays).
--    UI Sounds off = no toast tone (SOPAudio's UI kind obeys it).
--  * FOOTSTEPS: Roblox's default plastic "Running" loop is muted on every player's character and replaced by real steps:
--    one stone (or wood, on wood floors) footstep per stride, stride length follows speed, random pick from 6 / 4 takes
--    with no immediate repeat, +-7 % pitch, 3D on the character (other players within 70 studs). No step in the air, in
--    water, swimming or climbing. Sounds go to SOP_SFX.
-- ROLLBACK: StarterPlayerScripts.SOPAudioExtras.Disabled = true (the default running sound returns on the next spawn).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local MPS = game:GetService("MarketplaceService")

local player = Players.LocalPlayer
local okA, A = pcall(function() return require(RS:WaitForChild("SOPAudio", 20)) end)
if not okA or type(A) ~= "table" then return end

local X = {}
-- all ids verified loadable live on SOP Test (w/v288/sndcheck288b.json): YuvoNet / Roblox licensed SFX library
X.NOTIFY = "rbxassetid://17208372272" -- "Roblox GUI - Notification Low" (Roblox), same id as SOPAudio.LIB.Notify
X.STONE = { 133325104274958, 93803555891980, 85682518019906, 80346333847986, 140594308250996, 82615619091463 } -- Stone Footstep 1-6
X.WOOD = { 121617932377026, 115817643566886, 83590661139010, 81644808425479 } -- Wood Footstep 2-5
X.STEP_PITCH = 0.07 -- +-7 %
X.STEP_VOL_SELF, X.STEP_VOL_OTHER = 0.32, 0.22
X.OTHER_RANGE = 70
X.WOOD_MATS = { [Enum.Material.Wood] = true, [Enum.Material.WoodPlanks] = true }
X.SOFT_MATS = { [Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true, [Enum.Material.Sand] = true,
	[Enum.Material.Snow] = true, [Enum.Material.Ground] = true, [Enum.Material.Mud] = true, [Enum.Material.Fabric] = true }
function X.stride(speed) return math.clamp(3.2 + speed * 0.17, 3.6, 9.5) end -- 16 studs/s -> 5.9 studs = ~2.7 steps/s

-- ===================== toasts =====================
local lastToast, lastBuy = 0, 0
local function bought() lastBuy = os.clock() end
pcall(function() MPS.PromptProductPurchaseFinished:Connect(function(uid, _, ok) if ok and uid == player.UserId then bought() end end) end)
pcall(function() MPS.PromptGamePassPurchaseFinished:Connect(function(p, _, ok) if ok and p == player then bought() end end) end)
pcall(function() MPS.PromptPurchaseFinished:Connect(function(p, _, ok) if ok and p == player then bought() end end) end)
local function toastText(t)
	for _, d in ipairs(t:GetDescendants()) do
		if d:IsA("TextLabel") and d.Text ~= "" then return d.Text end
	end
	return ""
end
-- Nov 10 (Tab, overnight SFX pass): a toast that says NO (a refused item / blessing press, "Not enough cash!", the Luck Orb
-- still recharging / already waiting / waking up) gets a soft low "nope" instead of the bright notify tone. Same throttle,
-- same UI Sounds switch. Every other toast is unchanged.
X.DENY_WORDS = { "^not enough", "recharging", "already waiting", "waking up", "cooling down", "hasn't started", "work in a round",
	"frozen in time", "already active", "backpack full" }
function X.isDeny(t, msg)
	if t:FindFirstAncestor("SOPDenyToast") then return true end
	local m = string.lower(msg or "")
	for _, w in ipairs(X.DENY_WORDS) do if string.find(m, w) then return true end end
	return false
end
_G.SOPAudioExtras = X -- (test handle, Nov 10)
local function toastVisible(t)
	if not t:IsDescendantOf(player) then return false end
	local node = t
	while node and node ~= player do
		if node:IsA("GuiObject") and not node.Visible then return false end
		if node:IsA("ScreenGui") and not node.Enabled then return false end
		node = node.Parent
	end
	return true
end
function X.toastTone(t)
	if not toastVisible(t) then return end
	if os.clock() - lastToast < 0.25 then return end
	local msg = toastText(t)
	if msg == "" then return end
	if os.clock() - lastBuy < 1.5 or string.sub(msg, 1, 9) == "Purchased" then return end
	lastToast = os.clock()
	if X.isDeny(t, msg) then
		X.lastTone = "deny"
		A.play("Beep", { kind = "UI", vol = 0.2, speed = 0.62, var = 0 })
		A.play("Click", { kind = "UI", vol = 0.22, speed = 0.72, var = 0 })
		return
	end
	X.lastTone = "notify"
	A.play(X.NOTIFY, { kind = "UI", vol = 0.3, var = 0.03, fade = { 0.9, 0.4 } })
end
local hooked = setmetatable({}, { __mode = "k" })
local function hookToast(t)
	if hooked[t] or not t:IsA("GuiObject") then return end
	hooked[t] = true
	t:GetPropertyChangedSignal("Visible"):Connect(function()
		if t.Visible then task.defer(X.toastTone, t) end
	end)
	local function hookLabel(d)
		if d:IsA("TextLabel") then
			d:GetPropertyChangedSignal("Text"):Connect(function()
				if t.Visible and t:IsDescendantOf(player) then task.defer(X.toastTone, t) end
			end)
		end
	end
	for _, d in ipairs(t:GetDescendants()) do hookLabel(d) end
	t.DescendantAdded:Connect(hookLabel)
end
local pg = player:WaitForChild("PlayerGui")
for _, d in ipairs(pg:GetDescendants()) do if d.Name == "Toast" then hookToast(d) end end
pg.DescendantAdded:Connect(function(d) if d.Name == "Toast" then hookToast(d) end end)

-- ===================== footsteps =====================
local rng = Random.new()
local function muteRunning(s)
	if not s:IsA("Sound") or s.Name ~= "Running" then return end
	s.Volume = 0
	s:GetPropertyChangedSignal("Volume"):Connect(function() if s.Volume ~= 0 then s.Volume = 0 end end)
end
local chars = {} -- [character] = { hum, root, acc, last, self }
local function hookChar(p, char)
	local hum = char:WaitForChild("Humanoid", 10)
	local root = char:WaitForChild("HumanoidRootPart", 10)
	if not (hum and root) or not char.Parent then return end
	for _, c in ipairs(root:GetChildren()) do muteRunning(c) end
	root.ChildAdded:Connect(muteRunning)
	chars[char] = { hum = hum, root = root, acc = 0, last = 0, self = (p == player) }
	char.AncestryChanged:Connect(function(_, parent) if not parent then chars[char] = nil end end)
end
local function hookPlayer(p)
	if p.Character then task.spawn(hookChar, p, p.Character) end
	p.CharacterAdded:Connect(function(c) hookChar(p, c) end)
end
for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
Players.PlayerAdded:Connect(hookPlayer)
-- v292 (bug lab): bots (Workspace.Bots, attribute IsBot) had no footsteps at all; they now get the same steps as other
-- players (same range limit, same volume). They have no "Running" sound of their own, so nothing else changes.
task.spawn(function()
	local bots = Workspace:WaitForChild("Bots", 30)
	if not bots then return end
	local function hookBot(m)
		if m:IsA("Model") and m:GetAttribute("IsBot") == true and not chars[m] then task.spawn(hookChar, nil, m) end
	end
	for _, m in ipairs(bots:GetChildren()) do hookBot(m) end
	bots.ChildAdded:Connect(hookBot)
end)

local GROUNDED = { [Enum.HumanoidStateType.Running] = true, [Enum.HumanoidStateType.RunningNoPhysics] = true }
local rayParams = nil
function X.floor(st, char)
	if not rayParams then
		rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Exclude
		rayParams.IgnoreWater = false
	end
	local root = st.root
	local down = st.hum.HipHeight + root.Size.Y / 2 + 1.6
	rayParams.FilterDescendantsInstances = { char }
	local hit = Workspace:Raycast(root.Position, Vector3.new(0, -down, 0), rayParams)
	return hit and hit.Material or nil
end
function X.step(st, char)
	local mat = X.floor(st, char)
	if not mat or mat == Enum.Material.Water or mat == Enum.Material.Air then return false end
	local set = X.WOOD_MATS[mat] and X.WOOD or X.STONE
	local i = rng:NextInteger(1, #set)
	if i == st.last then i = i % #set + 1 end
	st.last = i
	local soft = X.SOFT_MATS[mat] == true
	local vol = (st.self and X.STEP_VOL_SELF or X.STEP_VOL_OTHER) * (soft and 0.7 or 1)
	local s = A.play("rbxassetid://" .. set[i], { kind = "SFX", vol = vol, speed = soft and 0.88 or 1, var = X.STEP_PITCH, at = st.root, life = 2 })
	if s then s.RollOffMinDistance = 6 s.RollOffMaxDistance = 60 end
	return true
end
RunService.Heartbeat:Connect(function(dt)
	local cam = Workspace.CurrentCamera
	local camPos = cam and cam.CFrame.Position
	for char, st in pairs(chars) do
		local hum, root = st.hum, st.root
		if not (root.Parent and hum.Parent) or hum.Health <= 0 then st.acc = 0 continue end
		if not st.self and camPos and (root.Position - camPos).Magnitude > X.OTHER_RANGE then st.acc = 0 continue end
		local v = root.AssemblyLinearVelocity
		local speed = Vector3.new(v.X, 0, v.Z).Magnitude
		if speed < 1.5 or math.abs(v.Y) > 6 or not GROUNDED[hum:GetState()] or (st.self and hum.FloorMaterial == Enum.Material.Air) then
			st.acc = math.min(st.acc, X.stride(16) * 0.6) -- the first step after stopping / landing comes a little early
			continue
		end
		st.acc += speed * dt
		local stride = X.stride(speed)
		if st.acc >= stride then
			st.acc -= stride
			X.step(st, char)
		end
	end
end)

````

## s0505-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPAutoDaily.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `d2c46e075b96ea21db5b2c6146b3093a4eb59feea773233a45cdf8f28b3d9c4c`.

````lua
-- SOPAutoDaily (Tab, Nov 10 2026, v947): Settings "Auto-Claim Daily" (AutoClaimDaily, default OFF, saved in SOPSettings_v1).
-- the owner asked for it Nov 9 8:39 PM. When on, today's daily reward is claimed for you as soon as it is ready: right after you join
-- (once your save has loaded) and when the day rolls over (UTC midnight, the same clock the Daily panel counts down to).
-- HOW (no locked or reward script edited): it fires the SAME remote the Daily panel's CLAIM button fires
-- (ReplicatedStorage.ClaimDailyReward:FireServer(), no arguments), and only when the server's own replicated state says the reward
-- is claimable (DataLoaded = true and DailyRewardLastClaimDate is not today). The server (DailyRewardManager) still decides
-- everything: amounts, streak, cooldown, its in-flight lock and its rate limit are unchanged. The usual claim feedback runs off the
-- server's "Claimed" answer (sound, Daily panel, HUD badge, the claim confetti); this adds one small toast. Never claims mid-round.
-- Free Rolls, the Battle Pass and the Daily Spin wheel are not touched.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local player = Players.LocalPlayer

local claimEvent = RS:WaitForChild("ClaimDailyReward", 30)
if not (claimEvent and claimEvent:IsA("RemoteEvent")) then return end

local function on() return player:GetAttribute("AutoClaimDaily") == true end
local function today()
	local t = os.time()
	pcall(function() t = math.floor(workspace:GetServerTimeNow()) end)
	return os.date("!%Y-%m-%d", t)
end
local function claimable()
	if player:GetAttribute("DataLoaded") ~= true then return false end
	local last = player:GetAttribute("DailyRewardLastClaimDate")
	return last ~= today()
end

-- ===== small toast (white pill, navy FredokaOne, the HUD's own Daily "31" icon) =====
local hex = Color3.fromHex
local NAVY, SLATE, LINE, GOLD = hex("1E2A4A"), hex("5A6785"), hex("E3E8F0"), hex("F5B73B")
local gui, pill, pillScale, msgL, subL
local function new(c, props, parent)
	local o = Instance.new(c)
	for k, v in pairs(props or {}) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function build()
	if gui and gui.Parent then return end
	gui = new("ScreenGui", { Name = "SOPAutoDailyToast", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 310, Enabled = true }, player:WaitForChild("PlayerGui"))
	pill = new("Frame", { Name = "Toast", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -120), Size = UDim2.fromOffset(380, 76),
		BackgroundColor3 = Color3.new(1, 1, 1), Visible = false }, gui)
	new("UICorner", { CornerRadius = UDim.new(0, 38) }, pill)
	new("UIStroke", { Thickness = 2.5, Color = GOLD, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pill)
	pillScale = new("UIScale", { Scale = 1 }, pill)
	new("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(60, 60),
		Image = "rbxassetid://124958364850954", ScaleType = Enum.ScaleType.Fit }, pill)
	msgL = new("TextLabel", { Name = "Title", BackgroundTransparency = 1, Position = UDim2.fromOffset(82, 10), Size = UDim2.new(1, -100, 0, 30),
		Font = Enum.Font.FredokaOne, Text = "Daily reward claimed!", TextSize = 24, TextColor3 = NAVY, TextXAlignment = Enum.TextXAlignment.Left }, pill)
	subL = new("TextLabel", { Name = "Reward", BackgroundTransparency = 1, Position = UDim2.fromOffset(82, 40), Size = UDim2.new(1, -100, 0, 24),
		Font = Enum.Font.FredokaOne, Text = "", TextSize = 18, TextColor3 = SLATE, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, pill)
end
local showGen = 0
local function toast(label)
	build()
	showGen += 1
	local my = showGen
	local okDP, DP = pcall(require, RS:FindFirstChild("DeviceProfile"))
	local s = 1
	if okDP and DP and DP.HudScale then s = math.clamp(DP.HudScale, 0.6, 1.3) end
	pillScale.Scale = s
	local top = 58
	pcall(function() local r = GuiService.TopbarInset if r and r.Height > 0 then top = r.Max.Y end end)
	subL.Text = (type(label) == "string" and label ~= "") and ("+" .. label .. " (Auto-Claim is on)") or "Auto-Claim is on"
	pill.Visible = true
	local reduced = player:GetAttribute("ReducedMotion") == true
	local shown = UDim2.new(0.5, 0, 0, top + 10)
	if reduced then pill.Position = shown
	else
		pill.Position = UDim2.new(0.5, 0, 0, -120)
		TweenService:Create(pill, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = shown }):Play()
	end
	task.delay(3.4, function()
		if my ~= showGen then return end
		if reduced then pill.Visible = false return end
		local tw = TweenService:Create(pill, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.new(0.5, 0, 0, -120) })
		tw:Play()
		tw.Completed:Once(function() if my == showGen then pill.Visible = false end end)
	end)
end

-- ===== the auto-claim =====
local waitingAnswer = false -- a claim WE sent and the server has not answered yet
local lastFire = -math.huge
local tries, triesDay = 0, ""
local function try()
	if not on() or not claimable() then return end
	if player:GetAttribute("InRound") == true then return end -- after the round, in the lobby
	if os.clock() - lastFire < 20 then return end -- the server allows 4 claims a minute; this sends at most 3
	local d = today()
	if d ~= triesDay then triesDay, tries = d, 0 end
	if tries >= 4 then return end -- the server said no 4 times today (it stays quiet on a "no"): stop until tomorrow
	tries += 1
	lastFire = os.clock()
	waitingAnswer = true
	claimEvent:FireServer()
	task.delay(8, function() waitingAnswer = false end)
end
claimEvent.OnClientEvent:Connect(function(action, _dayIndex, label)
	if action ~= "Claimed" then return end
	if waitingAnswer then
		waitingAnswer = false
		toast(label)
	end
end)
for _, a in ipairs({ "AutoClaimDaily", "DataLoaded", "DailyRewardLastClaimDate", "InRound" }) do
	player:GetAttributeChangedSignal(a):Connect(function() task.delay(1.5, try) end)
end
task.spawn(function()
	while true do
		task.wait(5) -- also catches the UTC-midnight roll-over (the same moment the Daily panel's timer hits "Ready now!")
		pcall(try)
	end
end)
print("[SOPAutoDaily] ready")
````

## s0506-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPBalanceNov10Client.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `26208d6fb71e638910e0fcbac7f4ace37a50e581d282374304b039a7c973bb4a`.

````lua
-- SOPBalanceNov10Client (StarterPlayerScripts, LocalScript) - Tab, Nov 10 2026. The client half of the Nov 10 blessing balance:
-- writes the new numbers from ReplicatedStorage.BalanceNov10Config into THIS client's copy of the shared tables (KitAbilities for
-- the Blessings panel cooldown chip, InfinitySingularityConfig and SeraphFlightCore for their own client maths). Server truth is
-- SOPBalanceNov10Server. Switch ReplicatedStorage.BalanceNov10: false = the v999 numbers again, instantly. No visuals, no input.
local RS = game:GetService("ReplicatedStorage")
local cfgM = RS:WaitForChild("BalanceNov10Config", 30)
if not cfgM then return end
local Cfg = require(cfgM)
local NAMES = { KA = "KitAbilities", INF = "InfinitySingularityConfig", SER = "SeraphFlightCore" }
local roots = {}
local function root(t)
	if roots[t] then return roots[t] end
	local m = NAMES[t] and RS:WaitForChild(NAMES[t], 10)
	if not m then return nil end
	local ok, v = pcall(require, m)
	if ok and type(v) == "table" then roots[t] = v return v end
	return nil
end
local snap = {}
local function apply(on)
	for i, e in ipairs(Cfg.entries) do
		if Cfg.CLIENT[e.t] then
			local h = root(e.t)
			for j = 1, #e.path - 1 do h = h and h[e.path[j]] if type(h) ~= "table" then h = nil end end
			local k = e.path[#e.path]
			if h then
				if snap[i] == nil then snap[i] = { v = h[k] } end
				if on then h[k] = e.new else h[k] = snap[i].v end
			end
		end
	end
end
local switch = RS:WaitForChild(Cfg.SWITCH, 30)
if not (switch and switch:IsA("BoolValue")) then return end
apply(switch.Value)
switch:GetPropertyChangedSignal("Value"):Connect(function() apply(switch.Value) end)
````

## s0507-part-1

Path: `StarterPlayer/StarterPlayerScripts/SOPBlessingButtonIcon.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `84133f55e6040a65c8eea40a13e2a659f5e69255656d7c4498f0e2d3584ccbd9`.

````lua
-- SOPBlessingButtonIcon (Tab, Nov 9 2026, the owner 8:28 AM: "the ability icon gui in the gameplay rn is all just the old sereph icon ...
-- the ability icon for each blessing should be the icon for the blessing itself in blessings gui"). LOOK-ONLY, client only.
-- The in-round BLESSING button on phones/tablets (SOPActionHUD, locked) is drawn once with the generic SOPIcons act_blessing art,
-- so every blessing showed the same angel icon. This sets that button's picture (and KitAbilityUI's KitIcon fallback on PC) to the
-- player's own blessing icon: the SAME image ids as the Blessings menu tiles (StarterGui.BlessingsGUI.BlessingsView BL_ART).
-- Nothing else is touched: cooldown wipe + seconds, the LOCKED word (Keyboard Warrior), the ready ping, rarity ring, toasts and
-- presses all stay with the locked HUD. Seraph's gold halo (SeraphIconHalo) follows the picture by itself.
-- Re-applies when the blessing changes, the HUD is (re)built, you respawn, or a round starts; it only writes when the picture is wrong
-- (a GetPropertyChangedSignal("Image") guard, no per-frame loop). ROLLBACK: StarterPlayerScripts.SOPBlessingButtonIcon.Disabled = true.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
if not player then return end
local pg = player:WaitForChild("PlayerGui")

-- same ids as the Blessings menu (BlessingsView BL_ART); keep in sync when a blessing icon is swapped there
local ICON = {
	["Kangaroo"] = "rbxassetid://105227867047922",
	["Flash"] = "rbxassetid://97114264630066",
	["Tank"] = "rbxassetid://138243221736016",
	["Swimmer"] = "rbxassetid://97772569775814",
	["Hot Potato"] = "rbxassetid://88392394927831",
	["Sloth"] = "rbxassetid://87577031608451",
	["Phantom"] = "rbxassetid://91381023193869",
	["Web Shooter"] = "rbxassetid://71891550094851",
	["Builderman"] = "rbxassetid://80337170892137",
	["Keyboard Warrior"] = "rbxassetid://72461600563111",
	["Phoenix"] = "rbxassetid://79409599997087",
	["Judas"] = "rbxassetid://135712896651908",
	["Berserker"] = "rbxassetid://85770690157443",
	["Infinity"] = "rbxassetid://111298084331375",
	["Necromancer"] = "rbxassetid://93440338143132",
	["Seraph"] = "rbxassetid://73056765683371",
	["Chronos"] = "rbxassetid://115864487614744"
}
local FALLBACK = ""
pcall(function()
	local Icons = require(RS:WaitForChild("SOPIcons", 10))
	FALLBACK = Icons.get("act_blessing") or ""
end)

local function wanted(): string
	local kit = player:GetAttribute("CurrentKit")
	return (type(kit) == "string" and ICON[kit]) or FALLBACK
end

local targets = setmetatable({}, { __mode = "k" }) -- ImageLabel -> true

local function apply(lbl: ImageLabel)
	if not lbl.Parent then return end
	local w = wanted()
	if w ~= "" and lbl.Image ~= w then lbl.Image = w end
end

local function isTarget(d: Instance): boolean
	if not d:IsA("ImageLabel") then return false end
	local p = d.Parent
	if d.Name == "Glyph" then -- SOPActionHUD.BlessingButton.Disc.Glyph (phones / tablets)
		local b = p and p.Name == "Disc" and p.Parent
		return b ~= nil and b.Name == "BlessingButton" and b:FindFirstAncestor("SOPActionHUD") ~= nil
	elseif d.Name == "KitIcon" then -- KitAbilityUI.AbilityBtn.KitIcon (PC fallback under KitAbilitySkin's art)
		return p ~= nil and p.Name == "AbilityBtn" and p:FindFirstAncestor("KitAbilityUI") ~= nil
	end
	return false
end

local function hook(d: Instance)
	if targets[d] or not isTarget(d) then return end
	local lbl = d :: ImageLabel
	targets[lbl] = true
	lbl:GetPropertyChangedSignal("Image"):Connect(function() apply(lbl) end)
	apply(lbl)
end

local function applyAll()
	for lbl in pairs(targets) do pcall(apply, lbl) end
end

for _, d in ipairs(pg:GetDescendants()) do pcall(hook, d) end
pg.DescendantAdded:Connect(function(d)
	pcall(hook, d)
	-- the Glyph is built before its button gets its final name/parent: check again once the HUD is in place
	if d:IsA("ImageLabel") and (d.Name == "Glyph" or d.Name == "KitIcon") then task.defer(function() pcall(hook, d) end) end
end)
player:GetAttributeChangedSignal("CurrentKit"):Connect(applyAll)
player:GetAttributeChangedSignal("InRound"):Connect(function() task.defer(applyAll) end)
player.CharacterAdded:Connect(function() task.defer(applyAll) end)
````
