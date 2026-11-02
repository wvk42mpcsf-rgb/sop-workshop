-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: ServerScriptService.AbilityFX (Script). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- v335 (Tab worker 3fff780a, Oct 19 2026): Super Jump take-off / landing ring + dust now sit on the real ground under the jumper (raycast), not at
-- the Kangaroo's chest (real-client v334 s07). Visual only.
-- SOP v347 (Tab, Oct 20 2026): + the Tank's Belly Flop (take-off puff at the cast; at the impact a big rolling smoky gas cloud, a
-- sideways blast, a faint ground ring and a loud deep boom, fired by KitAbilityHandler).
-- AbilityFX (Tab, Oct 10 2026, SOP Test v57): LOOK-ONLY cast effects + sounds for every kit ability, seen and heard by everyone.
-- KitAbilityHandler fires script.Cast:Fire(player, kitName, def, prePos) when an ability SUCCEEDS; PassiveKits fires it with
-- kind "phoenix" on a revive. Nothing here touches damage, knockback, speed, cooldowns or hitboxes: every part is Anchored,
-- CanCollide/CanTouch/CanQuery off, and cleaned up by Debris. Only built-in particle textures, no uploads.
-- ROLLBACK: ServerScriptService.AbilityFX.Disabled = true (the handlers check for it and carry on without).
local task = (function() local ok, W = pcall(function() return require(game:GetService("ServerScriptService"):WaitForChild("SOPWorldClock", 10)) end) return ok and type(W) == "table" and W.task or task end)() -- v395: Chronos's freeze holds this script's timers (SOPWorldClock)
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
Debris = (rawget(_G, "SOPWorldClock") and _G.SOPWorldClock.debris(Debris)) or Debris -- v395
local Workspace = game:GetService("Workspace")

local cast = script:FindFirstChild("Cast") or Instance.new("BindableEvent")
cast.Name = "Cast"
cast.Parent = script

local folder = Workspace:FindFirstChild("AbilityFX") or Instance.new("Folder")
folder.Name = "AbilityFX"
folder.Parent = Workspace

local SFX = {
	Whoosh = "rbxassetid://9126229255", Hit = "rbxassetid://96359585058783", Rare = "rbxassetid://134464238316794",
	Success = "rbxassetid://83905358972606", Splash = "rbxassetid://126105529228330",
}
-- SOP v347 Belly Flop impact sounds: { id, volume, playback speed, fade-out after (s) } (Roblox sound library, public, already
-- in this game: Boom, Punch, Whoosh2, Thunder of SOPKitSoundDefs). Item hits play at 0.6-0.95; this is ~2x and pitched down.
local FLOP_SFX = { { 9117982785, 2.4, 0.6 }, { 9117969687, 1.6, 0.52 }, { 9126229490, 1.1, 0.68 }, { 9126082854, 1.0, 0.55, 1.1 } }
local TEX = {
	spark = "rbxasset://textures/particles/sparkles_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	fire = "rbxasset://textures/particles/fire_main.dds",
}
local rgb = Color3.fromRGB

local function tw(o, t, props, style, dir)
	local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	x:Play()
	return x
end
local function fxPart(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do p[k] = v end
	p.Parent = folder
	return p
end
local function sound(at, name, vol)
	local id = SFX[name]
	if not id or not at then return end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = vol or 0.6
	s.RollOffMaxDistance = 120
	s.Parent = at
	s:Play()
	Debris:AddItem(s, 4)
end
-- flat ring on the ground that grows and fades
local function ring(pos, color, from, to, t)
	local p = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, from, from), Color = color, Transparency = 0.25,
		CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)) })
	tw(p, t, { Size = Vector3.new(0.2, to, to), Transparency = 1 })
	Debris:AddItem(p, t + 0.1)
end
local function sphere(pos, color, from, to, t, material, startT)
	local p = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.new(from, from, from), Color = color, Transparency = startT or 0.55,
		CFrame = CFrame.new(pos), Material = material or Enum.Material.Neon })
	tw(p, t, { Size = Vector3.new(to, to, to), Transparency = 1 })
	Debris:AddItem(p, t + 0.1)
	return p
end
local function burst(pos, color, n, tex, speed, size, life)
	local p = fxPart({ Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(pos) })
	Debris:AddItem(p, (life or 0.6) + 0.5)
	local a = Instance.new("Attachment")
	a.Parent = p
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX[tex or "spark"]
	e.Color = ColorSequence.new(color)
	e.LightEmission = 0.6
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size or 1.2), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new((life or 0.6) * 0.7, life or 0.6)
	e.Speed = NumberRange.new((speed or 14) * 0.6, speed or 14)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = 0
	e.Enabled = false
	e.Parent = a
	e:Emit(n or 20)
