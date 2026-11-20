-- v416 CHRONOS MAGE AVATAR (assistant, Oct 23 2026): only the join-time preload changed (instances, not id strings) - see "v416" below.
-- v414 CHRONOS CLASSIC R6 (assistant, Oct 22 2026; the owner's 7:13 PM "Poke" directive): the cast is both arms out level + head up while the
-- hourglass on his back spins and bursts (it no longer leaves his back; the sky hourglass rises out of it), plus his idle hover bob and
-- raised left arm - see "v414 CHRONOS CLASSIC R6: THE CAST + THE IDLE" below. Grade / EQ / timings unchanged.
-- v407 CHRONOS PASS 3 (assistant, Oct 22; the owner's 3:32 PM "Poke" directive): THE HAND - an R6 right-arm cast track on the Right Shoulder
-- Motor6D, played on every screen from the cast message (Config.ARM_KEYS: reach back to the spine relic 0-0.25 s, thrust up 0.25-0.4 s,
-- locked finger-snap pose at chest height 0.5-0.75 s, the snap at 0.75 s with the flip + freeze). The hourglass leaves his HAND at 0.25 s
-- and glides to TargetCFrame = Torso.CFrame * CFrame.new(0, 18, -10) over 0.5 s (Quad/Out); the flip is its last 0.25 s. The glass is one
-- outer shell MeshPart (Glass, 0.65, (200, 245, 255)) drawn once (no stacked layers); the round music is muffled through an equalizer
-- (High -60, Mid -20, Low +5) for the freeze and comes back at the shatter.
-- v405 HOURGLASS POLISH (assistant, Oct 22; the owner's 12:45 PM "Poke" directive): smooth TweenService tracks, Torso+4 -> Torso+32, 12 studs,
-- 0.75 s flip gate, saturated gold cartoon frame + rim Highlight, cyan sand tuned "not too bright or neon", stays in colour all cast,
-- grade -0.65 / +0.25 / (225,245,255), white-outlined cyan Chronos highlight, no hum / alarm, new launch / freeze / shatter sounds.
-- TemporalStasis (assistant, SOP Test v391 candidate, Oct 22 2026; v397 Oct 22: 7 s + hourglass countdown badge, no banner; v398/v399: badge placement): CHRONOS - client looks for the "TEMPORAL STASIS" v2 blessing (the owner's spec,
-- v400 SKY HOURGLASS (assistant, Oct 22; the owner 11:05 AM + his "Poke" directive): the HUD countdown badge is gone. Chronos's hourglass relic
-- launches 28 studs up, grows to 14 studs, flips 180 degrees and drains its neon-cyan sand over exactly 7 s in the sky for everyone,
-- ticking every second, then shatters (see "THE SKY HOURGLASS" below). The windup is 0.8 s now (Config.CAST_TIME).
-- Oct 21 11:15 PM) and his always-on idle / walk / sprint / jump flourishes. LOOKS ONLY: nothing here decides who is frozen
-- (ServerScriptService.TemporalStasisServer does). Input: KitAbilityUI's tryUse() (Q, controller Y, the Q square, phones' BLESSING
-- button) hands Chronos to _G.SOPTemporalStasis.use.
--  * Windup 0.6 s: your own Chronos rises 6 studs (AlignPosition on his root, smooth ease-out) while the Animate plays the right-hand
--    finger snap; everyone hears a muffled ticking clock; cyan sparks lift off him.
--  * The snap: a sharp snap sound; a massive Neon-cyan (#00F0FF) ring sweeps out across the whole arena from him and a shimmering
--    time-stop dome bursts out and collapses back into him (anime time-stop beat); the screen gets an invert pulse (a hard
--    negative-contrast cyan flash) with a red/cyan colour-split + blur (Roblox has no real chromatic-aberration effect - this is the
--    closest honest version); then the world drains to Saturation -0.8 (ColorCorrectionEffect).
--    Chronos stays in full colour: one ColorCorrectionEffect greys the whole 3D frame (Roblox can't exclude a model from it), but
--    GUI is drawn after post-processing, so a parts-only copy of him is drawn in a ViewportFrame with the same camera, following
--    his real parts every frame (hidden when a wall is between him and the camera, where his grey real self shows). He also gets
--    a cyan outline (Highlight), a cyan light and a sparkle aura.
--  * v397: no banner any more. A small hourglass countdown badge top-centre (under the round pills) on every screen, Chronos's too:
--    custom hourglass art whose cyan sand drains over exactly the 7 s (server clock) + a FredokaOne number 7 -> 0.
--  * Audio: dead silence (the game's sound groups are muted by an equalizer for the freeze) under a low bass hum.
--  * Frozen world on your screen: frozen fighters' animations paused (AnimationTrack:AdjustSpeed(0) - your own character's pause
--    replicates to everyone; the server pauses bots), every particle in the world stops in the air (TimeScale 0), the water's waves
--    stop, the sudden-death pillar shake holds still, and projectiles that aren't his hang in mid-air.
--  * At 7 s: a loud glass shatter, the countdown badge pops into shards, the screen cracks, glass bursts off every frozen
--    fighter, colour floods back (ColorCorrectionEffect back to 0) and everything resumes. If the stasis is cut short (he dies,
--    leaves, the round ends) the same restore runs at once; a local safety timer restores anyway if the server's "thaw" is lost.
--  * Always on any Chronos (unchanged from v390): his halo's clock hands tick, faint cyan clock dials under his steps, three glowing
--    clock hands orbit him while he sprints, a burst of cyan numerals when he jumps, a faint idle tick (your own Chronos only), and
--    his cane hides while he holds an item.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Config = require(RS:WaitForChild("TemporalStasisConfig", 30))
-- v414: the classic R6 Chronos's face loads on every screen at join. v415: plus his new hair / sleeve / robe meshes.
-- v416 (assistant, Oct 23 2026, Chronos mage avatar): the old list asked for MESH ids as plain strings, which Roblox fetches as images
-- (10 "Asset type does not match" load errors per join, nothing preloaded). Now the v416 look is preloaded through real instances:
-- ReplicatedStorage.SOPChronosLook holds display-only copies of his MeshParts (with their SurfaceAppearances), so PreloadAsync
-- fetches each mesh as a mesh and each texture as a texture. Looks only.
task.spawn(function()
	pcall(function()
		local look = RS:WaitForChild("SOPChronosLook", 30)
		if look then game:GetService("ContentProvider"):PreloadAsync({ look }) end
	end)
end)
local remote = RS:WaitForChild("TemporalStasis", 30)
local fxRemote = RS:WaitForChild("TemporalStasisFX", 30)
local pl = Players.LocalPlayer

local IMG = { dial = "rbxassetid://97491814237610", ring = "rbxassetid://133803054412308", vignette = "rbxassetid://130899344452002",
	spark = "rbxassetid://82251376537560", hgFrame = "rbxassetid://104033535715071", hgTop = "rbxassetid://119178424582947",
	hgBot = "rbxassetid://71183513447090" } -- v397: the new custom hourglass art (Chronos palette, Images, Approved)
local SND = { tick = "rbxassetid://78601483375028", tickMuffled = "rbxassetid://106724295001675", snap = "rbxassetid://137764032776858",
	shatter = "rbxassetid://133944599123925", hum = "rbxassetid://96650763939255" }
local CYAN = Color3.fromRGB(Config.CYAN[1], Config.CYAN[2], Config.CYAN[3])
local CYAN_HI = Color3.fromRGB(150, 252, 255)
local GOLD = Color3.fromRGB(Config.GOLD[1], Config.GOLD[2], Config.GOLD[3])
local INK = Color3.fromRGB(58, 34, 8)

_G.SOPTemporalStasis = {
	use = function() if remote then remote:FireServer("begin") end end,
}

local fxFolder = Instance.new("Folder")
fxFolder.Name = "TemporalStasisFX_Local"
fxFolder.Parent = workspace

local function serverNow() return workspace:GetServerTimeNow() end
local function sound(id, parent, vol, looped, maxDist, speed)
	if not parent or not parent.Parent then return nil end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = vol or 0.8
	s.Looped = looped and true or false
	s.PlaybackSpeed = speed or 1
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 12
	s.RollOffMaxDistance = maxDist or 120
	s.Parent = parent
	s:Play()
	if not looped then Debris:AddItem(s, 8) end
	return s
end
local function anchorPart(name, size, cf)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Transparency = 1
	p.Parent = fxFolder
	return p
end
-- a flat decal "disc" lying on the floor (the decal sits on the part's top face)
local function floorDecal(name, image, diameter, pos, color, transp)
	local p = anchorPart(name, Vector3.new(diameter, 0.05, diameter), CFrame.new(pos))
	local d = Instance.new("Decal")
	d.Face = Enum.NormalId.Top
	d.Texture = image
	d.Color3 = color or CYAN_HI
	d.Transparency = transp or 0
	d.Parent = p
	return p, d
end
local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
local function rootOf(m) return m and (m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart) end
local function footY(m)
	local r = rootOf(m)
	local hum = m and m:FindFirstChildOfClass("Humanoid")
	if not r then return 0 end
	return r.Position.Y - (r.Size.Y / 2) - (hum and hum.HipHeight or 0) - 2
end

-- a 2D (non-positional) sound: the time stop is global, everyone hears it the same
local function sound2D(id, vol, looped, speed)
	local s = Instance.new("Sound")
	s.Name = "SOPStasisSound"
	s.SoundId = id
	s.Volume = vol or 0.8
	s.Looped = looped and true or false
	s.PlaybackSpeed = speed or 1
	s.Parent = SoundService
	s:Play()
	if not looped then Debris:AddItem(s, 6) end
	return s
end
-- (v498, Oct-24 C2: an older halo-only isChronos copy stood here, never called; the one in use is further down)

-- ===== the windup: levitation (own Chronos only), ticking, sparks =====
local cast = nil -- { char, ap, att, conn, emitter, tick }
local function endCast(keepHover)
	local c = cast
	if not c then return end
	cast = nil
	if c.conn then c.conn:Disconnect() end
	if c.lift then pcall(function() c.lift:Cancel() end) end
	if c.emitter then c.emitter.Enabled = false Debris:AddItem(c.emitter, 1) end
	if c.tick then local t = c.tick tween(t, 0.25, { Volume = 0 }) Debris:AddItem(t, 0.3) end
	if c.ap then
		local ap, att = c.ap, c.att
		if keepHover then
			task.delay(Config.HOVER_AFTER, function() pcall(function() ap:Destroy() att:Destroy() end) end)
		else
			pcall(function() ap:Destroy() att:Destroy() end)
		end
	end
end
local function sparks(parent, rate, life)
	local e = Instance.new("ParticleEmitter")
	e.Name = "SOPStasisSparks"
	e.Texture = IMG.spark
	e.Color = ColorSequence.new(CYAN_HI, CYAN)
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(life or 0.6, (life or 0.6) * 1.5)
	e.Speed = NumberRange.new(4, 9)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = Vector3.new(0, 6, 0)
	e.Rate = rate or 60
	e.Parent = parent
	return e
end
local function onCast(char, t0, castTime)
	endCast(false)
	if not (char and char.Parent) then return end
	local root = rootOf(char)
	cast = { char = char }
	-- v405: no muffled windup tick (the sky hourglass's whoosh + clink are the launch sounds)
	if root then cast.emitter = sparks(root, 80, 0.5) end
	if char == pl.Character and root then
		-- smooth 6-stud rise over the windup (AlignPosition on his own root; his client owns the physics)
		local att = Instance.new("Attachment")
		att.Name = "SOPStasisLift"
		att.Parent = root
		local ap = Instance.new("AlignPosition")
		ap.Name = "SOPStasisLift"
		ap.Mode = Enum.PositionAlignmentMode.OneAttachment
		ap.Attachment0 = att
		ap.MaxForce = 1e6
		ap.MaxVelocity = 40
		ap.Responsiveness = 45
		ap.Position = root.Position
		ap.Parent = root
		cast.att, cast.ap = att, ap
		-- v405: a TweenService track (Quad/Out), no per-frame loop
		local tw = TweenService:Create(ap, TweenInfo.new(castTime or Config.CAST_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = root.Position + Vector3.new(0, Config.LEVITATE, 0) })
		tw:Play()
		cast.lift = tw
	end
end

-- ===== screen + world effects during the freeze =====
local active = nil -- the running freeze on this screen
local function screenGui()
	local pg = pl:FindFirstChildOfClass("PlayerGui")
	if not pg then return nil end
	local g = Instance.new("ScreenGui")
	g.Name = "SOPTemporalStasisGui"
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.DisplayOrder = 60
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Parent = pg
	return g
end
local function cc(name)
	local e = Instance.new("ColorCorrectionEffect")
	e.Name = name
	e.Parent = Lighting
	return e
end
-- the anime time-stop pulse: invert-style flash, colour split, blur
local function snapPulse(gui)
	-- v97x (assistant bug hunt, Nov 10): Settings > Screen Flash off = no negative-contrast flash, white flash or red/cyan split here
	-- (the strongest flash in the game, seen by everyone in the server); only the soft blur stays. Time stop itself is unchanged.
	if Players.LocalPlayer and Players.LocalPlayer:GetAttribute("ScreenFlash") == false then
		local b = Instance.new("BlurEffect")
		b.Name = "SOPStasisBlur"
		b.Size = 10
		b.Parent = Lighting
		tween(b, 0.35, { Size = 0 })
		Debris:AddItem(b, 0.4)
		return
	end
	local inv = cc("SOPStasisInvert")
	inv.TintColor = Color3.fromRGB(225, 245, 255) -- v405: crisp, not a blue wash
	inv.Contrast = -2 -- negative contrast: the frame flips toward its negative (a hard grey-cyan flash if the engine clamps it)
	inv.Saturation = -1
	inv.Brightness = 0.1
	tween(inv, 0.4, { Contrast = 0, Saturation = 0, Brightness = 0, TintColor = Color3.new(1, 1, 1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(inv, 0.45)
	local blur = Instance.new("BlurEffect")
	blur.Name = "SOPStasisBlur"
	blur.Size = 16
	blur.Parent = Lighting
	tween(blur, 0.35, { Size = 0 })
	Debris:AddItem(blur, 0.4)
	if gui then
		local flash = Instance.new("Frame")
		flash.Size = UDim2.fromScale(1, 1)
		flash.BackgroundColor3 = Color3.fromRGB(220, 255, 255)
		flash.BackgroundTransparency = 0.25
		flash.BorderSizePixel = 0
		flash.ZIndex = 20
		flash.Parent = gui
		tween(flash, 0.3, { BackgroundTransparency = 1 })
		Debris:AddItem(flash, 0.35)
		-- colour split: a red and a cyan edge glow pulled apart, then snapping back together
		for _, sp in ipairs({ { Color3.fromRGB(255, 40, 60), -1 }, { CYAN, 1 } }) do
			local im = Instance.new("ImageLabel")
			im.BackgroundTransparency = 1
			im.Image = IMG.vignette
			im.ImageColor3 = sp[1]
			im.ImageTransparency = 0.05
			im.AnchorPoint = Vector2.new(0.5, 0.5)
			im.Position = UDim2.fromScale(0.5 + 0.035 * sp[2], 0.5)
			im.Size = UDim2.fromScale(1.25, 1.25)
			im.ZIndex = 21
			im.Parent = gui
			tween(im, 0.45, { Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.05, 1.05), ImageTransparency = 1 }, Enum.EasingStyle.Quart)
			Debris:AddItem(im, 0.5)
		end
	end
end
-- the massive ring + the dome, centred on him (they follow the time-stop clock in Config)
local function shockwave(center)
	local ring = Instance.new("Part")
	ring.Name = "SOPStasisRing"
	ring.Anchored = true ring.CanCollide = false ring.CanQuery = false ring.CanTouch = false ring.CastShadow = false
	ring.Transparency = 1
	ring.Size = Vector3.new(1, 0.2, 1)
	ring.CFrame = CFrame.new(center)
	ring.Parent = fxFolder
	local decals = {}
	for _, face in ipairs({ Enum.NormalId.Top, Enum.NormalId.Bottom }) do
		local d = Instance.new("Decal")
		d.Face = face
		d.Texture = IMG.ring
		d.Color3 = Color3.new(1, 1, 1)
		d.Parent = ring
		table.insert(decals, d)
	end
	-- a second, flatter ring along the water line so it reads across the whole arena from every pillar
	local low = ring:Clone()
	low.Name = "SOPStasisRingLow"
	low.CFrame = CFrame.new(center.X, 0.2, center.Z)
	low.Parent = fxFolder
	for _, d in ipairs(low:GetChildren()) do if d:IsA("Decal") then table.insert(decals, d) end end
	local dome = Instance.new("Part")
	dome.Name = "SOPStasisDome"
	dome.Shape = Enum.PartType.Ball
	dome.Anchored = true dome.CanCollide = false dome.CanQuery = false dome.CanTouch = false dome.CastShadow = false
	dome.Material = Enum.Material.ForceField
	dome.Color = CYAN
	dome.Size = Vector3.new(1, 1, 1)
	dome.CFrame = CFrame.new(center)
	dome.Parent = fxFolder
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local r = Config.ringRadius(t)
		local d2 = math.max(1, r * 2)
		ring.Size = Vector3.new(d2, 0.2, d2)
		low.Size = Vector3.new(d2 * 0.92, 0.2, d2 * 0.92)
		local fade = math.clamp((t - Config.RING_TIME * 0.55) / (Config.RING_TIME * 0.6), 0, 1)
		for _, d in ipairs(decals) do d.Transparency = fade end
		local dr = Config.domeRadius(t)
		if dr > 0.5 then dome.Size = Vector3.new(dr * 2, dr * 2, dr * 2) dome.Transparency = 0 else dome.Transparency = 1 end
		if t > math.max(Config.RING_TIME * 1.2, 1.2) then
			conn:Disconnect()
			ring:Destroy() low:Destroy() dome:Destroy()
		end
	end)
end

-- v397 (assistant, Oct 22; the owner 10:12 AM: "Chronos shouldn't see the Chronos has frozen time thing ... an hourglass custom made image ui
-- somewhere for Chronos user and others to see so they see the countdown"): the big centre hourglass + "CHRONOS HAS FROZEN TIME"
-- banner are gone for everyone. In their place a small countdown badge sits top-centre, just under the round's TIME / ALIVE pills,
-- on every screen (Chronos's too): the custom hourglass art (navy / ivory / gold, glowing cyan sand that drains on the server clock)
-- beside a FredokaOne number ticking 7 -> 0, on a dark plate (#12161E-#1B2232 gradient, UICorner 12, UIStroke 3, drop shadow).
-- It never covers a character (top of the screen) or the HUD (placed under the round pills, wherever DeviceLayout put them).
local SAND_TOP0, NECK, BOT_FULL, BOT_FLOOR = 288 / 1340, 667 / 1340, 680 / 1340, 1046 / 1340
local HG_ASPECT = 624 / 1340 -- width / height of the hourglass art
local PLATE_TOP = Color3.fromRGB(27, 34, 50)    -- #1B2232
local PLATE_BOT = Color3.fromRGB(18, 22, 30)    -- #12161E
local NAVY = Color3.fromRGB(27, 38, 59)         -- #1B263B
local IVORY = Color3.fromRGB(248, 249, 250)     -- #F8F9FA
local function clipped(parent, image, z)
	local clip = Instance.new("Frame")
	clip.BackgroundTransparency = 1
	clip.ClipsDescendants = true
	clip.BorderSizePixel = 0
	clip.ZIndex = z
	clip.Parent = parent
	local im = Instance.new("ImageLabel")
	im.BackgroundTransparency = 1
	im.Image = image
	im.ZIndex = z
	im.Parent = clip
	return clip, im
end
local function setBand(clip, im, y0, y1)
	local h = math.max(y1 - y0, 0.001)
	clip.Position = UDim2.fromScale(0, y0)
	clip.Size = UDim2.fromScale(1, h)
	clip.Visible = y1 - y0 > 0.002
	im.Size = UDim2.fromScale(1, 1 / h)
	im.Position = UDim2.fromScale(0, -y0 / h)
end
local function corner(o, r) local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, r) c.Parent = o return c end
-- where the badge goes: just under the round's status pills (RoundUI's MatchStatusContainer: the visible one, looked up again every
-- half second, since an old hidden copy can sit in another gui), else under where the pills sit (top bar inset + 16 + 56 x HUD scale)
-- v398/v399: the v397 + v398 real clients (s7_1, s7_2) put the badge ON the pills (y=14 in the client log): Roblox's AbsolutePosition
-- is measured from under the top bar, our Position offset from the top of the screen. Now both sides use AbsolutePosition.
local statusPills, pillsCheckedAt = nil, -1
local function absY(o) local ok, v = pcall(function() return o.AbsoluteSize.Y end) return (ok and type(v) == "number" and v > 0) and v or nil end
local function shown(o)
	local x = o
	while x do
		if x:IsA("GuiObject") and not x.Visible then return false end
		if x:IsA("ScreenGui") then return x.Enabled end
		x = x.Parent
	end
	return false
end
local function findPills()
	local best = nil
	pcall(function()
		local pg = pl:FindFirstChildOfClass("PlayerGui")
		if not pg then return end
		for _, d in ipairs(pg:GetDescendants()) do
			if d.Name == "MatchStatusContainer" and d:IsA("GuiObject") and shown(d) and (absY(d) or 0) > 0 then best = d break end
		end
	end)
	return best
end
local function badgeTop(gui, extra) -- extra: how far the hourglass art sticks up out of the plate
	local vy = absY(gui) or 600
	local now = os.clock()
	if now - pillsCheckedAt > 0.5 or not (statusPills and statusPills.Parent) then
		pillsCheckedAt = now
		statusPills = findPills()
	end
	local hud = math.clamp(vy / 1000, 0.72, 1.2)
	local y = math.floor(16 + 56 * hud + 8) + (extra or 0) -- where RoundUI puts the pills (0,16, 56 px tall at the HUD scale)
	if statusPills then
		pcall(function()
			-- v399: measured against our own gui's AbsolutePosition. Roblox reports AbsolutePosition from below the top bar even for
			-- IgnoreGuiInset guis (a top-of-screen frame reads Y = -inset), so v397/v398 put the badge an inset too high (on the pills).
			local base = gui and gui.AbsolutePosition.Y or 0
			y = math.floor(statusPills.AbsolutePosition.Y + statusPills.AbsoluteSize.Y - base + 8 + (extra or 0))
		end)
	end
	return y, statusPills ~= nil
end
local function hourglass(gui)
	local vy = absY(gui) or 600
	local u = math.floor(math.clamp(vy * 0.085, 42, 72)) -- plate height in px (phones 42, PC 72)
	local plate = Instance.new("Frame")
	plate.Name = "StasisTimer"
	plate.AnchorPoint = Vector2.new(0.5, 0)
	local overhang = math.ceil(u * 0.15) -- the hourglass is 1.3x the plate's height, centred on it
	local y0, onPills = badgeTop(gui, overhang)
	plate.Position = UDim2.new(0.5, 0, 0, y0)
	print(("[TemporalStasis] countdown badge y=%d under %s (screen %d px tall)"):format(y0, onPills and "the round pills" or "the top bar", vy)) -- v398
	plate.Size = UDim2.fromOffset(math.floor(u * 2.1), u)
	plate.BackgroundColor3 = Color3.new(1, 1, 1)
	plate.BorderSizePixel = 0
	plate.ZIndex = 11
	plate.Parent = gui
	corner(plate, 12)
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(PLATE_TOP, PLATE_BOT)
	grad.Rotation = 90
	grad.Parent = plate
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = CYAN
	stroke.Thickness = 3
	stroke.Transparency = 0.1
	stroke.Parent = plate
	-- the inner gold rim (a patterned backing plate, not a flat frame)
	local rim = Instance.new("Frame")
	rim.Name = "Rim"
	rim.BackgroundTransparency = 1
	rim.AnchorPoint = Vector2.new(0.5, 0.5)
	rim.Position = UDim2.fromScale(0.5, 0.5)
	rim.Size = UDim2.new(1, -8, 1, -8)
	rim.ZIndex = 11
	rim.Parent = plate
	corner(rim, 9)
	local rs = Instance.new("UIStroke") rs.Color = GOLD rs.Thickness = 2 rs.Transparency = 0.45 rs.Parent = rim
	-- drop shadow
	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.AnchorPoint = Vector2.new(0.5, 0)
	shadow.BackgroundColor3 = Color3.new(0, 0, 0)
	shadow.BackgroundTransparency = 0.55
	shadow.BorderSizePixel = 0
	shadow.Size = plate.Size
	shadow.Position = plate.Position + UDim2.fromOffset(0, 4)
	shadow.ZIndex = 10
	shadow.Parent = gui
	corner(shadow, 12)
	local scale = Instance.new("UIScale") scale.Scale = 0 scale.Parent = plate
	local sscale = Instance.new("UIScale") sscale.Scale = 0 sscale.Parent = shadow
	-- the hourglass art (custom image, three layers: glass + frame, top sand, bottom sand) sticking out of the plate's left end
	local holder = Instance.new("Frame")
	holder.Name = "Hourglass"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	local hh = math.floor(u * 1.3)
	holder.Size = UDim2.fromOffset(math.floor(hh * HG_ASPECT), hh)
	holder.Position = UDim2.new(0, math.floor(u * 0.5), 0.5, 0)
	holder.ZIndex = 12
	holder.Parent = plate
	local topClip, topIm = clipped(holder, IMG.hgTop, 12)
	local botClip, botIm = clipped(holder, IMG.hgBot, 12)
	local stream = Instance.new("Frame")
	stream.Name = "Stream"
	stream.BackgroundColor3 = CYAN_HI
	stream.BorderSizePixel = 0
	stream.AnchorPoint = Vector2.new(0.5, 0)
	stream.ZIndex = 12
	stream.Parent = holder
	local frame = Instance.new("ImageLabel")
	frame.Name = "Frame"
	frame.BackgroundTransparency = 1
	frame.Image = IMG.hgFrame
	frame.Size = UDim2.fromScale(1, 1)
	frame.ZIndex = 13
	frame.Parent = holder
	-- the number
	local num = Instance.new("TextLabel")
	num.Name = "Countdown"
	num.BackgroundTransparency = 1
	num.AnchorPoint = Vector2.new(0.5, 0.5)
	num.Position = UDim2.new(0, math.floor(u * 1.38), 0.5, 1)
	num.Size = UDim2.fromOffset(math.floor(u * 1.1), u)
	num.Font = Enum.Font.FredokaOne
	num.Text = tostring(Config.countdown(Config.DURATION))
	num.TextSize = math.max(20, math.floor(u * 0.66))
	num.TextColor3 = Color3.new(1, 1, 1)
	num.ZIndex = 14
	num.Parent = plate
	local ng = Instance.new("UIGradient")
	ng.Color = ColorSequence.new(IVORY, CYAN_HI)
	ng.Rotation = 90
	ng.Parent = num
	local ns = Instance.new("UIStroke")
	ns.Color = NAVY
	ns.Thickness = 3
	ns.Parent = num
	local nscale = Instance.new("UIScale") nscale.Parent = num
	tween(scale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	tween(sscale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	local hg = { holder = plate, glass = holder, frame = frame, number = num, scale = scale, shadow = shadow, shown = Config.countdown(Config.DURATION) }
	function hg.update(left, t)
		local s = Config.sandTop(left)
		local lvl = NECK - (NECK - SAND_TOP0) * s
		setBand(topClip, topIm, lvl, NECK)
		local b = BOT_FLOOR - (BOT_FLOOR - BOT_FULL) * (1 - s)
		setBand(botClip, botIm, b, BOT_FLOOR)
		stream.Visible = s > 0.005 and s < 0.999
		stream.Position = UDim2.fromScale(0.5, NECK - 0.012)
		stream.Size = UDim2.new(0, 2, math.max(0, b - NECK + 0.014), 0)
		holder.Rotation = math.sin(t * 2.6) * 4
		local n = Config.countdown(left)
		if n ~= hg.shown then -- the number ticks once a second with a little pop; the last 3 turn gold
			hg.shown = n
			num.Text = tostring(n)
			if n <= 3 then ng.Color = ColorSequence.new(Color3.fromRGB(255, 244, 200), GOLD) stroke.Color = GOLD end
			nscale.Scale = 1.35
			tween(nscale, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
		end
		-- follow the round pills if the layout moves them (rotation, DeviceLayout)
		local y = badgeTop(gui, overhang)
		if plate.Position.Y.Offset ~= y then plate.Position = UDim2.new(0.5, 0, 0, y) shadow.Position = UDim2.new(0.5, 0, 0, y + 4) end
	end
	-- time resumes: "0", a quick pop and the badge bursts away. Returns the badge centre (scale coords) for the shards.
	function hg.finish(big)
		hg.shown = 0
		num.Text = "0"
		stream.Visible = false
		setBand(topClip, topIm, NECK, NECK)
		local cx, cy = 0.5, 0.12
		pcall(function()
			local gs = gui.AbsoluteSize
			cx = (plate.AbsolutePosition.X + plate.AbsoluteSize.X / 2) / gs.X
			cy = (plate.AbsolutePosition.Y + plate.AbsoluteSize.Y / 2) / gs.Y
		end)
		if big then
			tween(scale, 0.12, { Scale = 1.25 }, Enum.EasingStyle.Back)
			task.delay(0.12, function()
				tween(scale, 0.18, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				tween(sscale, 0.18, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end)
		else
			plate.Visible = false
			shadow.Visible = false
		end
		return cx, cy
	end
	return hg
end
-- glass shards bursting out of a point on the screen (scale coords)
local function screenShards(gui, cx, cy, n, spread, size)
	for k = 1, n do
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(cx, cy)
		f.SizeConstraint = Enum.SizeConstraint.RelativeYY
		local w = size * (0.5 + math.random())
		f.Size = UDim2.fromScale(w * 0.45, w)
		local pick = math.random(3)
		f.BackgroundColor3 = (pick == 1 and Color3.fromRGB(235, 255, 255)) or (pick == 2 and CYAN_HI) or GOLD
		f.BackgroundTransparency = 0.1
		f.Rotation = math.random(0, 360)
		f.ZIndex = 25
		local st = Instance.new("UIStroke") st.Color = Color3.new(1, 1, 1) st.Thickness = 1.5 st.Transparency = 0.2 st.Parent = f
		f.Parent = gui
		local a = (k / n) * math.pi * 2 + math.random() * 0.4
		local d = spread * (0.6 + math.random() * 0.6)
		tween(f, 0.55, { Position = UDim2.fromScale(cx + math.cos(a) * d * 0.6, cy + math.sin(a) * d + 0.08), Rotation = f.Rotation + math.random(-260, 260), BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
		tween(st, 0.55, { Transparency = 1 })
		Debris:AddItem(f, 0.6)
	end
end
-- screen cracks radiating from the centre for a moment
local function screenCracks(gui)
	for k = 1, 12 do
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.BackgroundColor3 = Color3.fromRGB(235, 255, 255)
		f.AnchorPoint = Vector2.new(0, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.42)
		f.Size = UDim2.new(0.25 + math.random() * 0.45, 0, 0, 3)
		f.Rotation = k * 30 + math.random(-12, 12)
		f.ZIndex = 24
		f.Parent = gui
		tween(f, 0.5, { BackgroundTransparency = 1 })
		Debris:AddItem(f, 0.55)
	end
end
-- 3D glass bursting off a thawed fighter
local function glassBurst(model)
	local r = rootOf(model)
	local cam = Workspace.CurrentCamera
	if not r or (cam and (cam.CFrame.Position - r.Position).Magnitude > 220) then return end
	for k = 1, 7 do
		local p = Instance.new("Part")
		p.Name = "SOPStasisShard"
		p.Anchored = false p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
		p.Material = Enum.Material.Glass
		p.Color = (k % 2 == 0) and CYAN_HI or Color3.fromRGB(230, 250, 255)
		p.Transparency = 0.25
		p.Size = Vector3.new(0.12, 0.5 + math.random() * 0.7, 0.35 + math.random() * 0.4)
		local off = Vector3.new(math.random() - 0.5, math.random() * 2 - 0.5, math.random() - 0.5) * 2.2
		if off.Magnitude < 0.05 then off = Vector3.new(0, 1, 0) end
		p.CFrame = CFrame.new(r.Position + off) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
		p.AssemblyLinearVelocity = off.Unit * (12 + math.random() * 10) + Vector3.new(0, 10, 0)
		p.AssemblyAngularVelocity = Vector3.new(math.random() * 20 - 10, math.random() * 20 - 10, math.random() * 20 - 10)
		p.Parent = fxFolder
		tween(p, 0.9, { Transparency = 1 })
		Debris:AddItem(p, 1)
	end
end

-- mute the game's sound groups for the freeze (an equalizer on each group: nothing of ours is in them)
local MUTE_GROUPS = { "SOP_SFX", "SOP_Music", "SOP_Ambience", "SOP_Round" }
local function muteWorld()
	local made = {}
	for _, d in ipairs(SoundService:GetDescendants()) do
		if d:IsA("SoundGroup") and table.find(MUTE_GROUPS, d.Name) then
			local eq = Instance.new("EqualizerSoundEffect")
			eq.Name = "SOPStasisMute"
			eq.HighGain, eq.MidGain, eq.LowGain = 0, 0, 0
			eq.Priority = 100
			eq.Parent = d
			if d.Name == "SOP_Music" then
				-- v407 (Poke directive): the round music isn't cut, it's muffled (underwater / temporal): High -60, Mid -20, Low +5,
				-- back to normal at the shatter (thaw)
				eq.Name = "SOPStasisMusicFilter"
				tween(eq, 0.25, { HighGain = -60, MidGain = -20, LowGain = 5 })
			else
				tween(eq, 0.25, { HighGain = -80, MidGain = -80, LowGain = -80 })
			end
			table.insert(made, eq)
		end
	end
	return made
end

-- ===== the world holds still (this screen) =====
local PFX = nil
pcall(function()
	local sys = RS:FindFirstChild("ItemSystem")
	local m = sys and sys:FindFirstChild("ProjectileFX")
	if m then PFX = require(m) end
end)
local function freezeLocal(a)
	-- particles stop in the air (not his, not ours)
	a.particles = {}
	for _, d in ipairs(Workspace:GetDescendants()) do
		if d:IsA("ParticleEmitter") and d.TimeScale ~= 0 and not d:IsDescendantOf(a.char) and not d:IsDescendantOf(fxFolder) then
			a.particles[d] = d.TimeScale
			d.TimeScale = 0
		end
	end
	-- the water's waves stop
	local terr = Workspace:FindFirstChildOfClass("Terrain")
	if terr then
		a.wave = terr.WaterWaveSpeed
		terr.WaterWaveSpeed = 0
		a.waveConn = terr:GetPropertyChangedSignal("WaterWaveSpeed"):Connect(function()
			if active == a and terr.WaterWaveSpeed ~= 0 then a.wave = terr.WaterWaveSpeed terr.WaterWaveSpeed = 0 end
		end)
	end
	-- the sudden-death pillar shake (StarterGui PillarCrumbling) only moves parts that carry OriginalPos: hold it by lifting it off
	a.pillars = {}
	local arena = Workspace:FindFirstChild("Arena")
	local function holdPillars()
		if not arena then return end
		for _, m in ipairs(arena:GetChildren()) do
			if m:IsA("Model") and string.match(m.Name, "^Outer%d+$") then
				for _, p in ipairs(m:GetChildren()) do
					if p:IsA("BasePart") then
						local o = p:GetAttribute("OriginalPos")
						if o ~= nil then a.pillars[p] = o p:SetAttribute("OriginalPos", nil) end
					end
				end
			end
		end
	end
	holdPillars()
	local ev = RS:FindFirstChild("RoundUIEvent")
	if ev then
		a.roundConn = ev.OnClientEvent:Connect(function(action)
			if active == a and (action == "SuddenDeath" or action == "WaterRising") then task.defer(holdPillars) end
		end)
	end
	a.proj = setmetatable({}, { __mode = "k" })
	a.tracks = setmetatable({}, { __mode = "k" })
end
local function frozenNow(model)
	local v = model and model:GetAttribute("ChronosStasis")
	return type(v) == "number"
end
local function holdLocal(a)
	-- frozen fighters: pause every playing animation (your own character's pause replicates to everyone)
	local function pause(model)
		local hum = model and model:FindFirstChildOfClass("Humanoid")
		local an = hum and hum:FindFirstChildOfClass("Animator")
		if not an then return end
		for _, tr in ipairs(an:GetPlayingAnimationTracks()) do
			if tr.Speed ~= 0 then
				if a.tracks[tr] == nil then a.tracks[tr] = tr.Speed end
				tr:AdjustSpeed(0)
			end
		end
	end
	for model in pairs(a.caught) do if model.Parent and frozenNow(model) then pause(model) end end
	local me = pl.Character
	if me and frozenNow(me) then pause(me) end
	-- projectiles that aren't his hang in the air (ProjectileFX's flight clock held)
	local live = PFX and rawget(PFX, "_live")
	if type(live) == "table" then
		local t = os.clock()
		for _, p in pairs(live) do
			if type(p) == "table" and type(p.t0) == "number" and p.shooter ~= a.char then
				local h = a.proj[p]
				if h == nil then h = t - p.t0 a.proj[p] = h end
				p.t0 = t - h
			end
		end
	end
end
local function restoreLocal(a, why)
	for e, ts in pairs(a.particles or {}) do pcall(function() if e.Parent then e.TimeScale = ts end end) end
	a.particles = {}
	if a.waveConn then a.waveConn:Disconnect() end
	local terr = Workspace:FindFirstChildOfClass("Terrain")
	if terr and a.wave ~= nil then pcall(function() terr.WaterWaveSpeed = a.wave end) end
	if a.roundConn then a.roundConn:Disconnect() end
	for p, o in pairs(a.pillars or {}) do
		pcall(function()
			if p.Parent and p:GetAttribute("OriginalPos") == nil then p:SetAttribute("OriginalPos", o) end
			if why ~= "time" and p.Parent then p.Position = o end -- cut short (round over): put them back where they stand
		end)
	end
	a.pillars = {}
	for tr, sp in pairs(a.tracks or {}) do pcall(function() if tr.IsPlaying then tr:AdjustSpeed(sp ~= 0 and sp or 1) end end) end
	a.tracks = {}
	a.proj = nil
end


-- Chronos in full colour over the grey world. One ColorCorrectionEffect greys the whole 3D frame and Roblox can't exclude a model
-- from it, but GUI is drawn after post-processing: so a copy of him (parts only - no scripts, humanoid or sounds) is drawn in a
-- ViewportFrame with the same camera, every part following his real one each frame. Hidden when a wall is between him and the
-- camera (the grey real Chronos shows there instead), and when he's out of view.
local function colourCopy(a, char, gui)
	if not gui then return end
	local vp = Instance.new("ViewportFrame")
	vp.Name = "SOPStasisChronos"
	vp.BackgroundTransparency = 1
	vp.Size = UDim2.fromScale(1, 1)
	vp.ZIndex = 1
	vp.Ambient = Color3.fromRGB(165, 165, 170)
	vp.LightColor = Color3.fromRGB(255, 250, 240)
	pcall(function() vp.LightDirection = -Lighting:GetSunDirection() end)
	vp.Parent = gui
	local vcam = Instance.new("Camera")
	vcam.Parent = vp
	vp.CurrentCamera = vcam
	local was = char.Archivable
	char.Archivable = true
	local ok, copy = pcall(function() return char:Clone() end)
	char.Archivable = was
	if not ok or not copy then vp:Destroy() return end
	-- remember which real part each copy follows. SOP v391c: paired by place in the tree (name + class), not by list position -
	-- the real character holds parts the copy doesn't (not archivable), which paired his hidden R6 boxes with visible meshes and drew
	-- grey blocks on the real-client test; a copy part with no real part to follow is never drawn
	local pairsList = {}
	local function hideAll(d) if d:IsA("BasePart") then d.Transparency = 1 end for _, e in ipairs(d:GetDescendants()) do if e:IsA("BasePart") then e.Transparency = 1 end end end
	local function walk(s, d)
		local used = {}
		for _, dc in ipairs(d:GetChildren()) do
			local match = nil
			for _, sc in ipairs(s:GetChildren()) do
				if not used[sc] and sc.Name == dc.Name and sc.ClassName == dc.ClassName then match = sc break end
			end
			if match then
				used[match] = true
				if dc:IsA("BasePart") then dc.Anchored = true table.insert(pairsList, { match, dc }) end
				walk(match, dc)
			else
				hideAll(dc)
			end
		end
	end
	walk(char, copy)
	-- keep only what draws (SurfaceAppearance too: the copy draws his base-colour texture instead, which a ViewportFrame always shows)
	for _, d in ipairs(copy:GetDescendants()) do
		if d:IsA("LuaSourceContainer") or d:IsA("Humanoid") or d:IsA("Sound") or d:IsA("JointInstance") or d:IsA("Constraint")
			or d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Attachment") or d:IsA("BodyMover") or d:IsA("Highlight") or d:IsA("SurfaceAppearance") then
			pcall(function() d:Destroy() end)
		end
	end
	copy.Parent = vp
	a.vp, a.vpCam, a.vpPairs = vp, vcam, pairsList
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.IgnoreWater = true
	a.vpParams = params
end
local function syncCopy(a)
	local vp, cam = a.vp, Workspace.CurrentCamera
	if not (vp and cam) then return end
	a.vpCam.CFrame = cam.CFrame
	a.vpCam.FieldOfView = cam.FieldOfView
	for _, pr in ipairs(a.vpPairs) do
		local src, dst = pr[1], pr[2]
		if src.Parent then
			dst.CFrame = src.CFrame
			dst.Transparency = math.max(src.Transparency, src.LocalTransparencyModifier)
		else
			dst.Transparency = 1
		end
	end
	-- a wall between the camera and him: show the real (grey) one instead of drawing him through it
	local torso = a.char:FindFirstChild("Torso") or rootOf(a.char)
	local visible = torso ~= nil
	if torso then
		local ex = { a.char, fxFolder }
		for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
		local bots = Workspace:FindFirstChild("Bots") if bots then table.insert(ex, bots) end
		a.vpParams.FilterDescendantsInstances = ex
		local from = cam.CFrame.Position
		local hit = Workspace:Raycast(from, torso.Position - from, a.vpParams)
		if hit then visible = false end
	end
	vp.Visible = visible
end

-- ===== the freeze on this screen =====

-- ===== v405 THE SKY HOURGLASS, polished (assistant, Oct 22; the owner's 12:45 PM "Poke" overhaul directive + 12:47 PM "make the sand more
-- noticeable and good ... Not too bright or neon though"). LOOKS ONLY, on every screen; the server hid the relic on his spine at the
-- cast and decides the freeze. Every motion is a TweenService track (no RunService loop moves it; the server-clock replay of v400 hitched
-- whenever the client's server-time estimate was corrected):
--   0.0-0.5 s   appears at Torso + (0, 4, 0) and flies to Torso + (0, 32, 0) (Quad/Out) while it grows to 12 studs tall (Quad/Out)
--   0.5-0.75 s  a 180-degree snap flip on its local Z axis (Back/Out); nothing freezes during the flip
--   0.75 s      the flip lands = the server's "stasis": the freeze, the grade, the sub-bass thump + the clock chime
--   0.75-7.75 s the top sand (inverted cone) shrinks + slides down to empty and the bottom sand (upright cone) grows from 0, both
--               Linear over exactly 7.0 s; the stream scrolls down the neck; a slow 0.5 rad/s Y spin; 6 clock ticks (1 per second)
--   7.75 s      glass shatter + an electrical chime, it bursts into cyan shards, his relic is back on his spine (server)
-- Look: deep saturated gold #E5B824 SmoothPlastic frame with bold antique gold #B8860B caps and posts, a Highlight rim (255, 235, 120),
-- light-cyan glass bulbs (#C0FFFF, Glass, 0.55) and cyan Neon sand, tuned darker (#00C8D8) so it reads as rich cyan, not a white glow.
-- Every part is Anchored, CanCollide/CanQuery/CanTouch false from the moment it is made. It stays in COLOUR while the world is graded:
-- a colour copy is drawn in a ViewportFrame (GUI is drawn after post-processing) for the whole cast - never swapped mid-cast, so it
-- can't jump (the v402/v403 problem) - over the world copy, which keeps the Highlight rim and a soft cyan light.
local SKY_GOLD = Color3.fromRGB(229, 184, 36)     -- #E5B824 deep saturated gold (frame)
local SKY_ANTIQUE = Color3.fromRGB(184, 134, 11)  -- #B8860B bold antique gold (end caps + posts)
local SKY_BULB = Color3.fromRGB(192, 255, 255)    -- #C0FFFF light cyan (the glass chips of the shatter)
local SKY_GLASS = Color3.fromRGB(200, 245, 255)   -- v407: the glass shell (Poke directive)
local SKY_RIM = Color3.fromRGB(255, 235, 120)     -- the cartoon rim light (Highlight outline)
local SKY_SAND = Color3.fromRGB(0, 200, 216)      -- #00C8D8: the #00F0FF hue, a touch darker so Neon reads rich, not white
local SKY_SAND_HI = Color3.fromRGB(110, 236, 245) -- the stream's sparkle
local CONE_MESH = "rbxassetid://1033714"          -- Roblox's library cone (wide base at -Y, tip at +Y); native 2 x 0.75 x 2 studs
local SND_SKY = { whoosh = "rbxassetid://9126229490", wind = "rbxassetid://9114374049", -- already in the place (SOPKitSoundDefs)
	clink = "rbxassetid://96252616230823", chime = "rbxassetid://73722810367736", thump = "rbxassetid://126122357943535",
	elec = "rbxassetid://82707816461461" } -- v405: made for this cast (SOP Test's own audio, Approved)
local skies = {} -- [caster character] = sky state (one per Chronos)
local fitView -- (below)

local function skyPart(name, size, color, material, transp, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Transparency = transp or 0
	if shape then p.Shape = shape end
	p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end
local function meshed(p, kind, id)
	local m = Instance.new("SpecialMesh")
	m.MeshType = kind
	if id then m.MeshId = id end
	m.Parent = p
	return m
end
-- the relic on his spine (only its size is used now: the giant one starts at the accessory's size)
local function relicOf(char)
	local fr = char and char:FindFirstChild("HourglassRelic", true)
	if fr and fr:IsA("BasePart") then return fr end
	return nil
end
-- v527 (the owner, Oct 27 10:38 PM: "there's 2 hourglass's in the game + his hourglass should look exactly like the one on his back ...
-- Chronos grab the hourglass on his back and lift it up in the air ... the hourglass should size up and be super super big"): ONE
-- hourglass. When his avatar carries the hourglass back bling (a visible BasePart named in Config.BACK_BLING), the giant one IS a copy of
-- that mesh: he grabs it off his back (the back one hides on every screen), lifts it, it flies up out of his hands and grows huge, keeps
-- growing through the freeze (Config.SKY_GROW), then shrinks and flies back onto his back when time resumes. Without the back bling the
-- v405 procedural one below is used (same tracks).
local function backBling(char)
	if not char then return nil end
	for _, n in ipairs(Config.BACK_BLING or {}) do
		local p = char:FindFirstChild(n, true)
		if p and p:IsA("BasePart") and p.Transparency < 1 then return p end
	end
	return nil
end
local function buildMeshCopy(src, parent, world)
	local model = Instance.new("Model")
	model.Name = world and "SOPSkyHourglass" or "SOPSkyHourglassColour"
	local b = src:Clone()
	for _, c in ipairs(b:GetChildren()) do
		if not (c:IsA("SurfaceAppearance") and world) then c:Destroy() end -- (the colour copy draws in a ViewportFrame: TextureID only)
	end
	b.Name = "HourglassMesh"
	b.Anchored = true b.CanCollide = false b.CanQuery = false b.CanTouch = false b.CastShadow = false b.Massless = true
	b.LocalTransparencyModifier = 0 b.Transparency = 0
	b.Parent = model
	-- fit it to SKY_HEIGHT studs tall (its own Y axis is the hourglass's axis)
	local K = Config.SKY_HEIGHT / math.max(0.05, b.Size.Y)
	local pieces = { { part = b, size = b.Size * K, off = CFrame.new() } }
	local sand = nil
	if world then
		local hl = Instance.new("Highlight")
		hl.Name = "SOPSkyRim" hl.FillTransparency = 1 hl.OutlineColor = SKY_RIM hl.OutlineTransparency = 0.1
		hl.DepthMode = Enum.HighlightDepthMode.Occluded hl.Adornee = model hl.Parent = model
		local li = Instance.new("PointLight")
		li.Name = "SOPSkySandLight" li.Color = SKY_SAND li.Brightness = 2 li.Range = 40 li.Shadows = false li.Parent = b
		-- glittering time-sand pouring out of the bottom bulb while the freeze runs (Enabled from skyFreeze)
		local at = Instance.new("Attachment") at.Name = "SandPour" at.Parent = b
		local e = Instance.new("ParticleEmitter") e.Name = "SandPour"
		e.Texture = IMG.spark e.Color = ColorSequence.new(SKY_SAND_HI, SKY_SAND) e.LightEmission = 0.8
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0.2) })
		e.Lifetime = NumberRange.new(1.2, 1.8) e.Rate = 0 e.Speed = NumberRange.new(2, 5) e.SpreadAngle = Vector2.new(12, 12)
		e.EmissionDirection = Enum.NormalId.Bottom e.Acceleration = Vector3.new(0, -12, 0) e.Parent = at
		local ring = Instance.new("ParticleEmitter") ring.Name = "TimeMotes"
		ring.Texture = IMG.spark ring.Color = ColorSequence.new(CYAN_HI, CYAN) ring.LightEmission = 1
		ring.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 0.9), NumberSequenceKeypoint.new(1, 0) })
		ring.Lifetime = NumberRange.new(1.5, 2.5) ring.Rate = 0 ring.Speed = NumberRange.new(1, 3) ring.SpreadAngle = Vector2.new(180, 180)
		ring.Shape = Enum.ParticleEmitterShape.Sphere ring.Parent = at
		-- the seconds left, big over it
		local bg = Instance.new("BillboardGui") bg.Name = "SkyCount" bg.Size = UDim2.fromScale(8, 4) bg.StudsOffsetWorldSpace = Vector3.new(0, 0, 0)
		bg.AlwaysOnTop = false bg.LightInfluence = 0 bg.MaxDistance = 600 bg.Enabled = false bg.Adornee = b bg.Parent = model
		local tl = Instance.new("TextLabel") tl.Name = "N" tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne
		tl.TextScaled = true tl.TextColor3 = CYAN_HI tl.TextStrokeColor3 = Color3.fromRGB(10, 20, 40) tl.TextStrokeTransparency = 0 tl.Text = "" tl.Parent = bg
	end
	model.Parent = parent
	return { model = model, pieces = pieces, sand = sand, world = world, mesh = b }
end
-- one copy of the hourglass at full size (SKY_HEIGHT 12). pieces = { part, size, off (CFrame from the neck) }; sand = its 4 moving bits
local function buildCopy(parent, world, glassOnce)
	local model = Instance.new("Model")
	model.Name = world and "SOPSkyHourglass" or "SOPSkyHourglassColour"
	local pieces = {}
	local function add(p, off, size)
		table.insert(pieces, { part = p, size = size or p.Size, off = off })
		p.Parent = model
		return p
	end
	local H = Config.SKY_HEIGHT -- 12
	local capY = H / 2 - 0.45
	for _, sgn in ipairs({ 1, -1 }) do
		-- bubbly layered end caps: a thick antique-gold disc, a wider gold lip, a gold knob
		add(skyPart("Cap", Vector3.new(0.9, 7.2, 7.2), SKY_ANTIQUE, nil, 0, Enum.PartType.Cylinder), CFrame.new(0, sgn * capY, 0) * CFrame.Angles(0, 0, math.pi / 2))
		add(skyPart("CapLip", Vector3.new(0.42, 7.9, 7.9), SKY_GOLD, nil, 0, Enum.PartType.Cylinder), CFrame.new(0, sgn * (capY - 0.55), 0) * CFrame.Angles(0, 0, math.pi / 2))
		add(skyPart("CapTop", Vector3.new(0.3, 5.6, 5.6), SKY_GOLD, nil, 0, Enum.PartType.Cylinder), CFrame.new(0, sgn * (capY + 0.55), 0) * CFrame.Angles(0, 0, math.pi / 2))
		add(skyPart("Knob", Vector3.new(1.5, 1.5, 1.5), SKY_GOLD, nil, 0, Enum.PartType.Ball), CFrame.new(0, sgn * (capY + 0.95), 0))
	end
	-- three antique-gold posts with gold beads
	for i = 0, 2 do
		local a = i * math.pi * 2 / 3 + math.pi / 6
		local x, z = math.cos(a) * 3.15, math.sin(a) * 3.15
		add(skyPart("Post", Vector3.new(H - 1.6, 0.62, 0.62), SKY_ANTIQUE, nil, 0, Enum.PartType.Cylinder), CFrame.new(x, 0, z) * CFrame.Angles(0, 0, math.pi / 2))
		for _, y in ipairs({ 0, 2.6, -2.6 }) do
			add(skyPart("Bead", Vector3.new(1, 1, 1), SKY_GOLD, nil, 0, Enum.PartType.Ball), CFrame.new(x, y, z), y == 0 and Vector3.new(1.15, 1.15, 1.15) or Vector3.new(0.8, 0.8, 0.8))
		end
	end
	-- v407 the glass: ONE outer shell MeshPart (both bulbs + the waist as a single surface, no inner faces; ReplicatedStorage.SOPSkyGlassShell)
	-- Glass, Transparency 0.65, (200, 245, 255). Drawn once: when the colour copy exists, the world copy's shell is not drawn (two
	-- glass layers stacked = the milky look).
	local tpl = RS:FindFirstChild("SOPSkyGlassShell")
	if tpl and tpl:IsA("MeshPart") then
		local b = tpl:Clone()
		b.Name = "GlassShell"
		b.Anchored = true b.CanCollide = false b.CanQuery = false b.CanTouch = false b.CastShadow = false
		b.Material = Enum.Material.Glass
		b.Color = SKY_GLASS
		b.Transparency = (world and glassOnce) and 1 or 0.65
		add(b, CFrame.new(), Vector3.new(5.5, 10.94, 5.5))
	else -- (no template: the two v405 bulbs, same glass values)
		for _, sgn in ipairs({ 1, -1 }) do
			local b = skyPart("Bulb", Vector3.new(5.5, 5.5, 5.5), SKY_GLASS, Enum.Material.Glass, (world and glassOnce) and 1 or 0.65)
			meshed(b, Enum.MeshType.Sphere)
			add(b, CFrame.new(0, sgn * 2.62, 0), Vector3.new(5.5, 5.7, 5.5))
		end
	end
	add(skyPart("Neck", Vector3.new(0.7, 1.9, 1.9), SKY_GOLD, nil, 0, Enum.PartType.Cylinder), CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.pi / 2))
	-- the sand (posed every frame from the drain value; not in pieces)
	local sand = { gap = 0.35, ht = 3.7, dt = 4.5, base = -5.0, hbFull = 3.6, db = 4.8 }
	sand.A = skyPart("SandTop", Vector3.new(1, 1, 1), SKY_SAND, Enum.Material.Neon, 0) sand.Am = meshed(sand.A, Enum.MeshType.FileMesh, CONE_MESH)
	sand.B = skyPart("SandBottom", Vector3.new(1, 1, 1), SKY_SAND, Enum.Material.Neon, 0) sand.Bm = meshed(sand.B, Enum.MeshType.FileMesh, CONE_MESH)
	sand.A.Parent, sand.B.Parent = model, model
	-- the stream: a thin square column with a sparkle texture scrolling down it (a TweenService track, repeating), a slim core inside
	sand.stream = skyPart("SandStream", Vector3.new(0.34, 1, 0.34), SKY_SAND, Enum.Material.Neon, 0)
	sand.stream.Parent = model
	sand.tex = {}
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }) do
		local tx = Instance.new("Texture")
		tx.Face = face
		tx.Texture = IMG.spark
		tx.Color3 = SKY_SAND_HI
		tx.StudsPerTileU, tx.StudsPerTileV = 0.34, 0.7
		tx.Parent = sand.stream
		table.insert(sand.tex, tx)
	end
	-- fit the whole thing (knob to knob) into exactly SKY_HEIGHT studs
	local K = H / (2 * (capY + 0.95 + 0.75))
	for _, pc in ipairs(pieces) do pc.size = pc.size * K pc.off = CFrame.new(pc.off.Position * K) * pc.off.Rotation end
	for _, k in ipairs({ "gap", "ht", "dt", "base", "hbFull", "db" }) do sand[k] = sand[k] * K end
	sand.w = 0.34 * K
	model.Parent = parent
	if world then
		-- the cartoon rim light (directive values) + a soft cyan glow around the sand
		local hl = Instance.new("Highlight")
		hl.Name = "SOPSkyRim"
		hl.FillTransparency = 1.0
		hl.OutlineColor = SKY_RIM
		hl.OutlineTransparency = 0.1
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Adornee = model
		hl.Parent = model
		local li = Instance.new("PointLight")
		li.Name = "SOPSkySandLight"
		li.Color = SKY_SAND li.Brightness = 1.2 li.Range = 18 li.Shadows = false
		li.Parent = sand.stream
	end
	return { model = model, pieces = pieces, sand = sand, world = world }
end
-- one cone: centre (in the hourglass frame), height, diameter, pointing up (true) or down
local function placeCone(core, part, mesh, s, cy, h, d, up)
	if h * s < 0.03 or d * s < 0.03 then part.Transparency = 1 return end
	part.Transparency = 0
	part.Size = Vector3.new(d * s, h * s, d * s)
	mesh.Scale = Vector3.new(d * s / 2, h * s / 0.75, d * s / 2)
	part.CFrame = core * CFrame.new(0, cy * s, 0) * (up and CFrame.new() or CFrame.Angles(math.pi, 0, 0))
end
-- pose one copy: core = the neck's CFrame, s = scale (1 = 12 studs), the sand from the drain value
local function poseCopy(cp, core, s, flipping, left, frozen)
	for _, pc in ipairs(cp.pieces) do
		pc.part.Size = pc.size * s
		pc.part.CFrame = core * CFrame.new(pc.off.Position * s) * pc.off.Rotation
	end
	local sd = cp.sand
	if not sd then -- v527: the back-bling copy (no inner sand: its countdown + pouring sand ride on it instead)
		if cp.mesh then
			local at = cp.mesh:FindFirstChild("SandPour")
			if at then at.Position = Vector3.new(0, -cp.mesh.Size.Y * 0.5, 0) end
			local bg = cp.model:FindFirstChild("SkyCount")
			if bg then bg.StudsOffsetWorldSpace = Vector3.new(0, Config.SKY_HEIGHT * s * 0.62, 0) end
		end
		return
	end
	if flipping then
		-- before the freeze the full pile sits in the bottom bulb, mirrored from the full top bulb: after the 180 it IS the top bulb
		placeCone(core, sd.A, sd.Am, s, -(sd.gap + sd.ht / 2), sd.ht, sd.dt, true)
		sd.B.Transparency = 1
		sd.stream.Transparency = 1
		for _, tx in ipairs(sd.tex) do tx.Transparency = 1 end
		return
	end
	left = math.clamp(left, 0, 1)
	local fill = 1 - left
	-- top = inverted cone: its Y-size goes down and its centre slides down (its tip stays at the neck)
	local hTop = sd.ht * left
	placeCone(core, sd.A, sd.Am, s, sd.gap + hTop / 2, hTop, sd.dt * (0.35 + 0.65 * left), false)
	-- bottom = upright cone: Y-size from 0 to full, its base stays on the bottom of the bulb
	local hBot = sd.hbFull * fill
	placeCone(core, sd.B, sd.Bm, s, sd.base + hBot / 2, hBot, sd.db * (0.45 + 0.55 * fill), true)
	-- the stream: neck -> top of the pile, while sand is still running
	local y0, y1 = sd.gap * 0.5, sd.base + hBot
	local len = math.max(0.05, y0 - y1)
	if frozen and left > 0.001 then
		sd.stream.Transparency = 0
		sd.stream.Size = Vector3.new(sd.w * s, len * s, sd.w * s)
		sd.stream.CFrame = core * CFrame.new(0, (y0 + y1) / 2 * s, 0)
		for _, tx in ipairs(sd.tex) do tx.Transparency = 0 tx.StudsPerTileU = sd.w * s tx.StudsPerTileV = 0.7 * s end
	else
		sd.stream.Transparency = 1
		for _, tx in ipairs(sd.tex) do tx.Transparency = 1 end
	end
end
-- draw both copies from the tracks' current values
local function drawSky(sk)
	if not sk.launched then return end -- v407: nothing in the sky until it leaves his hand (0.25 s)
	local v = sk.v
	local rise, scale, flip, left, spin = v.Rise.Value, v.Scale.Value * (v.Grow and v.Grow.Value or 1), v.Flip.Value, v.Sand.Value, v.Spin.Value
	sk.scale = scale
	local pos = sk.start:Lerp(sk.apex, rise)
	local flipping = not sk.frozen
	-- v407: faces the way he faces (his yaw), so the flip on its local Z turns in the plane his camera looks at
	local rot = flipping and CFrame.Angles(0, 0, math.pi * flip) or CFrame.Angles(0, spin, 0)
	local core = CFrame.new(pos) * (sk.yaw or CFrame.new()) * rot
	sk.core = core
	for _, cp in ipairs(sk.copies) do poseCopy(cp, core, scale, flipping, left, sk.frozen) end
	if sk.count then -- v527: the seconds left over the giant back-bling hourglass
		local n = Config.countdown(left * Config.DURATION)
		local txt = (sk.frozen and n > 0) and tostring(n) or ""
		if sk.count.Text ~= txt then sk.count.Text = txt end
	end
	if sk.trail and not sk.frozen then sk.trail.CFrame = core - Vector3.new(0, Config.SKY_HEIGHT * 0.5 * scale, 0) end
end
local function track(sk, value, t, style, dir, goal, delay)
	local tw = TweenService:Create(value, TweenInfo.new(t, style, dir, 0, false, delay or 0), { Value = goal })
	table.insert(sk.tweens, tw)
	tw:Play()
	return tw
end
-- the launch ring: a flat Neon-cyan (#00F0FF) shockwave ring expanding from the launch point (ring decals only)
local function launchRing(pos)
	local function ringAt(name, size, t, delay)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
		p.Transparency = 1 p.Size = Vector3.new(2, 0.1, 2) p.CFrame = CFrame.new(pos + Vector3.new(0, 0.15, 0))
		p.Parent = fxFolder
		local ds = {}
		for _, face in ipairs({ Enum.NormalId.Top, Enum.NormalId.Bottom }) do
			local d = Instance.new("Decal") d.Face = face d.Texture = IMG.ring d.Color3 = CYAN d.Parent = p table.insert(ds, d)
		end
		task.delay(delay, function()
			if not p.Parent then return end
			tween(p, t, { Size = Vector3.new(size, 0.1, size) }, Enum.EasingStyle.Quart)
			for _, d in ipairs(ds) do tween(d, t, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
		end)
		Debris:AddItem(p, t + delay + 0.05)
	end
	ringAt("SOPSkyLaunchRing", 44, 0.5, 0)
	ringAt("SOPSkyLaunchRing2", 30, 0.42, 0.07)
end
-- a streak of cyan sparks following it up
local function launchTrail(sk)
	local p = skyPart("SOPSkyTrail", Vector3.new(0.2, 0.2, 0.2), CYAN, Enum.Material.Neon, 1)
	p.CFrame = CFrame.new(sk.start)
	p.Parent = fxFolder
	local e = sparks(p, 120, 0.45)
	e.Acceleration = Vector3.new(0, -20, 0)
	sk.trail, sk.trailE = p, e
end
local function skyGui()
	local pg = pl:FindFirstChildOfClass("PlayerGui")
	if not pg then return nil end
	local g = Instance.new("ScreenGui")
	g.Name = "SOPSkyHourglassGui"
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.DisplayOrder = -5 -- under every HUD gui, over the world
	g.Parent = pg
	return g
end
-- the ViewportFrame covers exactly the 3D view (Camera.ViewportSize, at the bottom of the screen)
fitView = function(vp)
	local c = Workspace.CurrentCamera
	local vs = c and c.ViewportSize
	if vs and vs.X > 10 and vs.Y > 10 then
		vp.AnchorPoint = Vector2.new(0, 1)
		vp.Position = UDim2.new(0, 0, 1, 0)
		vp.Size = UDim2.fromOffset(vs.X, vs.Y)
	end
end
local function colourView(sk)
	local g = skyGui()
	if not g then return nil end
	local vp = Instance.new("ViewportFrame")
	vp.Name = "SkyHourglassColour"
	vp.BackgroundTransparency = 1
	vp.Size = UDim2.fromScale(1, 1)
	vp.Ambient = Color3.fromRGB(170, 165, 150)
	vp.LightColor = Color3.fromRGB(255, 248, 230)
	vp.LightDirection = Vector3.new(-0.35, -1, -0.45)
	vp.Parent = g
	local cam = Instance.new("Camera")
	cam.Parent = vp
	vp.CurrentCamera = cam
	sk.gui, sk.vp, sk.vcam = g, vp, cam
	fitView(vp)
	return vp
end
local function syncSkyCam(sk)
	local c = Workspace.CurrentCamera
	if sk.vcam and c then sk.vcam.CFrame = c.CFrame sk.vcam.FieldOfView = c.FieldOfView pcall(fitView, sk.vp) end
end
local function endSky(char, how) -- how: "shatter" (the 7 s ran out / a freeze ended), "poof" (a dropped windup) or nil (silent)
	local sk = skies[char]
	if not sk then return end
	if how == "shatter" and sk.meshMode and sk.launched and not sk.returning and char and char.Parent then
		-- v527: time resumes: a cyan pulse, then the giant hourglass shrinks and flies back onto his back (the one hourglass)
		sk.returning = true
		for _, tw in ipairs(sk.tweens or {}) do pcall(function() tw:Cancel() end) end
		for _, th in ipairs(sk.ticks or {}) do pcall(task.cancel, th) end
		sk.ticks = {}
		if sk.countGui then sk.countGui.Enabled = false end
		local m = sk.copies[1] and sk.copies[1].mesh
		local at = m and m:FindFirstChild("SandPour")
		if at then for _, e in ipairs(at:GetChildren()) do if e:IsA("ParticleEmitter") then e.Rate = 0 end end end
		pcall(function()
			local core = sk.core or CFrame.new(sk.apex)
			local glow = skyPart("SOPSkyFlash", Vector3.new(2, 2, 2), CYAN_HI, Enum.Material.Neon, 0.35, Enum.PartType.Ball)
			glow.CFrame = core glow.Parent = fxFolder
			local d = Config.SKY_HEIGHT * 1.6 * (sk.scale or 1)
			tween(glow, 0.35, { Size = Vector3.new(d, d, d), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			Debris:AddItem(glow, 0.4)
		end)
		local bb = sk.bling
		local backPos = (bb and bb.Parent and bb.Position) or sk.start
		-- re-aim the path: apex -> his back (Rise 1 -> 0 runs it backwards from the giant's current spot)
		sk.apex = (sk.core and sk.core.Position) or sk.apex
		sk.start = backPos
		local T = 0.5
		for name, goal in pairs({ Rise = 0, Scale = sk.s0 or 0.1, Grow = 1 }) do
			local nv = sk.v and sk.v[name]
			if nv then
				local tw = TweenService:Create(nv, TweenInfo.new(T, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Value = goal })
				table.insert(sk.tweens, tw) tw:Play()
			end
		end
		sound2D(SND_SKY.whoosh, 0.6, false, 1.3)
		table.insert(sk.ticks, task.delay(T, function()
			if skies[char] ~= sk then return end
			sk.returning = "done"
			endSky(char, nil)
			local root = rootOf(char)
			if root and bb and bb.Parent then
				local burst = skyPart("SOPSkyBurst", Vector3.new(0.2, 0.2, 0.2), CYAN, Enum.Material.Neon, 1)
				burst.CFrame = bb.CFrame burst.Parent = fxFolder
				local e = sparks(burst, 0, 0.6)
				e.Speed = NumberRange.new(4, 10) e.Rate = 220
				task.delay(0.12, function() e.Enabled = false end)
				Debris:AddItem(burst, 1)
				sound2D(SND_SKY.clink, 0.5, false, 1.1)
			end
		end))
		return
	end
	skies[char] = nil
	for _, tw in ipairs(sk.tweens or {}) do pcall(function() tw:Cancel() end) end
	for _, c in ipairs(sk.conns or {}) do pcall(function() c:Disconnect() end) end
	for _, th in ipairs(sk.ticks or {}) do pcall(task.cancel, th) end
	if sk.trailE then sk.trailE.Enabled = false Debris:AddItem(sk.trail, 1) end
	local core = sk.core or CFrame.new(sk.apex or sk.start)
	local s = sk.scale or 1
	if not sk.launched and how == "poof" then how = nil end -- v407: a windup dropped before it left his hand: nothing in the sky to burst
	if how then
		-- the burst: cyan sand shards, glass and gold chips fly out and fade (in the world: the colour is back)
		local n = (how == "shatter") and 34 or 12
		for i = 1, n do
			local pick = (i % 3)
			local col = (pick == 0 and SKY_SAND) or (pick == 1 and SKY_BULB) or SKY_GOLD
			local sz = (math.random() * 0.9 + 0.5) * math.max(s, 0.25) * 1.4
			local sh = skyPart("SOPSkyShard", Vector3.new(sz * 0.35, sz, sz * 0.6), col, (pick == 0) and Enum.Material.Neon or Enum.Material.SmoothPlastic, (pick == 1) and 0.35 or 0)
			local dir = Vector3.new(math.random() - 0.5, math.random() - 0.35, math.random() - 0.5)
			dir = (dir.Magnitude > 0.01) and dir.Unit or Vector3.yAxis
			local p0 = core.Position + dir * (Config.SKY_HEIGHT * 0.25 * s)
			sh.CFrame = CFrame.lookAt(p0, p0 + dir) * CFrame.Angles(math.random() * 6, math.random() * 6, 0)
			sh.Parent = fxFolder
			local d = (how == "shatter") and (Config.SKY_HEIGHT * (1.1 + math.random() * 0.9) * math.max(s, 0.3)) or 6
			tween(sh, 0.85, { CFrame = sh.CFrame + dir * d + Vector3.new(0, -3, 0), Transparency = 1, Size = sh.Size * 0.4 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			Debris:AddItem(sh, 0.9)
		end
		local burst = skyPart("SOPSkyBurst", Vector3.new(0.2, 0.2, 0.2), CYAN, Enum.Material.Neon, 1)
		burst.CFrame = core
		burst.Parent = fxFolder
		local e = sparks(burst, 0, 0.8)
		e.Speed = NumberRange.new(14, 30)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
		e.Rate = (how == "shatter") and 600 or 160
		task.delay(0.15, function() e.Enabled = false end)
		Debris:AddItem(burst, 1.6)
		if how == "shatter" then
			local glow = skyPart("SOPSkyFlash", Vector3.new(2, 2, 2), CYAN_HI, Enum.Material.Neon, 0.35, Enum.PartType.Ball)
			glow.CFrame = core glow.Parent = fxFolder
			local d = Config.SKY_HEIGHT * 1.5 * math.max(s, 0.3)
			tween(glow, 0.3, { Size = Vector3.new(d, d, d), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			Debris:AddItem(glow, 0.35)
		end
	end
	for p in pairs(sk.hidden or {}) do pcall(function() p.LocalTransparencyModifier = 0 end) end -- v407 (the server's hide is the real one)
	for _, cp in ipairs(sk.copies or {}) do pcall(function() cp.model:Destroy() end) end
	pcall(function() sk.model:Destroy() end)
	if sk.gui then pcall(function() sk.gui:Destroy() end) end
	if sk.v then pcall(function() sk.v:Destroy() end) end
end
-- the cast: build it and start the launch + flip tracks (the "cast" message and the "stasis" message reach this screen with the same
-- delay, so the flip lands here when the freeze does)
local function startSky(char, t0)
	endSky(char, nil)
	local root = rootOf(char)
	if not (char and char.Parent and root) then return end
	local torso = char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso") or root
	local sk = { char = char, tweens = {}, conns = {}, ticks = {}, copies = {} }
	-- v407: TargetCFrame = Torso.CFrame * CFrame.new(0, 18, -10): 18 studs up, 10 forward along his LookVector (his yaw only, so a
	-- tilted pose mid-animation can't tip it), fixed in the sky from the moment he casts
	local look = torso.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = (flat.Magnitude > 0.05) and flat.Unit or Vector3.new(0, 0, -1)
	local base = CFrame.new(torso.Position) * CFrame.Angles(0, math.atan2(-flat.X, -flat.Z), 0) -- (his yaw: LookVector = flat)
	local ox, oy, oz = Config.apexOffset()
	sk.apex = (base * CFrame.new(ox, oy, oz)).Position
	sk.yaw = base - base.Position
	local fr = relicOf(char)
	local bb = backBling(char) -- v527: the back-bling hourglass (one hourglass)
	sk.bling = bb
	sk.start = (bb and bb.Position) or (fr and fr.Position) or (torso.Position + Vector3.new(0, 1, 0)) -- replaced by his hand's position at the launch
	local s0
	if bb then s0 = math.clamp(bb.Size.Y / Config.SKY_HEIGHT, 0.02, 0.5)
	else s0 = math.clamp((fr and math.max(fr.Size.Y, fr.Size.X, fr.Size.Z) or 1.6) / Config.SKY_HEIGHT, 0.05, 0.5) end
	sk.s0 = s0
	-- both copies are built now (no build hitch at the launch) and only parented when it leaves his hand
	local hasTex = false
	if bb then pcall(function() hasTex = bb:IsA("MeshPart") and bb.TextureID ~= "" end) end
	local vp = (not bb or hasTex) and colourView(sk) or nil
	local world = bb and buildMeshCopy(bb, nil, true) or buildCopy(nil, true, vp ~= nil)
	sk.model = world.model
	table.insert(sk.copies, world)
	local colour = vp and (bb and buildMeshCopy(bb, nil, false) or buildCopy(nil, false)) or nil
	if colour then table.insert(sk.copies, colour) end
	if bb then
		sk.meshMode = true
		local bg = world.model:FindFirstChild("SkyCount")
		sk.count = bg and bg:FindFirstChild("N") or nil
		sk.countGui = bg
	end
	-- the tracks (NumberValues tweened by TweenService; each change redraws)
	local f = Instance.new("Folder")
	f.Name = "SOPSkyTracks"
	sk.v = {}
	for name, v0 in pairs({ Rise = 0, Scale = s0, Flip = 0, Sand = 1, Spin = 0, Grow = 1 }) do
		local nv = Instance.new("NumberValue")
		nv.Name = name
		nv.Value = v0
		nv.Parent = f
		sk.v[name] = nv
	end
	f.Parent = fxFolder
	skies[char] = sk
	for _, nv in pairs(sk.v) do
		table.insert(sk.conns, nv.Changed:Connect(function()
			if skies[char] ~= sk then return end
			local ok, err = pcall(drawSky, sk)
			if not ok then warn("[TemporalStasis] sky hourglass: " .. tostring(err)) endSky(char, nil) end
		end))
	end
	-- the colour copy's camera follows this screen's camera
	if sk.vcam then table.insert(sk.conns, RunService.RenderStepped:Connect(function() if skies[char] == sk then syncSkyCam(sk) end end)) syncSkyCam(sk) end
	local U = Config.UNHOLSTER_AT
	-- Phase 1 (0.25-0.75 s): it leaves his hand and glides to the apex while it grows, Quad/Out, together (one 0.5 s tween each)
	track(sk, sk.v.Rise, Config.LAUNCH_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 1, U)
	track(sk, sk.v.Scale, Config.LAUNCH_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 1, U)
	-- Phase 2 (0.5-0.75 s): the 180-degree snap flip on its local Z, Back/Out (overshoots, settles on exactly 180) - lands with the snap
	track(sk, sk.v.Flip, Config.FLIP_TIME, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 1, Config.CAST_TIME - Config.FLIP_TIME)
	-- 0.25 s: his hand has reached the relic: it leaves the HAND (the spot the hand is at, from his own Right Shoulder joint and the arm
	-- track's reach key), the relic on his spine is gone (here at once; the server's replicated hide follows), whoosh + clink
	table.insert(sk.ticks, task.delay(U, function()
		if skies[char] ~= sk then return end
		local okH, hand = pcall(function()
			if sk.bling then -- v527: he has grabbed it off his back: it leaves from his right hand (raised over his shoulder)
				local arm = char:FindFirstChild("Right Arm")
				return (arm.CFrame * CFrame.new(0, -arm.Size.Y * 0.5, 0)).Position
			end
			return char:FindFirstChild("HourglassRelic").Position -- v414: it rises out of the hourglass on his back
		end)
		if okH and typeof(hand) == "Vector3" then sk.start = hand end
		sk.hidden = {}
		for _, n in ipairs(Config.RELIC or {}) do
			local p = char:FindFirstChild(n, true)
			if p and p:IsA("BasePart") then sk.hidden[p] = true p.LocalTransparencyModifier = 1 end
		end
		if sk.bling and sk.bling.Parent then sk.hidden[sk.bling] = true sk.bling.LocalTransparencyModifier = 1 end -- v527: off his back
		sk.launched = true
		world.model.Parent = fxFolder
		if colour and sk.vp then colour.model.Parent = sk.vp end
		pcall(drawSky, sk)
		launchRing(torso.Position - Vector3.new(0, 2.6, 0))
		launchTrail(sk)
		sound2D(SND_SKY.whoosh, 0.75, false, 1.0)
		sound2D(SND_SKY.wind, 0.45, false, 1.25)
		sound2D(SND_SKY.clink, 0.55, false, 1)
	end))
	-- the stream's sparkle scrolls down (a repeating track)
	for _, cp in ipairs(sk.copies) do
		for _, tx in ipairs(cp.sand.tex) do table.insert(sk.tweens, TweenService:Create(tx, TweenInfo.new(0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), { OffsetStudsV = -0.7 })) end
	end
	-- safety: a lost server message never leaves it in the sky
	table.insert(sk.ticks, task.delay(Config.CAST_TIME + 1.5, function() if skies[char] == sk and not sk.frozen then endSky(char, "poof") end end))
end
-- the freeze began: the drain + spin tracks, the thump + chime, then 6 ticks (1 per second)
local function skyFreeze(char, tFreeze, duration)
	local sk = skies[char]
	if not sk then return end
	sk.frozen = true
	for _, nv in ipairs({ sk.v.Rise, sk.v.Scale, sk.v.Flip }) do nv.Value = 1 end -- the flip has landed (snap any late frame to the pose)
	pcall(drawSky, sk)
	local late = math.clamp(Workspace:GetServerTimeNow() - (tFreeze or Workspace:GetServerTimeNow()), 0, 1)
	local d = math.max(0.1, (duration or Config.DURATION) - late)
	track(sk, sk.v.Sand, d, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0)
	track(sk, sk.v.Spin, d, Enum.EasingStyle.Linear, Enum.EasingDirection.In, Config.SKY_SPIN * (duration or Config.DURATION))
	-- v527: it keeps growing while time is frozen (the owner: "grow in size when the ability works")
	track(sk, sk.v.Grow, d, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, Config.SKY_GROW or 1)
	if sk.meshMode then
		if sk.countGui then sk.countGui.Enabled = true end
		local m = sk.copies[1] and sk.copies[1].mesh
		local at = m and m:FindFirstChild("SandPour")
		if at then
			local e1, e2 = at:FindFirstChild("SandPour"), at:FindFirstChild("TimeMotes")
			if e1 then e1.Rate = 45 end
			if e2 then e2.Rate = 14 end
		end
	end
	for i, tw in ipairs(sk.tweens) do if tw.Instance and tw.Instance:IsA("Texture") then tw:Play() end end
	-- 0.75 s: deep sub-bass impact thump + a crisp temporal clock chime
	sound2D(SND_SKY.thump, 1, false, 1)
	sound2D(SND_SKY.chime, 0.8, false, 1)
	for _, k in ipairs(Config.tickTimes()) do
		local at = k - late
		if at >= 0 then
			table.insert(sk.ticks, task.delay(at, function()
				if skies[char] == sk then sound2D(SND.tick, 1, false, 1.12) end
			end))
		end
	end
	table.insert(sk.ticks, task.delay(d + 1.5, function() if skies[char] == sk then endSky(char, "shatter") end end))
end

local thaw -- forward
local function onStasis(char, center, t0, duration, caught)
	endCast(true)
	if active then thaw(active.char, nil, "replaced") end
	if not (char and char.Parent) then return end
	local a = { char = char, caught = {}, endLocal = os.clock() + (duration or Config.DURATION) - math.max(0, Workspace:GetServerTimeNow() - (t0 or Workspace:GetServerTimeNow())) }
	a.endServer = (t0 or Workspace:GetServerTimeNow()) + (duration or Config.DURATION)
	for _, m in ipairs(caught or {}) do if typeof(m) == "Instance" then a.caught[m] = true end end
	active = a
	local root = rootOf(char)
	local c = (root and root.Position) or center or Vector3.zero
	-- v405: the freeze's sounds (sub-bass thump + clock chime) come with the sky hourglass (skyFreeze); no snap
	a.gui = screenGui()
	snapPulse(a.gui)
	shockwave(c)
	-- the world drains (v405 grade: Saturation -0.65, Contrast +0.25, Tint (225, 245, 255) - crisp, not muddy blue)
	a.cc = cc("SOPStasisWorld")
	task.delay(0.08, function()
		if active == a and a.cc.Parent then tween(a.cc, 0.3, { Saturation = Config.SATURATION, Contrast = Config.CONTRAST, TintColor = Color3.fromRGB(Config.TINT[1], Config.TINT[2], Config.TINT[3]) }) end
	end)
	-- he stays the bright thing in the grey world
	pcall(function()
		local hl = Instance.new("Highlight")
		hl.Name = "SOPStasisGlow"
		hl.FillColor = Color3.fromRGB(0, 240, 255) -- v405 directive: cyan fill 0.75, white outline 0 (he pops as the god of the arena)
		hl.FillTransparency = 0.75
		hl.OutlineColor = Color3.fromRGB(255, 255, 255)
		hl.OutlineTransparency = 0.0
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Adornee = char
		hl.Parent = fxFolder
		a.hl = hl
		local torso = char:FindFirstChild("Torso") or root
		if torso then
			local li = Instance.new("PointLight")
			li.Name = "SOPStasisLight"
			li.Color = CYAN li.Brightness = 3 li.Range = 16 li.Shadows = false
			li.Parent = torso
			a.light = li
			a.aura = sparks(torso, 25, 0.9)
		end
	end)
	-- v400: no HUD countdown badge any more - the giant sky hourglass is the countdown (startSky / skyFreeze)
	-- and him, in full colour over the grey world (once the colour has drained)
	task.delay(0.12, function() if active == a then pcall(colourCopy, a, char, a.gui) end end)
	-- the world's sounds go quiet (v405: no bass hum under it any more - only the clock ticks)
	a.mutes = muteWorld()
	freezeLocal(a)
	a.conn = RunService.RenderStepped:Connect(function()
		if active ~= a then return end
		local left = a.endServer - Workspace:GetServerTimeNow()
		if a.hg then pcall(a.hg.update, left, os.clock()) end
		if a.vp then pcall(syncCopy, a) end
		pcall(holdLocal, a)
		if os.clock() > a.endLocal + 0.6 then thaw(a.char, nil, "timeout") end -- safety: the server's thaw got lost
	end)
end

function thaw(char, list, why)
	local a = active
	if not a or (char and a.char ~= char) then
		if list then for _, m in ipairs(list) do if typeof(m) == "Instance" and m.Parent then pcall(glassBurst, m) end end end
		return
	end
	active = nil
	if a.conn then a.conn:Disconnect() end
	restoreLocal(a, why)
	local big = why ~= "replaced"
	if big then sound2D(SND.shatter, 1, false, 1) sound2D(SND_SKY.elec, 0.7, false, 1) end -- v405: glass shatter + electrical chime
	-- colour floods back
	if a.cc then tween(a.cc, 0.35, { Saturation = 0, Contrast = 0, TintColor = Color3.new(1, 1, 1) }) Debris:AddItem(a.cc, 0.4) end
	for _, eq in ipairs(a.mutes or {}) do tween(eq, 0.2, { HighGain = 0, MidGain = 0, LowGain = 0 }) Debris:AddItem(eq, 0.25) end
	if a.hum then local h = a.hum tween(h, 0.15, { Volume = 0 }) Debris:AddItem(h, 0.2) end
	if a.hl then local hl = a.hl tween(hl, 0.4, { OutlineTransparency = 1, FillTransparency = 1 }) Debris:AddItem(hl, 0.45) end
	if a.light then a.light:Destroy() end
	if a.aura then a.aura.Enabled = false Debris:AddItem(a.aura, 1) end
	if a.vp then a.vp:Destroy() a.vp = nil end
	if a.gui then
		local gui = a.gui
		if a.hg then -- v397: the countdown badge pops and bursts into a few shards where it sits (no more centre-screen hourglass)
			local ok, cx, cy = pcall(a.hg.finish, big)
			if big then screenShards(gui, ok and cx or 0.5, ok and cy or 0.12, 10, 0.12, 0.03) end
		end
		if big then
			screenCracks(gui)
			local flash = Instance.new("Frame")
			flash.Size = UDim2.fromScale(1, 1) flash.BorderSizePixel = 0
			flash.BackgroundColor3 = Color3.new(1, 1, 1) flash.BackgroundTransparency = 0.45 flash.ZIndex = 23
			flash.Parent = gui
			tween(flash, 0.25, { BackgroundTransparency = 1 })
		end
		Debris:AddItem(gui, 0.8)
	end
	if big then
		local seen = {}
		for m in pairs(a.caught) do seen[m] = true if m.Parent then pcall(glassBurst, m) end end
		for _, m in ipairs(list or {}) do if typeof(m) == "Instance" and not seen[m] and m.Parent then pcall(glassBurst, m) end end
	end
end

-- ===== v414 CHRONOS CLASSIC R6: THE CAST + THE IDLE (every screen, every Chronos; looks only) =====
-- (assistant, Oct 22 2026; the owner's 7:13 PM "Poke" directive; replaces v407's right-arm hand track.) Written into Motor6D.Transform in
-- PreSimulation, after the Animator has posed him, so it wins over his own animations and blends back into them; nothing to load.
--  * Cast (Config.castPose, from the cast message): both arms swing out level to the sides, the head tilts up, and the hourglass on his
--    back spins (Config.hourglassSpin, its Motor6D "HourglassWeld") and bursts neon-cyan shockwave rings + sparks (its StasisBurst
--    emitters) as the cast starts and again at the snap.
--  * Idle (always): a gentle floating sine bob on his RootJoint (Config.bob; the 0.5-stud lift itself is the rig's Humanoid.HipHeight)
--    and, while he stands, his left arm held slightly raised forward (Config.IDLE_LEFT_RAISE) with the celestial sparkles at that hand
--    (the rig's own emitter); the right arm hangs relaxed (his own idle).
local arms = {} -- [character] = { t0 = os.clock() at the cast, hum }
local poseChars = {} -- [character] = { j = his joints, hum, raise = 0..1, phase }
local lastWrite = setmetatable({}, { __mode = "k" }) -- [motor] = the Transform we wrote last frame
local function motorOf(p, n)
	local j = p and p:FindFirstChild(n)
	return (j and j:IsA("Motor6D")) and j or nil
end
local function jointsOf(char)
	local torso = char:FindFirstChild("Torso")
	return { rs = motorOf(torso, "Right Shoulder"), ls = motorOf(torso, "Left Shoulder"), nk = motorOf(torso, "Neck"),
		rj = motorOf(char:FindFirstChild("HumanoidRootPart"), "RootJoint"), hg = motorOf(torso, "HourglassWeld") }
end
local function poseOf(char)
	local s = poseChars[char]
	if not s and char and char.Parent and char:FindFirstChild("Torso") then
		s = { j = jointsOf(char), hum = char:FindFirstChildOfClass("Humanoid"), raise = 0, phase = math.random() * 10 }
		poseChars[char] = s
	end
	return s
end
-- the Animator re-poses a joint every frame it animates it; if it didn't this frame, start from his rest pose, not from our last write
local function basePose(m)
	local cur = m.Transform
	if lastWrite[m] and cur == lastWrite[m] then cur = CFrame.new() end
	return cur
end
local function writePose(m, cf)
	m.Transform = cf
	lastWrite[m] = cf
end
local function burst(char, k)
	local hg = char and char:FindFirstChild("HourglassRelic")
	if not hg then return end
	for _, e in ipairs(hg:GetDescendants()) do
		local n = e:IsA("ParticleEmitter") and e:GetAttribute("StasisBurst")
		if type(n) == "number" then pcall(function() e:Emit(math.max(1, math.floor(n * k))) end) end
	end
end
local function armStop(char)
	arms[char] = nil
	local s = poseChars[char]
	if s and s.j.hg and s.j.hg.Parent then pcall(writePose, s.j.hg, CFrame.new()) end
end
local function armStart(char)
	armStop(char)
	if not poseOf(char) then return end
	local st = { t0 = os.clock(), hum = char:FindFirstChildOfClass("Humanoid") }
	arms[char] = st
	burst(char, 0.5)
	task.delay(Config.CAST_TIME, function() if arms[char] == st then burst(char, 1) end end)
end
local function isPoseChar(c)
	return c and c:IsA("Model") and c:GetAttribute("ChronosVersion") ~= nil and c:FindFirstChild("Torso") ~= nil
end
task.spawn(function()
	while true do
		for _, c in ipairs(Workspace:GetChildren()) do if isPoseChar(c) then poseOf(c) end end
		task.wait(1)
	end
end)
local function poseStep(dt)
	dt = (type(dt) == "number" and dt > 0) and dt or 1 / 60
	local now = os.clock()
	for char, s in pairs(poseChars) do
		if not char.Parent then poseChars[char] = nil arms[char] = nil continue end
		local j, hum = s.j, s.hum
		local alive = not hum or hum.Health > 0
		local st = arms[char]
		local t = st and (now - st.t0)
		if st and (t >= Config.CAST_END or not alive) then armStop(char) st = nil t = nil end
		local w, rs, ls, nk = 0, nil, nil, nil
		if st then w, rs, ls, nk = Config.castPose(t) end
		pcall(function()
			if j.rj and j.rj.Parent and alive then writePose(j.rj, basePose(j.rj) * CFrame.new(0, 0, Config.bob(now + s.phase))) end
			local standing = alive and hum and hum.MoveDirection.Magnitude < 0.1 and char:FindFirstChildOfClass("Tool") == nil
			s.raise = s.raise + ((standing and 1 or 0) - s.raise) * math.min(1, dt * 5)
			if j.ls and j.ls.Parent then
				local out = basePose(j.ls) * CFrame.Angles(0, 0, -Config.IDLE_LEFT_RAISE * s.raise)
				if w > 0 then out = out:Lerp(CFrame.Angles(ls[1], ls[2], ls[3]), w) end
				writePose(j.ls, out)
			end
			if w > 0 and j.rs and j.rs.Parent then writePose(j.rs, basePose(j.rs):Lerp(CFrame.Angles(rs[1], rs[2], rs[3]), w)) end
			if w > 0 and j.nk and j.nk.Parent then writePose(j.nk, basePose(j.nk):Lerp(CFrame.Angles(nk[1], nk[2], nk[3]), w)) end
			if st and j.hg and j.hg.Parent then writePose(j.hg, CFrame.Angles(0, Config.hourglassSpin(t), 0)) end
		end)
	end
end
do
	local ok = pcall(function() RunService.PreSimulation:Connect(poseStep) end)
	if not ok then pcall(function() RunService.Stepped:Connect(function(_, dt) poseStep(dt) end) end) end
end

fxRemote.OnClientEvent:Connect(function(kind, char, ...)
	local ok, err = pcall(function(...)
		if kind == "cast" then
			local t0, castTime = ...
			pcall(armStart, char) -- v407: the hand
			onCast(char, t0, castTime)
			local okS, errS = pcall(startSky, char, t0) -- v400
			if not okS then warn("[TemporalStasis] sky hourglass: " .. tostring(errS)) end
		elseif kind == "cancel" then
			pcall(armStop, char) -- v407
			if cast and cast.char == char then endCast(false) end
			pcall(endSky, char, "poof") -- v400: a dropped windup
		elseif kind == "stasis" then
			local center, t0, duration, caught = ...
			onStasis(char, center, t0, duration, caught)
			pcall(skyFreeze, char, t0, duration) -- v400: the drain + ticks on the server's freeze clock
		elseif kind == "thaw" then
			local list, why = ...
			thaw(char, list, why)
			pcall(endSky, char, why ~= "replaced" and "shatter" or nil) -- v400: it bursts; the relic is back on his spine (server)
		end
	end, ...)
	if not ok then warn("[TemporalStasis] " .. tostring(err)) end
end)
-- your own character respawning mid-freeze: nothing of ours is left on the old one (the GUI is ResetOnSpawn = false and the
-- freeze ends on its own clock); a lost windup lift is dropped
pl.CharacterRemoving:Connect(function(c) if cast and cast.char == c then endCast(false) end end)

-- ===== Chronos himself: halo hands, step dials, sprint orbit, jump glyphs, idle tick, cane hidden with an item =====
local chronos = {} -- [char] = state
local NUMERALS = { "XII", "III", "VI", "IX", "I", "IV", "VII", "X" }
local function stepDial(pos)
	local p, d = floorDecal("StepDial", IMG.dial, 2.4, pos, CYAN_HI, 0.35)
	p.CFrame = p.CFrame * CFrame.Angles(0, math.random() * 6.28, 0)
	tween(d, 1.3, { Transparency = 1 })
	tween(p, 1.3, { CFrame = p.CFrame * CFrame.Angles(0, math.rad(-60), 0), Size = Vector3.new(3, 0.05, 3) })
	Debris:AddItem(p, 1.4)
end
local function glyphBurst(char)
	local r = rootOf(char)
	if not r then return end
	local y = footY(char) + 0.4
	for k = 1, 8 do
		local a = k / 8 * math.pi * 2
		local p = anchorPart("Glyph", Vector3.new(0.2, 0.2, 0.2), CFrame.new(r.Position.X, y, r.Position.Z))
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromScale(1.4, 1.4) bb.LightInfluence = 0 bb.AlwaysOnTop = false
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1 t.Size = UDim2.fromScale(1, 1) t.Font = Enum.Font.Antique t.TextScaled = true
		t.TextColor3 = CYAN_HI t.TextStrokeColor3 = CYAN t.TextStrokeTransparency = 0.3 t.Text = NUMERALS[k]
		t.Parent = bb
		bb.Parent = p
		tween(p, 0.6, { CFrame = CFrame.new(r.Position.X + math.cos(a) * 3.2, y + 0.9, r.Position.Z + math.sin(a) * 3.2) }, Enum.EasingStyle.Quint)
		tween(t, 0.6, { TextTransparency = 1, TextStrokeTransparency = 1 })
		Debris:AddItem(p, 0.7)
	end
	local p, d = floorDecal("JumpDial", IMG.dial, 2, Vector3.new(r.Position.X, y - 0.33, r.Position.Z), CYAN_HI, 0.2)
	tween(p, 0.4, { Size = Vector3.new(5, 0.05, 5) }, Enum.EasingStyle.Quint)
	tween(d, 0.45, { Transparency = 1 })
	Debris:AddItem(p, 0.5)
end
local function isChronos(char)
	-- SOP v391c: the new Chronos figure has no halo; his rig carries the ChronosVersion attribute
	return char and (char:GetAttribute("ChronosVersion") ~= nil or (char:FindFirstChild("HaloHands") ~= nil and char:FindFirstChild("Halo") ~= nil))
end
local function setupChronos(char)
	if chronos[char] or not isChronos(char) then return end
	local halo = char:FindFirstChild("Halo")
	local motor = halo and halo:FindFirstChild("HaloHands")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	if not (motor and motor:IsA("Motor6D")) then motor = nil end -- SOP v391c: no halo hands on the new figure
	local st = { motor = motor, base = motor and motor.C0, hum = hum, nextStep = 0, foot = 1, orbit = nil, idleTick = nil }
	chronos[char] = st
	st.conns = {
		hum.StateChanged:Connect(function(_, new)
			if new == Enum.HumanoidStateType.Jumping then glyphBurst(char) end
		end),
		char.AncestryChanged:Connect(function(_, parent)
			if parent == nil then
				local s = chronos[char]
				chronos[char] = nil
				if s then
					for _, c in ipairs(s.conns) do c:Disconnect() end
					if s.orbit then for _, p in ipairs(s.orbit) do p:Destroy() end end
					if s.idleTick then s.idleTick:Destroy() end
				end
			end
		end),
	}
end
local function scan()
	for _, p in ipairs(Players:GetPlayers()) do
		local c = p.Character
		if c and not chronos[c] and isChronos(c) then setupChronos(c) end
	end
end
task.spawn(function() while true do scan() task.wait(1) end end)

RunService.RenderStepped:Connect(function()
	local now = os.clock()
	for char, st in pairs(chronos) do
		if not char.Parent then continue end
		local casting = char:GetAttribute("StasisCast") ~= nil
		-- halo hands: tick twice a second (a 6 degree jump); whirl while he casts
		local ang = casting and (-now * 6) or (-math.floor(now * 2) * math.rad(6))
		if st.motor then pcall(function() st.motor.C0 = st.base * CFrame.Angles(0, 0, ang) end) end
		-- the cane hides while an item is held (the item takes that hand)
		local holding = char:FindFirstChildOfClass("Tool") ~= nil
		for _, n in ipairs({ "Cane", "Neon_Cane", "Staff" }) do
			local cp = char:FindFirstChild(n)
			if cp then cp.LocalTransparencyModifier = holding and 1 or 0 end
		end
		local orb = char:FindFirstChild("Staff") and char.Staff:FindFirstChild("OrbAttachment")
		local ol = orb and orb:FindFirstChild("OrbLight")
		if ol then ol.Enabled = not holding end -- SOP v391c: the staff orb's light goes with the staff
		local hum = st.hum
		local moving = hum.MoveDirection.Magnitude > 0.1 and hum.FloorMaterial ~= Enum.Material.Air
		local p = Players:GetPlayerFromCharacter(char)
		local sprinting = moving and p and p:GetAttribute("Sprinting") == true
		-- walk: faint clock dials under each step
		if moving and not sprinting and now >= st.nextStep then
			st.nextStep = now + 0.5
			st.foot = -st.foot
			local leg = char:FindFirstChild(st.foot > 0 and "Left Leg" or "Right Leg")
			if leg then stepDial(Vector3.new(leg.Position.X, footY(char) + 0.06, leg.Position.Z)) end
		end
		-- sprint: three glowing clock hands orbit his torso
		local torso = char:FindFirstChild("Torso")
		if sprinting and torso then
			if not st.orbit then
				st.orbit = {}
				for k = 1, 3 do
					local h = Instance.new("Part")
					h.Name = "OrbitHand" h.Anchored = true h.CanCollide = false h.CanQuery = false h.CanTouch = false h.CastShadow = false
					h.Material = Enum.Material.Neon h.Color = CYAN
					h.Size = Vector3.new(0.14, 0.14, k == 1 and 1.5 or 1.0)
					h.Parent = fxFolder
					st.orbit[k] = h
				end
			end
			for k, h in ipairs(st.orbit) do
				local a = now * 5 + k * (math.pi * 2 / 3)
				local off = Vector3.new(math.cos(a) * 2.1, 0.3 * math.sin(a * 2), math.sin(a) * 2.1)
				local pos = torso.Position + off
				h.CFrame = CFrame.lookAt(pos, pos + Vector3.new(-math.sin(a), 0, math.cos(a)))
			end
		elseif st.orbit then
			for _, h in ipairs(st.orbit) do h:Destroy() end
			st.orbit = nil
		end
		-- idle: a faint clock tick under the foot tap (your own Chronos only)
		if char == pl.Character then
			-- v405b: quiet while his sky hourglass is up, so the drain's 6 global ticks (1 per second) are the only clock you hear
			local idle = not moving and hum.FloorMaterial ~= Enum.Material.Air and not casting and skies[char] == nil
			if idle and not st.idleTick and torso then
				st.idleTick = sound(SND.tick, torso, 0.12, true, 30, 0.5)
			elseif not idle and st.idleTick then
				st.idleTick:Destroy()
				st.idleTick = nil
			end
		end
	end
end)
