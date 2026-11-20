# v1275 source pack 08

Dated Nov 19, 2026 reference, exported Nov 20. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0131-part-1

Path: `ServerScriptService/AbilityFX.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `482ab4dbd4645470e09953333b2908ecddaf56a6ca6af20da434f174c5865f38`.

````lua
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
````

## s0132-part-1

Path: `ServerScriptService/AirWalk.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `09ec4b7f1ca595a3fb5bd846fd4ae6bbc633d34d7afa5295d1556f94756e7671`.

````lua
-- v(Nov 9 2026, Tab task b298affa; the owner 8:02 AM): Keyboard Warrior's ONLY blessing is now these key caps. The supply (AirMeter,
-- 4 s of key caps, unchanged) no longer trickles back: it refills ALL AT ONCE, and only once it has run fully out, 2 s after the
-- last cap was used (REFILL_DELAY). AirWalk:drop(player) is her button: it lets the caps fall away so she drops on purpose, and the
-- caps don't catch her again until she has landed. A new round starts with a full supply. Look of the caps is unchanged.
-- AirWalk — Keyboard Warrior's passive air-walk.
-- Auto-activates when falling (all devices). Builds a smooth field of keycaps the
-- player stands on: keys fade in/out by DISTANCE (no cell popping), the keys under
-- the player press DOWN with a smooth eased wave, every key faces the walk
-- direction, and the letters roll through the alphabet as you move. Black & white.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local AirWalk = {}

AirWalk.METER_MAX = 4
AirWalk.DRAIN_PER_SEC = 1
AirWalk.REFILL_DELAY = 2   -- seconds after the LAST cap is used before the whole supply refills (no trickle regen)
AirWalk.EMPTY = 0.1        -- at or under this the supply counts as used up (a start needs more than this)
AirWalk.FALL_TRIGGER = -2
AirWalk.KIT = "Keyboard Warrior"

-- ---- field tuning --------------------------------------------------------
AirWalk.CELL = 3.2          -- distance between keycap centers
AirWalk.CAP_SIZE = 3.0      -- keycap width
AirWalk.RADIUS = 3          -- cells kept around the player (7x7)
AirWalk.FADE_IN_DIST = 6.5  -- fully opaque within this many studs
AirWalk.FADE_OUT_DIST = 10.5-- fully transparent beyond this many studs
AirWalk.PRESS_DIST = 4.2    -- how far the "press wave" reaches
AirWalk.PRESS_DEPTH = 0.55  -- how far a key sinks when fully pressed
AirWalk.FADE_SPEED = 7      -- alpha easing speed
AirWalk.PRESS_SPEED = 9     -- press easing speed
AirWalk.ROT_SPEED = 8       -- how fast keys turn to face the walk direction
AirWalk.LETTER_SCROLL = 1.2 -- letters roll faster as you move
AirWalk.LETTER_MAX_RATE = 8 -- cap: max letters cycled per second (prevents blur/flicker)
AirWalk.BOB = 0.06          -- gentle idle up/down so the field feels alive
AirWalk.RIPPLE = 0.35       -- how much neighbors react to a pressed key (wave feel)
AirWalk.SQUASH = 0.08       -- pressed keys squash slightly (compress like real keycaps)

local active = {}
local emptyAt = {}  -- os.clock() when the supply was first seen used up (refill 2 s later)
local dropped = {}  -- she let the caps go on purpose: no new caps until she lands

-- v74 (Tab night shift): AirMeter is a player attribute, so every write goes to EVERY client. It was written every server
-- frame (60/s) while a Keyboard Warrior air-walks or refills. The meter now lives here and the attribute is written at most
-- ~12 times a second (and always at empty/full); the HUD bar already eases between values, so it looks the same.
local meterVal, meterSent = {}, {}
local function getMeter(player)
	local v = meterVal[player]
	if v == nil then v = player:GetAttribute("AirMeter") end
	return type(v) == "number" and v or 0
end
local function setMeter(player, v)
	meterVal[player] = v
	local now = os.clock()
	if v <= 0 or v >= AirWalk.METER_MAX or now - (meterSent[player] or 0) >= 0.08 then
		meterSent[player] = now
		if player:GetAttribute("AirMeter") ~= v then player:SetAttribute("AirMeter", v) end
	end
end

local ALPHABET = {}
for i = 1, 26 do ALPHABET[i] = string.char(64 + i) end

-- hoisted so we don't rebuild it for every key every frame
local NEIGHBORS = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}}

local function smoothstep(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function lerpAngle(a, b, t)
	local diff = (b - a + math.pi) % (2 * math.pi) - math.pi
	return a + diff * t
end

local function makeKeycap()
	local tmpl = ServerStorage:FindFirstChild("KeycapTemplate")
	local part
	if tmpl then
		part = tmpl:Clone()
		local s = AirWalk.CAP_SIZE
		part.Size = Vector3.new(s, s * (4/6), s)
	else
		part = Instance.new("Part")
		part.Size = Vector3.new(AirWalk.CAP_SIZE, AirWalk.CAP_SIZE * 0.66, AirWalk.CAP_SIZE)
		part.Color = Color3.fromRGB(245, 245, 250)
		part.Material = Enum.Material.SmoothPlastic
	end
	part.Name = "Keycap"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth

	-- one-time text UI, reused for the lifetime of the keycap
	local sg = Instance.new("SurfaceGui")
	sg.Name = "Cap"
	sg.Face = Enum.NormalId.Top
	sg.CanvasSize = Vector2.new(64, 64)
	sg.LightInfluence = 0
	sg.Parent = part

	local tl = Instance.new("TextLabel")
	tl.Name = "Letter"
	tl.Size = UDim2.fromScale(1, 1)
	tl.BackgroundTransparency = 1
	tl.Font = Enum.Font.GothamBold
	tl.Text = "A"
	tl.TextScaled = true
	tl.TextTransparency = 1
	tl.TextColor3 = Color3.fromRGB(20, 20, 24)
	tl.Parent = sg

	return part
end

-- Acquire a keycap for a cell. Reuses a pooled (hidden) keycap if available so we
-- never create/destroy parts while the player moves (that churn caused hitching).
local function spawnKey(a, cx, cz)
	local part = table.remove(a.pool) or makeKeycap()
	if part.Parent ~= a.model then part.Parent = a.model end
	part.Transparency = 1
	part.Size = a.capBaseSize -- reset size (a recycled cap may have been squashed)
	local tl = part:FindFirstChild("Letter", true)
	if tl then tl.TextTransparency = 1 end

	a.keys[cx .. "|" .. cz] = {
		part = part, label = tl, cx = cx, cz = cz,
		alpha = 0, at = 0, press = 0, yaw = a.lastYaw or 0, letter = nil,
	}
end

function AirWalk:isActive(player)
	return active[player] ~= nil
end

function AirWalk:start(player)
	if active[player] then return false end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum then return false end
	if getMeter(player) <= 0.1 then return false end
	if hrp.AssemblyLinearVelocity.Y < 0 then
		hrp.AssemblyLinearVelocity = Vector3.new(hrp.AssemblyLinearVelocity.X, 0, hrp.AssemblyLinearVelocity.Z)
	end

	local lockedY = hrp.Position.Y

	-- measure feet so caps sit AT the soles
	local lowest = hrp.Position.Y
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
			local b = d.Position.Y - d.Size.Y * 0.5
			if b < lowest then lowest = b end
		end
	end
	local feetOffset = math.clamp(hrp.Position.Y - lowest, 1.5, 4.5)
	local halfH = AirWalk.CAP_SIZE * (4/6) * 0.5
	local baseY = lockedY - feetOffset - halfH + 0.08

	local model = Instance.new("Model")
	model.Name = "AirKeycaps"
	model.Parent = workspace

	local bp = Instance.new("BodyPosition")
	bp.Position = Vector3.new(hrp.Position.X, lockedY, hrp.Position.Z)
	bp.MaxForce = Vector3.new(0, 200000, 0)
	bp.P = 20000
	bp.D = 1200
	bp.Parent = hrp

	local s = AirWalk.CAP_SIZE
	active[player] = {
		model = model, keys = {}, pool = {}, bodyPos = bp,
		y = lockedY, baseY = baseY, lastYaw = 0, scroll = 0,
		capBaseSize = Vector3.new(s, s * (4/6), s),
	}
	player:SetAttribute("AirWalking", true)
	return true
end

function AirWalk:stop(player)
	local a = active[player]
	if not a then return end
	if a.model then a.model:Destroy() end
	if a.bodyPos then a.bodyPos:Destroy() end
	active[player] = nil
	player:SetAttribute("AirWalking", false)
end

-- her button: the caps under her fall away (same caps, tumbling down and fading) and she drops; returns true if it did anything
function AirWalk:drop(player)
	local a = active[player]
	if not a then return false end
	local model = a.model
	a.model = nil
	AirWalk:stop(player)
	dropped[player] = true
	if model then
		for _, p in ipairs(model:GetChildren()) do
			if p:IsA("BasePart") and p.Transparency < 0.98 then
				TweenService:Create(p, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					CFrame = p.CFrame * CFrame.new(0, -7, 0) * CFrame.Angles(math.random() - 0.5, 0, math.random() - 0.5), Transparency = 1 }):Play()
				local tl = p:FindFirstChild("Letter", true)
				if tl then TweenService:Create(tl, TweenInfo.new(0.3), { TextTransparency = 1 }):Play() end
			end
		end
		Debris:AddItem(model, 0.5)
	end
	return true
end

local KitManager
pcall(function() KitManager = require(game.ServerScriptService:WaitForChild("KitManager", 5)) end)

RunService.Heartbeat:Connect(function(dt)
	local CELL = AirWalk.CELL
	local R = AirWalk.RADIUS
	local MAX_POOL = (2 * R + 1) * (2 * R + 1) -- constant; never keep more spare keys than the grid
	local now = os.clock()
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local inRound = player:GetAttribute("InRound") == true
		local kit = KitManager and KitManager:getKitName(player)
		-- Hold both the active supply and the refill deadline while this fighter is frozen.
		local held = char and (type(char:GetAttribute("ChronosStasis")) == "number"
			or (tonumber(char:GetAttribute("SOPTimeStopUntil")) or 0) > now)
		if held and inRound and hrp and hum and hum.Health > 0 then
			if emptyAt[player] then emptyAt[player] += dt end
			continue
		end

		if not active[player] and inRound and kit == AirWalk.KIT and hrp and hum and hum.Health > 0 then
			local vy = hrp.AssemblyLinearVelocity.Y
			if dropped[player] and hum.FloorMaterial ~= Enum.Material.Air then dropped[player] = nil end -- landed after a drop
			if vy < AirWalk.FALL_TRIGGER and getMeter(player) > AirWalk.EMPTY and not dropped[player] then
				AirWalk:start(player)
			end
		end

		if active[player] then
			local a = active[player]
			local m = getMeter(player) - AirWalk.DRAIN_PER_SEC * dt
			setMeter(player, math.max(0, m))

			local grounded = false
			if hrp and hum then
				grounded = (hrp.AssemblyLinearVelocity.Y > -0.5) and hum.FloorMaterial ~= Enum.Material.Air
			end
			if not hrp or not hum or hum.Health <= 0 or not inRound or m <= 0 or grounded then
				AirWalk:stop(player)
			else
				if a.bodyPos and a.bodyPos.Parent then
					a.bodyPos.Position = Vector3.new(hrp.Position.X, a.y, hrp.Position.Z)
				end

				local px, pz = hrp.Position.X, hrp.Position.Z
				local pcx = math.floor(px / CELL + 0.5)
				local pcz = math.floor(pz / CELL + 0.5)

				local hvel = Vector3.new(hrp.AssemblyLinearVelocity.X, 0, hrp.AssemblyLinearVelocity.Z)
				local speed = hvel.Magnitude
				if speed > 1.5 then
					a.lastYaw = math.atan2(-hvel.X, -hvel.Z)
				end
				local yaw = a.lastYaw or 0
				local rate = math.min(speed * AirWalk.LETTER_SCROLL, AirWalk.LETTER_MAX_RATE)
				a.scroll = a.scroll + rate * dt
				local scrollInt = math.floor(a.scroll)

				-- ensure every cell within RADIUS exists
				for dx = -R, R do
					for dz = -R, R do
						local k = (pcx + dx) .. "|" .. (pcz + dz)
						if not a.keys[k] then spawnKey(a, pcx + dx, pcz + dz) end
					end
				end

				local toRemove = {}
				-- First pass: compute each key's own targets (alpha + raw press).
				local rawPress = {}
				for k, key in pairs(a.keys) do
					local wx = key.cx * CELL
					local wz = key.cz * CELL
					local ddx, ddz = wx - px, wz - pz
					local dist = math.sqrt(ddx*ddx + ddz*ddz)

					-- smooth alpha by distance (soft circular edge -> no popping)
					local at = 1 - smoothstep((dist - AirWalk.FADE_IN_DIST) / (AirWalk.FADE_OUT_DIST - AirWalk.FADE_IN_DIST))
					-- smooth press bell by distance
					local pt = 1 - smoothstep(dist / AirWalk.PRESS_DIST)
					key.at = at
					key.alpha = key.alpha + (at - key.alpha) * math.min(1, dt * AirWalk.FADE_SPEED)
					rawPress[k] = pt
				end

				-- Second pass: blend each key's press with its 4 neighbors (ripple).
				for k, key in pairs(a.keys) do
					local pt = rawPress[k] or 0
					local nsum, ncount = 0, 0
					for _, off in ipairs(NEIGHBORS) do
						local nk = (key.cx + off[1]) .. "|" .. (key.cz + off[2])
						local np = rawPress[nk]
						if np then nsum = nsum + np; ncount = ncount + 1 end
					end
					local ripple = (ncount > 0) and (nsum / ncount) or 0
					local target = pt + ripple * AirWalk.RIPPLE
					key.press = key.press + (target - key.press) * math.min(1, dt * AirWalk.PRESS_SPEED)
				end

				-- Third pass: place, orient, label.
				for k, key in pairs(a.keys) do
					local wx = key.cx * CELL
					local wz = key.cz * CELL
					key.yaw = lerpAngle(key.yaw, yaw, math.min(1, dt * AirWalk.ROT_SPEED))

					if key.alpha < 0.02 and (key.at or 0) < 0.02 then
						table.insert(toRemove, k)
					else
						-- gentle idle bob so the field breathes even when standing still
						local bob = math.sin(now * 1.6 + (key.cx + key.cz) * 0.7) * AirWalk.BOB
						local y = a.baseY - key.press * AirWalk.PRESS_DEPTH + bob
						key.part.CFrame = CFrame.new(wx, y, wz) * CFrame.Angles(0, key.yaw, 0)
						-- compress the cap slightly while pressed (real-keycap squash)
						if key.squash == nil then key.squash = 1 end
						local targetSquash = 1 - key.press * AirWalk.SQUASH
						key.squash = key.squash + (targetSquash - key.squash) * math.min(1, dt * AirWalk.PRESS_SPEED)
						-- grow in as the key fades in (keys scale up into place, not pop at full size)
						local appear = 0.35 + 0.65 * key.alpha
						local scale = key.squash * appear
						local base = a.capBaseSize
						key.part.Size = Vector3.new(base.X * scale, base.Y * scale, base.Z * scale)
						key.part.Transparency = 1 - key.alpha
						key.label.TextTransparency = 1 - key.alpha

						local idx = ((key.cx * 7 + key.cz * 3 + scrollInt) % 26 + 26) % 26 + 1
						local letter = ALPHABET[idx]
						if key.letter ~= letter then
							key.letter = letter
							key.label.Text = letter
						end
					end
				end
				for _, k in ipairs(toRemove) do
					local key = a.keys[k]
					if key then
						key.part.Transparency = 1
						if key.label then key.label.TextTransparency = 1 end
						if #a.pool < MAX_POOL then
							table.insert(a.pool, key.part) -- reuse later
						else
							key.part:Destroy() -- pool full; drop surplus
						end
						a.keys[k] = nil
					end
				end
			end
		else
			-- v(Nov 9): no trickle regen. Caps left = they stay as they are. All used up = wait REFILL_DELAY, then all come back.
			local cur = player:GetAttribute("AirMeter")
			if type(cur) == "number" then
				cur = getMeter(player)
				if cur <= AirWalk.EMPTY then
					local t0 = emptyAt[player]
					if not t0 then
						emptyAt[player] = now
					elseif now - t0 >= AirWalk.REFILL_DELAY then
						emptyAt[player] = nil
						setMeter(player, AirWalk.METER_MAX)
					end
				else
					emptyAt[player] = nil
				end
			end
		end
	end
end)

local function initPlayer(player)
	if type(player:GetAttribute("AirMeter")) ~= "number" then
		player:SetAttribute("AirMeter", AirWalk.METER_MAX)
	end
	player.CharacterAdded:Connect(function() AirWalk:stop(player) dropped[player] = nil end)
	-- a new round starts with a full supply (it no longer trickles back between rounds)
	player:GetAttributeChangedSignal("InRound"):Connect(function()
		if player:GetAttribute("InRound") == true then
			AirWalk:stop(player)
			dropped[player] = nil
			emptyAt[player] = nil
			setMeter(player, AirWalk.METER_MAX)
		else
			dropped[player] = nil
		end
	end)
end
for _, p in ipairs(Players:GetPlayers()) do initPlayer(p) end
Players.PlayerAdded:Connect(initPlayer)
Players.PlayerRemoving:Connect(function(player) AirWalk:stop(player) meterVal[player] = nil meterSent[player] = nil emptyAt[player] = nil dropped[player] = nil end)

return AirWalk
````

## s0133-part-1

Path: `ServerScriptService/AnimsNov11Rigs.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `7f37ee89b690c380a930f4bbfded79a4ae71a157d7871dad30413fe394e4ddb3`.

````lua
-- AnimsNov11Rigs (ServerScriptService, Script) - Tab, Nov 11 2026, SOP Test. the owner 11:25 AM Nov 11: "Check out this video to
-- improve the animations in the game ... All the animations I mean everything".
-- Movement for the blessing characters: each one's OWN walk / run (and the item-holding walk / run) re-keyed with weight and
-- follow-through: the arms trail the legs a beat, the head settles a beat after the body, the body dips into each step and
-- tips into it (bob added where the old clip had none). Same pose, same cycle length and same stride as before, so each
-- character keeps its personality and its feet still match the ground at every speed. The 3-key jumps (Berserker,
-- Builderman, Flash, Judas, Keyboard Warrior) get a keyframed jump (crouch-spring, arms fling up). Idle and fall stay theirs.
-- HOW: the Animate script inside each rig already reads optional config objects (a StringValue named like the anim with an
-- Animation inside); this adds them to ServerStorage.KitRigs.<rig>.Animate at server start, before any morph clones a rig.
-- The Animate scripts themselves are not edited. Left alone: Chronos (locked), Phoenix (its bird form swaps its anim set at
-- runtime, which a config object would override), Kangaroo / Sloth / Swimmer / Tank (their own special movement clips).
-- SWITCH: ReplicatedStorage.AnimsNov11 (BoolValue, read at server start). false = nothing added = the previous animations.
-- VISUAL ONLY: no speed, jump power, timing or state is read or written.
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local flag = RS:FindFirstChild("AnimsNov11")
if not (flag and flag:IsA("BoolValue") and flag.Value) then return end
local SET = {
	["Berserker"] = { walk = "105443268822386", run = "130689396454039", walktool = "119309473093215", runtool = "140595176175340", jump = "132077075922380" },
	["Builderman"] = { walk = "122504876236646", run = "113810321487497", walktool = "73378421372475", runtool = "116059539639281", jump = "132077075922380" },
	["Flash"] = { walk = "110902236297584", run = "81969281791681", walktool = "94243215709272", runtool = "118875320184863", jump = "132077075922380" },
	["Hot Potato"] = { walk = "134238671110373", run = "88129687443615", walktool = "74381565095673", runtool = "85210850963327" },
	["Infinity"] = { walk = "133873852105208", run = "112594666492140", walktool = "133873852105208", runtool = "112594666492140" },
	["Judas"] = { walk = "106424229900704", run = "111435838056772", walktool = "136441833775066", runtool = "98705172161663", jump = "132077075922380" },
	["Keyboard Warrior"] = { walk = "72824919596948", run = "114207895874336", walktool = "106594403244664", runtool = "108300965786874", jump = "132077075922380" },
	["Necromancer"] = { walk = "110985059007716", run = "128733123287371", walktool = "127499329664309", runtool = "72575040386339" },
	["Seraph"] = { walk = "132984082609409", run = "125467931850998", walktool = "91511321069512", runtool = "138551398605945" },
	["Web Shooter"] = { walk = "88475533592422", run = "121715642615401", walktool = "73094239296215", runtool = "130154543739528" },
}
local rigs = SS:FindFirstChild("KitRigs")
if not rigs then return end
for rigName, set in pairs(SET) do
	local rig = rigs:FindFirstChild(rigName)
	local animate = rig and rig:FindFirstChild("Animate")
	if animate then
		for animName, id in pairs(set) do
			if not animate:FindFirstChild(animName) then
				local sv = Instance.new("StringValue")
				sv.Name = animName
				local a = Instance.new("Animation")
				a.Name = animName .. "Anim"
				a.AnimationId = "rbxassetid://" .. id
				a.Parent = sv
				sv.Parent = animate
			end
		end
	end
end
````

## s0134-part-1

Path: `ServerScriptService/AntiCheat.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `e68b08d9609d878dc8582932df26ac160873dcd529cef9c5cb79c8e9c8345eed`.

````lua
-- AntiCheat: central server-side validation and rate limiting.
-- All gameplay RemoteEvents/RemoteFunctions should validate through this module.

local Players = game:GetService("Players")

local AntiCheat = {}

-- ===== TUNABLE CONFIG =====
-- These are deliberately LENIENT so that normal players (and laggy ones) are
-- never punished. Auto-punishment never happens — the worst case is that an
-- abusive request is ignored for a moment.
AntiCheat.Config = {
	WINDOW = 10,             -- default sliding window (seconds)
	abuseMultiplier = 3,     -- must exceed limit by this much before brief suppression kicks in
	suppressTime = 2,        -- seconds a sustained abuser is briefly ignored (self-healing)
	violationDecay = 20,     -- seconds without a flag before a player's tally starts dropping
}

-- Rate limit storage: [userId][action] = {count = n, reset = timestamp, suppressUntil = t}
local rateStore = {}

local WINDOW = AntiCheat.Config.WINDOW

-- Basic cooldown/rate limiter.
-- Returns true if the action is allowed, false if it should be rejected.
function AntiCheat:rateLimit(player, action, maxUses, window)
	assert(typeof(player) == "Instance" and player:IsA("Player"), "rateLimit requires a Player")
	assert(typeof(action) == "string", "action must be a string")
	assert(typeof(maxUses) == "number", "maxUses must be a number")
	window = window or WINDOW

	local userId = player.UserId
	if not rateStore[userId] then rateStore[userId] = {} end
	local store = rateStore[userId]

	local now = os.clock()
	local entry = store[action]
	if not entry then
		entry = { count = 0, reset = now + window }
		store[action] = entry
	end

	-- If the player is in a short suppression window (only ever set for sustained
	-- abuse, see below), quietly ignore them until it passes.
	if entry.suppressUntil and now < entry.suppressUntil then
		return false
	end

	if now >= entry.reset then
		entry.count = 0
		entry.reset = now + window
	end

	entry.count += 1
	if entry.count > maxUses then
		-- Normal overflow (just a bit over the limit) -> simply reject this call.
		-- Only if they are hammering WAY past the limit do we briefly suppress them.
		if entry.count > maxUses * (AntiCheat.Config.abuseMultiplier or 3) then
			entry.suppressUntil = now + (AntiCheat.Config.suppressTime or 2)
		end
		return false
	end

	return true
end

-- Get character/root with validation.
function AntiCheat:getAliveCharacter(player)
	if not player or not player:IsA("Player") then return nil end
	local char = player.Character
	if not char then return nil end
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return nil end
	return char, root, hum
end

-- Check if player owns a specific tool in character or backpack.
function AntiCheat:ownsTool(player, toolName)
	local char = player.Character
	local backpack = player:FindFirstChild("Backpack")
	for _, container in ipairs({char, backpack}) do
		if container then
			for _, obj in ipairs(container:GetChildren()) do
				if obj:IsA("Tool") and (obj.Name == toolName or obj.ToolTip == toolName) then
					return true
				end
			end
		end
	end
	return false
end

-- Basic sanity: reject if player is not in a valid state.
function AntiCheat:isSane(player)
	if not player or not player:IsA("Player") then return false end
	if not player:GetAttribute("DataLoaded") then return false end
	return true
end

-- Return v if it is a finite number within [min, max], otherwise return nil.
-- Handy for validating any numeric value that arrives from a remote.
function AntiCheat:validNumber(v, min, max)
	if type(v) ~= "number" then return nil end
	if v ~= v or v == math.huge or v == -math.huge then return nil end -- NaN / inf
	if min and v < min then return nil end
	if max and v > max then return nil end
	return v
end