end
local function trail(root, color, dur)
	if not root then return end
	local a0 = Instance.new("Attachment") a0.Name = "SopFxA0" a0.Position = Vector3.new(0, 1, 0) a0.Parent = root
	local a1 = Instance.new("Attachment") a1.Name = "SopFxA1" a1.Position = Vector3.new(0, -1, 0) a1.Parent = root
	local t = Instance.new("Trail")
	t.Name = "SopFxTrail"
	t.Attachment0 = a0
	t.Attachment1 = a1
	t.Color = ColorSequence.new(color)
	t.LightEmission = 0.7
	t.Lifetime = 0.3
	t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	t.FaceCamera = true
	t.Parent = root
	Debris:AddItem(t, dur) Debris:AddItem(a0, dur) Debris:AddItem(a1, dur)
end
local function highlight(model, color, dur, fillT)
	if not model then return end
	local h = Instance.new("Highlight")
	h.Name = "SopFxHighlight"
	h.FillColor = color
	h.OutlineColor = color
	h.FillTransparency = fillT or 0.75
	h.OutlineTransparency = 0.1
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = model
	h.Parent = model
	Debris:AddItem(h, dur)
	return h
end
local function zzz(model, root, dur)
	if not root then return end
	local bb = Instance.new("BillboardGui")
	bb.Name = "SopFxZzz"
	bb.Size = UDim2.fromScale(3, 3)
	bb.StudsOffset = Vector3.new(0, 3.2, 0)
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.Adornee = root
	-- v237 (Tab, lane A): our own sleep glyph (SOPIcons emo_zzz) instead of the Roblox emoji
	local l = Instance.new("ImageLabel")
	l.Name = "Glyph"
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.ScaleType = Enum.ScaleType.Fit
	local okI, Icons = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("SOPIcons", 2)) end)
	l.Image = (okI and Icons) and Icons.get("emo_zzz") or ""
	l.Parent = bb
	bb.Parent = model
	TweenService:Create(bb, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { StudsOffset = Vector3.new(0, 3.8, 0) }):Play()
	Debris:AddItem(bb, dur)
	return bb -- v324: the Sloth's Hibernate removes it the moment he wakes
end

local KIT_COL = {
	Flash = rgb(255, 220, 60), Berserker = rgb(235, 45, 45), Tank = rgb(170, 120, 70), ["Hot Potato"] = rgb(255, 120, 30),
	Infinity = rgb(160, 80, 255), Chronos = rgb(255, 225, 140), Phantom = rgb(150, 110, 255), Builderman = rgb(80, 170, 255),
	Judas = rgb(150, 20, 30), Sloth = rgb(120, 190, 255), Necromancer = rgb(90, 220, 110), Seraph = rgb(255, 250, 220),
	Kangaroo = rgb(255, 255, 255), Phoenix = rgb(255, 140, 40),
}

local function feet(root) return root.Position - Vector3.new(0, 2.9, 0) end
-- v335 (real Roblox app, v334 s07: the Kangaroo's super-jump landing ring floated at his chest - his morph stands taller than the
-- R6 2.9-stud guess above): the ground under him, found with a short ray straight down (his own body ignored); the old guess if no
-- ground is within 14 studs. Used by the jump effects only.
local function groundAt(char, root)
	local ok, hit = pcall(function()
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = { char, folder }
		return Workspace:Raycast(root.Position, Vector3.new(0, -14, 0), rp)
	end)
	if ok and hit then return hit.Position + Vector3.new(0, 0.15, 0) end
	return feet(root)
end

