-- TemporalStasis (Tab, SOP Test v391 candidate, Oct 22 2026; v397 Oct 22: 7 s + hourglass countdown badge, no banner; v398/v399: badge placement): CHRONOS - client looks for the "TEMPORAL STASIS" v2 blessing (the owner's spec,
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
local function isChronos(char)
	return char and char:FindFirstChild("HaloHands") ~= nil and char:FindFirstChild("Halo") ~= nil
end

-- ===== the windup: levitation (own Chronos only), ticking, sparks =====
local cast = nil -- { char, ap, att, conn, emitter, tick }
local function endCast(keepHover)
	local c = cast
	if not c then return end
	cast = nil
	if c.conn then c.conn:Disconnect() end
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
	cast.tick = sound2D(SND.tickMuffled, 0.9, false, 1)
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
		local start = root.Position
		local tStart = os.clock() - math.max(0, Workspace:GetServerTimeNow() - (t0 or Workspace:GetServerTimeNow()))
		cast.conn = RunService.Heartbeat:Connect(function()
			local a = math.clamp((os.clock() - tStart) / (castTime or Config.CAST_TIME), 0, 1)
			local e = 1 - (1 - a) * (1 - a) -- ease out
			ap.Position = start + Vector3.new(0, Config.LEVITATE * e, 0)
		end)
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
	local inv = cc("SOPStasisInvert")
	inv.TintColor = Color3.fromRGB(150, 255, 255)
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

-- v397 (Tab, Oct 22; the owner 10:12 AM: "Chronos shouldn't see the Chronos has frozen time thing ... an hourglass custom made image ui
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
			tween(eq, 0.25, { HighGain = -80, MidGain = -80, LowGain = -80 })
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
	sound2D(SND.snap, 1, false, 1)
	a.gui = screenGui()
	snapPulse(a.gui)
	shockwave(c)
	-- the world drains to monochrome (Saturation -0.8)
	a.cc = cc("SOPStasisWorld")
	task.delay(0.08, function()
		if active == a and a.cc.Parent then tween(a.cc, 0.3, { Saturation = Config.SATURATION, Contrast = 0.12, TintColor = Color3.fromRGB(236, 246, 255) }) end
	end)
	-- he stays the bright thing in the grey world
	pcall(function()
		local hl = Instance.new("Highlight")
		hl.Name = "SOPStasisGlow"
		hl.FillColor = CYAN
		hl.FillTransparency = 0.88
		hl.OutlineColor = CYAN
		hl.OutlineTransparency = 0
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
	-- the hourglass alert
	if a.gui then local okH, hg = pcall(hourglass, a.gui) if okH then a.hg = hg else warn("[TemporalStasis] countdown badge: " .. tostring(hg)) end end -- v397
	-- and him, in full colour over the grey world (once the colour has drained)
	task.delay(0.12, function() if active == a then pcall(colourCopy, a, char, a.gui) end end)
	-- dead silence under a bass hum
	a.mutes = muteWorld()
	a.hum = sound2D(SND.hum, 0, true, 0.75)
	tween(a.hum, 0.4, { Volume = 0.7 })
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
	if big then sound2D(SND.shatter, 1, false, 1) end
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

fxRemote.OnClientEvent:Connect(function(kind, char, ...)
	local ok, err = pcall(function(...)
		if kind == "cast" then
			local t0, castTime = ...
			onCast(char, t0, castTime)
		elseif kind == "cancel" then
			if cast and cast.char == char then endCast(false) end
		elseif kind == "stasis" then
			local center, t0, duration, caught = ...
			onStasis(char, center, t0, duration, caught)
		elseif kind == "thaw" then
			local list, why = ...
			thaw(char, list, why)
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
			local idle = not moving and hum.FloorMaterial ~= Enum.Material.Air and not casting
			if idle and not st.idleTick and torso then
				st.idleTick = sound(SND.tick, torso, 0.12, true, 30, 0.5)
			elseif not idle and st.idleTick then
				st.idleTick:Destroy()
				st.idleTick = nil
			end
		end
	end
end)