-- Lightweight per-player violation tally (for logging / future moderation).
-- Does NOT auto-punish; it just records so you can inspect suspicious players.
-- Tally decays over time so an innocent player who trips something once doesn't
-- carry a permanent mark.
local violations = {}
function AntiCheat:flag(player, reason)
	if not player or not player:IsA("Player") then return end
	local uid = player.UserId
	local now = os.clock()
	local rec = violations[uid]
	if not rec or (now - rec.time) > AntiCheat.Config.violationDecay then
		rec = { count = 0, time = now }
	end
	rec.count += 1
	rec.time = now
	violations[uid] = rec
	warn(string.format("[AntiCheat] %s flagged (%s) — recent total %d", player.Name, tostring(reason), rec.count))
end

-- Safely ignore a request. Handlers can `return AntiCheat:sink()` for clarity.
function AntiCheat:sink()
	return nil
end

-- Cleanup: without this the rate/violation tables grow forever (one entry per
-- player who ever joined). Keeps the server lean over long sessions.
Players.PlayerRemoving:Connect(function(player)
	rateStore[player.UserId] = nil
	violations[player.UserId] = nil
end)

-- Call this at the top of remote handlers:
-- if not AntiCheat:isSane(player) then return end
-- if not AntiCheat:rateLimit(player, "UseItem", 5, 1) then return end

return AntiCheat
````

## s0135-part-1

Path: `ServerScriptService/BPPreviewSetup.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `d1a4b84e4b0c51392bb776248821cf83036ad6b56abd6d2e302017a85499b89d`.

````lua
-- BPPreviewSetup (Tab, lane A, v233, Oct 14 2026): the battle pass shows the REAL Seraph morph in a ViewportFrame.
-- ServerStorage is invisible to clients, so on start this clones ServerStorage.KitRigs.Seraph into
-- ReplicatedStorage.BPPreview.Seraph as a display-only copy: no scripts, anchored, no name/health bar.
-- Nothing else reads BPPreview; deleting this script (and the folder) only makes the battle pass show the Seraph portrait.
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local ok, err = pcall(function()
	local rigs = SS:WaitForChild("KitRigs", 30)
	local src = rigs and rigs:WaitForChild("Seraph", 10)
	if not src then return end
	local folder = RS:FindFirstChild("BPPreview")
	if not folder then folder = Instance.new("Folder") folder.Name = "BPPreview" end
	local old = folder:FindFirstChild("Seraph")
	if old then old:Destroy() end
	local m = src:Clone()
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BaseScript") or d:IsA("ModuleScript") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
		end
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	end
	m.Name = "Seraph"
	m.Parent = folder
	folder.Parent = RS
end)
if not ok then warn("[BPPreviewSetup] " .. tostring(err)) end
````

## s0136-part-1

Path: `ServerScriptService/BadgeManager.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `c760d19adcb44aaae9ba2eb465e876dbe96d398becb84bd5a53c3619f977364f`.

````lua
-- BadgeManager: server-authoritative Roblox badge awards for milestones.
-- Only awards the badges configured below. Safe: pcall-guarded, idempotent,
-- and never awards a badge twice within a session.

local BadgeService = game:GetService("BadgeService")
local Players = game:GetService("Players")

local BadgeManager = {}

-- CONFIG: set real badge IDs here (create them on the Creator Dashboard).
-- 0 = disabled; the code will not attempt to award that badge.
BadgeManager.CONFIG = {
	-- Awarded the first time a player obtains a CELESTIAL rarity blessing.
	CelestialBlessing = 0,
}

-- Session cache: [userId] = { [badgeId] = true }. Cleared on leave.
local awardedCache = {}

local function getCache(player)
	local c = awardedCache[player.UserId]
	if not c then c = {}; awardedCache[player.UserId] = c end
	return c
end

-- Award a badge by CONFIG key. Returns true only if AwardBadge was called
-- and did not error. BadgeService treats an already-owned badge as success,
-- so this is safe to call repeatedly.
function BadgeManager:award(player, key)
	if not player or not player.Parent then return false end
	local badgeId = self.CONFIG[key]
	if not badgeId or badgeId <= 0 then return false end

	local cache = getCache(player)
	if cache[badgeId] then return false end
	cache[badgeId] = true -- mark BEFORE the async calls so a double-fire can't double-award

	-- Skip the network call if they already own it.
	local okOwns, owns = pcall(function()
		return BadgeService:UserHasBadgeAsync(player.UserId, badgeId)
	end)
	if okOwns and owns then return false end

	local ok = pcall(function()
		BadgeService:AwardBadge(player.UserId, badgeId)
	end)
	if not ok and not okOwns then cache[badgeId] = nil end -- v250: a failed web call can be tried again next time (was: never this session)
	if ok then
		print("[BadgeManager] awarded '" .. key .. "' to " .. player.Name)
	end
	return ok
end

Players.PlayerRemoving:Connect(function(player)
	awardedCache[player.UserId] = nil
end)

return BadgeManager
````

## s0137-part-1

Path: `ServerScriptService/BattlePassClaimServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `3ee5ade08523a9e1e8339921e82e1ab23674d8a30a3a91633f091f137183e098`.

````lua
-- BattlePassClaimServer (HARDENED; Season 1 backend, Tab lane C, Oct 14 2026)
-- Server-authoritative: validates track, tier, level (BattlePassData:levelFromXP), premium ownership and double-claim,
-- and looks the reward up from BattlePassData instead of trusting the client.
-- Remotes (ReplicatedStorage):
--   BattlePassClaim     (client -> server: track, tier)        existing, same arguments
--   BattlePassClaimAll  (client -> server: nothing)            NEW: claims every eligible tier in one go
--   BattlePassClaimed   (server -> client: list of results)    NEW: {track, tier, reward, dupe = {kit, cash} | nil} per claim
--   BattlePassPurchase  (client -> server)                     existing; prompts the gamepass only if the id > 0
-- Saving: claims are BP_<Free|Premium>Claimed_<tier> attributes, saved by DataManager's existing BP_* sweep (additive keys).
-- Rewards go through the game's own functions: ServerUtil:addCoins, ServerUtil:addAttribute("Rolls"),
-- PotionManager.AddPotion, InventoryManager:addKit. An owned blessing becomes BattlePassData.DupeCash cash.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local MarketplaceService = game:GetService("MarketplaceService")

local InventoryManager = require(SSS:WaitForChild("InventoryManager", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local ServerUtil = require(SSS:WaitForChild("ServerUtil", 5))
local BPData = require(RS:WaitForChild("BattlePassData", 10))

local function remote(name)
	local r = RS:FindFirstChild(name)
	if not r then
		r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = RS
	end
	return r
end
local claimRemote = remote("BattlePassClaim")
local claimAllRemote = remote("BattlePassClaimAll")
local claimedRemote = remote("BattlePassClaimed")
local purchaseRemote = remote("BattlePassPurchase")

-- One lock per player: a single claim and a claim-all can never run at the same time for the same player.
local busy = {}

local function playerLevel(player)
	return BPData:levelFromXP(player:GetAttribute("BattlePassXP") or 0)
end

-- what the claim will actually give (an owned blessing turns into cash)
local function resolve(player, r)
	if r.type == "kit" then
		local owned = false
		pcall(function() owned = InventoryManager:hasKit(player, r.kit) == true end)
		if owned then
			local cash = BPData.DupeCash[r.rarity or ""] or 1000
			return { type = "cash", amt = cash, name = string.format("%d Cash", cash) }, { kit = r.kit, cash = cash }
		end
	end
	return r, nil
end

local function grantReward(player, r)
	local t = r.type
	if t == "cash" then
		if ServerUtil:addCoins(player, r.amt) ~= true then error("no Coins stat yet") end
	elseif t == "rolls" then
		ServerUtil:addAttribute(player, "Rolls", r.amt, 0)
	elseif t == "potion" then
		local pm = SSS:FindFirstChild("PotionManager")
		local addFn = pm and pm:FindFirstChild("AddPotion")
		if not addFn then error("PotionManager.AddPotion missing") end
		addFn:Invoke(player, r.id, r.amount or 1)
	elseif t == "kit" then
		InventoryManager:addKit(player, r.kit)
	else
		error("unknown reward type " .. tostring(t))
	end
end

-- Checks + grant for ONE (track, tier). Caller holds busy[player]. Returns a result row or nil.
local function claimOne(player, track, tier)
	if track ~= "Free" and track ~= "Premium" then return nil end
	if type(tier) ~= "number" or tier ~= tier then return nil end
	tier = math.floor(tier)
	local reward = BPData:getReward(track, tier)
	if not reward then return nil end -- must be a real reward slot
	if track == "Premium" and player:GetAttribute("BattlePassPremium") ~= true then return nil end
	if playerLevel(player) < tier then return nil end
	local flag = BPData:flag(track, tier)
	if player:GetAttribute(flag) then return nil end -- already claimed
	player:SetAttribute(flag, true) -- set FIRST so nothing can grant it twice
	local give, dupe = resolve(player, reward)
	local ok, err = pcall(grantReward, player, give)
	if not ok then
		player:SetAttribute(flag, nil) -- nothing was given: let them try again
		warn("[BattlePass] grant failed for " .. player.Name .. " " .. flag .. ": " .. tostring(err))
		return nil
	end
	return { track = track, tier = tier, reward = give, dupe = dupe, featured = reward.featured == true }
end

local function saveSoon(player)
	local sn = SSS:FindFirstChild("DataSaveNow")
	if sn then sn:Fire(player) end
end

local function run(player, fn)
	if not player:GetAttribute("DataLoaded") then return end -- never claim on top of a profile that is not loaded
	local uid = player.UserId
	if busy[uid] then return end
	busy[uid] = true
	local ok, results = pcall(fn)
	busy[uid] = nil
	if ok and results and #results > 0 then
		pcall(function() claimedRemote:FireClient(player, results) end)
		saveSoon(player)
	end
	return ok and results or nil
end

claimRemote.OnServerEvent:Connect(function(player, track, tier)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "BattlePassClaim", 4, 1) then return end
	tier = tonumber(tier)
	if not tier then return end
	run(player, function()
		local r = claimOne(player, track, tier)
		return r and { r } or {}
	end)
end)

claimAllRemote.OnServerEvent:Connect(function(player)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "BattlePassClaimAll", 1, 2) then return end
	run(player, function()
		local out = {}
		for _, c in ipairs(BPData:claimable(function(k) return player:GetAttribute(k) end)) do
			local r = claimOne(player, c.track, c.tier)
			if r then table.insert(out, r) end
		end
		return out
	end)
end)

-- BUY BATTLE PASS: server decides how premium is granted (never the client)
purchaseRemote.OnServerEvent:Connect(function(player)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "BattlePassPurchase", 3, 2) then return end
	if player:GetAttribute("BattlePassPremium") == true then return end
	local gid = BPData.PremiumGamePassId
	if gid and gid > 0 then
		pcall(function()
			MarketplaceService:PromptGamePassPurchase(player, gid)
		end)
	end
end)

-- Grant premium when the game pass purchase completes
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, gamepassId, wasPurchased)
	if not wasPurchased then return end
	if BPData.PremiumGamePassId and BPData.PremiumGamePassId > 0 and gamepassId == BPData.PremiumGamePassId then
		player:SetAttribute("BattlePassPremium", true)
		saveSoon(player)
	end
end)

-- Also re-check ownership on join (in case the purchase signal was missed)
local function checkOwnership(player)
	task.spawn(function()
		local gid = BPData.PremiumGamePassId
		if not gid or gid <= 0 then return end
		-- v250 (review fix): wait for the save to load first. DataManager sets BattlePassPremium from the save when it loads, so a
		-- check that landed before a slow load (session lock, busy DataStore) was overwritten with the saved false.
		local t0 = os.clock()
		while player.Parent == Players and player:GetAttribute("DataLoaded") ~= true and os.clock() - t0 < 120 do task.wait(1) end
		task.wait(1)
		if player.Parent ~= Players then return end
		if player:GetAttribute("BattlePassPremium") == true then return end
		local ok, owns = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, gid)
		end)
		if ok and owns then player:SetAttribute("BattlePassPremium", true) end
	end)
end
Players.PlayerAdded:Connect(checkOwnership)
for _, p in ipairs(Players:GetPlayers()) do checkOwnership(p) end
Players.PlayerRemoving:Connect(function(p) busy[p.UserId] = nil end)
````

## s0138-part-1

Path: `ServerScriptService/BattlePassXP.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `679b021ec599d0e419d8b7c347dbb9293c68ed4d5c030c0ed6673e1664dd9a3a`.

