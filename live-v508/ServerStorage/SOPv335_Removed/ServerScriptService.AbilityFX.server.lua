-- AbilityFX (Tab, Oct 10 2026, SOP Test v57): LOOK-ONLY cast effects + sounds for every kit ability, seen and heard by everyone.
-- KitAbilityHandler fires script.Cast:Fire(player, kitName, def, prePos) when an ability SUCCEEDS; PassiveKits fires it with
-- kind "phoenix" on a revive. Nothing here touches damage, knockback, speed, cooldowns or hitboxes: every part is Anchored,
-- CanCollide/CanTouch/CanQuery off, and cleaned up by Debris. Only built-in particle textures, no uploads.
-- ROLLBACK: ServerScriptService.AbilityFX.Disabled = true (the handlers check for it and carry on without).
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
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

local function play(player, kitName, def, prePos)
	local char = player and player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local kind = def and def.kind
	local col = KIT_COL[kitName] or rgb(255, 255, 255)
	if kind == "jump" then
		ring(feet(root), col, 5, 16, 0.35)
		burst(feet(root), rgb(230, 225, 210), 14, "smoke", 10, 1.6, 0.5)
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
							ring(feet(r), rgb(240, 232, 210), 4, 15, 0.4)
							burst(feet(r), rgb(225, 214, 188), 18, "smoke", 9, 1.8, 0.6)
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