local function play(player, kitName, def, prePos)
	local char = player and player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local kind = def and def.kind
	local col = KIT_COL[kitName] or rgb(255, 255, 255)
	if kind == "jump" then
		local g0 = groundAt(char, root) -- v335: on the real ground (was the R6 guess)
		ring(g0, col, 5, 16, 0.35)
		burst(g0, rgb(230, 225, 210), 14, "smoke", 10, 1.6, 0.5)
		trail(root, col, 0.9)
		sound(root, "Whoosh", 0.6)
		-- SOP v334 (visual only): when the Kangaroo comes back down from the Super Jump, a dust puff + shock ring where he lands
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			task.spawn(function()
				local t0 = os.clock()
				task.wait(0.4)
				while os.clock() - t0 < 6 and char.Parent ~= nil and hum.Parent ~= nil and hum.Health > 0 do
					if hum.FloorMaterial ~= Enum.Material.Air then
						local r = char:FindFirstChild("HumanoidRootPart")
						if r then
							local g1 = groundAt(char, r) -- v335: on the ground he landed on (was at his chest)
							ring(g1, rgb(240, 232, 210), 4, 15, 0.4)
							burst(g1, rgb(225, 214, 188), 18, "smoke", 9, 1.8, 0.6)
						end
						break
					end
					task.wait(0.05)
				end
			end)
		end
	elseif kind == "speed" then
		local d = def.duration or 3
		trail(root, col, d)
		burst(root.Position, col, 16, "spark", 16, 1, 0.45)
		if kitName == "Berserker" then highlight(char, col, d, 0.7) end
		sound(root, "Whoosh", 0.65)
	elseif kind == "knock" then
		local r = (def.radius or 18) * 2
		ring(feet(root), col, 4, r, 0.3)
		burst(feet(root), col, 22, kitName == "Hot Potato" and "fire" or "smoke", 22, 1.8, 0.5)
		sound(root, "Hit", 0.75)
	elseif kind == "bellyflop" then
		-- SOP v347 Tank Belly Flop take-off (the server hops him at 0.18 s): a small dust puff where he pushes off
		-- (the crouch puff is immediate: SOPKitSoundFeel recognises a kit cast by an AbilityFX part near the caster at the cast)
		local g0 = groundAt(char, root)
		burst(g0, rgb(225, 214, 188), 8, "smoke", 5, 1.2, 0.4)
		task.delay(0.35, function() burst(g0, rgb(225, 214, 188), 12, "smoke", 8, 1.5, 0.45) end) -- v350: the big launch is at 0.35 s
		sound(root, "Whoosh", 0.5)
	elseif kind == "bellyflop_impact" then
		-- SOP v347 Tank Belly Flop impact (fired by KitAbilityHandler the moment his belly hits the ground; prePos = where he landed).
		-- the owner Oct 19: "a smoky kinda gassy land ... a loud impact". A thick rolling ring of soft grey-white smoke with a faint
		-- greenish-tan gas tint bursts out LOW along the ground (about the knock zone), grows, drifts up and hangs ~1.5 s; a quick
		-- sideways blast at the slam; a faint ground ring; a deep boom + thud + air whoosh (RollOffMaxDistance 80). ~76 particles,
		-- one anchored part, gone after 3 s.
		-- v349: the same cloud is also drawn on every client as billboard puffs by BellyFlopFeel (always visible, any graphics level);
		-- these particles stay as extra density, lit brighter so they never read as dark puffs.
		local at = prePos or root.Position
		local g = at - Vector3.new(0, 2.9, 0)
		local okR, hit = pcall(function()
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Exclude
			rp.FilterDescendantsInstances = { char, folder }
			return Workspace:Raycast(at, Vector3.new(0, -14, 0), rp)
		end)
		if okR and hit then g = hit.Position + Vector3.new(0, 0.15, 0) end
		local r = (def.radius or 10) * 2
		local look = root.CFrame.LookVector
		local yaw = math.atan2(-look.X, -look.Z)
		local gr = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 5, 5), Color = rgb(228, 228, 212), Transparency = 0.55,
			Material = Enum.Material.SmoothPlastic, CFrame = CFrame.new(g) * CFrame.Angles(0, 0, math.rad(90)) })
		tw(gr, 0.6, { Size = Vector3.new(0.15, r * 0.85, r * 0.85), Transparency = 1 })
		Debris:AddItem(gr, 0.7)
		local cloud = fxPart({ Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(g + Vector3.new(0, 0.9, 0)) * CFrame.Angles(0, yaw, 0) })
		cloud.Name = "BellyFlopCloud"
		Debris:AddItem(cloud, 3)
		local GAS = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(246, 244, 236)), ColorSequenceKeypoint.new(0.45, rgb(222, 224, 200)),
			ColorSequenceKeypoint.new(1, rgb(196, 202, 170)) })
		local function puff(cf, n, spd, drag, s0, s1, life, spread, alpha, up)
			local a = Instance.new("Attachment")
			a.CFrame = cf
			a.Parent = cloud
			local e = Instance.new("ParticleEmitter")
			e.Name = "BellyFlopSmoke"
			e.Texture = TEX.smoke
			e.Color = GAS
			e.LightEmission = 0.15
			e.LightInfluence = 0.2
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, s0), NumberSequenceKeypoint.new(0.35, s1 * 0.8), NumberSequenceKeypoint.new(1, s1) })
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, alpha), NumberSequenceKeypoint.new(0.55, alpha + 0.18), NumberSequenceKeypoint.new(1, 1) })
			e.Lifetime = NumberRange.new(life * 0.75, life)
			e.Speed = NumberRange.new(spd * 0.75, spd)
			e.Drag = drag
			e.Acceleration = Vector3.new(0, up or 1.4, 0)
			e.SpreadAngle = spread
			e.Rotation = NumberRange.new(0, 360)
			e.RotSpeed = NumberRange.new(-45, 45)
			e.EmissionDirection = Enum.NormalId.Front
			-- a short Rate pulse, not :Emit(): an Emit() on the server in the same frame the emitter is created never reaches the
			-- clients (the real client showed no smoke on v347); Enabled/Rate replicate as properties, so every client emits it itself
			e.Rate = n / 0.15
			e.Enabled = true
			e.Parent = a
			task.delay(0.15, function() if e.Parent then e.Enabled = false end end)
		end
		-- the rolling ring: 12 low outward jets (slight upward tilt) -> ~9 studs out at radius 10 (v352; was ~18), swelling 2.5 -> 7 studs, hanging ~1.6 s
		-- v352 (the owner: "the knock back radius is way too big ... kinda fitting the gas"): knock radius 18 -> 10, so the cloud rolls out
		-- with the radius (fr = radius / 18): the jets settle ~9 studs out and the soft edge sits on the hit edge (~10)
		local fr = (def.radius or 10) / 18
		for k = 0, 11 do
			puff(CFrame.Angles(0, k / 12 * math.pi * 2, 0) * CFrame.Angles(math.rad(6), 0, 0), 4, 32 * fr * 0.9, 2.3, 2.5, 9 * (0.5 + 0.5 * fr), 1.6, Vector2.new(14, 4), 0.12, 1.3)
		end
		-- the thick core under his belly: billows up slowly and lingers
		puff(CFrame.Angles(math.rad(90), 0, 0), 10, 7, 1.6, 4, 11 * (0.5 + 0.5 * fr), 1.7, Vector2.new(40, 40), 0.1, 1.8)
		-- the quick sideways blast at the slam (left and right of his body)
		puff(CFrame.Angles(0, math.rad(90), 0), 9, 46 * fr, 5, 2, 6 * (0.5 + 0.5 * fr), 0.7, Vector2.new(18, 6), 0.08, 0.6)
		puff(CFrame.Angles(0, math.rad(-90), 0), 9, 46 * fr, 5, 2, 6 * (0.5 + 0.5 * fr), 0.7, Vector2.new(18, 6), 0.08, 0.6)
		-- LOUD: deep boom + heavy thud + air whoosh + a short low rumble, all Roblox sound-library ids already in this game
		for _, c in ipairs(FLOP_SFX) do
			local snd = Instance.new("Sound")
			snd.Name = "BellyFlopBoom"
			snd.SoundId = "rbxassetid://" .. tostring(c[1])
			snd.Volume = c[2]
			snd.PlaybackSpeed = c[3]
			snd.RollOffMode = Enum.RollOffMode.InverseTapered
			snd.RollOffMinDistance = 14
			snd.RollOffMaxDistance = 80
			snd.Parent = cloud
			snd:Play()
			if c[4] then
				task.delay(c[4], function() if snd.Parent then tw(snd, 0.35, { Volume = 0 }) end end)
			end
		end
	elseif kind == "pull" then
		local r = (def.radius or 26) * 2
		sphere(root.Position, col, r, 2, 0.35, Enum.Material.Neon, 0.7)
		burst(root.Position, col, 24, "spark", 6, 1.4, 0.5)
		sound(root, "Whoosh", 0.7)
	elseif kind == "slow" then
		local r = (def.radius or 26) * 2
		local s = sphere(root.Position, col, 4, r, 0.4, Enum.Material.ForceField, 0.3)
		Debris:AddItem(s, 0.5)
		ring(feet(root), col, 4, r, 0.5)
		sound(root, "Rare", 0.6)
	elseif kind == "invis" then
		burst(root.Position, col, 26, "smoke", 8, 2.2, 0.7)
		sound(root, "Whoosh", 0.5)
	elseif kind == "shield" then
		highlight(char, col, def.duration or 4, 0.85)
		burst(root.Position, col, 18, "spark", 10, 1, 0.5)
		sound(root, "Rare", 0.55)
	elseif kind == "judas" then
		if prePos then burst(prePos, col, 22, "smoke", 8, 2, 0.6) end
		burst(root.Position, col, 22, "smoke", 8, 2, 0.6)
		sound(root, "Whoosh", 0.7)
	elseif kind == "sloth" then
		local d = def.duration or 6
		-- v325 (the owner's v324 playtest, Oct 18: "idk why the pillow is highlighted ... just make it a normal pillow, the character can be
		-- highlighted blue or sum ... but make it faint and not too obvious"): the sleep cue is now a FAINT blue tint + soft outline on
		-- the Sloth only (fill 0.86, outline 0.7, occluded, so never see-through); the floor pillow is moved OUT of the character for
		-- the nap (into Workspace.AbilityFX, still welded to his root) so the highlight doesn't reach it, and it puffs in when he has
		-- actually flopped down (~1.1 s, it used to pop in behind him while he was still standing and yawning). Zzz + tint go the moment
		-- Hibernate ends; the pillow fades out and goes back into the character. Looks only: immunity/anchoring are untouched.
		local bb = zzz(char, root, d)
		local h = highlight(char, rgb(150, 205, 255), d, 0.86)
		if h then h.OutlineColor = rgb(170, 215, 255) h.OutlineTransparency = 0.7 end
		local pil = char:FindFirstChild("SleepPillow") or (folder:FindFirstChild("SleepPillow_" .. player.UserId))
		if pil and not pil:IsA("BasePart") then pil = nil end
		local function sleeping() return player.Parent ~= nil and player:GetAttribute("SlothImmune") == true end
		local function home()
			if pil and pil.Parent ~= nil and char.Parent ~= nil and pil.Parent ~= char then
				pil.Transparency = 1
				pil.Name = "SleepPillow"
				pil.Parent = char
			end
		end
		if pil then
			pil.Transparency = 1
			pil.Name = "SleepPillow_" .. player.UserId
			pil.Parent = folder -- outside the character: the Highlight (adornee = the character) can't reach it
			local gone
			gone = char.AncestryChanged:Connect(function(_, parent)
				if parent == nil then gone:Disconnect() if pil.Parent == folder then pil:Destroy() end end
			end)
			task.delay(1.1, function()
				if pil.Parent and sleeping() then TweenService:Create(pil, TweenInfo.new(0.2), { Transparency = 0 }):Play() end
			end)
		end
		local function hidePillow(t)
			if pil and pil.Parent then
				TweenService:Create(pil, TweenInfo.new(t or 0.3), { Transparency = 1 }):Play()
				task.delay((t or 0.3) + 0.05, function() if not sleeping() then home() end end)
			end
		end
		local conn
		conn = player:GetAttributeChangedSignal("SlothImmune"):Connect(function()
			if sleeping() then return end
			conn:Disconnect()
			if bb then bb:Destroy() end
			if h then h:Destroy() end
			task.delay(0.35, function() if not sleeping() then hidePillow(0.3) end end)
		end)
		task.delay(d + 2, function()
			if conn.Connected then conn:Disconnect() end
			if not sleeping() then hidePillow(0.2) end
		end)
		sound(root, "Rare", 0.5)
	elseif kind == "raise" then
		local p = root.Position + root.CFrame.LookVector * 4
		burst(p, col, 26, "smoke", 7, 2.2, 0.8)
		ring(p - Vector3.new(0, 2.9, 0), col, 2, 10, 0.4)
		sound(root, "Rare", 0.55)
	elseif kind == "glide" then
		trail(root, col, def.duration or 4)
		burst(root.Position, col, 14, "spark", 6, 1, 0.8)
		sound(root, "Whoosh", 0.45)
	elseif kind == "grapple" then
		sound(root, "Whoosh", 0.4)
	elseif kind == "phoenix" then
		burst(root.Position, col, 40, "fire", 18, 2, 0.8)
		burst(root.Position, rgb(255, 60, 30), 20, "spark", 12, 1.2, 0.6)
		trail(root, col, 1.5)
		sound(root, "Success", 0.7)
	end
end

cast.Event:Connect(function(player, kitName, def, prePos)
	local ok, err = pcall(play, player, kitName, def, prePos)
	if not ok then warn("[AbilityFX] " .. tostring(err)) end
end)