````lua
-- BattlePassXP (ServerScriptService Script) - Tab, lane C, Oct 14 2026. Battle pass XP for PLAYING (BATTLE-PASS-SPEC S3).
-- Server only; nothing the client says is read. Listens, never changes the round:
--   round played  +60  when you leave a round (eliminated or round over) after >= 30 s in it AND you moved >= 25 studs or
--                      knocked someone off. AFK (attribute AFKMode) = 0.
--   survival      +1 per 5 s alive in the round after GO! (RoundFrozen false), max 60 per round
--   knock-off     +30 per credited knock-off (PlayerEliminated knocker = you; bots count as victims), max 5 per round
--   first win     +250 on your first win of the UTC day (attribute BP_FirstWinDay, saved by DataManager's BP_* sweep)
--   (the normal +250 per win stays in RoundSystem; daily quests and the XP Potion stay where they are)
-- At the end of each round the player's tally is published as attribute BattlePassRoundXP (not saved) for the "+145 XP" pop.
-- XP goes through ServerUtil:addAttribute(player, "BattlePassXP", n, 0), exactly like RoundSystem's win XP.
-- RoundSystem / WaterDeath / KillPlane are not touched.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")

local ServerUtil = require(SSS:WaitForChild("ServerUtil", 10))
local BPData = require(RS:WaitForChild("BattlePassData", 10))
local X = BPData.XP

local live = {} -- [player] = { t0, goAt, frozenSince, frozenTotal, dist, lastPos, knocks, knockXP }
-- v236 (Tab, lane A, reviewer fix): knock-off XP is counted per ROUND, not per "still in the round": this tally is reset only
-- when your next round starts, so knocks credited after you fell (last-hitter credit) still count toward the 5-per-round cap.
local roundKnocks = {} -- [player] = credited knock-offs since your last round started

local function addXP(player, n)
	if n <= 0 or player.Parent ~= Players then return end
	if not player:GetAttribute("DataLoaded") then return end -- never grant on top of a profile that is not loaded
	ServerUtil:addAttribute(player, "BattlePassXP", n, 0)
end

local function root(player)
	local ch = player.Character
	return ch and ch:FindFirstChild("HumanoidRootPart")
end

local function startRound(player)
	local now = os.clock()
	roundKnocks[player] = 0
	local r = root(player)
	live[player] = {
		t0 = now, frozen = player:GetAttribute("RoundFrozen") == true, frozenSince = now, frozenTotal = 0,
		dist = 0, lastPos = r and r.Position or nil, knocks = 0, knockXP = 0, xp = 0,
	}
end

local function finishRound(player)
	local s = live[player]
	live[player] = nil
	if not s then return end
	local now = os.clock()
	if s.frozen then s.frozenTotal += now - s.frozenSince end
	local total = s.xp
	if player:GetAttribute("AFKMode") ~= true then
		local inRound = now - s.t0
		local played = inRound - s.frozenTotal
		if inRound >= X.MinRoundSeconds and (s.dist >= X.MinMoveStuds or s.knocks > 0) then
			addXP(player, X.RoundPlayed)
			total += X.RoundPlayed
		end
		local surv = math.min(X.SurvivalCap, math.floor(math.max(0, played) / X.SurvivalEvery))
		if s.dist < X.MinMoveStuds and s.knocks == 0 then surv = 0 end -- standing still the whole round earns nothing
		addXP(player, surv)
		total += surv
	end
	player:SetAttribute("BattlePassRoundXP", total)
end

local function hook(player)
	player:GetAttributeChangedSignal("InRound"):Connect(function()
		if player:GetAttribute("InRound") == true then
			if not live[player] then startRound(player) end
		else
			finishRound(player)
		end
	end)
	player:GetAttributeChangedSignal("RoundFrozen"):Connect(function()
		local s = live[player]
		if not s then return end
		local f = player:GetAttribute("RoundFrozen") == true
		if f == s.frozen then return end
		local now = os.clock()
		if s.frozen then s.frozenTotal += now - s.frozenSince else s.frozenSince = now end
		s.frozen = f
		local r = root(player)
		s.lastPos = r and r.Position or s.lastPos -- placement teleports don't count as movement
	end)
	if player:GetAttribute("InRound") == true then startRound(player) end
end
Players.PlayerAdded:Connect(hook)
for _, p in ipairs(Players:GetPlayers()) do hook(p) end
Players.PlayerRemoving:Connect(function(p) live[p] = nil roundKnocks[p] = nil end) -- leaving mid-round earns nothing for that round

-- movement sampler (cheap: once a second, only players in a round)
task.spawn(function()
	while true do
		task.wait(1)
		for player, s in pairs(live) do
			if not s.frozen then
				local r = root(player)
				if r then
					local p = r.Position
					if s.lastPos then
						local d = (p - s.lastPos).Magnitude
						if d < 60 then s.dist += d end -- a teleport/respawn jump is not "moving"
					end
					s.lastPos = p
				end
			end
		end
	end
end)

-- knock-offs: the same bindable that pays KO coins / Eliminations / quest steps (credited to the v229 last hitter)
task.spawn(function()
	local ev = SSS:WaitForChild("PlayerEliminated", 30)
	if not ev then warn("[BattlePassXP] no PlayerEliminated bindable; knock-off XP off") return end
	ev.Event:Connect(function(victim, knocker)
		if typeof(knocker) ~= "Instance" or not knocker:IsA("Player") or knocker == victim then return end
		local s = live[knocker]
		if s then s.knocks += 1 end
		-- v236: the cap reads the per-round tally, so it also holds for a knocker who already fell (pushed someone, then fell)
		local n = (roundKnocks[knocker] or 0) + 1
		roundKnocks[knocker] = n
		if n > X.KnockOffCapPerRound then return end
		if s then s.xp += X.KnockOff end
		addXP(knocker, X.KnockOff)
	end)
end)

-- first win of the UTC day
task.spawn(function()
	local ev = SSS:WaitForChild("RoundWon", 30)
	if not ev then warn("[BattlePassXP] no RoundWon bindable; first-win XP off") return end
	ev.Event:Connect(function(plr)
		if typeof(plr) ~= "Instance" or not plr:IsA("Player") then return end
		local day = math.floor(os.time() / 86400)
		if plr:GetAttribute("BP_FirstWinDay") == day then return end
		if not plr:GetAttribute("DataLoaded") then return end
		plr:SetAttribute("BP_FirstWinDay", day)
		addXP(plr, X.FirstWinOfDay)
		local s = live[plr]
		if s then s.xp += X.FirstWinOfDay end
	end)
end)
````

## s0139-part-1

Path: `ServerScriptService/BerserkerRageServer.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `7cbaf12352c4cc054d190b5ff96f49801a3d77582a561228d852baa6bb1d600a`.

````lua
-- BerserkerRageServer (Tab, SOP Test): BERSERKER's blessing "Rage".
-- v527 REWORK (the owner's spec, Oct 27 2026 10:38 PM: "he should be 2x faster, jump 2x higher and 2x less knockback ... 30 second
-- cooldown with his ability lasting 10 seconds and his cooldown should go down while his ability is in use"):
--   Press the blessing (Q / BLESSING button): a short furious ROAR (0.35 s, feet planted, crimson shockwave ring - look only, it
--   knocks nobody), then he RAGES for 10 s:
--     * WalkSpeed x2 (CombatUtil.setMod mult 2 - the one speed system, nothing sticks)
--     * jump HEIGHT x2 (setMod jumpMult 2: JumpHeight x2 / JumpPower x sqrt2)
--     * knockback taken x0.5 (character attribute BerserkerRage = end time; CombatUtil.knockbackScale halves every push that goes
--       through it: ItemHandler.push, blessings, Belly Flops; stacks with Tank weight)
--     * angry aura: crimson rim highlight, flames licking up his body, burning fists, steam puffing off his head, ember trail at
--       his feet, a pulsing red glow; a last puff of smoke when it ends.
--   The 30 s cooldown starts AT THE PRESS and counts down on the button while he rages (the button shows 30, 29, ... from the
--   press; no "RAGE" label any more), so it is ready 20 s after the rage ends.
--   The old v515 version (roar knock + leap + slam + 4 s charge) is kept in ServerStorage.SOPv527_Removed.BerserkerRageServer_v526.
-- Hooks: listens on ReplicatedStorage.UseKitAbility beside KitAbilityHandler (kind "rage" is not in that handler's table, so the
-- handler does nothing for it); cooldown messages go back on that remote (KitAbilityUI / SOPActionHUD untouched).
-- Numbers: ReplicatedStorage.KitAbilities.Berserker (cooldown 30, duration 10, speedMult 3, jumpMult 3, knockTaken 0.5).
-- Nov 9 2026 (the owner 7:59 AM: "Berserker needs to be 3x faster and jump 3x higher, not 2x"): speedMult/jumpMult 2 -> 3.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local KIT = "Berserker"
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local CombatUtil = require(SSS:WaitForChild("CombatUtil", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KitAbilities = require(RS:WaitForChild("KitAbilities", 10))
local KnockTag = nil
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)

local DEF = KitAbilities[KIT] or {}
local CFG = {
	COOLDOWN = DEF.cooldown or 30, DURATION = DEF.duration or 10,
	SPEED_MULT = DEF.speedMult or 3, JUMP = DEF.jumpMult or 3, KNOCK_TAKEN = DEF.knockTaken or 0.5,
	CAST = 0.35, CAST_SLOW = 0.3, ROAR_R = DEF.radius or 11,
	STEAM_EVERY = 0.55,
}
CombatUtil.BERSERKER_KNOCKBACK = CFG.KNOCK_TAKEN -- read by CombatUtil.knockbackScale while his BerserkerRage attribute is live
local ANIM = { roar = "rbxassetid://95359115344430" } -- v529: the oct28 Berserker avatar's RAGE signature (was 118341344167508) -- the Berserker avatar's rage-roar signature, from 0.5 s so the roar lands with the ring
local N11A = (function() local f = game:GetService("ReplicatedStorage"):FindFirstChild("AnimsNov11") return f ~= nil and f:IsA("BoolValue") and f.Value == true end)() -- Nov 11 (Tab, the owner "improve the animations ... everything"): the Blender-keyed blessing animation behind RS.AnimsNov11 (read at server start); false = the old clip, speed and start point exactly
if N11A then ANIM.roar = "rbxassetid://131591322947886" end -- plays whole from 0
local SND = { boom = "rbxassetid://9117982785", fire = "rbxassetid://9114446852", whoosh = "rbxassetid://9126229490" }
local EMBER = Color3.fromRGB(255, 122, 26)
local CRIMSON = Color3.fromRGB(200, 30, 50)
local BLOOD = Color3.fromRGB(140, 10, 20)

local abilityRemote = RS:WaitForChild("UseKitAbility", 30)
local function now() return os.clock() end

local active = {} -- [Player] = { char, hum, root, t0, endT, fx = {}, token, track }
local readyAt = {}
local Rage = { active = active, readyAt = readyAt, CFG = CFG }
_G.SOPBerserkerRage = Rage -- harness / live-smoke handle

local function sendCooldown(player, seconds, msg, label)
	if abilityRemote then pcall(function() abilityRemote:FireClient(player, KIT, seconds, msg, label) end) end
end
local function fighter(model)
	if typeof(model) ~= "Instance" or not model.Parent then return nil end
	local root = model:FindFirstChild("HumanoidRootPart")
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return nil end
	local pl = Players:GetPlayerFromCharacter(model)
	if pl and (not pl:GetAttribute("InRound") or pl:GetAttribute("RoundFrozen")) then return nil end
	return root, hum, pl
end
local function frozen(char) return char and (type(char:GetAttribute("ChronosStasis")) == "number" or (char:GetAttribute("SOPTimeStopUntil") or 0) > now()) end


-- ===== look =====
-- ===== look =====
local fxFolder = Workspace:FindFirstChild("BerserkerRageFX")
if not fxFolder then fxFolder = Instance.new("Folder") fxFolder.Name = "BerserkerRageFX" fxFolder.Parent = Workspace end
local function soundAt(parent, id, vol, pitch)
	local s = Instance.new("Sound") s.SoundId = id s.Volume = vol or 0.6 s.PlaybackSpeed = pitch or 1
	s.RollOffMaxDistance = 90 s.RollOffMinDistance = 8 s.Parent = parent s:Play()
	Debris:AddItem(s, 4)
end
local function groundBelow(char, root)
	local ok, hit = pcall(function()
		local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances = { char, fxFolder }
		return Workspace:Raycast(root.Position, Vector3.new(0, -14, 0), rp)
	end)
	if ok and hit then return hit.Position + Vector3.new(0, 0.12, 0) end
	return root.Position - Vector3.new(0, 2.9, 0)
end
local function anchoredPart(name, size, cf, color, material, transp)
	local p = Instance.new("Part") p.Name = name p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.Size = size p.CFrame = cf p.Color = color p.Material = material or Enum.Material.Neon p.Transparency = transp or 0
	p.Parent = fxFolder
	return p
end
-- the roar shockwave: a flat crimson/ember ring racing out along the ground + an ember dust burst
local function shockwave(char, root, radius)
	local g = groundBelow(char, root)
	local d = (radius or CFG.ROAR_R) * 2
	for i, col in ipairs({ EMBER, CRIMSON }) do -- flat discs racing out along the ground (the same shape AbilityFX's ring uses)
		local t = 0.3 + 0.08 * i
		local ring = anchoredPart("RoarRing", Vector3.new(0.3, 2, 2), CFrame.new(g + Vector3.new(0, 0.06 * i, 0)) * CFrame.Angles(0, 0, math.rad(90)), col, Enum.Material.Neon, 0.25 + 0.15 * i)
		ring.Shape = Enum.PartType.Cylinder
		TweenService:Create(ring, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.15, d * (1.08 - 0.08 * i), d * (1.08 - 0.08 * i)), Transparency = 1 }):Play()
		Debris:AddItem(ring, t + 0.1)
	end
	local a = anchoredPart("RoarDust", Vector3.new(1, 1, 1), CFrame.new(g + Vector3.new(0, 0.5, 0)), EMBER, Enum.Material.SmoothPlastic, 1)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
	pe.Color = ColorSequence.new(Color3.fromRGB(255, 160, 90), Color3.fromRGB(120, 40, 40))
	pe.LightEmission = 0.4 pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 3.2) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(0.45, 0.75) pe.Speed = NumberRange.new(16, 26) pe.SpreadAngle = Vector2.new(180, 6)
	pe.EmissionDirection = Enum.NormalId.Top pe.Rate = 0 pe.Drag = 4 pe.Parent = a
	pe:Emit(26)
	local sp = Instance.new("ParticleEmitter")
	sp.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sp.Color = ColorSequence.new(Color3.fromRGB(255, 220, 140), EMBER) sp.LightEmission = 1
	sp.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	sp.Lifetime = NumberRange.new(0.3, 0.6) sp.Speed = NumberRange.new(14, 24) sp.SpreadAngle = Vector2.new(180, 40) sp.Rate = 0 sp.Parent = a
	sp:Emit(30)
	local l = Instance.new("PointLight") l.Color = EMBER l.Range = 16 l.Brightness = 3 l.Parent = a
	TweenService:Create(l, TweenInfo.new(0.5), { Brightness = 0 }):Play()
	soundAt(a, SND.boom, 0.55, 0.8)
	Debris:AddItem(a, 1.5)
end
-- fists on fire for the rage: ember flames + glow on each hand (the morph's arms, or a plain R6 body's)
local function fistFlames(char)
	local made = {}
	for _, n in ipairs({ "Right Arm", "Left Arm" }) do
		local arm = char:FindFirstChild(n)
		if arm and arm:IsA("BasePart") then
			local at = Instance.new("Attachment") at.Name = "RageFist" at.Position = Vector3.new(0, -1.05, 0) at.Parent = arm
			local fl = Instance.new("ParticleEmitter") fl.Name = "RageFlame"
			fl.Texture = "rbxasset://textures/particles/fire_main.dds"
			fl.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 220, 120)), ColorSequenceKeypoint.new(0.5, EMBER), ColorSequenceKeypoint.new(1, CRIMSON) })
			fl.LightEmission = 0.9 fl.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.1), NumberSequenceKeypoint.new(1, 0.2) })
			fl.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
			fl.Lifetime = NumberRange.new(0.25, 0.45) fl.Rate = 38 fl.Speed = NumberRange.new(2, 4) fl.SpreadAngle = Vector2.new(25, 25)
			fl.Acceleration = Vector3.new(0, 9, 0) fl.LockedToPart = false fl.Parent = at
			local gl = Instance.new("PointLight") gl.Name = "RageGlow" gl.Color = EMBER gl.Range = 8 gl.Brightness = 1.8 gl.Shadows = false gl.Parent = at
			table.insert(made, at)
		end
	end
	return made
end
local function playRoar(hum)
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then return nil end
	local ok, track = pcall(function()
		local a = Instance.new("Animation") a.AnimationId = ANIM.roar
		local t = animator:LoadAnimation(a)
		t.Priority = Enum.AnimationPriority.Action
		t:Play(0.08, 1, 1)
		if not N11A then pcall(function() t.TimePosition = 0.5 end) end -- v515
		return t
	end)
	return ok and track or nil
end


-- the rage aura (server-made so everyone sees it; every piece is parented to his body and removed at the end)
local function emitter(parent, props)
	local pe = Instance.new("ParticleEmitter")
	for k, v in pairs(props) do pe[k] = v end
	pe.Parent = parent
	return pe
end
local function rageAura(char, root)
	local made = {}
	local torso = char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso") or root
	local head = char:FindFirstChild("Head")
	-- crimson rim light around his whole body
	local hl = Instance.new("Highlight") hl.Name = "RageHighlight"
	hl.FillColor = CRIMSON hl.FillTransparency = 0.82 hl.OutlineColor = EMBER hl.OutlineTransparency = 0.15
	hl.DepthMode = Enum.HighlightDepthMode.Occluded hl.Adornee = char hl.Parent = char
	table.insert(made, hl)
	-- flames licking up his body
	local at = Instance.new("Attachment") at.Name = "RageAura" at.Parent = torso
	emitter(at, { Name = "RageBodyFlame", Texture = "rbxasset://textures/particles/fire_main.dds",
		Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 200, 110)), ColorSequenceKeypoint.new(0.45, EMBER), ColorSequenceKeypoint.new(1, BLOOD) }),
		LightEmission = 0.75, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.2), NumberSequenceKeypoint.new(1, 0.4) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(0.3, 0.3), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.35, 0.6), Rate = 34, Speed = NumberRange.new(1.5, 3.5), SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, 14, 0), LockedToPart = false, ZOffset = -0.5, Shape = Enum.ParticleEmitterShape.Box,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume })
	emitter(at, { Name = "RageEmbers", Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(255, 220, 140), EMBER), LightEmission = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) }),
		Lifetime = NumberRange.new(0.6, 1.1), Rate = 22, Speed = NumberRange.new(3, 7), SpreadAngle = Vector2.new(60, 60),
		Acceleration = Vector3.new(0, 6, 0), EmissionDirection = Enum.NormalId.Top })
	local gl = Instance.new("PointLight") gl.Name = "RageGlow" gl.Color = CRIMSON gl.Range = 12 gl.Brightness = 2.2 gl.Shadows = false gl.Parent = at
	TweenService:Create(gl, TweenInfo.new(0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Brightness = 0.9, Range = 9 }):Play()
	table.insert(made, at)
	-- steam puffing off his head (cartoon fuming)
	if head and head:IsA("BasePart") then
		local hat = Instance.new("Attachment") hat.Name = "RageSteam" hat.Position = Vector3.new(0, head.Size.Y * 0.5, 0) hat.Parent = head
		emitter(hat, { Name = "RageSteamPuff", Texture = "rbxasset://textures/particles/smoke_main.dds",
			Color = ColorSequence.new(Color3.fromRGB(255, 235, 230), Color3.fromRGB(255, 150, 140)), LightEmission = 0.15,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 2.2) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) }),
			Lifetime = NumberRange.new(0.5, 0.8), Rate = 0, Speed = NumberRange.new(7, 11), SpreadAngle = Vector2.new(28, 28),
			EmissionDirection = Enum.NormalId.Top, Drag = 3, RotSpeed = NumberRange.new(-90, 90) })
		table.insert(made, hat)
	end
	-- ember streak at his feet while he runs
	local a0 = Instance.new("Attachment") a0.Name = "RageTrail0" a0.Position = Vector3.new(0, -2.6, 0.4) a0.Parent = root
	local a1 = Instance.new("Attachment") a1.Name = "RageTrail1" a1.Position = Vector3.new(0, -1.2, 0.4) a1.Parent = root
	local tr = Instance.new("Trail") tr.Name = "RageTrail" tr.Attachment0 = a0 tr.Attachment1 = a1
	tr.Color = ColorSequence.new(EMBER, CRIMSON) tr.LightEmission = 0.8 tr.Lifetime = 0.28 tr.MinLength = 0.2
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.2) }) tr.FaceCamera = true
	tr.Parent = root
	table.insert(made, tr) table.insert(made, a0) table.insert(made, a1)
	for _, f in ipairs(fistFlames(char)) do table.insert(made, f) end
	return made
end
Rage.rageAura = rageAura
local function endPuff(root)
	if not root or not root.Parent then return end
	local a = anchoredPart("RageEndPuff", Vector3.new(1, 1, 1), CFrame.new(root.Position), BLOOD, Enum.Material.SmoothPlastic, 1)
	local pe = emitter(a, { Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(Color3.fromRGB(110, 80, 80), Color3.fromRGB(60, 50, 50)),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 4) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.6, 1), Rate = 0, Speed = NumberRange.new(3, 6), SpreadAngle = Vector2.new(180, 180), Drag = 2 })
	pe:Emit(14)
	Debris:AddItem(a, 1.5)
end

-- ===== rage =====
local function stop(player, why)
	local r = active[player]
	if not r then return end
	active[player] = nil
	if r.hum and r.hum.Parent then pcall(CombatUtil.clearMod, r.hum, "berserker_rage") pcall(CombatUtil.clearMod, r.hum, "berserker_roar") end
	for _, at in ipairs(r.fx or {}) do pcall(function() at:Destroy() end) end
	if r.track then pcall(function() r.track:Stop(0.15) end) end
	if r.char and r.char.Parent then pcall(function() r.char:SetAttribute("BerserkerRage", nil) end) end
	if why == "time" then pcall(endPuff, r.root) end
	if player.Parent and why ~= "left" and why ~= "time" then
		-- the button keeps counting the same cooldown (it already shows it from the press); resend only when the body went
		local left = (readyAt[player] or 0) - now()
		if left > 0.05 then sendCooldown(player, left, true) end
	end
end
Rage.stop = stop

local function start(player, char, hum, root)
	local t = now()
	readyAt[player] = t + CFG.COOLDOWN
	local endT = t + CFG.CAST + CFG.DURATION
	local r = { char = char, hum = hum, root = root, t0 = t, endT = endT, fx = {}, token = {} }
	active[player] = r
	char:SetAttribute("BerserkerRage", endT)
	-- the cooldown counts down from the press, while he rages (the owner: "his cooldown should go down while his ability is in use")
	sendCooldown(player, CFG.COOLDOWN) -- a normal cast message, so SOPKitSoundFeel plays his cast set + camera kick
	local fx = SSS:FindFirstChild("AbilityFX")
	local castEv = fx and not fx.Disabled and fx:FindFirstChild("Cast")
	if castEv then pcall(function() castEv:Fire(player, KIT, { kind = "speed", duration = CFG.CAST + CFG.DURATION, cooldown = CFG.COOLDOWN }, root.Position) end) end
	-- plant the feet for the roar
	CombatUtil.setMod(hum, "berserker_roar", { mult = CFG.CAST_SLOW, noJump = true }, CFG.CAST)
	r.track = playRoar(hum)
	pcall(shockwave, char, root)
	local token = r.token
	task.delay(CFG.CAST, function()
		if active[player] ~= r or r.token ~= token then return end
		if not fighter(char) then stop(player, "gone") return end
		CombatUtil.clearMod(hum, "berserker_roar")
		CombatUtil.setMod(hum, "berserker_rage", { mult = CFG.SPEED_MULT, jumpMult = CFG.JUMP }, CFG.DURATION)
		local ok, made = pcall(rageAura, char, root)
		if ok then r.fx = made else warn("[BerserkerRage] aura: " .. tostring(made)) end
		soundAt(root, SND.fire, 0.45, 0.9)
		task.delay(CFG.DURATION, function()
			if active[player] == r then stop(player, "time") end
		end)
	end)
	return r
end
Rage.start = start

local function press(player)
	if KitManager:getKitName(player) ~= KIT then return end
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end
	local char = player.Character
	local root, hum = fighter(char)
	if not root then return end
	if frozen(char) then return end
	local left = (readyAt[player] or 0) - now()
	if left > 0.05 then sendCooldown(player, left, true) return end
	if active[player] then return end
	start(player, char, hum, root)
end
Rage.press = press
if abilityRemote then
	abilityRemote.OnServerEvent:Connect(function(player)
		if not AntiCheat:isSane(player) then return end
		if not AntiCheat:rateLimit(player, "BerserkerRage", 8, 1) then return end
		local ok, err = pcall(press, player)
		if not ok then warn("[BerserkerRage] " .. tostring(err)) end
	end)
end

-- steam puffs off his head + a watchdog (body gone / frozen by Chronos keeps the timer, nothing else)
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	if next(active) == nil then return end
	acc += dt
	if acc < CFG.STEAM_EVERY then return end
	acc = 0
	for player, r in pairs(active) do
		local ok, err = pcall(function()
			if not player.Parent or not fighter(r.char) then stop(player, "gone") return end
			if frozen(r.char) then return end
			for _, f in ipairs(r.fx) do
				if f.Name == "RageSteam" and f.Parent then
					local pe = f:FindFirstChild("RageSteamPuff")
					if pe then pe:Emit(3) end
				end
			end
		end)
		if not ok then warn("[BerserkerRage] " .. tostring(err)) pcall(stop, player, "error") end
	end
end)

-- ===== resets =====
local function hook(player)
	player:GetAttributeChangedSignal("InRound"):Connect(function()
		if player:GetAttribute("InRound") ~= true then
			stop(player, "round over")
			local had = (readyAt[player] or 0) > now()
			readyAt[player] = nil
			if had and KitManager:getKitName(player) == KIT then sendCooldown(player, 0.05, true) end
		end
	end)
	player:GetAttributeChangedSignal("CurrentKit"):Connect(function() stop(player, "morph") end)
	player.CharacterRemoving:Connect(function() stop(player, "respawn") end)
end
Players.PlayerAdded:Connect(hook)
for _, pl in ipairs(Players:GetPlayers()) do hook(pl) end
Players.PlayerRemoving:Connect(function(player)
	stop(player, "left")
	readyAt[player] = nil
end)
print("[BerserkerRageServer] Ready (Nov 9: 10 s rage, x3 speed, x3 jump, half knockback, 30 s cooldown from the press)")
````

## s0140-part-1

Path: `ServerScriptService/BlessingPreviewSetup.server.lua`

Class: Script. Source line 1; part 1 of 1. Full script SHA-256: `e2e155425877707e43a0324bf705a63b8bfd466be80a48ba677032b2f34a7b68`.

````lua
-- BlessingPreviewSetup (Tab, Nov 8 2026, SOP Test v792): display-only copies of the blessing rigs for the Blessings panel showcase.
-- ServerStorage is invisible to clients, so this makes display copies of the ServerStorage.KitRigs models (scripts stripped,
-- anchored, no collisions, no name/health bar; same recipe as BPPreviewSetup does for the Battle Pass Seraph). Only
-- StarterGui.BlessingsGUI.BlessingsView reads them; without one the panel shows the blessing's icon instead of the 3D rig.
-- Nothing in ServerStorage.KitRigs is changed.
-- LAG PASS (Nov 10 2026, the owner: "SUPER laggy ... make it look the same yet take up less lag"): the copies used to sit in
-- ReplicatedStorage.BlessingPreview, so EVERY player was sent all 17 rigs when they joined (3.8 MB of rig data, 784 objects,
-- 1.1 M triangles of avatar meshes behind them), even if they never opened the Blessings panel. Now a rig is sent only to the
-- player whose panel asks for it (the one shown + its neighbours), into their own PlayerGui.SOPBlessingPreview (a hidden
-- ScreenGui that survives respawns), so it is sent once per player per rig. The panel looks the same: the rig appears as soon
-- as it lands, the icon shows for that moment, exactly as it did while the old folder was still arriving.
-- SWITCH: ReplicatedStorage.SOPPreviewOnDemand (BoolValue, default true). false at server start = the old behaviour (all 17
-- copies in ReplicatedStorage.BlessingPreview for everyone). ROLLBACK: set it false, or restore this script from the version
-- before the lag pass.
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local Players = game:GetService("Players")

local function displayCopy(src)
	local m = src:Clone()
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BaseScript") or d:IsA("ModuleScript") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
		end
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	end
	m.Name = src.Name
	return m
end

local flag = RS:FindFirstChild("SOPPreviewOnDemand")
if not flag then
	flag = Instance.new("BoolValue")
	flag.Name = "SOPPreviewOnDemand"
	flag.Value = true
	flag.Parent = RS
end

if flag.Value ~= true then
	-- old behaviour: every rig for everyone, in ReplicatedStorage.BlessingPreview
	local ok, err = pcall(function()
		local rigs = SS:WaitForChild("KitRigs", 30)
		if not rigs then return end
		local folder = RS:FindFirstChild("BlessingPreview")
		if not folder then folder = Instance.new("Folder") folder.Name = "BlessingPreview" end
		for _, src in ipairs(rigs:GetChildren()) do
			if src:IsA("Model") and not folder:FindFirstChild(src.Name) then
				displayCopy(src).Parent = folder
			end
		end
		folder.Parent = RS
	end)
	if not ok then warn("[BlessingPreviewSetup] " .. tostring(err)) end
	return
end

-- on demand: the client asks for one rig by name; it is cloned into that player's own hidden store
local remote = RS:FindFirstChild("BlessingPreviewRequest")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "BlessingPreviewRequest"
	remote.Parent = RS
end
local templates = {} -- [rig name] = stripped display copy (server only, never parented)
local sent = {}      -- [player] = { [rig name] = true }
local function storeFor(player)
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return nil end
	local store = pg:FindFirstChild("SOPBlessingPreview")
	if not store then
		store = Instance.new("ScreenGui")
		store.Name = "SOPBlessingPreview"
		store.ResetOnSpawn = false
		store.Enabled = false
		store.Parent = pg
	end
	return store
end
remote.OnServerEvent:Connect(function(player, name)
	if type(name) ~= "string" or #name > 40 then return end
	local s = sent[player]
	if not s then s = {} sent[player] = s end
	if s[name] then return end
	local rigs = SS:FindFirstChild("KitRigs")
	local src = rigs and rigs:FindFirstChild(name)
	if not (src and src:IsA("Model")) then return end
	local ok, err = pcall(function()
		local store = storeFor(player)
		if not store then return end
		s[name] = true
		if store:FindFirstChild(name) then return end
		local t = templates[name]
		if not t then t = displayCopy(src) templates[name] = t end
		t:Clone().Parent = store
	end)
	if not ok then s[name] = nil warn("[BlessingPreviewSetup] " .. tostring(err)) end
end)
Players.PlayerRemoving:Connect(function(p) sent[p] = nil end)
````

## s0141-part-1

Path: `ServerScriptService/BotAI.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `58910b98b5f4671e78fcf60de211dc4e4554189a0632880cd7111c4d93b54ea0`.

````lua
-- BotAI v61 (Tab, Oct 10 2026) — complete rewrite for the owner: bots fill empty pillars and should play like real
-- v244 POLISH (Tab, Oct 14 2026; NOT play-tested): bots feel more human and a little LESS pushy. Nothing here touches
--   force, hit detection, cooldowns, aim error or item code. (1) reaction floor back to 0.40 s for every bot (v231 let
--   aggressive bots react in 0.27 s); (2) the v231 "quick shot" after reaching the rim now happens half the time and
--   waits reaction + 0.8-1.4 s (was reaction only, 0.27-1.3 s); (3) sometimes a slower beat (distracted / fumbling for
--   the slot), never a faster one; (4) each bot has a favourite kind of item and avoids spamming the same item twice in
--   a row, so the 14 items get mixed; a "wasted" throw never goes at someone standing inside the item's minimum range;
--   (5) stuck walking for 1.6 s -> side-step round the obstacle (a hop only well away from the rim), 3 stucks in 10 s ->
--   back to the middle of the pillar instead of grinding against it. All pure helpers are exposed for the Lune harness.
-- (beginner) players. No bot-only attacks (the old yellow/orange ball shot is gone) and no kit/blessing
-- abilities. Bots get the same random item every 10 s (v191) as players (RoundSystem, into their BotBackpack, 20 max) and use
-- them through the SAME server item code players use (ItemHandler.performItem via the BotUseItem BindableFunction),
-- so ranges, knockback, cooldowns and effects are identical. On top of that, a "beginner human" brain: reaction
-- delays, aim error, wrong or wasted items, hesitating at edges, wandering, looking around, idling, little hops.
-- v231 (Tab, Oct 14 2026, "smarter bots"): solo / low-player rounds feel alive. Bots pick targets like players do (the
-- closest, whoever hit them, someone teetering at their rim, someone a friend just hit, a real player a bit more often),
-- but never more than ~2 bots pile on one person. On the same pillar they walk right up; at the rim they act sooner once
-- someone is in range; aggressive ones hop pillars with pads / grapples more. They back off the rim when someone is
-- aiming at them, and take a step in after a shot. Every bot has its own reaction speed and zones out now and then.
-- Still beginners: same aim error, wrong items, hesitation and reaction delays; no new force, no aimbot, no labels.
-- v283 (Tab, Oct 15 2026): the 9 newer lab weapons: the bot's body now plays each weapon's own swing (their server code
-- plays no bot animation), and the Thunder Bat is charged like a player charges it (a full charge now and then).
-- No force, range, hit or cooldown changed.
-- v961 (Tab, Nov 10 2026, the owner: "play more realistic and function more like a real human ... BUT they shouldn't be
-- too good ... shouldn't take out human real players too often"; NOT play-tested in the real client). Knockback, item
-- code, ranges, cooldowns and the round rules are untouched (every hit still goes through ItemHandler via BotUseItem,
-- so LastHitBy credit and effects are the same). What changed, all tunable below (BotAI.HUMAN_* / REACT_* / IDLE_JUMP):
--   * reaction delays 0.40-1.20 s (was up to ~1.5 s with the distracted factor, floor unchanged 0.40)
--   * real players are picked as a target well under half the time: a real player weighs x0.45 (was x1.35 MORE than a
--     bot) and all real players together are capped at 35% of a bot's target choice whenever a bot is also in reach
--   * after a bot hits a real player, THAT bot mostly leaves real players alone for 20-35 s, and every bot leaves that
--     player alone for 8 s (no follow-up combos); vs a real player half the aimed shots get an extra 7-13 deg miss and
--     40% of melee swings whiff to the side (the item still fires normally, it just doesn't land)
--   * sloppier: random hops while standing, an occasional late item (an extra 0.6-1.5 s), and now and then (1.5-3.5%
--     of wander walks, never in the first 20 s) a bot walks right off its own pillar like a distracted kid
--   * idle chat moved to BotChat's own chatter loop (more lines, rate-limited server-wide)
local BotAI = {}

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local SSS = game:GetService("ServerScriptService")

local CombatUtil = nil
pcall(function() CombatUtil = require(SSS:WaitForChild("CombatUtil", 10)) end)
local BotUseItem = SSS:WaitForChild("BotUseItem", 10)
local BotBackpack = nil
pcall(function() BotBackpack = require(SSS:WaitForChild("BotBackpack", 10)) end)
local BotChat = nil -- v64: rare, human chat lines
pcall(function() BotChat = require(SSS:WaitForChild("BotChat", 10)) end)
local function say(model, kind) if BotChat then pcall(BotChat.event, model, kind) end end
local function backpackOf(model, create) return BotBackpack and BotBackpack.get(model, create) or nil end

BotAI.TICK = 0.15
BotAI.BASE_SPEED = 16
-- v961 tuning
BotAI.REACT_MIN, BotAI.REACT_MAX = 0.40, 1.20   -- every reaction delay lands in this range
BotAI.HUMAN_WEIGHT = 0.45                       -- a real player's target weight vs a bot at the same distance (was 1.35)
BotAI.HUMAN_SHARE_MAX = 0.35                    -- real players together: at most this share of a pick when a bot is in reach
BotAI.HUMAN_COOLDOWN = { 20, 35 }               -- s: after a bot hits a real player, that bot weighs real players x0.1
BotAI.HUMAN_RECENT = 8                          -- s: a real player any bot just hit is left alone (x0.15) by every bot
BotAI.HUMAN_MISS = 0.5                          -- chance an aimed shot / zap / gust at a real player gets an extra miss
BotAI.HUMAN_MISS_DEG = { 7, 13 }
BotAI.HUMAN_WHIFF = 0.4                         -- chance a melee swing at a real player goes off to the side
BotAI.POLISH11 = function() local v = game:GetService("ReplicatedStorage"):FindFirstChild("PolishNov11") return v ~= nil and v.Value == true end -- v(Nov 11 polish)
BotAI.IDLE_JUMP = 0.05                          -- random hops per second while standing around
BotAI.LATE_ITEM = { 0.1, 0.2 }                  -- chance range (per bot) an item comes out an extra 0.6-1.5 s late
BotAI.BLUNDER = { 0.015, 0.035 }                -- chance range (per bot) a wander walk goes right off the edge
BotAI.BLUNDER_GRACE = 20                        -- s into a bot's round before it can blunder

-- v96 (Tab, item overhaul): the item list comes from ReplicatedStorage.ItemSystem.ItemDefs (same items as players).
-- Tool name -> { id, use, range, min, def }. use: "ranged" (charge/throw, aimed arc), "melee", "self", "defend", "swap".
-- range = how far away the enemy may be for it to make sense (beginners guess a bit short of the real range).
local ItemDefs, Ballistics = nil, nil
pcall(function()
	local IS = game:GetService("ReplicatedStorage"):WaitForChild("ItemSystem", 10)
	ItemDefs = require(IS:WaitForChild("ItemDefs"))
	Ballistics = require(IS:WaitForChild("Ballistics"))
end)
BotAI.ITEMS = {}
if ItemDefs then
	for id, d in pairs(ItemDefs.Items) do
		local use = (d.kind == "charge" or d.kind == "throw") and "ranged" or (d.kind == "melee" and "melee")
			or (d.kind == "target" and "swap") or (id == "Shield" and "defend") or "self"
		if d.bot and d.bot.use then use = d.bot.use end
		-- Duplicate display names exist in retired and roster defs. Use the same
		-- canonical name-to-ID mapping as the game, never pairs iteration order.
		local canonical = ItemDefs.ByTool and ItemDefs.ByTool[d.tool]
		if canonical == nil or canonical == id then
		BotAI.ITEMS[d.tool] = { id = id, use = use, range = d.bot and d.bot.range or d.range, min = d.bot and d.bot.min or (use == "ranged" and 8 or nil), def = d }
		end
	end
end

-- R15 default animations (bots are built like the players' R15 avatars)
local ANIM_IDS = {
	idle = "rbxassetid://507766388", walk = "rbxassetid://507777826", run = "rbxassetid://507767714",
	jump = "rbxassetid://507765000", fall = "rbxassetid://507767968", tool = "rbxassetid://507768375",
}

local rng = Random.new()
local function rand(a, b) return a + rng:NextNumber() * (b - a) end
local function chance(p) return rng:NextNumber() < p end
local function gauss() -- ~N(0,1)
	local u1, u2 = math.max(rng:NextNumber(), 1e-6), rng:NextNumber()
	return math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2)
end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end

------------------------------------------------------------------------------------------------------------------
-- personality: every bot is a different beginner. skill 0.2–0.45 (1 = a perfect player).
------------------------------------------------------------------------------------------------------------------
function BotAI.makePersonality(r)
	r = r or rng
	local function rr(a, b) return a + r:NextNumber() * (b - a) end
	local styles = { "aggressive", "cautious", "wanderer" }
	local style = styles[r:NextInteger(1, 3)]
	local p = {
		style = style,
		skill = rr(0.2, 0.45),
		reactMin = rr(0.40, 0.55), reactMax = 0, -- v961: 0.40-0.55 (v244 0.40-0.60)
		edgeMargin = rr(4.5, 8),          -- how close to the rim they dare to walk
		jumpiness = rr(0.01, 0.06),       -- hops per second while walking
		lookAround = rr(0.2, 0.5),
		attackGap = { 1.8, 3.6 },         -- seconds between "I should use an item" thoughts
		wasteChance = rr(0.12, 0.22),     -- uses a random/wrong item
		forgetChance = rr(0.1, 0.22),     -- has items but doesn't think to use one
		recoverChance = rr(0.45, 0.75),   -- walks back to the middle after being knocked toward the rim
		grappleUses = 0,
		clumsy = rr(0.10, 0.15),          -- v200: chance to forget about your own armed trap and walk right into it
	}
	p.reactMax = p.reactMin + rr(0.4, 0.65) -- v961 (v244: +0.5-0.9); reactDelay clamps to REACT_MIN..REACT_MAX
	p.fumble = rr(0.08, 0.16)          -- v244: chance of an extra beat before using an item (looking for the slot)
	p.distracted = rr(0.12, 0.22)      -- v244: chance a reaction takes 1.2-1.6x longer (never shorter)
	p.grudge = rr(1.6, 2.2)              -- v231: how much they want revenge on whoever hit them
	p.hopChance = rr(0.5, 0.65)          -- v231: Jump Pad hop over to a target's pillar
	p.grappleChase = rr(0.1, 0.16)       -- v231: Grappling Hook over to a target's pillar
	p.zoneOut = rr(0.25, 0.45)           -- v231: chance, every 25-60 s, to zone out for a few seconds (like checking chat)
	if style == "aggressive" then
		p.attackGap = { 1.4, 3 }; p.edgeMargin -= 1; p.forgetChance -= 0.05
		p.reactMax -= 0.1; p.grudge += 0.3; p.hopChance += 0.12; p.grappleChase += 0.08; p.zoneOut -= 0.1
	elseif style == "cautious" then
		p.attackGap = { 2.4, 4.5 }; p.edgeMargin += 1; p.recoverChance += 0.1; p.hopChance -= 0.15
	else
		p.attackGap = { 2.8, 5 }; p.lookAround += 0.15
	end
	p.reactMax = math.max(p.reactMax, p.reactMin + 0.4) -- v244: every bot keeps a real spread of reaction times
	-- v244: a favourite kind of item (people have a go-to); weighted x2 when it fits, never forced
	local favs = { "ranged", "melee", "zap", "gust", "swap", "self", "defend" }
	p.favUse = favs[r:NextInteger(1, #favs)]
	p.lateItem = rr(BotAI.LATE_ITEM[1], BotAI.LATE_ITEM[2]) -- v961
	p.blunder = rr(BotAI.BLUNDER[1], BotAI.BLUNDER[2])      -- v961
	if style == "cautious" then p.blunder *= 0.6 elseif style == "wanderer" then p.blunder *= 1.3 end
	return p
end

-- v244: one human reaction delay (s). Never below reactMin; now and then a distracted, slower one.
function BotAI.reactDelay(pers, r)
	r = r or rng
	local d = pers.reactMin + r:NextNumber() * (pers.reactMax - pers.reactMin)
	if r:NextNumber() < (pers.distracted or 0) then d *= 1.2 + r:NextNumber() * 0.4 end
	return math.clamp(d, BotAI.REACT_MIN, BotAI.REACT_MAX) -- v961
end

-- v244: the v231 quick shot after reaching the rim, toned down: nil = no quick shot this time (half the time),
-- else the delay until the next item thought = a reaction + 0.8-1.4 s (v231: a reaction alone, 0.27-1.3 s).
function BotAI.quickShotDelay(pers, r)
	r = r or rng
	if r:NextNumber() < 0.5 then return nil end
	return BotAI.reactDelay(pers, r) + 0.8 + r:NextNumber() * 0.6
end

-- v244: stuck against something while walking: a point 6-10 studs off to one side of the blocked direction
-- (90-150 degrees round), kept `margin` inside the rim; nil when nothing fits (caller walks to the middle).
function BotAI.unstickPoint(pl, pos, blocked, margin, r)
	r = r or rng
	local b = Vector3.new(blocked.X, 0, blocked.Z)
	if b.Magnitude < 0.05 then b = Vector3.new(pl.cx - pos.X, 0, pl.cz - pos.Z) end
	if b.Magnitude < 0.05 then b = Vector3.new(1, 0, 0) end
	b = b.Unit
	local side = r:NextNumber() < 0.5 and 1 or -1
	for i = 1, 8 do
		local ang = math.rad(90 + r:NextNumber() * 60) * side
		if i % 2 == 0 then ang = -ang end
		local c, s = math.cos(ang), math.sin(ang)
		local d = Vector3.new(b.X * c - b.Z * s, 0, b.X * s + b.Z * c)
		local p = Vector3.new(pos.X, pos.Y, pos.Z) + d * (6 + r:NextNumber() * 4)
		if BotAI.edgeDist(pl, p) >= margin then return p end
	end
	return nil
end

------------------------------------------------------------------------------------------------------------------
-- arena geometry: the pillars (Arena.Outer1..12 + MiddlePillar)
------------------------------------------------------------------------------------------------------------------
local pillarCache = nil
function BotAI.getPillars()
	if pillarCache then return pillarCache end
	local list = {}
	local arena = Workspace:FindFirstChild("Arena")
	if arena then
		for _, m in ipairs(arena:GetChildren()) do
			if m:IsA("Model") and (m.Name:match("^Outer%d+$") or m.Name == "MiddlePillar") then
				local ok, cf, size = pcall(function() return m:GetBoundingBox() end)
				if ok then
					table.insert(list, { model = m, cx = cf.Position.X, cz = cf.Position.Z, hx = size.X / 2, hz = size.Z / 2,
						top = cf.Position.Y + size.Y / 2 })
				end
			end
		end
	end
	if #list > 0 then pillarCache = list end
	return list
end

function BotAI.pillarAt(pos)
	local best, bestD = nil, math.huge
	for _, pl in ipairs(BotAI.getPillars()) do
		local dx, dz = math.max(0, math.abs(pos.X - pl.cx) - pl.hx), math.max(0, math.abs(pos.Z - pl.cz) - pl.hz)
		local d = dx * dx + dz * dz
		if d < bestD then best, bestD = pl, d end
	end
	return best
end

-- distance from pos to the pillar's rim (negative = outside)
function BotAI.edgeDist(pl, pos)
	return math.min(pl.hx - math.abs(pos.X - pl.cx), pl.hz - math.abs(pos.Z - pl.cz))
end

local rayParams = nil
local function groundBelow(pos)
	local pl = BotAI.getPillars()
	if #pl == 0 then return true end -- no arena info: don't block movement
	if not rayParams then
		rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Include
		local inc = {}
		for _, p in ipairs(pl) do table.insert(inc, p.model) end
		rayParams.FilterDescendantsInstances = inc
	end
	local hit = Workspace:Raycast(pos + Vector3.new(0, 6, 0), Vector3.new(0, -18, 0), rayParams)
	return hit ~= nil
end
BotAI._groundBelow = groundBelow

-- a random standable point on this pillar, at least `margin` from the rim
function BotAI.safePoint(pl, margin, y, near, nearRadius)
	for _ = 1, 8 do
		local x, z
		if near then
			local a = rand(0, math.pi * 2)
			local r = rand(2, nearRadius or 10)
			x, z = near.X + math.cos(a) * r, near.Z + math.sin(a) * r
		else
			x = pl.cx + rand(-1, 1) * math.max(1, pl.hx - margin)
			z = pl.cz + rand(-1, 1) * math.max(1, pl.hz - margin)
		end
		x = math.clamp(x, pl.cx - pl.hx + margin, pl.cx + pl.hx - margin)
		z = math.clamp(z, pl.cz - pl.hz + margin, pl.cz + pl.hz - margin)
		local p = Vector3.new(x, y, z)
		if groundBelow(p) then return p end
	end
	return Vector3.new(pl.cx, y, pl.cz)
end

-- a point on the near side of the pillar toward `toward`, stopping `margin` short of the rim (hesitant beginners)
function BotAI.edgePointToward(pl, toward, margin, y)
	local dir = flat(toward - Vector3.new(pl.cx, 0, pl.cz))
	if dir.Magnitude < 0.1 then return Vector3.new(pl.cx, y, pl.cz) end
	dir = dir.Unit
	local reach = math.min(pl.hx / math.max(math.abs(dir.X), 1e-3), pl.hz / math.max(math.abs(dir.Z), 1e-3))
	local d = math.max(0, reach - margin - rand(0, 4))
	local side = Vector3.new(-dir.Z, 0, dir.X) * rand(-5, 5)
	local p = Vector3.new(pl.cx, y, pl.cz) + dir * d + side
	if not groundBelow(p) then p = Vector3.new(pl.cx, y, pl.cz) + dir * (d * 0.5) end
	return p
end

-- v231: a spot a step or two short of `to` on the same pillar (slightly to one side), never closer than `margin` to the rim
function BotAI.approachPoint(pl, from, to, margin, y)
	local d = flat(to - from)
	local back = d.Magnitude > 0.1 and d.Unit or Vector3.new(1, 0, 0)
	local side = Vector3.new(-back.Z, 0, back.X) * rand(-1.5, 1.5)
	local p = to - back * rand(2.5, 4) + side
	local x = math.clamp(p.X, pl.cx - pl.hx + margin, pl.cx + pl.hx - margin)
	local z = math.clamp(p.Z, pl.cz - pl.hz + margin, pl.cz + pl.hz - margin)
	p = Vector3.new(x, y, z)
	if not groundBelow(p) then return Vector3.new(pl.cx, y, pl.cz) end
	return p
end

-- v961: a point 3-6 studs PAST the rim in a random direction (a distracted walk off the pillar)
function BotAI.blunderPoint(pl, y, r)
	r = r or rng
	local a = r:NextNumber() * math.pi * 2
	local dir = Vector3.new(math.cos(a), 0, math.sin(a))
	local reach = math.min(pl.hx / math.max(math.abs(dir.X), 1e-3), pl.hz / math.max(math.abs(dir.Z), 1e-3))
	return Vector3.new(pl.cx, y, pl.cz) + dir * (reach + 3 + r:NextNumber() * 3)
end

-- curved path (quadratic bezier with a random bow) so they never beeline in a perfect straight line
function BotAI.curvedPath(from, to)
	local d = flat(to - from)
	local len = d.Magnitude
	if len < 6 then return { to } end
	local perp = Vector3.new(-d.Z, 0, d.X).Unit
	local mid = from:Lerp(to, rand(0.4, 0.6)) + perp * (len * rand(-0.3, 0.3))
	local pts = {}
	local n = len > 18 and 3 or 2
	for i = 1, n do
		local t = i / n
		local p = from * (1 - t) ^ 2 + mid * 2 * (1 - t) * t + to * t * t
		table.insert(pts, Vector3.new(p.X, to.Y, p.Z))
	end
	return pts
end

-- v200 self-affect: items now catch their own owner (traps after a 1 s grace + once you've stepped out). A bot steps around
-- its OWN armed ones (ItemHandler publishes them as CombatUtil.ownHazards); `skip` = hazards this bot is being clumsy about.
function BotAI.ownHazards(model)
	if not (CombatUtil and CombatUtil.ownHazards) then return {} end
	local ok, list = pcall(CombatUtil.ownHazards, model)
	return ok and list or {}
end
-- bend a walk (from -> pts) around the hazards: a point inside one slides out sideways, a leg that cuts through gets
-- two detour points round the side (the other side if there's no ground there)
function BotAI.avoidPath(from, pts, hz, skip)
	if not hz or #hz == 0 then return pts, 0 end
	local bent = 0
	local function onGround(q, y) return groundBelow(Vector3.new(q.X, y, q.Z)) end
	for _, h in ipairs(hz) do
		if not (skip and skip[h.key]) then
			local out = {}
			local prev = from
			for _, p0 in ipairs(pts) do
				local p = p0
				local ab = flat(p - prev)
				local fwd = ab.Magnitude > 0.1 and ab.Unit or Vector3.new(0, 0, -1)
				local side = Vector3.new(-fwd.Z, 0, fwd.X)
				local dp = flat(p - h.pos)
				if dp.Magnitude < h.r then -- the stop itself is in it: stop beside it instead
					local s = (dp:Dot(side) >= 0) and side or -side
					local q = h.pos + s * (h.r + 1)
					if not onGround(q, p.Y) then q = h.pos - s * (h.r + 1) end
					if onGround(q, p.Y) then p = Vector3.new(q.X, p.Y, q.Z) bent += 1 end
					ab = flat(p - prev)
				end
				local L2 = ab:Dot(ab)
				if L2 > 1e-3 then
					local t = math.clamp(flat(h.pos - prev):Dot(ab) / L2, 0, 1)
					local c = flat(prev) + ab * t
					local dc = flat(c - flat(h.pos))
					if dc.Magnitude < h.r and t > 0 and t < 1 then
						local u = ab.Unit
						local sd = Vector3.new(-u.Z, 0, u.X)
						local s = (dc:Dot(sd) >= 0) and sd or -sd
						local function det(sg)
							local q1 = h.pos + sg * (h.r + 1.5) - u * (h.r * 0.75)
							local q2 = h.pos + sg * (h.r + 1.5) + u * (h.r * 0.75)
							if onGround(q1, p.Y) and onGround(q2, p.Y) then return q1, q2 end
							return nil
						end
						local q1, q2 = det(s)
						if not q1 then q1, q2 = det(-s) end
						if q1 then
							table.insert(out, Vector3.new(q1.X, p.Y, q1.Z))
							table.insert(out, Vector3.new(q2.X, p.Y, q2.Z))
							bent += 1
						end
					end
				end
				table.insert(out, p)
				prev = p
			end
			pts = out
		end
	end
	return pts, bent
end
-- the way out of an own armed hazard we're standing in (nil = not in one / nowhere safe to step)
function BotAI.escapeOwn(pos, hz, skip)
	for _, h in ipairs(hz or {}) do
		if not (skip and skip[h.key]) then
			local d = flat(pos - h.pos)
			if d.Magnitude < h.r then
				local base = d.Magnitude > 0.3 and d.Unit or Vector3.new(1, 0, 0)
				for _, ang in ipairs({ 0, 0.8, -0.8, 1.6, -1.6, math.pi }) do
					local c, s = math.cos(ang), math.sin(ang)
					local dir = Vector3.new(base.X * c - base.Z * s, 0, base.X * s + base.Z * c)
					local q = h.pos + dir * (h.r + 2)
					q = Vector3.new(q.X, pos.Y, q.Z)
					if groundBelow(q) then return q, h end
				end
				return nil, h
			end
		end
	end
	return nil, nil
end

------------------------------------------------------------------------------------------------------------------
-- targets: everyone else in the round (players and bots alike), spread attention, grudge on whoever hit us last
------------------------------------------------------------------------------------------------------------------
local function fighters(model)
	if CombatUtil then
		-- v120: a Ghost Potion drinker isn't seen
		local out = {}
		for _, t in ipairs(CombatUtil.getTargets(model)) do
			if (t.model:GetAttribute("SOPGhostUntil") or 0) <= os.clock() then table.insert(out, t) end
		end
		return out
	end
	return {}
end

-- v114 Decoy: an enemy's decoy within reach is who we go after (it has their name on it)
local function nearDecoy(model, pos)
	local pf = Workspace:FindFirstChild("SOPPlaced")
	if not pf then return nil end
	local best, bd = nil, 110
	for _, m in ipairs(pf:GetChildren()) do
		if m:GetAttribute("Decoy") and m:GetAttribute("OwnerName") ~= model.Name and m.PrimaryPart then
			local dd = (m.PrimaryPart.Position - pos).Magnitude
			if dd < bd then best, bd = m, dd end
		end
	end
	if not best then return nil end
	return { model = best, root = best.PrimaryPart, hum = { Health = 100 }, player = nil, isBot = false, isDecoy = true }
end
BotAI.nearDecoy = nearDecoy

local function resolveByName(name)
	if not name then return nil end
	local plr = Players:FindFirstChild(name)
	if plr and plr:IsA("Player") then return plr.Character end
	local bots = Workspace:FindFirstChild("Bots")
	return bots and bots:FindFirstChild(name) or nil
end

-- v231: who each bot is currently going after (weak keys, server-only: nothing replicates, no labels)
BotAI._targetOf = setmetatable({}, { __mode = "k" })
local function chasersOf(targetModel, except)
	local n = 0
	for m, t in pairs(BotAI._targetOf) do
		if t == targetModel and m ~= except and m.Parent then n += 1 end
	end
	return n
end
BotAI._chasersOf = chasersOf

-- v961: which real players a bot hit just now, and which bots are cooling down from hitting one (server-only, weak keys)
BotAI._humanHitAt = setmetatable({}, { __mode = "k" }) -- [player character] = os.clock() of the last bot hit on them
BotAI._humanCD = setmetatable({}, { __mode = "k" })    -- [bot model] = os.clock() until which it leaves real players alone
local seenHit = setmetatable({}, { __mode = "k" })
function BotAI.noteHumanHit(char, botModel, t)
	t = t or os.clock()
	BotAI._humanHitAt[char] = t
	if botModel then BotAI._humanCD[botModel] = t + rand(BotAI.HUMAN_COOLDOWN[1], BotAI.HUMAN_COOLDOWN[2]) end
end
function BotAI.scanHumanHits()
	local bots = Workspace:FindFirstChild("Bots")
	if not bots then return end
	for _, p in ipairs(Players:GetPlayers()) do
		local c = p.Character
		if c then
			local lt = c:GetAttribute("LastHitTime")
			if lt ~= nil and seenHit[c] ~= lt then
				seenHit[c] = lt
				local by = c:GetAttribute("LastHitBy")
				local bm = type(by) == "string" and bots:FindFirstChild(by) or nil
				if bm and bm:GetAttribute("IsBot") then BotAI.noteHumanHit(c, bm) end
			end
		end
	end
end
task.spawn(function()
	while true do
		task.wait(0.25)
		pcall(BotAI.scanHumanHits)
	end
end)

function BotAI.pickTarget(model, myPos, list, current, pers)
	local grudge = nil
	local t = model:GetAttribute("LastHitTime")
	if t and os.clock() - t < 12 then grudge = resolveByName(model:GetAttribute("LastHitBy")) end
	local total, weighted = 0, {}
	local now = os.clock()
	for _, e in ipairs(list) do
		if not e.model:GetAttribute("Phased") and not e.model:GetAttribute("FlashCloak") then -- an invisible Phantom (v527: or cloaked Flash) can't be seen
			local d = (e.root.Position - myPos).Magnitude
			if d < 140 then
				local w = 1 / (1 + d / 20) ^ 2 -- mostly whoever is closest (the next pillar over), sometimes others
				if e.model == grudge then w *= (pers and pers.grudge or 1.8) end
				if e.model == current then w *= 1.3 end
				-- v231: kill credit goes to the last hitter (v229), so like players they go for the easy knock-offs:
				-- someone teetering near their own rim, or someone another fighter just hit
				local tp = BotAI.pillarAt(e.root.Position)
				if tp and BotAI.edgeDist(tp, e.root.Position) < 5 then w *= 1.5 end
				local eh = e.model:GetAttribute("LastHitTime")
				if eh and now - eh < 2 and e.model:GetAttribute("LastHitBy") ~= model.Name then w *= 1.35 end
				-- v961: a real player is LESS likely than another bot (v231 had x1.35 more); one a bot just hit, or any real
				-- player while this bot is cooling down from hitting one, is mostly left alone
				if e.player then
					w *= BotAI.HUMAN_WEIGHT
					if (BotAI._humanHitAt[e.model] or -math.huge) > now - BotAI.HUMAN_RECENT then w *= 0.15 end
					if (BotAI._humanCD[model] or 0) > now then w *= 0.1 end
				end
				-- ... but nobody gets mobbed: each other bot already on them makes them much less likely
				if not e.isDecoy then w *= 0.5 ^ chasersOf(e.model, model) end
				w *= rand(0.7, 1.3)
				total += w
				table.insert(weighted, { e = e, w = w })
			end
		end
	end
	if total <= 0 then return nil end
	-- v961: all real players together get at most HUMAN_SHARE_MAX of the pick while any bot is also in reach
	do
		local hw, bw = 0, 0
		for _, x in ipairs(weighted) do if x.e.player then hw += x.w else bw += x.w end end
		local cap = BotAI.HUMAN_SHARE_MAX
		if hw > 0 and bw > 0 and hw / (hw + bw) > cap then
			local k = (cap * bw) / ((1 - cap) * hw)
			for _, x in ipairs(weighted) do if x.e.player then x.w *= k end end
			total = bw + hw * k
		end
	end
	local roll = rng:NextNumber() * total
	for _, x in ipairs(weighted) do
		roll -= x.w
		if roll <= 0 then return x.e end
	end
	return weighted[#weighted].e
end

------------------------------------------------------------------------------------------------------------------
-- items
------------------------------------------------------------------------------------------------------------------
function BotAI.heldTools(model)
	local list = {}
	for _, c in ipairs({ model, backpackOf(model, false) or false }) do
		if c then
			for _, t in ipairs(c:GetChildren()) do
				if t:IsA("Tool") and BotAI.ITEMS[t.Name] then table.insert(list, t) end
			end
		end
	end
	return list
end

-- Which held item would a beginner reach for right now? Returns tool, reason ("fit" | "waste") or nil.
-- ctx = { dist = distance to target or nil, hitRecently = bool, enemyClose = bool, myEdge = rim distance,
--         cooldownOk = function(name) }
function BotAI.chooseItem(tools, ctx, pers, r)
	r = r or rng
	if #tools == 0 then return nil end
	if r:NextNumber() < pers.forgetChance then return nil end
	local fits = {}
	for _, t in ipairs(tools) do
		local info = BotAI.ITEMS[t.Name]
		local ok = ctx.cooldownOk == nil or ctx.cooldownOk(t.Name)
		if ok and info then
			local d = ctx.dist
			local good = false
			if info.use == "defend" then good = ctx.hitRecently or (d ~= nil and d < 10)
			elseif info.use == "self" then good = ctx.hitRecently or (d ~= nil and d < 14) or r:NextNumber() < 0.15
			elseif info.use == "leap" or info.use == "pad" or info.use == "grapple" then good = false -- only used by their own plans (v107: Jump Pad hop, v111: Grappling Hook)
			elseif info.use == "gust" then good = d ~= nil and d <= (info.range or 15) -- v111 Wind Fan: only when someone's close
			elseif info.use == "zap" then good = d ~= nil and d <= (info.range or 40) -- v112 Lightning Staff / Magnet: point at them
			elseif info.use == "pulse" then good = d ~= nil and d <= (info.range or 11) -- v113 Thunder Drum: when they're close
			elseif info.use == "rocket" then good = d ~= nil and d >= 8 and d <= (info.range or 20) -- v116 Rocket Boots: slam onto them
			elseif info.use == "plow" then good = d ~= nil and d <= (info.range or 10) -- v121 Umbrella: open it and walk into them
			elseif info.use == "remote" then good = d ~= nil and d <= (info.range or 38) and (t:GetAttribute("SOPBeaconDown") or (ctx.myEdge == nil or ctx.myEdge > 6)) -- v123: drop the beacon away from our own edge, then beam them over
			elseif info.use == "lantern" then good = d ~= nil and d <= (info.range or 20) and (ctx.hitRecently or r:NextNumber() < 0.5) -- v125 Lantern
			elseif info.use == "jet" then good = false -- v121 Jetpack: saves the bot when it's knocked off (recovery above)
			elseif info.use == "cloud" or info.use == "rewind" then good = false -- v115: only to save ourselves (recovery above)
			elseif info.use == "decoy" then good = ctx.hitRecently or (d ~= nil and d < 30) -- v114 Decoy: when someone's coming for us
			elseif info.use == "cannon" then good = d ~= nil and d >= 18 and d <= (info.range or 100) -- v114 Cannon: someone in range, not on top of us
			elseif info.use == "mirror" then good = d ~= nil and d >= 14 and d <= 90 and (ctx.hitRecently or r:NextNumber() < 0.3) -- v112 Mirror Shield vs shooters
			elseif info.use == "portal" then good = d ~= nil and d > 30 and r:NextNumber() < 0.4 -- v112 Portal Pads: a way over to them
			elseif info.use == "swap" then good = d ~= nil and d <= info.range and ((ctx.myEdge ~= nil and ctx.myEdge < 8) or r:NextNumber() < 0.35)
			elseif d ~= nil then good = d <= info.range and d >= (info.min or 0) end
			if good then table.insert(fits, t) end
		end
	end
	-- beginners: sometimes grab the wrong thing or waste one
	if r:NextNumber() < pers.wasteChance then
		local pool = {}
		for _, t in ipairs(tools) do
			local u = BotAI.ITEMS[t.Name].use
			local inf2 = BotAI.ITEMS[t.Name]
			local tooClose = inf2.use == "ranged" and ctx.dist ~= nil and ctx.dist < (inf2.min or 0) -- v244: never lob one at our own feet
			if u ~= "leap" and u ~= "pad" and u ~= "grapple" and u ~= "jet" and not tooClose and (ctx.cooldownOk == nil or ctx.cooldownOk(t.Name)) then table.insert(pool, t) end
		end
		if #pool > 0 then return pool[r:NextInteger(1, #pool)], "waste" end
	end
	if #fits == 0 then return nil end
	-- they don't always pick the best one; pick any fitting item. v244: the bot's favourite kind counts double, and the
	-- item it used last counts less (people mix it up instead of spamming one thing)
	local total, w = 0, {}
	for i, t in ipairs(fits) do
		local info = BotAI.ITEMS[t.Name]
		local wt = 1
		if pers.favUse and info.use == pers.favUse then wt *= 2 end
		if pers.lastItem and info.id == pers.lastItem and #fits > 1 then wt *= 0.4 end
		w[i] = wt; total += wt
	end
	local x = r:NextNumber() * total
	for i, t in ipairs(fits) do
		x -= w[i]
		if x <= 0 then return t, "fit" end
	end
	return fits[#fits], "fit"
end

-- yaw error in degrees for an aimed item: skill 0.2 -> sd ~40°, 0.45 -> sd ~28°; plus a habit of over/under-turning
function BotAI.aimError(pers, r)
	r = r or rng
	local u1, u2 = math.max(r:NextNumber(), 1e-6), r:NextNumber()
	local g = math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2)
	return g * (1 - pers.skill) * 50 + (r:NextNumber() < 0.15 and (r:NextNumber() < 0.5 and -25 or 25) or 0)
end

------------------------------------------------------------------------------------------------------------------
-- the brain
------------------------------------------------------------------------------------------------------------------
local function setupAnimations(hum)
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then animator = Instance.new("Animator") animator.Parent = hum end
	local tracks = {}
	for name, id in pairs(ANIM_IDS) do
		local ok, track = pcall(function()
			local a = Instance.new("Animation")
			a.AnimationId = id
			return animator:LoadAnimation(a)
		end)
		if ok and track then
			track.Looped = (name ~= "jump")
			track.Priority = (name == "idle") and Enum.AnimationPriority.Idle
				or (name == "tool") and Enum.AnimationPriority.Action or Enum.AnimationPriority.Movement
			tracks[name] = track
		end
	end
	return tracks
end

local function playBase(tracks, state, name, speedScale)
	local tr = tracks[name]
	if not tr then return end
	if state.anim ~= name then
		state.anim = name
		for k, t in pairs(tracks) do
			if k ~= "tool" and k ~= name and t.IsPlaying then t:Stop(0.2) end
		end
		tr:Play(0.2)
	end
	if speedScale then tr:AdjustSpeed(speedScale) end
end

-- v68: a bot's brain that errors is restarted (up to 3 times) instead of leaving the bot standing still for the round.
-- Every bot runs its own brain, so one bot's error never stops the others.
local brain
function BotAI.start(model, isRestart)
	if model:GetAttribute("BotAIRunning") then return end
	model:SetAttribute("BotAIRunning", true)
	task.spawn(function()
		local ok, err = xpcall(brain, debug.traceback, model, isRestart)
		if ok then return end
		local n = (model:GetAttribute("BotAIRestarts") or 0) + 1
		warn("[BotAI] v68: brain error (restart " .. n .. "): " .. tostring(err))
		pcall(function() model:SetAttribute("BotAIRunning", nil) end)
		local hum = model:FindFirstChildOfClass("Humanoid")
		if n <= 3 and model.Parent and hum and hum.Health > 0 then
			model:SetAttribute("BotAIRestarts", n)
			task.delay(1, function()
				if model.Parent and hum.Parent and hum.Health > 0 then BotAI.start(model, true) end
			end)
		end
	end)
end

brain = function(model, isRestart)
	do
		local root = model:FindFirstChild("HumanoidRootPart")
		local hum = model:FindFirstChildOfClass("Humanoid")
		if not root or not hum then return end
		local pers = BotAI.makePersonality()
		model:SetAttribute("BotStyle", pers.style)
		model:SetAttribute("BotSkill", math.floor(pers.skill * 100) / 100)
		if BotChat and not isRestart then
			pcall(BotChat.register, model)
			task.delay(rand(1, 6), function() if model.Parent then say(model, "start") end end)
		end
		local lastHitSeen = model:GetAttribute("LastHitTime")
		local saidFall = false
		local featherTried, featherEnd, featherFlaps, nextFlap = false, 0, 0, 0 -- v106 Feather recovery
		local nextPadCheck = os.clock() + 3 -- v107 Jump Pad hop
		local nextHazCheck = os.clock() + 1 -- v200: own armed traps
		local nextZoneCheck = os.clock() + rand(15, 40) -- v231: zoning out now and then
		local zonedUntil = 0
		local quickShotUsed = false -- v231: one quicker shot after arriving at the rim with someone in range
		local nextThreatCheck = os.clock() + 1 -- v231: someone aiming at us while we stand near the rim
		local nextFollow = 0 -- v231: keep walking up to a target on our own pillar
		local bornAt = os.clock() -- v961
		local blunderUntil = 0 -- v961: walking right off the edge (no edge guard / recovery while this runs)

		local tracks = setupAnimations(hum)
		local animState = {}
		local held = nil            -- the Tool in hand
		local path, pathIdx, pathDeadline = nil, 0, 0
		local plan, planUntil = "idle", os.clock() + rand(0.3, 1.5) -- first beat: look around like a person loading in
		local target, retargetAt = nil, 0
		local nextThought = os.clock() + rand(1.5, 3.5)
		local pending = nil         -- an action waiting out its reaction delay
		local lastPos, stuckSince = root.Position, os.clock()
		local stuckCount, lastStuckAt = 0, 0 -- v244: unstick
		local nextHopCheck = 0
		local hesitateUntil = 0
		local nextEquipCheck = os.clock() + rand(1, 2)
		local resumeAfterHesitate = false
		local recovering = false
		local myCooldowns = {}
		local myPortalSpot = nil -- v112: where this bot's first portal went
		local CD = {} -- v96: from ItemDefs
		for _, inf in pairs(BotAI.ITEMS) do CD[inf.id] = inf.def.cooldown or 1 end

		local function myPillar() return BotAI.pillarAt(root.Position) end

		local function setSpeed(s)
			if CombatUtil then CombatUtil.setBase(hum, s) else hum.WalkSpeed = s end
		end

		local clumsyAbout = setmetatable({}, { __mode = "k" }) -- v200: own hazards this bot forgot about (until a time)
		local function skipSet()
			local now0, s = os.clock(), {}
			for k, untilT in pairs(clumsyAbout) do if untilT > now0 then s[k] = true end end
			return s
		end
		local function walkTo(goal)
			path = BotAI.curvedPath(root.Position, goal)
			do -- v200: walk around our own armed traps (a clumsy moment and we forget one for a few seconds)
				local hz = BotAI.ownHazards(model)
				if #hz > 0 then
					for _, h in ipairs(hz) do
						if clumsyAbout[h.key] == nil and chance(pers.clumsy or 0) then clumsyAbout[h.key] = os.clock() + rand(3, 6) end
						if clumsyAbout[h.key] == nil then clumsyAbout[h.key] = 0 end
					end
					path = BotAI.avoidPath(root.Position, path, hz, skipSet())
				end
			end
			pathIdx = 1
			pathDeadline = os.clock() + 2.5
			hum:MoveTo(path[1])
		end
		local function stopWalking()
			path = nil
			resumeAfterHesitate = false
			hum:MoveTo(root.Position)
		end

		-- turn toward a direction over ~0.25 s (not an instant snap)
		local function turnToward(dir, valid)
			if valid and not valid() then return false end
			dir = flat(dir)
			if dir.Magnitude < 0.05 then return end
			dir = dir.Unit
			hum.AutoRotate = false
			local start = flat(root.CFrame.LookVector)
			if start.Magnitude < 0.05 then start = dir end
			for i = 1, 5 do
				if valid and not valid() then return false end
				if not root.Parent then break end
				local v = start:Lerp(dir, i / 5)
				if v.Magnitude > 0.01 then root.CFrame = CFrame.lookAt(root.Position, root.Position + v.Unit) end
				task.wait(0.05)
			end
			if valid and not valid() then return false end
			return true
		end

		local function equip(tool)
			if held == tool and tool.Parent == model then return end
			-- Nov 12 (ShieldBarrierNov12): a bot holding its Shield wall up keeps it up until the hold ends (swapping lowered it at once)
			if model:GetAttribute("SOPBarrierUp") == true and held and held.Parent == model and held ~= tool then
				local sw = game:GetService("ReplicatedStorage"):FindFirstChild("ShieldBarrierNov12")
				if sw and sw.Value then return end
			end
			local bp = backpackOf(model, true)
			for _, c in ipairs(model:GetChildren()) do
				if c:IsA("Tool") and c ~= tool then if bp then c.Parent = bp else c:Destroy() end end
			end
			pcall(function() hum:EquipTool(tool) end)
			if tool.Parent ~= model then tool.Parent = model end
			held = tool
			-- v96: item tools have their own hold animations (ItemHandler plays them on the bot); the stock tool pose only for others
			if not BotAI.ITEMS[tool.Name] and tracks.tool and not tracks.tool.IsPlaying then tracks.tool:Play(0.2) end
			if BotAI.ITEMS[tool.Name] and tracks.tool and tracks.tool.IsPlaying then tracks.tool:Stop(0.2) end
			-- debug counters (read by the live check): equips per bot and per server
			model:SetAttribute("BotEquips", (model:GetAttribute("BotEquips") or 0) + 1)
			SSS:SetAttribute("BotEquipsTotal", (SSS:GetAttribute("BotEquipsTotal") or 0) + 1)
		end

		-- v283: the lab weapons' own animations on the bot (ids from ItemDefs.Anims, the same ones a player's client plays)
		local labTracks = {}
		local function labAnim(name, fade)
			if type(name) ~= "string" or not ItemDefs or not ItemDefs.Anims then return nil end
			local rig = (hum.RigType == Enum.HumanoidRigType.R6) and "R6" or "R15"
			local idv = ItemDefs.Anims[rig] and ItemDefs.Anims[rig][name]
			if not idv then return nil end
			local key = rig .. ":" .. name
			local tr = labTracks[key]
			if tr == nil then
				local animator = hum:FindFirstChildOfClass("Animator")
				if not animator then return nil end
				local okL, t = pcall(function()
					local a = Instance.new("Animation")
					a.AnimationId = idv
					return animator:LoadAnimation(a)
				end)
				tr = (okL and t) or false
				labTracks[key] = tr
			end
			if tr then pcall(function() tr:Play(fade or 0.06) end) end
			return tr or nil
		end
		local function labStop(name)
			for key, tr in pairs(labTracks) do
				if tr and string.sub(key, -#tostring(name) - 1) == ":" .. tostring(name) then pcall(function() tr:Stop(0.08) end) end
			end
		end

		-- v96: every item is used the way a player uses it (draw + aim an arc, swing, drink, point a swap), through the same
		-- server code (ItemHandler.perform via BotUseItem). Beginner aim: a small random error on top of a correct arc.
		local function useTool(tool, aimAt, forceAim)
			local info = BotAI.ITEMS[tool.Name]
			if not info or not BotUseItem then return false end
			equip(tool)
			task.wait(rand(0.25, 0.7)) -- switching to the item, like a thumb finding the slot
			if chance(pers.fumble or 0) then task.wait(rand(0.25, 0.7)) end -- v244: "wait, which one was it" (only ever slower)
			if not (model.Parent and hum.Health > 0) or model:GetAttribute("Frozen") then return false end
			local def = info.def
			local head = model:FindFirstChild("Head") or root
			local function face(pos)
				local dir = flat(pos - root.Position)
				if dir.Magnitude > 0.1 then turnToward(dir) end
			end
			local ok, used
			-- v961: is the one we're going after a real player? (they get extra misses / hesitation below)
			local vsHuman = target ~= nil and target.player ~= nil and not target.isDecoy
			local function humanJitter()
				if vsHuman and chance(BotAI.HUMAN_MISS) then
					return (chance(0.5) and -1 or 1) * rand(BotAI.HUMAN_MISS_DEG[1], BotAI.HUMAN_MISS_DEG[2])
				end
				return 0
			end
			-- v104 Smoke Bomb: a bot in a smoke cloud (or aiming at someone in one) can't see to shoot
			local function smoky(m) return m ~= nil and (m:GetAttribute("InSmokeUntil") or 0) > os.clock() end
			if info.use == "ranged" and aimAt and (smoky(model) or smoky(target and target.model)) then return false end
			if (info.use == "ranged" or info.use == "zap") and (model:GetAttribute("SOPInkUntil") or 0) > os.clock() then return false end -- v120: inked = can't aim
			if target and (target.model:GetAttribute("SOPGhostUntil") or 0) > os.clock() then return false end -- v120: lost them
			if (info.use == "ranged" or info.use == "portal") and aimAt and Ballistics then
				face(aimAt)
				-- v110: the server says no to a draw it couldn't fire (e.g. the Boomerang is still out): back off a moment
				local okS, started = pcall(function() return BotUseItem:Invoke(model, info.id, { phase = "start" }) end)
				if not (okS and started) then
					myCooldowns[info.id] = os.clock() - (CD[info.id] or 1) + 1.5
					-- v277: face() above turned AutoRotate off; this early return skipped the restore at the end of useTool, so
					-- after a refused draw the bot walked without turning toward where it went (sliding sideways / backwards)
					task.delay(rand(0.2, 0.5), function() if hum.Parent then hum.AutoRotate = true end end)
					return false
				end
				local dist = (aimAt - root.Position).Magnitude
				local bmin, bmax = (def.bot and def.bot.minCharge) or 0.5, (def.bot and def.bot.maxCharge) or 1
				local charge = math.clamp(rand(bmin, bmax) + (dist > 90 and 0.25 or 0), bmin, 1)
				task.wait((def.chargeTime or 0.6) * charge + rand(0.05, 0.35)) -- drawing, then a beat to "aim"
				if not (model.Parent and hum.Health > 0) or model:GetAttribute("Frozen") then
					BotUseItem:Invoke(model, info.id, { phase = "cancel" })
					task.delay(rand(0.2, 0.5), function() if hum.Parent then hum.AutoRotate = true end end) -- v277: same as above
					return false
				end
				local tgtPos = (target and target.root.Parent and target.root.Position) or aimAt
				if def.proj.onHit == "portal" then
					-- v112 Portal Pads: the first one a few steps ahead, the second over by the target; then walk into the first
					local fwd = flat(tgtPos - root.Position)
					fwd = fwd.Magnitude > 0.1 and fwd.Unit or flat(root.CFrame.LookVector)
					if (tool:GetAttribute("Uses") or 2) >= 2 or not myPortalSpot then
						local spot = root.Position + fwd * 7 - Vector3.new(0, 2.5, 0)
						if groundBelow(spot + Vector3.new(0, 3, 0)) then tgtPos = spot myPortalSpot = spot end
					else
						tgtPos = tgtPos - Vector3.new(0, 2.5, 0)
					end
				end
				local look = flat(tgtPos - root.Position)
				local origin = head.Position + Vector3.new(0, 0.3, 0) + (look.Magnitude > 0.1 and look.Unit * 1.2 or Vector3.zero)
				-- v101: left-hand Bow / Slingshot shots leave from just in front of the bow, like a player's
				local heldTool = model:FindFirstChildOfClass("Tool")
				local nock = heldTool and heldTool:FindFirstChild("HoldRoot") and heldTool.HoldRoot:FindFirstChild("Nock")
				if nock and nock:IsA("Attachment") and look.Magnitude > 0.1 then
					local rest = nock:GetAttribute("Rest")
					local o2 = (typeof(rest) == "Vector3" and nock.Parent.CFrame:PointToWorldSpace(Vector3.new(0, rest.Y, 0)) or nock.WorldPosition) + look.Unit * 0.6
					if (o2 - head.Position).Magnitude < 6 then origin = o2 end
				end
				local speed, dir
				if def.proj.path == "boomerang" then
					-- v107 Boomerang: throw it just far enough, a little to the left (it curves right), so the far end of the
					-- loop passes through them
					local to = tgtPos - origin
					local fl = Vector3.new(to.X, 0, to.Z)
					local dist = fl.Magnitude
					local c = math.clamp(((dist + 1.5) - def.proj.speedMin) / math.max(def.proj.speedMax - def.proj.speedMin, 1), 0, 1)
					charge = math.max(def.minCharge or 0, c ^ (1 / 0.85))
					speed = Ballistics.speedFor(def.proj, charge)
					local f = dist > 0.1 and fl.Unit or flat(root.CFrame.LookVector)
					if f.Magnitude < 0.1 then f = Vector3.new(0, 0, -1) end
					local lean = math.atan2((def.proj.bulge or 6) * 0.86, math.max(speed, 1))
					f = CFrame.Angles(0, lean, 0) * f
					dir = (f + Vector3.new(0, math.clamp(to.Y / math.max(dist, 1), -0.35, 0.35), 0)).Unit
				else
					speed = Ballistics.speedFor(def.proj, charge)
					-- v194: same per-item flight table as players (Defs.Ballistics). A beginner bot aims at the body and
					-- guesses the drop itself (lead 1 = perfect); guns / rockets (gravity 0) are just a straight line
					local lead = math.clamp(0.95 + gauss() * 0.16 * (1.25 - (pers.skill or 0.5)), 0.6, 1.15)
					if Ballistics.botDir then
						dir = Ballistics.botDir(def.proj, origin, tgtPos + Vector3.new(0, 0.5, 0), speed, lead)
					else
						dir = Ballistics.solve(origin, tgtPos + Vector3.new(0, 0.5, 0), speed, def.proj.gravity)
					end
				end
				if not dir then dir = (look.Unit + Vector3.new(0, 0.85, 0)).Unit end
				local miss = chance(0.15) and (chance(0.5) and -6 or 6) or 0
				if vsHuman and chance(BotAI.HUMAN_MISS) then -- v961: shots at real players miss more
					miss += (chance(0.5) and -1 or 1) * rand(BotAI.HUMAN_MISS_DEG[1], BotAI.HUMAN_MISS_DEG[2])
				end
				dir = Ballistics.jitter(dir, gauss() * (1 - pers.skill) * 9 + miss, gauss() * (1 - pers.skill) * 5)
				ok, used = pcall(function() return BotUseItem:Invoke(model, info.id, { phase = "fire", origin = origin, dir = dir, charge = charge }) end)
				if not (ok and used) then
					-- v110: a refused release (died, round over, smoke...) puts the draw away instead of freezing in the pose
					pcall(function() BotUseItem:Invoke(model, info.id, { phase = "cancel" }) end)
					myCooldowns[info.id] = os.clock() - (CD[info.id] or 1) + 1.0
				elseif def.proj.path == "boomerang" then
					-- v110: don't think about the Boomerang again until it's back in the hand
					local back = Ballistics.boomerangTime and Ballistics.boomerangTime(speed) or 2
					myCooldowns[info.id] = os.clock() + math.max(0, back - (CD[info.id] or 1)) + 0.2
				end
			elseif info.use == "melee" then
				if aimAt then face(aimAt) end
				if vsHuman and chance(BotAI.HUMAN_WHIFF) then
					-- v961: vs a real player a beginner often hesitates (no swing at all) or swings late at where they WERE
					if chance(0.5) then
						model:SetAttribute("BotHesitations", (model:GetAttribute("BotHesitations") or 0) + 1)
						task.delay(rand(0.2, 0.5), function() if hum.Parent then hum.AutoRotate = true end end)
						myCooldowns[info.id] = os.clock() - (CD[info.id] or 1) + 1.0
						return false
					end
					task.wait(rand(0.5, 1.0))
					if not (model.Parent and hum.Health > 0) or model:GetAttribute("Frozen") then return false end
				end
				local lab = def.kind == "lab" and def.lab or nil
				if lab and lab.mech == "thunderbat" then
					-- v283: the Thunder Bat is charged like a player charges it (start, hold, let go); now and then a full
					-- charge (the lightning). Before, a bot always swung it uncharged (the server's 0.7 default).
					local okS, started = pcall(function() return BotUseItem:Invoke(model, info.id, { phase = "start" }) end)
					if okS and started then
						labAnim(def.anims.charge, 0.1)
						local charge = chance(0.35) and 1 or rand(0.45, 0.9)
						task.wait((lab.chargeTime or 0.9) * charge + rand(0.05, 0.2))
						labStop(def.anims.charge)
						if not (model.Parent and hum.Health > 0) or model:GetAttribute("Frozen") then
							pcall(function() BotUseItem:Invoke(model, info.id, { phase = "cancel" }) end)
							task.delay(rand(0.2, 0.5), function() if hum.Parent then hum.AutoRotate = true end end)
							myCooldowns[info.id] = os.clock() - (CD[info.id] or 1) + 1.0
							return false
						end
						ok, used = pcall(function() return BotUseItem:Invoke(model, info.id, { phase = "release", dir = root.CFrame.LookVector, charge = charge }) end)
						if not (ok and used) then pcall(function() BotUseItem:Invoke(model, info.id, { phase = "cancel" }) end) end
					else
						ok, used = okS, false
					end
				else
					ok, used = pcall(function() return BotUseItem:Invoke(model, info.id, { phase = "swing", dir = root.CFrame.LookVector }) end)
				end
				if ok and used and lab then
					-- v283: the lab weapons' server code plays no bot animation (a player's own client plays the swing for
					-- them), so the bot attacked with its arm still: the bot's body plays the weapon's own swing here
					local sw = def.anims and def.anims.swing
					labAnim(type(sw) == "table" and sw[1] or sw)
					if lab.mech == "comet" and def.anims.slam and model:GetAttribute("LabLeaping") then
						task.spawn(function() -- the Comet Gauntlet: the crash pose when it lands
							local t0 = os.clock()
							while model.Parent and model:GetAttribute("LabLeaping") and os.clock() - t0 < 3 do task.wait(0.05) end
							if model.Parent and hum.Health > 0 then labStop(type(sw) == "table" and sw[1] or sw) labAnim(def.anims.slam, 0.02) end
						end)
					end
				end
			elseif info.use == "gust" then -- v111 Wind Fan: face them and switch it on
				local tgtPos = (target and target.root.Parent and target.root.Position) or aimAt
				if not tgtPos then return false end
				face(tgtPos)
				local d = flat(tgtPos - root.Position)
				local dir = d.Magnitude > 0.1 and Ballistics and Ballistics.jitter(d.Unit, gauss() * (1 - pers.skill) * 10 + humanJitter(), 0) or root.CFrame.LookVector
				ok, used = pcall(function() return BotUseItem:Invoke(model, info.id, { phase = "use", dir = dir }) end)
			elseif info.use == "swap" or info.use == "zap" then
				local tgtPos = (target and target.root.Parent and target.root.Position) or aimAt
				if not tgtPos then return false end
				face(tgtPos)
				local d = (tgtPos - head.Position)
				local dir = d.Magnitude > 0.1 and Ballistics and Ballistics.jitter(d.Unit, gauss() * (1 - pers.skill) * 6 + humanJitter(), gauss() * 2) or root.CFrame.LookVector
				ok, used = pcall(function() return BotUseItem:Invoke(model, info.id, { phase = "use", dir = dir }) end)
			else
                if info.use == "pulse" and def.lab and def.lab.mech == "r20_fan" and aimAt then
                    local function fanValid()
                        return model.Parent == Workspace:FindFirstChild("Bots")
                            and root.Parent == model and hum.Parent == model and hum.Health > 0
                            and model:FindFirstChild("HumanoidRootPart") == root
                            and model:FindFirstChildOfClass("Humanoid") == hum
                            and not model:GetAttribute("Frozen") and root.Anchored ~= true
                            and (model:GetAttribute("SOPFrozenUntil") or 0) <= os.clock()
                            and (model:GetAttribute("SOPTimeStopUntil") or 0) <= os.clock()
                            and type(model:GetAttribute("ChronosStasis")) ~= "number"
                            and tool.Parent == model and not tool:GetAttribute("UsedUp")
                    end
                    local direction = flat(aimAt - root.Position)
                    if not fanValid() or turnToward(direction, fanValid) == false or not fanValid() then
                        if hum.Parent == model then hum.AutoRotate = true end
                        return false
                    end
                end
				if (info.use == "mirror" or info.use == "cannon" or info.use == "rocket" or info.use == "plow") and aimAt then face(aimAt) end -- v112: the mirror faces the shooter (v114: + cannon)
				ok, used = pcall(function() return BotUseItem:Invoke(model, info.id, { phase = "use" }) end)
				if ok and used and info.use == "plow" and target and target.root.Parent then -- v121: umbrella up, charge at them
					local tr = target.root
					task.spawn(function()
						for _ = 1, 8 do
							if not (model.Parent and hum.Health > 0 and tr.Parent) then break end
							local dd = tr.Position - root.Position
							if dd.Magnitude > 14 or dd.Y < -3 then hum:MoveTo(root.Position) break end -- never chase them off the edge
							hum:MoveTo(tr.Position)
							task.wait(0.45)
						end
					end)
				end
			end
			task.delay(rand(0.2, 0.5), function() if hum.Parent then hum.AutoRotate = true end end)
			if not (ok and used) and info.use ~= "ranged" then
				myCooldowns[info.id] = os.clock() - (CD[info.id] or 1) + 1.0 -- v110: refused: try something else first
			end
			if ok and used and def.proj and def.proj.onHit == "portal" and (tool:GetAttribute("Uses") or 0) <= 0 and myPortalSpot then
				-- both portals are down: step into the near one
				local spot = myPortalSpot
				myPortalSpot = nil
				task.delay(rand(0.4, 0.9), function() if model.Parent and hum.Health > 0 then hum:MoveTo(spot + Vector3.new(0, 2.5, 0)) end end)
			end
			if ok and used then
                -- Lab handlers do not animate bots. Melee already plays its swing above (including charge/slam).
                -- Other successful lab uses need the same definition-owned swing as the player, once only.
                if def.kind == "lab" and info.use ~= "melee" then
                    local sw = def.anims and def.anims.swing
                    labAnim(type(sw) == "table" and sw[1] or sw)
                end
				pers.lastItem = info.id -- v244: mix it up next time
				if not (myCooldowns[info.id] and myCooldowns[info.id] > os.clock()) then myCooldowns[info.id] = os.clock() end
				model:SetAttribute("BotUses", (model:GetAttribute("BotUses") or 0) + 1)
				SSS:SetAttribute("BotUsesTotal", (SSS:GetAttribute("BotUsesTotal") or 0) + 1)
				-- did that knock someone off? (a person would notice a couple of seconds later)
				local tgt = target
				if tgt and BotChat then
					task.delay(2.5, function()
						local tp = BotAI.pillarAt(tgt.root.Position)
						if not tgt.model.Parent or tgt.hum.Health <= 0 or (tp and tgt.root.Position.Y < tp.top - 10) then say(model, "knock") end
					end)
				end
			end
			return ok and used
		end

		-- v111 Grappling Hook: draw and fire the claw at a spot (a pillar rim); the server reels the bot in
		local function grappleAt(tool, spot)
			local info = BotAI.ITEMS[tool.Name]
			if not (info and BotUseItem and Ballistics) then return false end
			equip(tool)
			local okS, started = pcall(function() return BotUseItem:Invoke(model, info.id, { phase = "start" }) end)
			if not (okS and started) then return false end
			task.wait((info.def.chargeTime or 0.3) + rand(0.05, 0.2))
			if not (model.Parent and hum.Health > 0) then return false end
			local head = model:FindFirstChild("Head") or root
			local origin = head.Position + Vector3.new(0, 0.3, 0)
			local speed = Ballistics.speedFor(info.def.proj, 1)
			local dir = Ballistics.solve(origin, spot, speed, info.def.proj.gravity) or (spot - origin).Unit
			dir = Ballistics.jitter(dir, gauss() * (1 - pers.skill) * 3, gauss() * (1 - pers.skill) * 2)
			local ok, used = pcall(function() return BotUseItem:Invoke(model, info.id, { phase = "fire", origin = origin, dir = dir, charge = 1 }) end)
			if not (ok and used) then pcall(function() BotUseItem:Invoke(model, info.id, { phase = "cancel" }) end) return false end
			myCooldowns[info.id] = os.clock()
			model:SetAttribute("BotUses", (model:GetAttribute("BotUses") or 0) + 1)
			return true
		end

		local function cooldownOk(name)
			local info = BotAI.ITEMS[name]
			local t = info and myCooldowns[info.id]
			return not t or os.clock() - t >= (CD[info.id] or 5)
		end

		local function choosePlan(pl, list)
			local r = rng:NextNumber()
			quickShotUsed = false
			local loot = Workspace:FindFirstChild("CenterLoot")
			local y = root.Position.Y
			if loot and loot:IsA("BasePart") and chance(0.15) then
				-- go have a look at the centre loot (they can't jump that far, so they stop at the rim and stare)
				plan = "loot"; planUntil = os.clock() + rand(3, 6)
				walkTo(BotAI.edgePointToward(pl, loot.Position, pers.edgeMargin + 1, y))
			elseif target and r < (pers.style == "aggressive" and 0.85 or pers.style == "cautious" and 0.65 or 0.6) then
				plan = "engage"; planUntil = os.clock() + rand(5, 10)
				if BotAI.pillarAt(target.root.Position) == pl and target.root.Position.Y > pl.top - 3 then
					-- v231: they're on OUR pillar: walk right up to them (stopping a step short, a bit off to one side)
					walkTo(BotAI.approachPoint(pl, root.Position, target.root.Position, pers.edgeMargin * 0.6, y))
				else
					walkTo(BotAI.edgePointToward(pl, target.root.Position, pers.edgeMargin, y))
				end
			elseif r < (BotAI.POLISH11() and 0.55 or 0.9) then -- v(Nov 11 polish): with nobody to go after, stand around more often (was 90% walking)
				plan = "wander"; planUntil = os.clock() + rand(2.5, 6)
				if os.clock() - bornAt > BotAI.BLUNDER_GRACE and chance(pers.blunder or 0) and script:GetAttribute("SOPDisableDeliberateWalkoffs") ~= true then
					-- v961: a distracted kid walks right off their own pillar now and then
					local goal = BotAI.blunderPoint(pl, y)
					blunderUntil = os.clock() + 4
					zonedUntil = blunderUntil
					model:SetAttribute("BotBlunders", (model:GetAttribute("BotBlunders") or 0) + 1)
					setSpeed(BotAI.BASE_SPEED)
					path = { goal }; pathIdx = 1; pathDeadline = os.clock() + 4
					hum:MoveTo(goal)
					return
				end
				walkTo(BotAI.safePoint(pl, pers.edgeMargin, y, chance(0.6) and root.Position or nil, 14))
				if chance(0.25) then setSpeed(rand(11, 14)) else setSpeed(BotAI.BASE_SPEED) end
			else
				plan = "idle"; planUntil = os.clock() + (BotAI.POLISH11() and rand(1.8, 4.5) or rand(0.8, 2.5)) -- v(Nov 11 polish)
				stopWalking()
			end
		end

		while model.Parent and root.Parent and hum.Parent and hum.Health > 0 do
			local now = os.clock()
			local vel = root.AssemblyLinearVelocity
			local hspeed = flat(vel).Magnitude

			-- animation follows what the body is actually doing
			local st = hum:GetState()
			if st == Enum.HumanoidStateType.Freefall then playBase(tracks, animState, "fall")
			elseif st == Enum.HumanoidStateType.Jumping then playBase(tracks, animState, "jump")
			elseif hspeed > 1.2 then
				if hspeed > 10 then playBase(tracks, animState, "run", hspeed / 16) else playBase(tracks, animState, "walk", hspeed / 8) end
			else playBase(tracks, animState, "idle") end

			if model:GetAttribute("Frozen") or (CombatUtil and CombatUtil.hasMod(hum, "freeze")) then
				pending = nil
				task.wait(0.3)
				continue
			end
			if model:GetAttribute("SOPRedLightUntil") and (model:GetAttribute("SOPRedLightCalm") or 0) < 0.8 then -- v125 Whistle: freeze (most bots)
				if model:GetAttribute("SOPRedLightCalm") == nil then model:SetAttribute("SOPRedLightCalm", math.random()) end
				if (model:GetAttribute("SOPRedLightCalm") or 0) < 0.8 then
					pending = nil
					path = nil
					hum:Move(Vector3.zero, false)
					hum:MoveTo(root.Position)
					task.wait(0.2)
					continue
				end
			elseif not model:GetAttribute("SOPRedLightUntil") and model:GetAttribute("SOPRedLightCalm") ~= nil then
				model:SetAttribute("SOPRedLightCalm", nil)
			end
			if model:GetAttribute("SOPDizzyUntil") then -- v123 Sticky Hand: dizzy bots stumble about (a short random walk)
				pending = nil
				path = nil
				local ang = math.random() * math.pi * 2
				hum:Move(Vector3.new(math.cos(ang), 0, math.sin(ang)), false)
				task.wait(0.35)
				hum:Move(Vector3.zero, false)
				continue
			end

			local pl = myPillar()
			if not pl then task.wait(0.5) continue end

			-- v231: zone out for a few seconds now and then (reading chat, looking at the sky) like a real kid. Only when
			-- standing safely; edge safety and knock recovery still run.
			if now >= nextZoneCheck then
				nextZoneCheck = now + rand(25, 60)
				if chance(pers.zoneOut) and hum.FloorMaterial ~= Enum.Material.Air and BotAI.edgeDist(pl, root.Position) > pers.edgeMargin then
					zonedUntil = now + rand(1.5, 4)
					pending = nil
					stopWalking()
					plan = "idle"; planUntil = zonedUntil
				end
			end

			-- v106 Feather recovery: knocked off the pillar while holding a Feather? A player would pull it out and flap
			-- back, so a bot does too (after a short human reaction, and not every bot reacts in time). Same server code
			-- path (BotUseItem); the flaps are the same 3 mid-air hops a player gets.
			if st == Enum.HumanoidStateType.Freefall and BotAI.edgeDist(pl, root.Position) < -1
				and root.Position.Y < pl.top + 8 and root.Position.Y > pl.top - 45 then
				local fu = model:GetAttribute("FeatherUntil")
				local floating = (featherEnd > now and (fu ~= nil)) or model:GetAttribute("SOPBalloons") ~= nil -- v114: + Balloons
				if not floating and not featherTried then
					featherTried = true
					for _, t in ipairs(BotAI.heldTools(model)) do
						local inf = BotAI.ITEMS[t.Name]
						if inf and inf.id == "Feather" and chance(math.min(0.95, pers.recoverChance + 0.35)) then
							pending = nil
							task.wait(rand(0.12, 0.35)) -- "wait, I'm falling!"
							if not (model.Parent and hum.Health > 0) then break end
							equip(t)
							local ok2, used2 = pcall(function() return BotUseItem and BotUseItem:Invoke(model, "Feather", { phase = "use" }) end)
							if ok2 and used2 then
								featherEnd = os.clock() + (inf.def.duration or 7)
								featherFlaps = inf.def.flaps or 3
								nextFlap = os.clock() + 0.25
							end
							break
						end
					end
					-- v114: Balloons carry you back up (then the floating branch steers over the pillar)
					if featherEnd <= os.clock() and chance(math.min(0.95, pers.recoverChance + 0.3)) then
						for _, t in ipairs(BotAI.heldTools(model)) do
							local inf = BotAI.ITEMS[t.Name]
							if inf and (inf.id == "BalloonBunch" or inf.id == "Hourglass" or inf.id == "CloudJar") then -- v115: + rewind / a cloud under us
								pending = nil
								task.wait(rand(0.15, 0.4))
								if model.Parent and hum.Health > 0 then
									equip(t)
									local ok3, used3 = pcall(function() return BotUseItem and BotUseItem:Invoke(model, inf.id, { phase = "use" }) end)
									if ok3 and used3 then featherEnd = os.clock() + 0.5 end -- (blocks the grapple try below this tick)
								end
								break
							end
						end
					end
					-- v121: a Jetpack: blast back toward the pillar top (a second blast if still short)
					if featherEnd <= os.clock() and chance(math.min(0.95, pers.recoverChance + 0.3)) then
						for _, t in ipairs(BotAI.heldTools(model)) do
							local inf = BotAI.ITEMS[t.Name]
							if inf and inf.use == "jet" and cooldownOk(t.Name) then
								pending = nil
								task.wait(rand(0.12, 0.35))
								for blast = 1, 2 do
									if not (model.Parent and hum.Health > 0 and t.Parent) then break end
									if blast == 2 and (hum.FloorMaterial ~= Enum.Material.Air or BotAI.edgeDist(pl, root.Position) > 1) then break end
									equip(t)
									local to = Vector3.new(pl.cx, pl.top + 6, pl.cz) - root.Position
									local dir = to.Magnitude > 0.1 and to.Unit or Vector3.new(0, 1, 0)
									if dir.Y < 0.45 then dir = (Vector3.new(dir.X, 0, dir.Z).Unit * 0.89 + Vector3.new(0, 0.45, 0)).Unit end
									local okJ, usedJ = pcall(function() return BotUseItem and BotUseItem:Invoke(model, inf.id, { phase = "use", dir = dir }) end)
									if okJ and usedJ then featherEnd = os.clock() + 0.5 end
									task.wait(rand(0.95, 1.2))
								end
								break
							end
						end
					end
					-- v111: no Feather (or it didn't go)? a Grappling Hook back onto the rim saves you too
					if featherEnd <= os.clock() and chance(math.min(0.95, pers.recoverChance + 0.3)) then
						for _, t in ipairs(BotAI.heldTools(model)) do
							local inf = BotAI.ITEMS[t.Name]
							if inf and inf.use == "grapple" and cooldownOk(t.Name) then
								pending = nil
								task.wait(rand(0.15, 0.4))
								if model.Parent and hum.Health > 0 then
									local rim = BotAI.edgePointToward(pl, root.Position, 2.5, pl.top)
									if rim then grappleAt(t, rim) end
								end
								break
							end
						end
					end
				elseif floating then
					-- steer back over the pillar and flap when sinking below its top
					path = nil
					hum:MoveTo(Vector3.new(pl.cx, root.Position.Y, pl.cz))
					if featherEnd > now and featherFlaps > 0 and now >= nextFlap and root.Position.Y < pl.top + 1.5 then
						featherFlaps -= 1
						nextFlap = now + rand(0.45, 0.8)
						local v = root.AssemblyLinearVelocity
						local def = BotAI.ITEMS["Feather"] and BotAI.ITEMS["Feather"].def
						root.AssemblyLinearVelocity = Vector3.new(v.X, (def and def.flapSpeed) or 50, v.Z)
						model:SetAttribute("FeatherFlaps", featherFlaps)
					end
				end
			elseif hum.FloorMaterial ~= Enum.Material.Air then
				featherTried = false
			end
			-- chat moments (BotChat decides if anything is actually said; most of the time nothing is)
			local hitT = model:GetAttribute("LastHitTime")
			if hitT and hitT ~= lastHitSeen then
				lastHitSeen = hitT say(model, "hit")
				retargetAt = math.min(retargetAt, now + BotAI.reactDelay(pers)) -- v231: turn on whoever hit us
				if zonedUntil > now then zonedUntil = 0; planUntil = now + BotAI.reactDelay(pers) end -- a hit snaps you out of it
			end
			if not saidFall and root.Position.Y < pl.top - 10 then saidFall = true say(model, "fall") end
			-- v961: idle chat now comes from BotChat's own chatter loop (rate-limited server-wide), not from each brain
			local edge = BotAI.edgeDist(pl, root.Position)
			local onGround = hum.FloorMaterial ~= Enum.Material.Air

			-- knocked toward the rim? a person needs a moment, and not everyone reacts
			if onGround and edge < 4 and not recovering and hspeed > 6 and now >= blunderUntil and chance(pers.recoverChance) then
				recovering = true
				local back = Vector3.new(pl.cx, root.Position.Y, pl.cz)
				task.delay(BotAI.reactDelay(pers), function()
					if hum.Parent and hum.Health > 0 then plan = "recover" planUntil = os.clock() + 2 walkTo(back) end
					recovering = false
				end)
			end

			-- v200: standing in our own ARMED trap/zone? step out of it (unless this is a clumsy moment)
			if now >= nextHazCheck then
				nextHazCheck = now + 0.5
				local hz = BotAI.ownHazards(model)
				if #hz > 0 then
					for _, h in ipairs(hz) do
						if clumsyAbout[h.key] == nil then clumsyAbout[h.key] = chance(pers.clumsy or 0) and (now + rand(3, 6)) or 0 end
					end
					local out = BotAI.escapeOwn(root.Position, hz, skipSet())
					if out then
						plan = "avoid"; planUntil = now + 1.2
						path = { out }; pathIdx = 1; pathDeadline = now + 2
						hum:MoveTo(out)
					end
				end
			end

			-- never walk off on purpose: if a step would leave the ground, stop and turn back
			if onGround and path and hum.MoveDirection.Magnitude > 0.1 and now >= blunderUntil then
				local ahead = root.Position + hum.MoveDirection.Unit * 3
				if edge < 3.5 and not groundBelow(ahead) then
					stopWalking()
					hesitateUntil = now + rand(0.4, 1.0)
					plan = "idle"; planUntil = hesitateUntil + 0.2
				end
			end

			-- follow the current curved path; at the rim side, people slow down and hesitate
			if path and now >= hesitateUntil then
				if resumeAfterHesitate then resumeAfterHesitate = false; hum:MoveTo(path[pathIdx]) end
				local wp = path[pathIdx]
				if flat(wp - root.Position).Magnitude < 2.5 or now > pathDeadline then
					pathIdx += 1
					if pathIdx > #path then
						path = nil
					else
						local nxt = path[pathIdx]
						pathDeadline = now + 2.5
						if BotAI.edgeDist(pl, nxt) < pers.edgeMargin + 2 and chance(0.4) then
							hesitateUntil = now + rand(0.3, 1.1) -- "wait, is this the edge?"
							pathDeadline = hesitateUntil + 2.5
							resumeAfterHesitate = true
							hum:MoveTo(root.Position)
						else
							hum:MoveTo(nxt)
						end
					end
				end
			end

			-- little hops while moving, like a kid holding space now and then
			if now >= nextHopCheck then
				nextHopCheck = now + 1
				if onGround and hspeed > 4 and edge > 6 and chance(pers.jumpiness * (plan == "engage" and 2 or 1)) then
					hum.Jump = true
				end
			end
			-- v961: a random hop while standing around (people mash space)
			if plan == "idle" and onGround and not path and edge > 6 and chance(BotAI.IDLE_JUMP * BotAI.TICK * (BotAI.POLISH11() and 0.3 or 1)) then -- v(Nov 11 polish)
				hum.Jump = true
			end

			-- stuck detection: if we've barely moved while trying to walk, pick something new
			if (root.Position - lastPos).Magnitude > 1 then lastPos = root.Position; stuckSince = now end
			if path and now - stuckSince > 1.6 and onGround then
				-- v244: walking into something (another fighter, a rim ornament): step round it like a person instead of
				-- grinding against it; three times in 10 s -> head back to the middle of the pillar and think again
				if now - lastStuckAt > 10 then stuckCount = 0 end
				stuckCount += 1; lastStuckAt = now
				local blocked = hum.MoveDirection.Magnitude > 0.1 and hum.MoveDirection or flat((path[pathIdx] or path[#path] or root.Position) - root.Position)
				path = nil
				local side = stuckCount < 3 and BotAI.unstickPoint(pl, root.Position, blocked, pers.edgeMargin, rng) or nil
				if side then
					walkTo(side)
					if edge > 8 and chance(0.35) then hum.Jump = true end -- a little hop over whatever it was, never near the rim
				else
					stuckCount = 0
					walkTo(BotAI.safePoint(pl, pers.edgeMargin + 2, root.Position.Y, Vector3.new(pl.cx, root.Position.Y, pl.cz), 6))
				end
				plan = "wander"; planUntil = now + rand(1.0, 2.0)
				lastPos = root.Position; stuckSince = now
				model:SetAttribute("BotUnsticks", (model:GetAttribute("BotUnsticks") or 0) + 1)
			end

			-- spread attention: re-pick who we're watching every few seconds
			local list = nil
			-- v277: a target who just turned invisible (Phantom Phase, or a Ghost Potion: v120 "isn't seen") is lost at once.
			-- pickTarget / fighters() only skip them at the next re-pick (5-12 s later), so a bot already locked on kept
			-- walking up to and aiming at the invisible player; a shot it had queued at them is dropped too.
			local lostPhased = target ~= nil and (target.model:GetAttribute("Phased") == true or target.model:GetAttribute("FlashCloak") == true -- v527
				or (target.model:GetAttribute("SOPGhostUntil") or 0) > now)
			if lostPhased and pending and pending.target == target then pending = nil end
			if now >= retargetAt or lostPhased or not (target and target.model.Parent and target.hum.Health > 0) then
				list = fighters(model)
				target = BotAI.pickTarget(model, root.Position, list, target and target.model, pers)
				retargetAt = now + rand(5, 12)
				BotAI._targetOf[model] = target and target.model or nil
			end
			do -- v114: a decoy pulls our attention while it stands
				local dk = nearDecoy(model, root.Position)
				if dk and not (target and target.model == dk.model) then target = dk end
			end

			-- next plan when this one runs out
			if now >= planUntil and not path and now >= zonedUntil then choosePlan(pl, list) end

			-- v231: someone on our own pillar: keep walking up to them while engaging (they move, we follow)
			if plan == "engage" and now >= nextFollow and target and target.root.Parent and onGround then
				nextFollow = now + rand(0.8, 1.4)
				if BotAI.pillarAt(target.root.Position) == pl and target.root.Position.Y > pl.top - 3
					and flat(target.root.Position - root.Position).Magnitude > 6 then
					walkTo(BotAI.approachPoint(pl, root.Position, target.root.Position, pers.edgeMargin * 0.6, root.Position.Y))
				end
			end

			-- v231: arrived at the rim with the target in range of something we hold: act a bit sooner (once per plan),
			-- still after this bot's own reaction delay; aim error and wrong-item mistakes are unchanged
			if plan == "engage" and not path and not quickShotUsed and not pending and target and target.root.Parent then
				local d = (target.root.Position - root.Position).Magnitude
				for _, t in ipairs(BotAI.heldTools(model)) do
					local inf = BotAI.ITEMS[t.Name]
					if inf and inf.range and d <= inf.range and d >= (inf.min or 0) and cooldownOk(t.Name) then
						quickShotUsed = true
						local qd = BotAI.quickShotDelay(pers) -- v244: half the time, and reaction + 0.8-1.4 s (was reaction only)
						if qd then nextThought = math.min(nextThought, now + qd) end
						break
					end
				end
			end

			-- v231: standing near the rim while someone across the gap is aiming our way? a person backs off a few steps
			-- (after their reaction time, and not every time)
			if now >= nextThreatCheck and onGround and not path and now >= zonedUntil then
				nextThreatCheck = now + rand(0.5, 0.8)
				if edge < pers.edgeMargin * 0.75 and chance(pers.recoverChance * 0.6) then
					local threatened = false
					for _, e in ipairs(list or fighters(model)) do
						local to = flat(root.Position - e.root.Position)
						if to.Magnitude < 45 and to.Magnitude > 0.1 and e.model:FindFirstChildOfClass("Tool")
							and flat(e.root.CFrame.LookVector):Dot(to.Unit) > 0.85 then
							threatened = true
							break
						end
					end
					if threatened then
						local inward = Vector3.new(pl.cx, root.Position.Y, pl.cz) - root.Position
						inward = flat(inward)
						if inward.Magnitude > 1 then
							local spot = root.Position + inward.Unit * math.min(inward.Magnitude, rand(4, 7))
							task.delay(BotAI.reactDelay(pers), function()
								if hum.Parent and hum.Health > 0 and not path and hum.FloorMaterial ~= Enum.Material.Air then
									plan = "backoff"; planUntil = os.clock() + rand(1, 2)
									walkTo(spot)
								end
							end)
						end
					end
				end
			end
			if plan == "idle" and now < planUntil and not path and chance(pers.lookAround * BotAI.TICK * (BotAI.POLISH11() and 0.5 or 1)) then -- v(Nov 11 polish): glance half as often
				-- glance around: a tiny step turns the body toward something
				local a = rand(0, math.pi * 2)
				local look = Vector3.new(math.cos(a), 0, math.sin(a))
				if target and chance(0.6) then look = flat(target.root.Position - root.Position) end
				if look.Magnitude > 0.1 then
					local p = root.Position + look.Unit * 0.8
					if BotAI.POLISH11() then -- v(Nov 11 polish): turn on the spot (a person turning their camera) instead of a tiny shuffle step
						task.spawn(function() pcall(turnToward, look) task.wait(rand(0.3, 0.7)) if hum.Parent then hum.AutoRotate = true end end) -- (Nov 11 polish fix: always hand turning back)
					elseif groundBelow(p) and BotAI.edgeDist(pl, p) > 3 then hum:MoveTo(p) end
				end
			end

			-- like a player, keep an item out in hand once you have some (pull one out a moment after it arrives)
			if not pending and now >= nextEquipCheck then
				nextEquipCheck = now + rand(1.2, 2.5)
				if not (held and held.Parent == model) then
					local tools = BotAI.heldTools(model)
					if #tools > 0 then
						local pick = tools[rng:NextInteger(1, #tools)]
						local d = target and (target.root.Position - root.Position).Magnitude
						for _, t in ipairs(tools) do
							local inf = BotAI.ITEMS[t.Name]
							if d and inf.range and d <= inf.range and d >= (inf.min or 0) then pick = t break end
						end
						task.delay(BotAI.reactDelay(pers), function()
							if model.Parent and hum.Health > 0 and pick.Parent and (pick.Parent == model or pick.Parent == backpackOf(model, false)) and not (held and held.Parent == model) then equip(pick) end
						end)
					end
				end
			end

			-- waiting at the rim (watching someone / the loot): shuffle sideways now and then like a person would
			if (plan == "engage" or plan == "loot") and not path and now < planUntil and chance(0.3 * BotAI.TICK) then
				local out = flat(root.Position - Vector3.new(pl.cx, root.Position.Y, pl.cz))
				if out.Magnitude > 0.5 then
					local side = Vector3.new(-out.Z, 0, out.X).Unit * rand(-4, 4) - out.Unit * rand(0, 1.5)
					local p = root.Position + side
					if groundBelow(p) and BotAI.edgeDist(pl, p) > pers.edgeMargin - 1 then walkTo(p) end
				end
			end

			-- v107 Jump Pad hop: standing at our rim with an enemy on the next pillar, a bot drops the pad facing them
			-- (close enough to the rim that ~50 studs of launch clears the 40-stud gap) and steps on it
			if not pending and now >= nextPadCheck and now >= zonedUntil and onGround and target and target.root.Parent then
				nextPadCheck = now + rand(1.0, 2.0)
				local padT = nil
				for _, t in ipairs(BotAI.heldTools(model)) do
					local inf = BotAI.ITEMS[t.Name]
					if inf and inf.use == "pad" then padT = t break end
				end
				local toT = flat(target.root.Position - root.Position)
				local tp = BotAI.pillarAt(target.root.Position)
				if padT and tp and tp ~= pl and toT.Magnitude > 30 and toT.Magnitude < 100
					and BotAI.edgeDist(pl, root.Position + toT.Unit * 8) < 0 and BotAI.edgeDist(pl, root.Position) > 2
					and chance(pers.hopChance or 0.55) then
					stopWalking()
					turnToward(toT)
					equip(padT)
					task.wait(rand(0.3, 0.6))
					if model.Parent and hum.Health > 0 and padT.Parent == model then
						local okP, usedP = pcall(function() return BotUseItem and BotUseItem:Invoke(model, BotAI.ITEMS[padT.Name].id, { phase = "use", dir = toT.Unit }) end)
						if okP and usedP then
							task.wait(rand(0.5, 0.8)) -- it arms, then they step on
							if model.Parent and hum.Health > 0 then
								hum:MoveTo(root.Position + toT.Unit * 5)
								planUntil = os.clock() + 2.5
								plan = "padhop"
							end
						end
					end
					hum.AutoRotate = true
				end
			end

			-- v111: holding a Grappling Hook with the target on another pillar? sometimes zip over to them (lands near the rim)
			if not pending and now >= nextThought and now >= zonedUntil and onGround and target and target.root.Parent and chance(pers.grappleChase or 0.12) then
				local tp = BotAI.pillarAt(target.root.Position)
				if tp and tp ~= pl and (target.root.Position - root.Position).Magnitude < 95 then
					for _, t in ipairs(BotAI.heldTools(model)) do
						local inf = BotAI.ITEMS[t.Name]
						if inf and inf.use == "grapple" and cooldownOk(t.Name) then
							local spot = BotAI.edgePointToward(tp, root.Position, 4, tp.top)
							if spot then
								stopWalking()
								grappleAt(t, spot)
								nextThought = os.clock() + rand(pers.attackGap[1], pers.attackGap[2])
								planUntil = os.clock() + rand(1.2, 2)
							end
							break
						end
					end
				end
			end
			-- item thoughts, with a human reaction delay before acting on them
			if not pending and now >= nextThought and now >= zonedUntil then
				nextThought = now + rand(pers.attackGap[1], pers.attackGap[2])
				local tools = BotAI.heldTools(model)
				local hitT = model:GetAttribute("LastHitTime")
				local ctx = {
					dist = target and (target.root.Position - root.Position).Magnitude or nil,
					hitRecently = hitT ~= nil and now - hitT < 2.5,
					myEdge = edge,
					cooldownOk = cooldownOk,
				}
				local tool = BotAI.chooseItem(tools, ctx, pers)
				if tool then
					local late = chance(pers.lateItem or 0) and rand(0.6, 1.5) or 0 -- v961: sometimes late
					pending = { tool = tool, at = now + BotAI.reactDelay(pers) + late, target = target, leapTo = ctx.leapTo }
				end
			end
			if pending and now >= pending.at and now >= blunderUntil then
				local p = pending
				pending = nil
				if p.tool.Parent and (p.tool.Parent == model or p.tool.Parent == backpackOf(model, false)) then
					local aimAt = p.leapTo or (p.target and p.target.root.Parent and p.target.root.Position) or nil
					stopWalking()
					useTool(p.tool, aimAt, p.leapTo ~= nil)
					planUntil = os.clock() + rand(0.4, 1.2) -- a beat after using something
					-- v231: after a shot from the rim, a step back in now and then (people don't hug the edge)
					if root.Parent and hum.Health > 0 and hum.FloorMaterial ~= Enum.Material.Air and chance(0.4) then
						local pl2 = myPillar()
						if pl2 and BotAI.edgeDist(pl2, root.Position) < pers.edgeMargin then
							local inward = flat(Vector3.new(pl2.cx, 0, pl2.cz) - Vector3.new(root.Position.X, 0, root.Position.Z))
							if inward.Magnitude > 1 then
								walkTo(root.Position + inward.Unit * math.min(inward.Magnitude, rand(3, 5)))
								planUntil = os.clock() + rand(0.8, 1.5)
							end
						end
					end
				end
			end

			task.wait(BotAI.TICK)
		end
		if tracks.tool and tracks.tool.IsPlaying then pcall(function() tracks.tool:Stop() end) end
	end
end

return BotAI
````

## s0142-part-1

Path: `ServerScriptService/BotAvatars.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `e6de59a810e4ccf59f4f2304955ceaa680def6ad7984c2dde7a06fdd05a99748`.

````lua
-- BotAvatars (Tab, v63, Oct 10 2026): every bot gets a different, human-looking avatar, new each round.
-- Source: real players' avatars, read at runtime with Players:GetHumanoidDescriptionFromUserId from a pool of ~2,000
-- public, active accounts. Each bot MIXES three of them (outfit from one, hair/hats from another, skin tone from a
-- third), so no bot is an exact copy of anyone. Body-part bundles are dropped and sizes are kept normal, so they look
-- like ordinary players. R15 (layered clothing works). If Roblox's avatar service is slow, a curated fallback is used.
-- v961 (Tab, Nov 10 2026, CHEAP avatars for lag): the Nov 4 real-client lag pass named layered-clothing avatars as a top
-- lag lever, so bots now wear CLASSIC clothes only: a donor must have a classic Shirt + Pants, layered clothing
-- (3D jackets/shoes/hair layers) is never copied, at most 3 rigid hats/hair + 1 small rigid bit (glasses, backpack...),
-- and the classic block head (no dynamic/animated heads). Skin, sizes and mixing of 3 donors are unchanged.
-- Tune: MAX_HATS / MAX_BITS below; BotAvatars.CHEAP = false brings back the v63 look (layered + donor heads).
local Players = game:GetService("Players")
local BotAvatars = {}

local ID_POOL = "6jdu4,7esxo,17ccup,1i2w93,1rz34z,1z9rl0,2gyi0d,2kedr1,2kke0h,2me9rv,2o67ch,34yf12,49v6mf,4x72m6,599ahd,5nur2t,5whyik,7e8a4c,7kgarm,7x1mmc,80y94h,811fd9,8l3qek,8l5djk,8l85hv,8yyqcw,98rsbl,9gxlkn,9suqvp,a0uayn,aae77n,ao49n2,awuc19,ayqozm,b27891,barvde,beowz3,c19qxl,c1h3zz,c2nkr6,cs5cd4,domso0,dpi4fy,dsg2vc,dvkh3s,dwozwm,e5vvkw,ezuyxa,fg5t6g,fsvx2m,fxmq8q,gkgsrw,gyuax8,gzln7m,ii4f1c,iicy80,iv07ym,izhn1i,j9lpkg,jdt8zp,kea3vu,l8qguo,l9wm00,lg49ew,liizbl,lwj85h,mdtalf,mipzbn,mk47yr,mr6zt2,muwwqj,n56vou,naz55t,nwzrub,o4odse,o6tpsf,o7ovhc,od8p32,oiq52u,omw5uy,oon22c,opdn1g,ovnq33,p6qdve,p7ljxt,paydye,pht02l,pikq5a,pji027,pxnob8,q1iajm,q1ws3s,q5svwm,q9bhc6,qchqjy,qd3pyb,qlvguc,qzlso1,r5nzzj,r719pz,r9ner0,rdnmh5,rfmncn,rrtpr6,rtdd83,s06b48,sk6uzz,su133u,svby7l,t14g6g,t1ywm9,t4xwqe,tbebdc,thasc9,thz8ko,tl0iey,u3bdih,ua11yn,ud6u54,ud8pbk,uhyhvi,ujaoxn,umrajn,unqv53,up4n5b,ur4jon,uwerb0,v153qq,v6r3wu,v87gyt,v9quo2,vqvaly,vuqbzk,vwvtex,w0xcwb,w6tek2,w78kzo,w88uxn,wb3fc0,wce5gr,wdq95p,wi82kr,wxeddk,wz0ohx,xashdl,xcxu9w,xoqadv,xsycxt,y2r5fw,y30rkz,y48yhy,y4kg7x,y5vlyn,10fauji,10imv01,10iw13m,10m6rl7,10xrvl0,111m2qo,113dxp9,115u49z,1171pzb,117h511,117k4d1,11gago1,11nszkg,11qwk7a,11wir14,11x2sre,1297ba1,12a17nj,12cgrkk,12elzdb,12g8s7k,12kk9dk,12tozdb,12y46n1,12ya7wu,1327dun,132tvh8,137pypy,13868xz,138pbzu,13ebvpg,13j330k,13rh0mb,13veu1i,140n0rl,141qlhq,146tiwl,14eoknz,14et8zm,14ghtfr,14gyxgv,14naqdj,14ql1ae,14rgob4,14vm9xh,1586y6d,15q9dnm,15wl7kl,160vvub,16d6ut6,16i3b10,16n26fg,16p04cq,16px8n2,16rct4q,16zhz7v,179eyvz,17efid5,17gccke,17hfcp1,17ncxox,17zuxbs,181ieuf,182aehk,18e0934,18iwln7,18jq31z,18uizkn,19b7v4a,19cmx0g,19ombfe,19ydp6t,1a37tm2,1a6fmnf,1a84hth,1acdnxy,1adwrxf,1aovhgw,1ap5lhq,1bal4j8,1bj7f7x,1bou1jv,1buimf6,1c25gmv,1c80cj3,1cg1893,1clrul3,1cpaeup,1djxkhh,1dx98wo,1dxizxn,1dylaqv,1dzkvrf,1e7m8e8,1e894tq,1eak4ic,1ebawxr,1eh79nl,1ekdsu6,1ekfy4o,1et36zo,1eutesy,1ezdkta,1ezlyp1,1f68p8e,1f6xasr,1fazqqp,1fe0gzg,1fkfxlx,1fmor81,1fmx9f2,1fr415v,1fzki70,1g85or3,1g8sdiw,1g98oan,1ghtptw,1giay24,1gmq54g,1guy98k,1h6k28s,1h94jyr,1hibogg,1hn5xde,1hsuxuj,1hx1ze6,1hy3s60,1hyxbsg,1i22qps,1i98cnx,1iepsjl,1ierajs,1ijma17,1ipybi0,1itxgnn,1iw0eqs,1j0imws,1j2casc,1j6tsm2,1jagr2k,1je4q25,1jg4agu,1jy4jvm,1jze36l,1k4yoi1,1k8ft9a,1kg0rm2,1krq26n,1kxlv23,1kxy80c,1kyaklx,1l50106,1lcldo8,1lnb9ts,1lpu8ck,1lqn9hd,1ltfo53,1ltlogi,1m2bht0,1m2qn4y,1m9dxsp,1mea9fj,1mhj8ul,1mmyzyi,1mn6fib,1mp5r5s,1mq1efd,1mq2f9u,1mq4if9,1mr0v3q,1mugzk7,1mwdnro,1n02ti9,1n3bsyx,1n79z5q,1nczudg,1nfg73o,1o84qxa,1o9joj6,1odt4t5,1on511w,1onfjav,1ooqkjv,1ot15d3,1ovom87,1ozqeqs,1p2r2au,1plhemp,1pne2n7,1ppnn1e,1ptskt9,1pvsw2i,1q0vnvf,1q74n8u,1q82zl1,1qspda2,1qxolgh,1r0sc52,1r413ux,1r4rl0l,1r7s3p8,1rcfrxv,1rerlov,1rhmwwp,1rhwn2j,1rlxb3v,1rngffg,1rohr42,1rousxl,1rpj2jk,1rpxjmf,1rs348e,1ryiy4n,1s7jo2p,1sbsru6,1shrab6,1sjptjt,1sl5yex,1ssz247,1sxf5u1,1t3lmhe,1t792th,1tbmsdf,1td4p3a,1trhu49,1ts2npt,1tuaq8m,1tys5p3,1u900c1,1u9d16y,1ucoibc,1ugjkv9,1urnim8,1vmqs1l,1wco3g4,1wg60sv,1wgosvr,1wnhvul,1wz5uq9,1wz86w4,1x2wkyc,1xagdj0,1xletlu,1xp6nfu,1xqo23x,1xvuojb,1y1h8qg,1y5tisz,1y5w6yk,1y5xak6,1y92m5m,1ybf64h,1yd5197,1ydl6iy,1yxn26c,1z87vy1,1zbtqii,1zj38yw,1zk3pto,1zmo2g5,1zny5l6,1zoi637,1zqtbjh,1zzxubq,206fzjb,2092hqa,20amtgw,20g7i39,20jd79c,20ml57k,20q6zbw,210ip9o,21gabez,21iehd8,21kq3h6,21rcurc,21sp7vz,220e0vb,2229a0k,225tjnk,228c72t,22ebx71,22pj3zk,22pr6bq,22w6vsi,234jy25,236mkng,23g2l2n,23izy68,23wzlc8,23yz99p,23zou6j,246lhbt,24aq9v8,24bm6m3,24h830y,24qp33h,24r1vl6,24ubuff,24wmr0b,258r856,25etncf,25fddv5,25inl81,25ioz8b,25m8hzw,25o3cs5,25rq0ni,25vrpzj,25wssg0,2601fyn,26agegn,26e0hwx,26kv1zi,26ob0mm,26w9jsl,26x7438,26xavjb,26y811t,26z5i3w,276rxur,2780pnz,27ahypc,27dmor0,27lcksl,27n1uzo,27tjakm,27wmn8d,27xb7v2,287f6qc,28a7hoc,28c6ffg,28der8j,28ic8rk,28pzhqg,292px5f,29a9qxf,29al4hc,29axaug,29bh8xf,29ea5e7,29eh2dp,29gtzpf,29hjz4i,29keh1o,29qbg3w,29s6xor,29vvkip,29z9iz3,2a4f05e,2acbqmr,2adf853,2adx492,2agqnix,2ajmk59,2almixp,2anffn9,2aq43n1,2arlmvu,2au5lr7,2axw28r,2ayi32g,2az4l9c,2b2bepv,2b4gkx9,2b6zo70,2bczlbt,2bdkhct,2bglriv,2bhpvp4,2bi1vsr,2biaf0c,2bmjwzt,2bot0zj,2br97pj,2btzy68,2bvbjof,2by3x9i,2c0pwm3,2cct3bv,2cdokb7,2cgz6mf,2ciz8m4,2cmnq2v,2cmsn6x,2czn7do,2daxpb0,2deg6pp,2dhubtq,2dq4yjw,2dqrffo,2dxl84s,2e2toq9,2eaq0us,2ebej0x,2ebewp2,2ebqvwu,2eewl4f,2efxftw,2efyeji,2epbybo,2epsuv1,2eu5eov,2ewmo3f,2ezhx60,2f3mbz7,2f6iaii,2fa18m8,2fgxei9,2fnnn96,2fo1joq,2fv6xeg,2fyonkn,2g754w9,2g7jb55,2g8w4ig,2gavisx,2gegq2p,2ggecj6,2gk7jxz,2gmdadc,2gqs1xy,2gulc86,2gyybfq,2h4030p,2h4u8mv,2h5ng57,2ha4bzh,2hbw6im,2hc3w98,2hdie2g,2hi9zei,2hj4u2r,2hkhbkj,2hmg53b,2hn3xte,2hrz19d,2hw59yz,2hybch0,2hyc39x,2i0xp04,2idf7xm,2ieisx0,2iew4sz,2if06vc,2ifr3xq,2ii0ev2,2infowp,2ipt4zv,2iv3fqa,2iw998o,2j4ekch,2j98bg0,2j9cgph,2jk602s,2jnmaj5,2jo960k,2jswlko,2juknth,2k1k2i9,2k1lljy,2k365n5,2kbpp4n,2kc08it,2kn18ts,2kquc24,2kx50j9,2kzloyw,2l1w9oq,2l700o0,2l71xr1,2le7nbx,2lendzo,2lobt2u,2lrpd6r,2lu2gl4,2lxhrmc,2lxxq2j,2m81xsj,2m9k6q4,2mbc9bj,2mbnshu,2mbwpek,2mbztc4,2mnfjqx,2mqmxks,2mu3i29,2mufdjk,2mwd73o,2mxvawo,2mxy8yo,2n0roiq,2n5xqou,2n7fp7o,2n863x5,2ni0wwu,2nktx0w,2nmwg6q,2nmzpou,2nrpvyx,2nzdk4u,2o722jy,2odaxkn,2oq6w6t,2otsjtk,2rh57a9,2rqsnq4,2rvdgxf,2rywclu,2s4r6us,2s55zzs,2sipgxd,2so1gd2,2sud7ki,2szewgk,2t2f702,2t6thw8,2tclzl3,2thogwu,2tkecew,2tki14q,2tpiz6k,2tuayqz,2u5neeg,2u6emn4,2ufavtf,2uh9dj7,2uiwece,2uk4at6,2ukvztn,2uniob8,2uoqa4d,2uwfjg9,2uydh97,2uz5pqf,2uzqbpd,37s4zaw,37tfynn,384yqca,388ghwz,38cvz2c,38f0x0z,38p1v4r,38vyh30,391yym7,39749u5,398uvdb,39azcmt,39bugie,39g3nkx,39ryf9a,39wvti2,3a4iy35,3a4kpe0,3adcg52,3apjeao,3b1yblk,3b2s61d,3b7jv2t,3beb5y2,3bfsxhg,3bn7evu,3bnvh0l,3bolhuf,3btfqgt,3bwhogx,3bznmim,3c4bzzv,3c4ohbn,3cauhum,3ccf1vu,3cgoxf2,3ckw01h,3cpwb86,3cz2zp0,3d5mouo,3dbfw44,3dblh0u,3ddtiz6,3dnocvf,3dqdzrs,3dvz4iz,3dxds2r,3e0l5ox,3e90ns8,3ebyr8d,3ej7aeu,3ektt1g,3enns4l,3enrevy,3enrin0,3eofkvu,3eqxkvg,3f4zspx,3fc5yjn,3fcqfc6,3ffx6xc,3fkwz5t,3fmvplu,3foa5yd,3ft8bb4,3fy0czn,3fygj9r,3fyq1vd,3g4f6x1,3g9f9uv,3gbt2lm,3gohq6e,3gpeqwj,3gweu9l,3gzgc2q,3h14nko,3h8f0rx,3hag1g5,3hag9b0,3hgad6u,3hh31b7,3hj45rv,3hjg2tk,3hqdohi,3hqtqad,3hv72c1,3hy35vn,3i38aaz,3i4srys,3i51k4m,3i56ole,3i5ao6f,3i5otmr,3igfpjx,3itibk2,3ivdd67,3jaupz5,3jbiede,3jgr007,3jovzae,3jrpdc8,3js7da6,3juehpo,3jv0ume,3jwbzdy,3jwq6ef,3k4feln,3k4w8xj,3k5i3es,3k8knq3,3k979sx,3ka68i1,3kdsjhg,3ki70b7,3kid3ri,3kkcpwn,3kl6j1v,3kngjem,3kpqhb7,3kxnaim,3kyggut,3l1ysna,3l2l5zk,3l4qnom,3l5xe56,3l8pju6,3l9dpi6,3lb5h8n,3lbllpd,3ldggec,3lg1vpe,3lg6ggt,3lx6cuf,3m3xvoe,3m9w4l2,3maw8ny,3mbky26,3mgp6mi,3mluche,3mmfp34,3mnnygh,3msqeqe,3mu6uel,3mub9to,3mwd2e1,3mwo5hg,3myba1a,3myv11h,3n3e0tu,3n6rguz,3na9hpc,3nczh9s,3necj3f,3nk0uns,3nl5mw3,3noull9,3nqxy3w,3nrt56e,3nwo268,3o20k7k,3o2ek9c,3o3pvrw,3o4cwwn,3o6hjef,3ob0p9t,3ofi8rl,3oizh57,3ol9k70,3ol9kps,3om2r2o,3om9kel,3os8nm4,3ot05xw,3oycfe0,3p3f7et,3p3onl3,3p5xkdj,3p9ysqe,3paf6a8,3pf0put,3pj0yoe,3pnamud,3pnxf9w,3ppo4bj,3pr1l25,3ptpz7l,3ptvwp1,3pujymz,3pvkl5o,3q2yc3q,3q64szb,3q748mi,3qin69i,3qlo7u9,3qtw8xd,3qxkies,3r0puue,3r1mn4g,3r29mdn,3r5r02n,3r7sa5o,3r8m2ay,3rbgxuu,3rcxots,3rf36rm,3rghz47,3rrgnwm,3rtl4lj,3sb64vn,3sen6hz,3shfc6k,3sjko7w,3sk1cwb,3sm8z98,3smdi3n,3sp2kld,3sru3e3,3sxsbqk,3szg7wm,3t07mlx,3t73pkc,3ta1ybt,3tcfrab,3tkgppb,3tm8e1w,3tnyprc,3tqpsl0,3trgb6w,3trqmni,3tv5trt,3tvzjdw,3tz7cra,3u0hz9z,3u2wewr,3u81sx1,3uairtk,3ub9b8m,3uddu2d,3ughqgk,3uxsq8p,3v0efsd,3v694km,3v9fymh,3vdbh2l,3vds1w8,3vgmj6y,3vmwm4c,3vuizsw,3vwj1mf,3w05fxq,3w2z994,3w4esny,3w5n4su,3wajfw8,3wcckg2,3wec06u,3wjbfxb,3wl63ay,3wo0vst,3wt7gt3,3wyj2qd,3wyq3j9,3wz7rxi,3xb87vf,3xfupho,3xggtct,3xi8vgq,3xna4jj,3xsc3w8,3xzykkc,3y00hyz,3y0y9u3,3yfmedq,3yfud75,3yonrjh,3yputna,3yti45e,3z237mi,3zdi9dy,3zjotww,3zna0nu,3zpbvh9,3zso5uk,3zsyjk6,3zult5n,403xl1j,404yxib,4051vax,40991kk,409noi1,40et01k,40fqxu9,40j65on,40osme8,40qhlfr,4102wyw,410szfu,4116yff,4125s2s,416iv1s,41k277f,41kh8g8,41lrpw6,41qlpt5,41sxr45,41yrczy,41zom7k,4221lne,428f6fk,429kb7n,42d66n6,42frc71,42g5f34,42j557o,42os9az,42txddf,42vbhx8,434ir31,43e524u,43hl0fi,43mgaeg,43n4uta,43nmmxz,43oag1z,43ocudp,43p4qv1,43pbv01,43um3gd,43v0a96,442f4z4,446o4bf,4480e0l,448h427,44jinh9,44ms3cr,44nwmd4,44tla6p,44x3ktv,451cnpr,453p881,454gb3d,457gcbk,45a1srv,45fd5s8,45g2s10,45gz0h1,45i7bz3,45lh6in,45p4b5v,45ubt6g,45uu9ll,45wpji4,45x7ay6,45yqejh,465eh67,46b1v0r,46cgyd1,46g3776,46morr7,46neh4j,46ppqyn,46psvb0,46sdccn,46v2tw6,46vi44h,46zi8rw,4713547,47ah7wr,47bn7yv,47m3b9w,47ojnn3,47ol8y3,47tczsd,47vq522,47zqhps,484r10l,4861wu5,4884s6n,488st2a,48bktl5,48d1ywp,48f6jms,48hlwyn,48j03te,48k5rr3,48k7qqu,48nxt7z,48qyu7b,48tzvjh,48uo8bp,49bax88,49hs025,49lfc47,49ls50o,4a1mwro,4arwef5,4ativwr,4av1jgw,4b6v9dw,4b9kyk3,4b9mpu9,4bbmrc8,4brq3r1,4but0eq,4c042d6,4c0z878,4c3s4on,4c7c3be,4cesmv1,4cj79of,4cotlzd,4cpy45l,4cq6u9b,4cscxkq,4cxgq48,4d1ctiu,4d3r9bm,4d5t5tl,4dav7pt,4db9a2z,4dhht6p,4di8mln,4dmf081,4dt3sec,4dvrgy9,4dwmve9,4e4g2q6,4e5x6ra,4e8f0bh,4eaib6v,4ecz9f2,4ek9esq,4el08o4,4eq5j17,4es7r0n,4esgf0t,4etaimg,4ewfxsg,4f03u63,4f8esty,4fclxze,4fgx2qm,4fjmr5v,4fn36ot,4fyc17w,4g4xwfm,4g6tvkq,4gbwphe,4gl4jro,4gz075w,4h02vwi,4h3lecd,4h3qtnx,4hbfhf6,4hbs0xt,4hcisc0,4hmglhv,4hnozfz,4hrc6bg,4hzjcn5,4i19xan,4i2mz01,4i3pdkq,4i5uklu,4ic6jqk,4iitd7k,4ike9fb,4ios56p,4ip90q4,4isr17m,4iw0n6t,4j4m503,4j60s85,4je8ci1,4jebfts,4jil4n2,4jpjanx,4jrsw63,4jylswz,4k3yej5,4kh2zml,4ki8txb,4kl1r8o,4ktjlth,4kvqylm,4l3sstj,4ldw5bk,4lem4qn,4liqz8p,4lj0iyc,4lj0pf0,4lpsq6l,4lt5ugx,4lv7yfr,4lywndp,4lzb8zm,4m1z5nb,4m2f65l,4m51y5e,4m957p5,4mbad1v,4mcl6o7,4mtbev7,4mvpi6e,4myb1bo,4n0fbeq,4n4j1sd,4n7hunt,4nd2jwl,4nd5ez3,4nsc3pm,4nxr9sp,4nxwria,4o0u6sz,4o8t6rb,4o9aypc,4o9bld8,4ofjual,4okvmol,4omhmo9,4opq8ev,4orjuwn,4osufz3,4osz2ts,4ot9c1m,4p0pyt0,4p1ml8x,4p4afvm,4p56imw,4p6tmsm,4p9u3l5,4pfhdfg,4pgs5k6,4plqpg8,4pmgpcw,4pot3zi,4pqvx1d,4pqyxam,4pzjp5z,4q0dqqs,4q9velf,4qdqx51,4qpwelc,4qqcn7t,4qr1rd1,4qt809h,4r8zcgg,4r9d7zo,4rcj7te,4rd7lle,4redsgh,4rjfagk,4rmpa20,4rpzv50,4rqlifg,4rr8rps,4rwc35n,4s2c81d,4s51ysy,4s9yb8u,4sawxsh,4shrk8c,4sj3ezl,4sjtad3,4sm26ki,4spmbvk,4swwakw,4sx1azv,4sxocrv,4t0rmy7,4t835rp,4taqlbq,4taykpe,4tb1cs1,4tcir7z,4tffgtj,4tlax93,4tquela,4u054g6,4u65q55,4ufpmvv,4ujvhq4,4uqq003,4uvc27p,4uzi5in,4v3zly4,4v4ej77,4v7h6wj,4v85mfq,4v8qqg8,4v950lf,4ve0m2n,4vgsbhq,4vidmxk,4vmfumj,4vnuo6z,4vr1v50,4vvq002,4vywdy7,4vyyc5t,4w0denc,4w58r2c,4wb0nou,4wcl6e9,4wd1p3t,4we2uer,4wfvkk9,4wkpikc,4wlgojd,4wnok8e,4wpbd85,4wupvxr,4wv3f2x,4wwh6ye,4wxwd4b,4x109cx,4x3f9qx,4x3ob4b,4xfw8ow,4xh9uwu,4xiupp5,4xlfs8f,4xndlg0,4xnra11,4xo18p3,4xpor4z,4xqqfq7,4xrvl32,4xs97oy,4xu8u0x,4xvfner,4xvqy78,4xwnt7j,4xwzd2t,4xzek5b,4xzptp8,4y4grkz,4y6mv0e,4y9wynm,4yb93ny,4ygkkzj,4yi4s6z,4yl671v,4ynhfsx,4yp7gvw,4yz9hiw,4yzeyhr,4z10wx3,4z22n9q,4z8n9np,4z8s7lm,4zbh4cv,4zekqwx,4zgrqyf,4zgrswa,4zjl0ar,4znooyz,4znt3c1,4zsuk43,4zsww8n,4zy68og,4zyn05h,50079nn,502uvmd,505aax3,5069d7s,508pnbf,509o1gg,50a1twh,50b6mos,50dp1qd,50gcoag,50j6vdq,50jtoyg,50mbkkf,50nc4f9,50neu9i,50q7tby,50rnbji,50sm17r,50wavvu,50wmo1q,512175z,517ydmq,518v033,519t7vv,51cy2z9,51gyj97,51hy3s7,51iirsf,51krvq4,51kwucv,51luvkq,51lvccr,51n5lpk,51ofn1w,51ofr8f,51pv9z6,51qj012,51sjbbt,51wnfis,51xhdyo,522z4lc,5267x1s,526wsmc,5294521,52dk4vh,52io02r,52isrx0,52jc5jf,52k2yyc,52lgj7z,52mo82h,52nznzl,52ocypg,52odwhi,52oyezj,52p9lko,52svy0n,52w3or6,52xc8c2,52zb88m,530rc3p,531nw7b,532f6b1,5339hwn,536abnw,536ak5y,536ak7x,536elfw,536elgl,536f5wp,536f5zg,536hcbb,536hcc4,536hqp2,536hqtr,536i6r2,536i6rl,536iaxd,536ic7s,536icjy,536idqw,536if4z,536ifwz,536ig8f,536ig99,536iilz,536iiwe,536ikfx,536il66,53aeinu,53c6vbs,53f1d6b,53fx0ks,53ksbzp,53mxjf6,53q5mgk,53s337b,53t6mku,53tepil,53tzq33,53uw5wo,53xgiri,53ysebw,541ljyy,5429yzt,5438lei,543pn3c,547q25q,54f6phe,54f6vy3,54f71a2,54gqlx7,54h92vv,54i4w6x,54jjzly,54kppqs,54msmcw,54ny9wg,54r08xb,54rtjle,54snpi8,54tc2st,54u2lg7,54ucp0f,54v63zg,54w7ic3,54y4d04,54yypjl,5511vsq,553x29f,553x2lo,553x3qx,553x4ts,553x7gq,553xbnj,553xdj0,553xdj1,55904b3,55977df,55bcvqq,55c78c7,55dimk4,55dt7nl,55fei6u,55hbmb1,55hqiqn,55i1arl,55npu2p,55qhtgv,55s2989,55s63l1,55s65up,55s65uu,55s66zt,55s67r9,55s68h6,55s69mf,55s6a07,55s6a0a,55s6a0k,55s6ar8,55s6arb,55s6arc,55s6bwq,55s6d0i,55s6dsc,55s6dsg,55s6fbd,55s6fop,55s6h70,55s6hjw,55s6j30,55s6ju6,55s6jub,55s6juc,55s6jue,55s6k85,55s6km8,55s6lrz,55s6mjb,55s6ofh,55s7w7v,55t2ynm,55tipaj,55tmpyo,55v6pl0,55vgkii,55vkn9b,55wjlok,55x9cs9,55xajpz,55z9kke,55zzoxd,560newc,564etcy,56694z9,566eots,566k1fo,56c6lgo,56daxho,56e6kwj,56ekviu,56fud16,56fufnl,56fug0f,56fujgk,56fun8s,56fuqb5,56fuwcr,56h54z3,56hbgyy,56l1lg4,56lz46j,56mwa91,56nonbg,56nqdn1,56nqf3e,56os6b3,56vd8yl,56wavu5,571rjht,572v629,572zu3a,573u8r9,573u9ip,574bf9q,577tz5i,57840q7,578n3w8,579fym6,57a7z36,57alyid,57b68zu,57be3py,57bjdfs,57bkg35,57bkgv8,57bklrc,57bknnh,57bko12,57bp7w8,57c4d03,57cm1cc,57dgui9,57dqlmq,57gmp7d,57gwsjg,57iabfj,57iyi99,57kxssk,57n8ekr,57rxkxd,57soiuz,57t9n1v,57td6wc,57tdflc,57tdhui,57tdll6,57uabew,57vza5c,57wqedw,582jaea,582k9ii,582k9wn,582kaob,582kcit,582kdpb,582kes8,582kesg,582kh1v,582khfk,582khsu,582kilh,584dknl,5860k82,586g2yu,58ag6lx,58ba4r2,58destn,58e95rw,58gqr9j,58hiaow,58hxj9t,58itkms,58j6w4l,58kytmi,58kyvho,58kyx1x,58kyzb2,58kz467,58qhhwp,58r0qw8,58t4lht,58t4mzn,58t4oue,58t4syz,58t4v7n,58t4v7q,58wqca4,58x18cp,58x8bor,58xc5no,58xeusl,58xeusn,58xey57,58xf011,58xf2b8,58xf8qh,58xfmko,58xjt8p,58xy609,59134la,591n8ah,5940me9,596cehl,598r312,59atxiw,59eviw6,59f8the,59f8w2n,59f90ow,59f94sm,59f95yb,59f96op,59gatbo,59j2ned,59nekkg,59nkori,59op413,59ptq7b,59scyct,59sdho2,59sikzv,59silrn,59siqn0,59siv4j,59skdpx,59skfkf,59skfz0,59skgbt,59skh2q,59skh2s,59skh2y,59skht2,59skht5,59skhti,59skikl,59skkvz,59sklz0,59tzyci,5a1euog,5a1nnub,5a1tsib,5a5xdpo,5a6729a,5a6s7tp,5a79bop,5a7l3f6,5a7u989,5aauli5,5aavh72,5ahx5xl,5ak2bqd,5amxjav,5aptsnk,5apwv5y,5aq4643,5aq46vs,5aq48r9,5aq4c99,5ashd5k,5atyqkg,5aua8p6,5av7zwk,5aye8bt,5b1demw,5b29l40,5b5v64c,5b6a9nx,5b88apm,5b88d0x,5b8icai,5bav1l3,5bcuipz,5bdw2va,5bekp92,5beoinm,5beokyp,5beom34,5bepiih,5beplkq,5bf67x3,5bggv5n,5bgusfn,5bh1xsy,5bhb89t,5bib4pe,5binngf,5bj6do3,5bk40is,5blc4o5,5bnfwbf,5bp6dqx,5bqm70k,5bqwq7l,5bryjbf,5brz68g,5brzfpm,5brzls3,5bso45a,5bt51eu,5by66gy,5bycbmq,5byfmx1,5byg1ce,5byg4et,5byg4f0,5byg8in,5bygaui,5bygbmc,5bygdh5,5bygg4i,5bygis3,5bygis5,5byiolm,5byy0ek,5byzyda,5bz2lde,5c14743,5c1g1aw,5c3mqkh,5c3n6av,5c3v9ap,5c3ve4l,5c3xy8k,5c41ufj,5c5pqe1,5c5w3yf,5c5xx16,5c61zrb,5c83mqe,5c983wo,5c9b0oq,5cc6j56,5ccokdm,5ccu7le,5cdav6s,5cdnnps,5cehuuj,5cgaeyw,5cgnsnl,5ci7wl2,5ciq7nl,5ciqs3z,5ciqsib,5ciqtz4,5ciqurt,5ciqwmg,5ciqx09,5ciqxs6,5cir4ex,5cir54x,5cir5im,5cir5xu,5cir7dl,5cjvbrp,5cl5eip,5cl5fz8,5cn06kd,5cn4t9i,5cn5gco,5cnc0aq,5cngsut,5cpf7ay,5cq486w,5cq84hi,5cqmkni,5cr7p5k,5cruow4,5csl682,5ctjfm9,5cwf9g1,5cxoxoa,5cxxh46,5cyqflz,5cz2j96,5czoufe,5d1qkjl,5d2708q,5d2djnd,5d2djnj,5d2dojn,5d2dvq1,5d2e3rr,5d2e5oj,5d2e9ht,5d2e9si,5d2eftd,5d2f1n2,5d2t79v,5d3sp3k,5d4gd1y,5d65pd9,5d6hktt,5d6o439,5d90h50,5d9t71o,5dbmldf,5dbx0lp,5dbxbme,5dbzely,5ddq80b,5dgad4x,5diwwfv,5djau6h,5dlefiw,5dlehs1,5dlewmd,5dlexdm,5dleyis,5dlez9k,5dlez9n,5dlf14y,5dlf5an,5dlf6t9,5dlfalt,5dlfe0y,5dr8vv3,5dsj8pt,5dssein,5dsz70f,5dtavl1,5dutqnc,5dvish2,5dvm9wx,5dvvyxn,5dvx9zx,5dvy982,5dwmhyz,5dwtn43,5dx8cev,5dxdr71,5dxpzfn,5dyglma,5dyhmaw,5dzvl5e,5dzxly6,5e02w0k,5e0c0if,5e0dkls,5e1iegh,5e23ty5,5e29hvf,5e2skwk,5e30zr5,5e32yq7,5e38d18,5e38tsm,5e4d4ip,5e4xe7d,5e4xggq,5e4xicx,5e4xj4k,5e4xj4l,5e4xq8r,5e4xsjz,5e4xsxs,5e4xu34,5e4ypbx,5e5onkp,5e65s8f,5e6u1uu,5e75hwx,5e78kq0,5e79pu7,5e7ou2h,5e8pryh,5e8wjyq,5ea11nu,5ea3j9l,5ebdfip,5ebed94,5ebepdt,5ebeph7,5ebeqaa,5eber52,5ebewey,5ebgfy7,5ecjgx5,5ecl8ce,5ecnb6w,5edht2n,5eeca02,5eekf60,5eew00i,5efmgph,5efs2lr,5eftgo4,5egm7vx,5eh30r9,5ei6ye1,5ej4yr8,5ejys92,5ekll8g,5el28sa,5eldors,5emy3a3,5ennb28,5enndpz,5eonceu,5eonhne,5eono51,5eonplt,5eonpyf,5eonqfc,5eozi72,5ep09ga,5epoxvq,5eqm6uf,5eqo47x,5eqo7ko,5eqoayf,5eqrn6j,5er0rhz,5erfvjc,5eroix3,5eso767,5et78a6,5etffo9,5ethhfn,5ethqbq,5etoigt,5etqjn2,5etrp1c,5etzor0,5eu1vo6,5eu4v0g,5eu7gh9,5eu9y2f,5eudhui,5eunekh,5evddjk,5evzt0r,5ewc6im,5ewhocu,5ewmzqa,5ewory9,5ewr981,5ewuhde,5ex0cd7,5ex0re7,5ex5adq,5ex60it,5excpyb,5exd76a,5exed7x,5expiww,5exuqih,5exy4h9,5exyghe,5exynbm,5ey4vga,5ey5ltb,5ey8kie,5eyd4j5,5eyd60v,5eyh84m,5eykqy1,5eymnnw,5eynhxh,5eyo0ew,5eyolh8,5eyolm0,5eyp6dc,5eypyb3,5eyrwsb,5eyt11v,5eywbj4,5eyxqmg,5ez0qdn,5ez204e,5ez2rbx,5ez54aw,5ez5euj,5ez9336,5eza6h7,5ezb2nv,5ezbne8,5ezcc2h,5ezcm2g,5ezdmn9,5eziaq1,5eziiu9,5ezjrui,5ezmmy3,5ezmp9c,5ezmxxf,5ezopjh,5ezpl21,5ezq23t,5ezsdsl,5ezsjac,5ezt052,5ezu9cf,5ezuvlv,5ezw43i,5ezwa07,5ezx0xd,5ezxdo4,5ezxixl,5ezzjcc,5ezzvum,5f0039x,5f00tsn,5f00z91,5f01253,5f01ohv,5f01sr1,5f023ob,5f02kku,5f02w49,5f02w8b,5f043s5,5f048gu"

local ids = {}
for s in string.gmatch(ID_POOL, "[^,]+") do table.insert(ids, tonumber(s, 36)) end
BotAvatars.POOL_SIZE = #ids

local CACHE_MAX = 36
-- LagFixNov11 (Tab, Nov 11 2026, LAG_NOV11.md): every round used to fetch brand-new donors for every bot, so every round
-- every player's device downloaded and decoded ~60+ new clothes/hat/hair assets (memory climbing all session, a freeze when
-- the bots spawned). Now each server keeps ONE pool of DONOR_KEEP donors and keeps MIXING them (outfit from one, hair/hats
-- from another, skin from a third, exactly as before), so bots still look different every round but after the first rounds
-- nothing new has to load. ReplicatedStorage.LagFixNov11 = false -> the old behaviour (fresh donors, used once).
local DONOR_KEEP = 40
local function lagFixOn() local RSx = game:GetService("ReplicatedStorage") local v = RSx:FindFirstChild("LagFixNov11") return v ~= nil and v:IsA("BoolValue") and v.Value end
local cache = {}            -- ready raw descriptions { desc = HumanoidDescription, id = userId }
local usedIds = {}          -- donors already used in this server (no repeats while the pool lasts)
local rng = Random.new()

local function nextId()
	for _ = 1, 50 do
		local id = ids[rng:NextInteger(1, #ids)]
		if not usedIds[id] then usedIds[id] = true return id end
	end
	table.clear(usedIds)
	return ids[rng:NextInteger(1, #ids)]
end

BotAvatars.CHEAP = true
local MAX_HATS, MAX_BITS = 3, 1
local RIGID = { Hat = true, Hair = true, Face = true, Neck = true, Shoulder = true, Front = true, Back = true, Waist = true }

-- an ordinary-looking donor: wears clothes (classic or layered) and isn't a giant / tiny / stretched avatar
function BotAvatars.isNormal(d)
	if not d then return false end
	local layered = 0
	local ok, acc = pcall(function() return d:GetAccessories(true) end)
	if ok then for _, a in ipairs(acc) do if a.IsLayered then layered += 1 end end end
	local clothed = (d.Shirt ~= 0 or d.GraphicTShirt ~= 0 or layered > 0) and (d.Pants ~= 0 or layered > 0)
	if BotAvatars.CHEAP then clothed = d.Shirt ~= 0 and d.Pants ~= 0 end -- v961: classic clothes only (layered ones not copied)
	return clothed
end

local function fetchOne()
	local id = nextId()
	local ok, d = pcall(function() return Players:GetHumanoidDescriptionFromUserId(id) end)
	if ok and d and BotAvatars.isNormal(d) then
		table.insert(cache, { desc = d, id = id })
		return true
	end
	return false
end

-- background top-up: a few fetches at a time, never a burst
local filling = false
function BotAvatars.startFiller()
	if filling then return end
	filling = true
	task.spawn(function()
		while true do
			local cap = lagFixOn() and DONOR_KEEP or CACHE_MAX
			if #cache < cap then pcall(fetchOne) task.wait(0.6) else task.wait(5) end -- v68: an error can't end the top-up for good
		end
	end)
end

local function take(avoid)
	if #cache == 0 then return nil end
	if lagFixOn() then -- keep the donor (its assets are already on every screen); pick one not already in this mix
		for _ = 1, 6 do local e = cache[rng:NextInteger(1, #cache)] if e.desc ~= avoid then return e.desc end end
		return cache[rng:NextInteger(1, #cache)].desc
	end
	return table.remove(cache, rng:NextInteger(1, #cache)).desc
end

local function clamp(v, a, b) return math.clamp(v, a, b) end

local SKIN = { Color3.fromRGB(255, 204, 153), Color3.fromRGB(234, 184, 146), Color3.fromRGB(204, 142, 105),
	Color3.fromRGB(160, 95, 53), Color3.fromRGB(124, 92, 70), Color3.fromRGB(86, 66, 54), Color3.fromRGB(253, 234, 141),
	Color3.fromRGB(242, 243, 243), Color3.fromRGB(163, 162, 165) }
function BotAvatars.naturalSkin(col)
	local h, s, v = col:ToHSV()
	if v < 0.2 then return false end                  -- pitch black
	if s < 0.15 then return v > 0.55 end              -- light greys / white (classic noob-ish), not dark grey
	return (h <= 0.16 or h >= 0.97) and v > 0.25       -- oranges / browns / peach / yellow
end

-- build one mixed description from up to three donors
function BotAvatars.mix(a, b, c)
	local d = Instance.new("HumanoidDescription")
	-- outfit (donor a): classic clothes, face, head
	d.Shirt, d.Pants, d.GraphicTShirt, d.Face = a.Shirt, a.Pants, a.GraphicTShirt, a.Face
	d.Head = BotAvatars.CHEAP and 0 or a.Head -- v961: classic head (dynamic heads are heavy meshes)
	-- accessories: layered clothing + small rigid bits from a; hair + hats from b (when there is one)
	local list = {}
	local okA, accA = pcall(function() return a:GetAccessories(true) end)
	local hb = b or a
	local okB, accB = pcall(function() return hb:GetAccessories(true) end)
	local function typeName(x) local t = x.AccessoryType return typeof(t) == "EnumItem" and t.Name or tostring(t) end
	local cheap = BotAvatars.CHEAP
	if okA then
		local nb = 0
		for _, x in ipairs(accA) do
			local tn = typeName(x)
			if cheap then
				if not x.IsLayered and RIGID[tn] and tn ~= "Hat" and tn ~= "Hair" and nb < MAX_BITS then table.insert(list, x) nb += 1 end
			elseif x.IsLayered or (RIGID[tn] and tn ~= "Hat" and tn ~= "Hair") then table.insert(list, x) end
		end
	end
	if okB then
		local n = 0
		for _, x in ipairs(accB) do
			local tn = typeName(x)
			if not x.IsLayered and (tn == "Hat" or tn == "Hair") and n < (cheap and MAX_HATS or 4) then table.insert(list, x) n += 1 end
		end
	end
	pcall(function() d:SetAccessories(list, true) end)
	-- skin (donor c), one tone for the whole body; odd colours (pitch black, neon green/blue...) become a natural tone
	local skin = (c or a).HeadColor
	if not BotAvatars.naturalSkin(skin) then skin = SKIN[rng:NextInteger(1, #SKIN)] end
	d.HeadColor, d.TorsoColor, d.LeftArmColor, d.RightArmColor, d.LeftLegColor, d.RightLegColor = skin, skin, skin, skin, skin, skin
	-- body: no bundle parts (keeps everyone a normal shape); everyday sizes
	d.Torso, d.LeftArm, d.RightArm, d.LeftLeg, d.RightLeg = 0, 0, 0, 0, 0
	d.HeightScale = clamp(a.HeightScale, 0.92, 1.05)
	d.WidthScale = clamp(a.WidthScale, 0.8, 1)
	d.DepthScale = clamp(a.DepthScale, 0.85, 1)
	d.HeadScale = clamp(a.HeadScale, 0.95, 1)
	d.BodyTypeScale = clamp(a.BodyTypeScale, 0, 0.3)
	d.ProportionScale = clamp(a.ProportionScale, 0, 0.3)
	-- people walk like people: keep the default animations (emotes/anim packs not copied)
	return d
end

-- one avatar for a new bot; nil means "use the fallback"
function BotAvatars.next()
	local a = take()
	if not a then return nil end
	local b = (#cache > 6 and rng:NextNumber() < 0.6) and take(a) or nil
	local c = (#cache > 6 and rng:NextNumber() < 0.7) and take(a) or nil
	local ok, d = pcall(BotAvatars.mix, a, b, c)
	if ok then return d end
	return nil
end

function BotAvatars.cacheCount() return #cache end

return BotAvatars
````

## s0143-part-1

Path: `ServerScriptService/BotBackpack.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `4dc84bd3f184e94f19f45285c07c7d2453fead3ff1bff3df27b584c016800e34`.

````lua
-- BotBackpack (Tab, v61, Oct 10 2026): a bot's "Backpack". Players keep unequipped items in Player.Backpack (not in
-- the world); a bot has no Player, so its unequipped items live in ServerStorage.BotBackpacks.<id>, out of the world
-- (no loose handles falling about or getting picked up). The bot holds one item at a time in its character.
local SS = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")
local BotBackpack = {}

local function root()
	local f = SS:FindFirstChild("BotBackpacks")
	if not f then f = Instance.new("Folder") f.Name = "BotBackpacks" f.Parent = SS end
	return f
end

function BotBackpack.get(model, create)
	if not model then return nil end
	local id = model:GetAttribute("BotBackpackId")
	if not id then
		if not create then return nil end
		id = HttpService:GenerateGUID(false)
		model:SetAttribute("BotBackpackId", id)
	end
	local f = root():FindFirstChild(id)
	if not f and create then
		f = Instance.new("Folder")
		f.Name = id
		f.Parent = root()
		model.Destroying:Connect(function() if f.Parent then f:Destroy() end end)
	end
	return f
end

function BotBackpack.clearAll()
	local f = SS:FindFirstChild("BotBackpacks")
	if f then f:ClearAllChildren() end
end

return BotBackpack
````

