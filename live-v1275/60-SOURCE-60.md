# v1275 source pack 60

Dated Nov 19, 2026 reference, exported Nov 20. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0578-part-1

Path: `StarterPlayer/StarterPlayerScripts/TemporalStasis.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `a5eb30c6b3cc8b0593493890abd09f03e86ab5f35935e1ea8fcdd6fe02cf39d0`.

````lua
-- v416 CHRONOS MAGE AVATAR (Tab, Oct 23 2026): only the join-time preload changed (instances, not id strings) - see "v416" below.
-- v414 CHRONOS CLASSIC R6 (Tab, Oct 22 2026; the owner's 7:13 PM "Poke" directive): the cast is both arms out level + head up while the
-- hourglass on his back spins and bursts (it no longer leaves his back; the sky hourglass rises out of it), plus his idle hover bob and
-- raised left arm - see "v414 CHRONOS CLASSIC R6: THE CAST + THE IDLE" below. Grade / EQ / timings unchanged.
-- v407 CHRONOS PASS 3 (Tab, Oct 22; the owner's 3:32 PM "Poke" directive): THE HAND - an R6 right-arm cast track on the Right Shoulder
-- Motor6D, played on every screen from the cast message (Config.ARM_KEYS: reach back to the spine relic 0-0.25 s, thrust up 0.25-0.4 s,
-- locked finger-snap pose at chest height 0.5-0.75 s, the snap at 0.75 s with the flip + freeze). The hourglass leaves his HAND at 0.25 s
-- and glides to TargetCFrame = Torso.CFrame * CFrame.new(0, 18, -10) over 0.5 s (Quad/Out); the flip is its last 0.25 s. The glass is one
-- outer shell MeshPart (Glass, 0.65, (200, 245, 255)) drawn once (no stacked layers); the round music is muffled through an equalizer
-- (High -60, Mid -20, Low +5) for the freeze and comes back at the shatter.
-- v405 HOURGLASS POLISH (Tab, Oct 22; the owner's 12:45 PM "Poke" directive): smooth TweenService tracks, Torso+4 -> Torso+32, 12 studs,
-- 0.75 s flip gate, saturated gold cartoon frame + rim Highlight, cyan sand tuned "not too bright or neon", stays in colour all cast,
-- grade -0.65 / +0.25 / (225,245,255), white-outlined cyan Chronos highlight, no hum / alarm, new launch / freeze / shatter sounds.
-- TemporalStasis (Tab, SOP Test v391 candidate, Oct 22 2026; v397 Oct 22: 7 s + hourglass countdown badge, no banner; v398/v399: badge placement): CHRONOS - client looks for the "TEMPORAL STASIS" v2 blessing (the owner's spec,
-- v400 SKY HOURGLASS (Tab, Oct 22; the owner 11:05 AM + his "Poke" directive): the HUD countdown badge is gone. Chronos's hourglass relic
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
-- v416 (Tab, Oct 23 2026, Chronos mage avatar): the old list asked for MESH ids as plain strings, which Roblox fetches as images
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
	-- v97x (Tab bug hunt, Nov 10): Settings > Screen Flash off = no negative-contrast flash, white flash or red/cyan split here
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

-- ===== v405 THE SKY HOURGLASS, polished (Tab, Oct 22; the owner's 12:45 PM "Poke" overhaul directive + 12:47 PM "make the sand more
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
-- (Tab, Oct 22 2026; the owner's 7:13 PM "Poke" directive; replaces v407's right-arm hand track.) Written into Motor6D.Transform in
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
````

## s0579-part-1

Path: `StarterPlayer/StarterPlayerScripts/WaterFX.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `2913df6c909562dd63d3a2e6c8e5ddbe67ba166d05f7209b0f519c00dbfb9f09`.

````lua
-- SOP Test (Tab, Nov 3 2026): plain Roblox water. Pillar whitewater/froth/spray off (PILLAR_FOAM), local wave cap = Roblox default 0.15 / 10. Splashes unchanged.
-- SOP Test v313 (Tab, Oct 18 2026, overnight): CALMER WATER (the owner: "improve the water, it's too much rn"). Same realistic
-- look, turned down: lighter whitewater + froth at the pillars, far fewer random spray slaps, half the rise-start surge, a slightly
-- smaller splash crown with fewer droplets, quieter splash sounds, and gentler terrain waves on THIS screen (Terrain wave size /
-- speed are capped locally at 0.22 / 8; the server's values, the rise, the KillPlane, WaterDeath and WaterImmune are untouched).
-- SOP Test v228 (Tab, Oct 13 2026): layered realistic splash (see the splashes section); the rest is v208.
-- SOP Test v208 (Tab, Oct 13 2026): REALISTIC water. Replaces v207's toon look (the owner: "more realistic, no cartoony").
-- VISUAL ONLY, on this client. It only READS where the water already is (the server's KillPlane during the rise, else
-- the round's WaterLevel %). The rising water itself (RoundSystem: trigger, speed, heights, timing), the drown check
-- (WaterDeath), WaterImmune, the KillPlane and the timer are NOT touched by this script.
-- The water surface itself is Roblox terrain water (deep teal ocean colour, reflections and swell set on Terrain).
-- This script adds only what terrain water can't do, all in a local folder workspace.SOPWaterFX (anchored, no collision,
-- no touch, no query, no shadow):
--   * subtle broken whitewater + drifting froth where the sea meets each pillar, riding the water as it rises
--   * white spray off the pillars now and then (more while the water rises)
--   * realistic splashes (white spray crown, droplets, mist, a whitewater patch), sized to the impact: players and bots
--     falling in, items/projectiles landing, and a surge of spray round the arena + at every pillar when the rise starts
-- v207's toon foam rings, wave-ring decals, ripple-line sheen and sparkle glints are gone.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local player = Players.LocalPlayer

local SEA_Y = 0            -- normal sea surface (terrain top)
local MAX_Y = 195          -- RoundSystem maxWaterY (read only)
local HIDE_Y = 160         -- above the capitals the pillars are under water: no pillar foam / spray
local CX, CZ, HALF = 200, 0, 362 -- the 724 x 724 water area RoundSystem uses
local IMG_WW = "rbxassetid://87004824439030"     -- broken whitewater lace, fades out from the pillar (v208)
local TEX_SPRAY = "rbxassetid://74946196921889"   -- v228: white spray, 4x4 flipbook (was 242203531, which is a place, not an image: it never showed)
local TEX_CROWN = "rbxassetid://95077985098678"  -- v228: splash crown + jet, 4x4 flipbook (bottom-centred)
local TEX_DROP = "rbxassetid://102205518711597"   -- v228: stretched water droplet (used VelocityParallel)
local IMG_FOAMRING = "rbxassetid://99331804061302" -- v228: broken white foam ring (flat on the water)
local IMG_RIPPLE = "rbxassetid://108341852418180"  -- v228: soft ripple ring
local SND_SPLASH_HEAVY = "rbxassetid://9120585252" -- v228: big water splash (dive in), bodies
local SND_SPLASH_LIGHT = "rbxassetid://126105529228330" -- small splash, items
local TEX_MIST = "rbxassetid://258128463"
local WHITE = Color3.fromRGB(248, 250, 252)
local SPRAY = Color3.fromRGB(226, 234, 240)   -- spray in shadow: a cool off-white, never coloured
local MIST = Color3.fromRGB(236, 241, 245)
local DROPTINT = Color3.fromRGB(214, 244, 248) -- droplets catch a hint of the turquoise water

local old = workspace:FindFirstChild("SOPWaterFX")
if old then old:Destroy() end
local folder = Instance.new("Folder")
folder.Name = "SOPWaterFX"
if not pcall(function() folder.Parent = workspace end) then folder.Parent = workspace.Terrain end -- (the test emulator's workspace is a stand-in)

local function vpart(name, size, cf, parent)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf or CFrame.new(CX, SEA_Y, CZ)
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Massless = true
	p.Transparency = 1
	p.Material = Enum.Material.SmoothPlastic
	p.Parent = parent or folder
	return p
end
local function decal(p, img, tr, z)
	local d = Instance.new("Decal")
	d.Face = Enum.NormalId.Top
	d.Texture = img
	d.Transparency = tr
	d.ZIndex = z or 1
	d.Color3 = WHITE
	d.Parent = p
	return d
end
local function ns(t) local k = {} for i = 1, #t, 2 do table.insert(k, NumberSequenceKeypoint.new(t[i], t[i + 1])) end return NumberSequence.new(k) end
local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	e.LightInfluence = 1 -- lit by the sun like real water spray (no glow)
	if props.Texture == TEX_SPRAY or props.Texture == TEX_CROWN then -- the v228 spray texture is a 4x4 flipbook: play it once over each particle's life
		pcall(function() e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4 e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot end)
	end
	for k, v in pairs(props) do pcall(function() e[k] = v end) end
	e.Parent = parent
	return e
end
local function emit(e, n) if e and n > 0 then pcall(function() e:Emit(math.floor(n)) end) end end

---------------------------------------------------------------- where the water is (read only)
local rising, pct, burstDone = false, 0, false
local killPlane, nextLook = nil, 0
local function findKillPlane()
	local arena = workspace:FindFirstChild("Arena")
	local wc = arena and arena:FindFirstChild("WaterController")
	return wc and wc:FindFirstChild("KillPlane")
end
local function rawSurface() -- continuous water line
	local now = os.clock()
	if (not killPlane or not killPlane.Parent) and now >= nextLook then killPlane = findKillPlane() nextLook = now + 2 end
	if killPlane and killPlane.Parent and killPlane.Position.Y > -40 then
		return math.max(SEA_Y, killPlane.Position.Y - 1) -- the drown line the server sets during the rise
	elseif rising then
		return math.max(SEA_Y, MAX_Y * math.clamp(pct / 100, 0, 1))
	end
	return SEA_Y
end
local function terrainTop() return math.max(SEA_Y, math.floor(rawSurface() / 4) * 4) end -- terrain shows in 4-stud steps
local curY = SEA_Y

---------------------------------------------------------------- pillars: subtle whitewater, froth, spray
local pillars = {} -- [shaft] = data
local function addPillar(shaft, idx)
	local pos = shaft.Position
	local r = math.max(shaft.Size.X, shaft.Size.Z) / 2
	local d = { x = pos.X, z = pos.Z, r = r, spin = math.random() * math.pi * 2, dir = (idx % 2 == 0) and 1 or -1, sprays = {} }
	-- the lace texture puts the pillar edge at 34% of the decal's half-width
	d.ww = vpart("Whitewater", Vector3.new(r * 2 / 0.34, 0.05, r * 2 / 0.34), CFrame.new(pos.X, SEA_Y, pos.Z))
	d.wwD = decal(d.ww, IMG_WW, 0.68, 1) -- v313 lighter (v312 0.5)
	-- froth: thin drifting foam right at the waterline
	d.froth = vpart("Froth", Vector3.new(r * 2 + 1, 0.4, r * 2 + 1), CFrame.new(pos.X, SEA_Y, pos.Z))
	d.frothE = emitter(d.froth, {
		Texture = TEX_MIST, Color = ColorSequence.new(WHITE), LightEmission = 0, Shape = Enum.ParticleEmitterShape.Cylinder,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward,
		Size = ns({ 0, 0.8, 0.5, 1.5, 1, 0.4 }), Transparency = ns({ 0, 0.72, 0.6, 0.84, 1, 1 }), Lifetime = NumberRange.new(1, 2),
		Speed = NumberRange.new(0.6, 1.8), SpreadAngle = Vector2.new(15, 15), Acceleration = Vector3.new(0, 0.4, 0), Drag = 3, Rate = 2,
	})
	-- spray points around the pillar, tilted outward-up: the swell slapping the stone
	for k = 1, 8 do
		local a = (k / 8) * math.pi * 2
		local att = Instance.new("Attachment")
		att.CFrame = CFrame.new(math.cos(a) * (r + 0.5), 0.2, math.sin(a) * (r + 0.5)) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, -math.rad(25))
		att.Parent = d.froth
		d.sprays[k] = emitter(att, {
			Texture = TEX_SPRAY, Color = ColorSequence.new(WHITE, SPRAY), LightEmission = 0,
			Size = ns({ 0, 0.35, 0.3, 0.9, 1, 0.1 }), Transparency = ns({ 0, 0.2, 0.6, 0.45, 1, 1 }), Lifetime = NumberRange.new(0.45, 0.85),
			Speed = NumberRange.new(7, 15), SpreadAngle = Vector2.new(18, 26), Acceleration = Vector3.new(0, -50, 0), Drag = 1.5,
			EmissionDirection = Enum.NormalId.Top,
		})
	end
	-- a puff of fine mist with each slap
	d.mist = emitter(d.froth, {
		Texture = TEX_MIST, Color = ColorSequence.new(MIST), LightEmission = 0, Shape = Enum.ParticleEmitterShape.Cylinder,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward,
		Size = ns({ 0, 1.2, 1, 3.5 }), Transparency = ns({ 0, 0.75, 1, 1 }), Lifetime = NumberRange.new(1, 1.8),
		Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(30, 30), Acceleration = Vector3.new(0, 1.5, 0), Drag = 4,
	})
	pillars[shaft] = d
end
local PILLAR_FOAM = false -- Nov 3 2026 (the owner: "js use default Roblox water"): no fake whitewater decals / froth / spray emitters on the pillars (13 x 10 emitters off); impact splashes stay
local function scanPillars()
	if not PILLAR_FOAM then return end
	local arena = workspace:FindFirstChild("Arena")
	if not arena then return end
	local i = 0
	for _, m in arena:GetChildren() do
		if m:IsA("Model") then
			i += 1
			local shaft = m:FindFirstChild("shaft_geom", true)
			if shaft and shaft:IsA("BasePart") and not pillars[shaft] then
				local ok, err = pcall(addPillar, shaft, i)
				if not ok and not _G.SOPWaterFXPillarWarned then _G.SOPWaterFXPillarWarned = true warn("[WaterFX] pillar: " .. tostring(err)) end
			end
		end
	end
	for shaft, d in pairs(pillars) do
		if not shaft.Parent then
			for _, p in ipairs({ d.ww, d.froth }) do pcall(function() p:Destroy() end) end
			pillars[shaft] = nil
		end
	end
end

---------------------------------------------------------------- splashes (v228: layered realistic splash, sized to the impact)
-- the owner 8:57 PM Oct 13: "the splashes need to actually be realistic bro not some bs low quality effects".
-- Layers: (1) white crown + column (4x4 flipbook of a real splash, plays once in ~0.85 s), (2) droplets arcing out and
-- falling (stretched droplet, VelocityParallel), (3) a white foam ring spreading flat on the water (~1.5 s) + churned
-- whitewater in the middle, (4) soft light mist, (5) 1-2 ripple rings, (6) a heavy splash sound (bodies) / a light one (items).
-- Scale comes from the impact speed. Particle counts drop when many splashes overlap (12 at once stay light on mobile).
-- One splash per impact: a second call for the same impact (WaterFX's body check + KnockoffFX) returns the first one.
local budget, lastBudget = 10, os.clock()
local recent = {}   -- { x, z, t, s, h }
local sndTimes = {} -- recent splash sounds (cap)
local function splashScale(vy) return math.clamp(1.0 + math.max(0, -(vy or 0)) / 85, 1.0, 2.4) end -- body impact speed -> scale
_G.SOPSplashScale = splashScale
local function splashSound(holder, s, heavy)
	local now = os.clock()
	local n = 0
	for i = #sndTimes, 1, -1 do if now - sndTimes[i] > 0.6 then table.remove(sndTimes, i) else n += 1 end end
	if n >= 3 then return end
	table.insert(sndTimes, now)
	local snd = Instance.new("Sound")
	if heavy then
		snd.SoundId = SND_SPLASH_HEAVY
		snd.Volume = math.min(1.1, 0.55 + 0.25 * s) -- v313 quieter (v312 min(1.6, .75 + .35 s))
		snd.PlaybackSpeed = math.clamp(1.1 - 0.1 * s, 0.82, 1.05) + (math.random() - 0.5) * 0.06 -- bigger = deeper
	else
		snd.SoundId = SND_SPLASH_LIGHT
		snd.Volume = 0.22 + 0.18 * s -- v313 (v312 .3 + .25 s)
		snd.PlaybackSpeed = 1.05 + (math.random() - 0.5) * 0.12
	end
	pcall(function() snd.RollOffMinDistance = 25 snd.RollOffMaxDistance = 520 end)
	snd.Parent = holder
	pcall(function() snd:Play() end)
	return snd
end
local function splash(x, z, scale, y, force, opts)
	opts = type(opts) == "table" and opts or {}
	local now = os.clock()
	scale = math.clamp(scale or 1, 0.4, 2.6)
	for i = #recent, 1, -1 do
		local r = recent[i]
		if now - r.t > 1.6 then table.remove(recent, i)
		elseif now - r.t < 0.7 and (r.x - x) ^ 2 + (r.z - z) ^ 2 < 64 and scale <= r.s * 1.3 then
			return r.h -- same impact already splashed
		end
	end
	budget = math.min(12, budget + (now - lastBudget) * 10) lastBudget = now
	if budget < 1 and not force then return nil end
	budget = math.max(0, budget - 1)
	local s = scale
	local k = (#recent <= 5) and 1 or math.clamp(5 / #recent, 0.4, 1) -- many at once: fewer particles each
	y = (y or curY) + 0.2
	local holder = vpart("Splash", Vector3.new(1, 1, 1), CFrame.new(x, y, z))
	local ems = {}
	local function layer(props, n) local e = emitter(holder, props) emit(e, n * k) table.insert(ems, e) return e end
	-- (1) crown + column: a 16-frame flipbook of a real splash (a white crown wall thrown up, a jet rising in the middle,
	-- both breaking into spray and falling back), played once in ~0.85 s, standing upright on the water (FacingCameraWorldUp)
	local cs = 8.5 * s -- frame size in studs: the crown peaks ~half of it (v313 8.5, v312 10)
	local att = Instance.new("Attachment")
	att.Position = Vector3.new(0, 0.43 * cs, 0) -- the splash's base sits at the bottom of each frame
	att.Parent = holder
	local crownProps = { Texture = TEX_CROWN, Color = ColorSequence.new(WHITE), LightEmission = 0.2, Orientation = Enum.ParticleOrientation.FacingCameraWorldUp,
		Size = ns({ 0, cs, 1, cs * 1.05 }), Transparency = ns({ 0, 0, 0.8, 0.05, 1, 0.3 }), Lifetime = NumberRange.new(0.8, 0.9),
		Speed = NumberRange.new(0, 0), Rotation = NumberRange.new(-5, 5), EmissionDirection = Enum.NormalId.Top }
	local ce = emitter(att, crownProps) emit(ce, 1) table.insert(ems, ce)
	if s >= 1.2 then -- a second, slightly smaller crown just after: the splash has depth, not one flat card
		local att2 = Instance.new("Attachment")
		att2.Position = Vector3.new((math.random() - 0.5) * 0.6, 0.43 * cs * 0.82, (math.random() - 0.5) * 0.6)
		att2.Parent = holder
		crownProps.Size = ns({ 0, cs * 0.82, 1, cs * 0.86 })
		local ce2 = emitter(att2, crownProps) table.insert(ems, ce2)
		task.delay(0.06, function() emit(ce2, 1) end)
	end
	-- (2) droplets: stretched along their flight, arcing out and falling with gravity + a little drag
	layer({ Texture = TEX_DROP, Color = ColorSequence.new(WHITE, DROPTINT), LightEmission = 0.2, Orientation = Enum.ParticleOrientation.VelocityParallel,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.42 * s, 0.14 * s), NumberSequenceKeypoint.new(1, 0.26 * s, 0.08 * s) }),
		Transparency = ns({ 0, 0, 0.8, 0.1, 1, 1 }), Lifetime = NumberRange.new(0.8, 1.35),
		Speed = NumberRange.new(16 + 9 * s, 30 + 16 * s), SpreadAngle = Vector2.new(58, 58), Acceleration = Vector3.new(0, -110, 0), Drag = 0.6,
		EmissionDirection = Enum.NormalId.Top }, 10 + 12 * s) -- v313 fewer droplets (v312 16 + 18 s)
	-- (4) soft, light mist hanging after the impact
	layer({ Texture = TEX_MIST, Color = ColorSequence.new(MIST), LightEmission = 0.05,
		Size = ns({ 0, 1.4 * s, 1, 4.6 * s }), Transparency = ns({ 0, 0.82, 0.3, 0.74, 1, 1 }), Lifetime = NumberRange.new(1.2, 2.0),
		Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 1.5, 0), Drag = 4,
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-12, 12) }, 2 + 3 * s) -- v313 (v312 3 + 4 s)
	-- (3) white foam ring spreading flat on the water + churned whitewater left in the middle
	local foam = vpart("SplashFoam", Vector3.new(2.5 * s, 0.05, 2.5 * s), CFrame.new(x, y - 0.15, z) * CFrame.Angles(0, math.random() * 6.28, 0))
	local fd = decal(foam, IMG_FOAMRING, 0.03, 3)
	local patch = vpart("SplashFoam", Vector3.new(2.5 * s, 0.05, 2.5 * s), CFrame.new(x, y - 0.17, z) * CFrame.Angles(0, math.random() * 6.28, 0))
	local pd = decal(patch, IMG_WW, 0.2, 2)
	-- (5) ripple rings running out across the surface
	local rip1 = vpart("SplashRipple", Vector3.new(3 * s, 0.05, 3 * s), CFrame.new(x, y - 0.19, z) * CFrame.Angles(0, math.random() * 6.28, 0))
	local rd1 = decal(rip1, IMG_RIPPLE, 0.35, 1)
	local rip2, rd2
	if s >= 0.9 then
		rip2 = vpart("SplashRipple", Vector3.new(2 * s, 0.05, 2 * s), CFrame.new(x, y - 0.2, z) * CFrame.Angles(0, math.random() * 6.28, 0))
		rd2 = decal(rip2, IMG_RIPPLE, 1, 1)
	end
	pcall(function()
		local qo = TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(foam, qo, { Size = Vector3.new((10 + 5 * s) * s / 1.4, 0.05, (10 + 5 * s) * s / 1.4) }):Play()
		TweenService:Create(fd, TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
		TweenService:Create(patch, TweenInfo.new(2.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(7 * s, 0.05, 7 * s) }):Play()
		TweenService:Create(pd, TweenInfo.new(2.6, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { Transparency = 1 }):Play()
		TweenService:Create(rip1, TweenInfo.new(1.7, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Size = Vector3.new((18 + 8 * s) * s / 1.4, 0.05, (18 + 8 * s) * s / 1.4) }):Play()
		TweenService:Create(rd1, TweenInfo.new(1.7, Enum.EasingStyle.Linear), { Transparency = 1 }):Play()
		if rip2 then
			task.delay(0.3, function()
				pcall(function()
					rd2.Transparency = 0.5
					TweenService:Create(rip2, TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Size = Vector3.new((12 + 6 * s) * s / 1.4, 0.05, (12 + 6 * s) * s / 1.4) }):Play()
					TweenService:Create(rd2, TweenInfo.new(1.5, Enum.EasingStyle.Linear), { Transparency = 1 }):Play()
				end)
			end)
		end
	end)
	-- (6) sound: a heavy splash for bodies, a light one for items (the rise surge stays silent)
	local wantSound = opts.sound
	if wantSound == nil then wantSound = not force end
	if wantSound then splashSound(holder, s, opts.heavy ~= false and s >= 1.0) end
	Debris:AddItem(holder, 2.7)
	Debris:AddItem(foam, 1.6)
	Debris:AddItem(patch, 2.7)
	Debris:AddItem(rip1, 1.8)
	if rip2 then Debris:AddItem(rip2, 1.9) end
	local h = { holder = holder, ems = ems, t = now, s = s }
	table.insert(recent, { x = x, z = z, t = now, s = s, h = h })
	return h
end
_G.SOPWaterSplash = splash -- other client scripts may call this (x, z, scale)

local function inArena(p) return math.abs(p.X - CX) < HALF and math.abs(p.Z - CZ) < HALF end

-- anyone hitting the water: every player's body and every bot (falling in, or the water rising over them)
local bodies = {}
local function checkBodies(s)
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local c = p.Character
		local h = c and c:FindFirstChild("HumanoidRootPart")
		if h then table.insert(list, h) end
	end
	local bots = workspace:FindFirstChild("Bots")
	if bots then for _, b in bots:GetChildren() do local h = b:FindFirstChild("HumanoidRootPart") if h then table.insert(list, h) end end end
	local now = os.clock()
	for _, h in ipairs(list) do
		local pos = h.Position
		local st = bodies[h]
		if not st then
			bodies[h] = { above = pos.Y > s + 1.5, y = pos.Y, t = 0 }
		else
			if st.above and pos.Y < s + 0.5 and st.y - pos.Y < 40 and inArena(pos) and now - st.t > 1.5 then
				st.t = now
				local vy = 0
				pcall(function() vy = h.AssemblyLinearVelocity.Y end)
				splash(pos.X, pos.Z, splashScale(vy), nil, nil, { sound = true })
				st.above = false
			elseif not st.above and pos.Y > s + 1.5 then
				st.above = true
			end
			st.y = pos.Y
		end
	end
	for h in pairs(bodies) do if not h.Parent then bodies[h] = nil end end
end

-- items / projectiles hitting the water: anything new in the world that is not a body
local items, nItems = {}, 0
local function isBody(inst)
	local m = inst:FindFirstAncestorOfClass("Model")
	while m do
		if m:FindFirstChildOfClass("Humanoid") then return true end
		m = m.Parent and m.Parent:FindFirstAncestorOfClass("Model")
	end
	return false
end
pcall(function() workspace.DescendantAdded:Connect(function(inst)
	if nItems >= 160 or not inst:IsA("BasePart") or inst:IsDescendantOf(folder) then return end
	task.defer(function()
		if not inst.Parent or items[inst] or inst.Size.Magnitude > 40 or isBody(inst) then return end
		items[inst] = { y = inst.Position.Y, born = os.clock() }
		nItems += 1
	end)
end) end)
local function checkItems(s)
	local now = os.clock()
	for p, st in pairs(items) do
		local alive = p.Parent ~= nil and now - st.born < 15
		if alive then
			local pos = p.Position
			if st.y > s + 0.3 and pos.Y <= s + 0.3 and st.y - pos.Y < 60 and inArena(pos) then
				splash(pos.X, pos.Z, math.clamp(0.6 + p.Size.Magnitude / 10, 0.6, 1.4), nil, nil, { heavy = false })
				alive = false
			else
				st.y = pos.Y
			end
		end
		if not alive then items[p] = nil nItems -= 1 end
	end
end

-- the moment the water starts rising: spray bursts off every pillar and a surge of white spray runs round the arena edge
local function riseBurst()
	for _, d in pairs(pillars) do
		for _, e in ipairs(d.sprays) do emit(e, 8) end -- v313 calmer burst (v312 18 / 30 / 12)
		emit(d.frothE, 14)
		emit(d.mist, 6)
		splash(d.x + d.r + 2, d.z, 1.5, SEA_Y, true)
	end
	for k = 1, 14 do -- v313: 14 surge points round the edge (v312 28)
		local a = (k / 14) * math.pi * 2
		local p = vpart("RiseSurge", Vector3.new(16, 1, 16), CFrame.new(CX + math.cos(a) * 300, SEA_Y + 0.5, CZ + math.sin(a) * 300))
		local e = emitter(p, { Texture = TEX_SPRAY, Color = ColorSequence.new(WHITE, SPRAY), LightEmission = 0,
			Size = ns({ 0, 1.2, 0.4, 3.2, 1, 0.6 }), Transparency = ns({ 0, 0.1, 0.75, 0.45, 1, 1 }), Lifetime = NumberRange.new(0.9, 1.5),
			Speed = NumberRange.new(30, 55), SpreadAngle = Vector2.new(16, 16), Acceleration = Vector3.new(0, -60, 0), Drag = 0.8,
			EmissionDirection = Enum.NormalId.Top, Rate = 22 })
		local m = emitter(p, { Texture = TEX_MIST, Color = ColorSequence.new(MIST), LightEmission = 0,
			Size = ns({ 0, 3, 1, 9 }), Transparency = ns({ 0, 0.72, 1, 1 }), Lifetime = NumberRange.new(1.5, 2.5),
			Speed = NumberRange.new(4, 9), SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0, 2, 0), Drag = 3,
			EmissionDirection = Enum.NormalId.Top, Rate = 5 })
		task.delay(1.6, function() pcall(function() e.Rate = 0 m.Rate = 0 end) end)
		Debris:AddItem(p, 4.2)
	end
end

task.spawn(function()
	local event = RS:WaitForChild("RoundUIEvent", 10)
	if event then
		event.OnClientEvent:Connect(function(action, v)
			if action == "WaterRising" then
				rising = true pct = 0
				if not burstDone then burstDone = true pcall(riseBurst) end
			elseif action == "SuddenDeath" then rising = true pct = 0
			elseif action == "WaterLevel" then pct = tonumber(v) or pct
			elseif action == "ResetToLobby" or action == "Winner" then rising = false pct = 0 burstDone = false end
		end)
	end
end)

---------------------------------------------------------------- v313: gentler terrain waves on this screen only
-- The server (RoundSystem, untouched) sets the terrain's wave size / speed (0.35-0.4 / 12). This client caps what IT draws at
-- 0.22 / 8 so the sea rolls instead of churning. A local property write: nothing replicates, nothing about the water's height,
-- the rise, the KillPlane or drowning changes. Re-applied whenever the server's value arrives again.
local CALM_WAVE_SIZE, CALM_WAVE_SPEED = 0.15, 10 -- Nov 3 2026: plain Roblox water (default wave size / speed); was 0.22, 8
local function calmTerrain()
	local T = workspace.Terrain
	if T.WaterWaveSize > CALM_WAVE_SIZE + 1e-3 then T.WaterWaveSize = CALM_WAVE_SIZE end
	if T.WaterWaveSpeed > CALM_WAVE_SPEED + 1e-3 then T.WaterWaveSpeed = CALM_WAVE_SPEED end
end
pcall(calmTerrain)

---------------------------------------------------------------- per frame (30 Hz)
local acc, scanAcc, bodyAcc, sprayAcc = 0, 99, 0, 0
local function frame(dt)
	acc += dt scanAcc += dt bodyAcc += dt sprayAcc += dt
	if scanAcc > 3 then scanAcc = 0 scanPillars() end
	if acc < 1 / 30 then return end
	local step = acc acc = 0
	local s = rawSurface()
	local target = terrainTop()
	curY = curY + (target - curY) * math.min(1, step * 5) -- glide between the 4-stud terrain steps
	if math.abs(target - curY) < 0.01 then curY = target end
	local t = os.clock()
	local swell = 0.06 * math.sin(t * 0.7) + 0.03 * math.sin(t * 1.5 + 1) -- follow the terrain swell a little (v313 gentler, = WaterSurfaceFX)
	pcall(calmTerrain)
	local upNow = rising or curY > SEA_Y + 1
	-- pillars
	local hidden = curY > HIDE_Y
	for _, d in pairs(pillars) do
		d.spin += d.dir * step * 0.012 -- the foam drifts slowly, it doesn't spin
		d.ww.CFrame = CFrame.new(d.x, curY + 0.12 + swell, d.z) * CFrame.Angles(0, d.spin, 0)
		d.froth.CFrame = CFrame.new(d.x, curY, d.z)
		d.wwD.Transparency = hidden and 1 or ((upNow and 0.58 or 0.68) + 0.08 * math.sin(t * 0.6 + d.spin * 3)) -- v313 (v312 .38/.5 +.1)
		d.frothE.Enabled = not hidden
		d.frothE.Rate = upNow and 5 or 2 -- v313 (v312 12 / 4)
	end
	-- the swell slapping a pillar now and then (more while the water rises)
	if sprayAcc > (upNow and 0.45 or 1.1) then -- v313: far fewer random slaps (v312 every .15 s rising / .45 s calm)
		sprayAcc = 0
		local list = {}
		for _, d in pairs(pillars) do table.insert(list, d) end
		if #list > 0 and not hidden then
			local d = list[math.random(1, #list)]
			local k = math.random(1, 8)
			emit(d.sprays[k], upNow and 7 or 4)
			emit(d.sprays[(k % 8) + 1], upNow and 4 or 2)
			emit(d.mist, upNow and 1 or 0)
		end
	end
	if bodyAcc > 0.05 then bodyAcc = 0 checkBodies(s) end
	checkItems(s)
end
RunService.Heartbeat:Connect(function(dt) local ok, err = pcall(frame, dt) if not ok and not _G.SOPWaterFXWarned then _G.SOPWaterFXWarned = true warn("[WaterFX] " .. tostring(err)) end end)
````

## s0580-part-1

Path: `StarterPlayer/StarterPlayerScripts/WaterRiseSurface.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `304bc3e7c73e96760466a628a146787e120e1cd85f94ffc9091f6a79af295873`.

````lua
-- WaterRiseSurface (Tab, SOP Test, Nov 3 2026). the owner 9:01 PM: "Also make the rising water smooth and working".
-- VISUAL ONLY, this client only. Terrain water can only exist in 4-stud voxel layers, so the rising terrain body jumps
-- 4 studs every couple of seconds. This script lays ONE thin water surface over the arena (720 x 720, the same footprint
-- as the terrain rise band, ending at the barriers) that glides smoothly on the server's continuous water line (the
-- KillPlane RoundSystem moves every 0.1 s), so the rising water moves smoothly instead of in steps. The terrain body is
-- always at or just under it (RoundSystem rounds the terrain DOWN to the 4-stud grid).
-- Shown only while the water is above the normal sea; hidden the moment the round clears the water.
-- One anchored part, no collision / touch / query / shadow, moved once per frame: no terrain writes, nothing replicates.
-- Nothing here decides drowning: RoundSystem's drown check, WaterDeath, the KillPlane and the timing are untouched.
local RunService = game:GetService("RunService")

local CX, CZ = 200, 0
local SEA_Y = 0
local SIZE = 720 -- = WaterTerrain's rise band (OUT_HALF 360 x 2); barrier walls are 355 from the centre

local old = workspace:FindFirstChild("SOPRiseSurface")
if old then old:Destroy() end
local sheet = Instance.new("Part")
sheet.Name = "SOPRiseSurface"
sheet.Anchored = true
sheet.CanCollide = false
sheet.CanTouch = false
sheet.CanQuery = false
sheet.CastShadow = false
sheet.Massless = true
sheet.Locked = true
sheet.Material = Enum.Material.Glass
sheet.Reflectance = 0.2
sheet.Transparency = 1
sheet.TopSurface = Enum.SurfaceType.Smooth
sheet.BottomSurface = Enum.SurfaceType.Smooth
sheet.Size = Vector3.new(SIZE, 0.2, SIZE)
sheet.CFrame = CFrame.new(CX, SEA_Y - 20, CZ)
if not pcall(function() sheet.Parent = workspace end) then sheet.Parent = workspace.Terrain end

local SHOW_T = 0.22 -- see-through enough to read as water over the terrain body
local killPlane, nextLook = nil, 0
local smoothY = SEA_Y
local shown = false
local function findKP()
	local arena = workspace:FindFirstChild("Arena")
	local wc = arena and arena:FindFirstChild("WaterController")
	return wc and wc:FindFirstChild("KillPlane")
end
RunService.RenderStepped:Connect(function(dt)
	local now = os.clock()
	if (not killPlane or not killPlane.Parent) and now >= nextLook then killPlane = findKP() nextLook = now + 1 end
	local target = nil
	if killPlane and killPlane.Parent then
		local y = killPlane.Position.Y - 1 -- the server's continuous water line (RoundSystem: KillPlane = surface + 1)
		if y > SEA_Y + 0.5 then target = y end
	end
	if not target then
		if shown then shown = false sheet.Transparency = 1 sheet.CFrame = CFrame.new(CX, SEA_Y - 20, CZ) end
		smoothY = SEA_Y
		return
	end
	if not shown then
		shown = true
		smoothY = math.max(SEA_Y, math.min(smoothY, target))
		pcall(function() sheet.Color = workspace.Terrain.WaterColor:Lerp(Color3.new(1, 1, 1), 0.06) end)
		sheet.Transparency = SHOW_T
	end
	-- glide toward the line the server sets every 0.1 s (no stepping, no overshoot)
	local k = math.min(1, dt * 6)
	smoothY += (target - smoothY) * k
	if math.abs(target - smoothY) < 0.005 then smoothY = target end
	sheet.CFrame = CFrame.new(CX, smoothY - 0.1, CZ)
end)
````

## s0581-part-1

Path: `StarterPlayer/StarterPlayerScripts/WaterSurfaceFX.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `869fb53a232c51153a24eba88a62b13ea90232abce0c3c8aba6cbbace27baa39`.

````lua
-- SOP Test v313 (Tab, Oct 18 2026, overnight): CALMER WATER. the owner: "improve the water, it's too much rn". The surface was a
-- bright neon-cyan sheet crawling with two caustic webs and white foam flecks, plus a ring rolling off every pillar every 3 s.
-- Now: softer, deeper teal tint, the caustic light and foam much fainter and drifting slower, rings gentler and less often.
-- Still reads as open sea / rising flood water. Visual only (no gameplay, no rise, no drown change).
-- SOP WaterSurfaceFX (Tab, water lab, Oct 15 2026). VISUAL ONLY, this client only.
-- the owner: "the water is horrible". His TikTok reference: a bright turquoise sea whose surface is alive with
-- light caustics (a cell web of light, two layers drifting opposite ways), soft lighter patches and drifting foam.
-- Roblox terrain water can't draw that, so this script lays a thin, see-through, NON-colliding sheet on the water
-- surface carrying 4 scrolling textures, and rolls soft ripple rings out from every pillar.
-- It only READS where the water is (the server's KillPlane during the rise, like WaterFX). It never touches
-- terrain, RoundSystem, WaterDeath, WaterImmune, the KillPlane, the timer or any gameplay.
-- Everything lives in workspace.SOPWaterSurface: Anchored, CanCollide/CanTouch/CanQuery false, CastShadow false.
-- Settings: LowDetailMode or DisableVisualEffects -> one static caustic layer only, no rings.
--           ReducedMotion -> textures and rings stop moving (static surface).
--           ParticleQuality "Low" -> half the pillar rings.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local player = Players.LocalPlayer

local TEX_CAUSTIC = "rbxassetid://118842735652439" -- tileable light-caustic web, wobbly like real pool light (white on alpha)
local TEX_FOAM = "rbxassetid://74991856074139"    -- tileable scattered foam flecks (whitecaps)
local TEX_MOTTLE = "rbxassetid://126865455463603" -- tileable large soft blotches
local IMG_RIPPLE = "rbxassetid://108341852418180" -- v228 soft ripple ring (already in the game)

local SEA_Y = 0
local MAX_Y = 195
local HIDE_Y = 160
local CX, CZ = 200, 0
local SHEET_SEA = 2048   -- at sea level the surface reaches far out to sea
local SHEET_RISE = 724   -- while risen it matches the rising water's 724 x 724 footprint
local LIFT = 0.22        -- studs above the water line

local old = workspace:FindFirstChild("SOPWaterSurface")
if old then old:Destroy() end
local folder = Instance.new("Folder")
folder.Name = "SOPWaterSurface"
if not pcall(function() folder.Parent = workspace end) then folder.Parent = workspace.Terrain end

local function vpart(name, size, cf)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Locked = true
	p.Transparency = 1
	p.Material = Enum.Material.SmoothPlastic
	p.Size = size
	p.CFrame = cf
	p.Parent = folder
	return p
end

---------------------------------------------------------------- settings
local function attr(n) return player and player:GetAttribute(n) end
local function lowDetail() return attr("LowDetailMode") == true or attr("DisableVisualEffects") == true end
local function reducedMotion() return attr("ReducedMotion") == true end
local function particlesLow() return attr("ParticleQuality") == "Low" end

---------------------------------------------------------------- where the water is (read only, same rule as WaterFX)
local rising, pct = false, 0
local killPlane, nextLook = nil, 0
local function findKillPlane()
	local arena = workspace:FindFirstChild("Arena")
	local wc = arena and arena:FindFirstChild("WaterController")
	return wc and wc:FindFirstChild("KillPlane")
end
local function rawSurface()
	local now = os.clock()
	if (not killPlane or not killPlane.Parent) and now >= nextLook then killPlane = findKillPlane() nextLook = now + 2 end
	if killPlane and killPlane.Parent and killPlane.CFrame.Position.Y > -40 then
		return math.max(SEA_Y, killPlane.CFrame.Position.Y - 1)
	elseif rising then
		return math.max(SEA_Y, MAX_Y * math.clamp(pct / 100, 0, 1))
	end
	return SEA_Y
end
local function terrainTop() return math.max(SEA_Y, math.floor(rawSurface() / 4) * 4) end
-- (v498, Oct-24 C5: a fallback that looked for ReplicatedStorage.RoundValues / GameValues stood here; neither exists, so it never ran)

---------------------------------------------------------------- the surface sheet
local sheet = vpart("Surface", Vector3.new(SHEET_SEA, 0.2, SHEET_SEA), CFrame.new(CX, SEA_Y + LIFT, CZ))
-- layer spec: image, tint, transparency, studs per tile, drift (studs/s, U and V)
local LAYERS = {
	-- v313 calmer: (v312 values) Mottle 40,214,206 tr .5 | CausticA tr .42 drift 1.6/.9 | CausticB tr .62 | Foam tr .5
	{ name = "Mottle", tex = TEX_MOTTLE, color = Color3.fromRGB(46, 160, 172), tr = 0.74, tile = 260, du = 0.5, dv = 0.28, low = false },
	{ name = "CausticA", tex = TEX_CAUSTIC, color = Color3.fromRGB(214, 244, 242), tr = 0.74, tile = 52, du = 0.8, dv = 0.45, low = true },
	{ name = "CausticB", tex = TEX_CAUSTIC, color = Color3.fromRGB(200, 236, 236), tr = 0.88, tile = 74, du = -0.55, dv = 0.7, low = false },
	{ name = "Foam", tex = TEX_FOAM, color = Color3.fromRGB(240, 250, 250), tr = 0.84, tile = 240, du = 0.3, dv = -0.2, low = false },
}
local layers = {}
for i, L in ipairs(LAYERS) do
	local t = Instance.new("Texture")
	t.Name = L.name
	t.Texture = L.tex
	t.Face = Enum.NormalId.Top
	t.Color3 = L.color
	t.Transparency = L.tr
	t.StudsPerTileU = L.tile
	t.StudsPerTileV = L.tile
	t.ZIndex = i
	t.Parent = sheet
	layers[i] = { tex = t, spec = L, u = math.random() * L.tile, v = math.random() * L.tile }
end

---------------------------------------------------------------- pillar ripple rings (pooled: one ring part per pillar, reused forever)
local pillars = {} -- [shaft] = { x, z, r, ring, decal, phase }
local function addPillar(shaft, idx)
	local pos = shaft.CFrame.Position
	local r = math.max(shaft.Size.X, shaft.Size.Z) / 2
	local ring = vpart("Ripple", Vector3.new(r * 2, 0.05, r * 2), CFrame.new(pos.X, SEA_Y + LIFT + 0.03, pos.Z))
	local d = Instance.new("Decal")
	d.Texture = IMG_RIPPLE
	d.Face = Enum.NormalId.Top
	d.Color3 = Color3.fromRGB(240, 255, 253)
	d.Transparency = 1
	d.Parent = ring
	pillars[shaft] = { x = pos.X, z = pos.Z, r = r, ring = ring, decal = d, phase = (idx * 0.37) % 1, odd = idx % 2 == 1 }
end
local function scanPillars()
	local arena = workspace:FindFirstChild("Arena")
	if arena then
		local i = 0
		for _, m in arena:GetChildren() do
			if m:IsA("Model") then
				i += 1
				local shaft = m:FindFirstChild("shaft_geom", true)
				if shaft and shaft:IsA("BasePart") and not pillars[shaft] then pcall(addPillar, shaft, i) end
			end
		end
	end
	for shaft, p in pairs(pillars) do
		if not shaft.Parent then
			pcall(function() p.ring:Destroy() end)
			pillars[shaft] = nil
		end
	end
end

---------------------------------------------------------------- per frame (30 Hz, all in one pcall)
local RING_PERIOD = 4.6 -- v313 calmer (v312 3.2)
local acc, scanAcc, curY, curSize = 0, 99, SEA_Y, SHEET_SEA
local function frame(dt)
	acc += dt scanAcc += dt
	if scanAcc > 3 then scanAcc = 0 scanPillars() end
	if acc < 1 / 30 then return end
	local step = math.min(acc, 0.25) acc = 0
	local low, still, fewer = lowDetail(), reducedMotion(), particlesLow()
	local target = terrainTop()
	curY = curY + (target - curY) * math.min(1, step * 5)
	if math.abs(target - curY) < 0.01 then curY = target end
	local t = os.clock()
	-- v274 (bug sweep): Low Detail / Visual Effects Off promise ONE STATIC layer (header + water HANDOFF); the kept layer
	-- kept scrolling and the sheet kept bobbing every frame. Low now holds the surface still, like Reduced Motion.
	local swell = (still or low) and 0 or (0.06 * math.sin(t * 0.7) + 0.03 * math.sin(t * 1.5 + 1)) -- v313 gentler (v312 .08/.04)
	local size = (curY > SEA_Y + 1) and SHEET_RISE or SHEET_SEA
	if size ~= curSize then curSize = size sheet.Size = Vector3.new(size, 0.2, size) end
	sheet.CFrame = CFrame.new(CX, curY + LIFT + swell, CZ)
	for _, l in ipairs(layers) do
		local L = l.spec
		local show = (not low) or L.low
		l.tex.Transparency = show and L.tr or 1
		if show and not still and not low then
			l.u = (l.u + L.du * step) % L.tile
			l.v = (l.v + L.dv * step) % L.tile
			l.tex.OffsetStudsU = l.u
			l.tex.OffsetStudsV = l.v
		end
	end
	local hidden = curY > HIDE_Y
	for _, p in pairs(pillars) do
		local on = not (low or still or hidden or (fewer and p.odd))
		if on then
			local k = ((t / RING_PERIOD) + p.phase) % 1 -- 0 -> 1 over one ring life
			local d = p.r * 2 + 4 + k * 18 -- v313: rings spread less far (v312 26) and start fainter (v312 0.45)
			p.ring.Size = Vector3.new(d, 0.05, d)
			p.ring.CFrame = CFrame.new(p.x, curY + LIFT + 0.03 + swell, p.z)
			p.decal.Transparency = 0.72 + 0.28 * k
		else
			p.decal.Transparency = 1
		end
	end
end
local conn = RunService.Heartbeat:Connect(function(dt)
	local ok, err = pcall(frame, dt)
	if not ok and not _G.SOPWaterSurfaceWarned then _G.SOPWaterSurfaceWarned = true warn("[WaterSurfaceFX] " .. tostring(err)) end
end)
script.Destroying:Connect(function() conn:Disconnect() if folder then folder:Destroy() end end)
````

## s0582-part-1

Path: `StarterPlayer/StarterPlayerScripts/WebShooterClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `1f51dbf0b66e43a52c180e730ee324a1219457aa1e2a2170a407bd669b9070aa`.

````lua
-- WebShooterClient (Tab, SOP Test v528, Oct 28 2026, task 4e2c3599): Web Shooter's own side of "Web Swing" (WebShooterServer).
-- Sends where his camera looks while he is Web Shooter in a round (the web goes toward the pillar there). His client owns his physics,
-- so the catch (the leap off / the push) and the let-go fling the server computes are applied here. Space while swinging = let go.
-- On his screen: the WEB strain meter over his head while he swings (white -> red; it SNAPS at full), "WEB SNAPPED!", an FOV kick on
-- the catch and the fling, a small shake on the snap. The webs themselves are server Beams everyone sees.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer
local ev = RS:WaitForChild("WebShooterEvent", 30)
if not ev then return end
local function mine() return player:GetAttribute("CurrentKit") == "Web Shooter" and player:GetAttribute("InRound") == true end
local function sendAim()
	local cam = workspace.CurrentCamera
	if cam then pcall(function() ev:FireServer("aim", cam.CFrame.LookVector) end) end
end
local lastSent = 0
task.spawn(function()
	local last
	while true do
		task.wait(0.1)
		if mine() then
			local cam = workspace.CurrentCamera
			local v = cam and cam.CFrame.LookVector
			-- v530: re-sent every 0.3 s even when the camera is still, so the server's aim is never stale when the button is pressed
			if v and (not last or (v - last).Magnitude > 0.02 or os.clock() - (lastSent or 0) > 0.3) then last = v lastSent = os.clock() sendAim() end
		else last = nil end
	end
end)
local swinging = false
UIS.InputBegan:Connect(function(io, gp)
	if not mine() then return end
	if io.KeyCode == Enum.KeyCode.Q or io.KeyCode == Enum.KeyCode.ButtonY or io.UserInputType == Enum.UserInputType.Touch then sendAim() end
	if swinging and not gp and (io.KeyCode == Enum.KeyCode.Space or io.KeyCode == Enum.KeyCode.ButtonA) then pcall(function() ev:FireServer("let") end) end
end)
UIS.JumpRequest:Connect(function() if swinging and mine() then pcall(function() ev:FireServer("let") end) end end) -- v571 (Gritz): phone jump button lets go of the web too
local fovBase, fovUntil = nil, 0 -- v571 (Gritz): remember the real zoom so quick catch/let-go kicks cannot leave the camera stuck wide
local function __sopMotionOff() -- v97x (Tab bug hunt, Nov 10): Settings > Camera Shake off / Reduced Motion = no camera shake or FOV kick here
	local p = game:GetService("Players").LocalPlayer
	return p ~= nil and (p:GetAttribute("ReducedMotion") == true or p:GetAttribute("CameraShake") == false)
end
local function fov(d, t)
	if __sopMotionOff() then return end
	local cam = workspace.CurrentCamera
	if not cam then return end
	if not fovBase or os.clock() > fovUntil then fovBase = cam.FieldOfView end
	fovUntil = os.clock() + 0.1 + t
	local base = fovBase
	TweenService:Create(cam, TweenInfo.new(0.08), { FieldOfView = base + d }):Play()
	task.delay(0.1, function() TweenService:Create(cam, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = base }):Play() end)
end
local function shake(mag, dur)
	if __sopMotionOff() then return end
	local t0 = os.clock()
	local name = "WebShake" .. tostring(t0)
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 3, function()
		local u = (os.clock() - t0) / dur
		if u >= 1 then RunService:UnbindFromRenderStep(name) return end
		local m = mag * (1 - u) ^ 2
		local cam = workspace.CurrentCamera
		if cam then cam.CFrame = cam.CFrame * CFrame.Angles(math.rad((math.random() - 0.5) * m), math.rad((math.random() - 0.5) * m), 0) end
	end)
end
local function myRoot()
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
end
-- ===== the strain meter (over his head, his screen only) =====
local meter, fill, lbl
local function buildMeter()
	local root = myRoot()
	if not root then return end
	if meter and meter.Parent then meter.Adornee = root return end
	meter = Instance.new("BillboardGui") meter.Name = "WebStrainMeter" meter.Size = UDim2.fromOffset(92, 22) meter.StudsOffsetWorldSpace = Vector3.new(0, 4.2, 0)
	meter.AlwaysOnTop = true meter.LightInfluence = 0 meter.ResetOnSpawn = false meter.Enabled = false meter.Adornee = root
	local bg = Instance.new("Frame") bg.Size = UDim2.new(1, 0, 0, 10) bg.Position = UDim2.new(0, 0, 1, -10) bg.BackgroundColor3 = Color3.fromRGB(25, 20, 45) bg.BorderSizePixel = 0 bg.Parent = meter
	local c1 = Instance.new("UICorner") c1.CornerRadius = UDim.new(1, 0) c1.Parent = bg
	local st = Instance.new("UIStroke") st.Color = Color3.fromRGB(255, 255, 255) st.Thickness = 1.5 st.Parent = bg
	fill = Instance.new("Frame") fill.Size = UDim2.new(0, 0, 1, 0) fill.BackgroundColor3 = Color3.fromRGB(255, 255, 255) fill.BorderSizePixel = 0 fill.Parent = bg
	local c2 = Instance.new("UICorner") c2.CornerRadius = UDim.new(1, 0) c2.Parent = fill
	lbl = Instance.new("TextLabel") lbl.Size = UDim2.new(1, 0, 0, 12) lbl.BackgroundTransparency = 1 lbl.Font = Enum.Font.FredokaOne lbl.TextScaled = true
	lbl.Text = "WEB" lbl.TextColor3 = Color3.fromRGB(255, 255, 255) lbl.TextStrokeTransparency = 0.2 lbl.Parent = meter
	meter.Parent = player:WaitForChild("PlayerGui")
end
local function showStrain()
	local v = player:GetAttribute("WebStrain")
	if type(v) ~= "number" then if meter then meter.Enabled = false end return end
	buildMeter()
	if not meter then return end
	meter.Enabled = true
	fill.Size = UDim2.new(math.clamp(v, 0, 1), 0, 1, 0)
	fill.BackgroundColor3 = Color3.fromRGB(255, 255, 255):Lerp(Color3.fromRGB(235, 40, 50), math.clamp((v - 0.45) / 0.55, 0, 1))
	lbl.Text = v >= 0.75 and "WEB STRAINING!" or "WEB"
end
player:GetAttributeChangedSignal("WebStrain"):Connect(showStrain)
player.CharacterAdded:Connect(function() if meter then meter:Destroy() meter = nil end swinging = false end)
local function popup(text, color)
	local pg = player:FindFirstChild("PlayerGui")
	if not pg then return end
	local g = Instance.new("ScreenGui") g.Name = "WebPopup" g.ResetOnSpawn = false g.IgnoreGuiInset = true g.DisplayOrder = 20
	local t = Instance.new("TextLabel") t.AnchorPoint = Vector2.new(0.5, 0.5) t.Position = UDim2.fromScale(0.5, 0.3) t.Size = UDim2.fromScale(0.5, 0.08)
	t.BackgroundTransparency = 1 t.Font = Enum.Font.FredokaOne t.TextScaled = true t.Text = text t.TextColor3 = color t.TextStrokeColor3 = Color3.fromRGB(20, 10, 30) t.TextStrokeTransparency = 0 t.Parent = g
	local sc = Instance.new("UIScale") sc.Scale = 0.4 sc.Parent = t
	g.Parent = pg
	TweenService:Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(0.9, function() TweenService:Create(t, TweenInfo.new(0.35), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play() end)
	game:GetService("Debris"):AddItem(g, 1.4)
end
ev.OnClientEvent:Connect(function(what, who, a, b, c)
	if who ~= player then return end
	local root, hum = myRoot()
	if what == "attach" then
		swinging = true
		if root and typeof(b) == "Vector3" then
			if c and hum then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end) end
			root.AssemblyLinearVelocity = root.AssemblyLinearVelocity + b
		end
		shake(0.4, 0.1) fov(8, 0.5)
	elseif what == "release" then
		swinging = false
		if root and typeof(a) == "Vector3" then
			local v = a
			if typeof(b) == "Vector3" then -- re-aim the arc from where he really is now (the server saw him a moment ago)
				local h = Vector3.new(b.X - root.Position.X, 0, b.Z - root.Position.Z)
				local vh = Vector3.new(a.X, 0, a.Z).Magnitude
				if h.Magnitude > 2 and vh > 1 then
					local tt = h.Magnitude / vh
					local g = workspace.Gravity
					local vy = math.clamp((b.Y - root.Position.Y + 0.5 * g * tt * tt) / tt, 22, 140)
					v = h.Unit * vh + Vector3.new(0, vy, 0)
				end
			end
			root.AssemblyLinearVelocity = v
		end
		if hum then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Freefall) end) end
		fov(12, 0.6)
	elseif what == "snap" then
		swinging = false
		shake(1.4, 0.25)
		popup("WEB SNAPPED!", Color3.fromRGB(255, 90, 90))
	end
end)
````

## s0583-part-1

Path: `StarterPlayer/StarterPlayerScripts/WinScreenV2.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `eb3ab64f89021ee0a789dd18f7970cb6dfafd764411073baf51eb7163dcb5150`.

````lua
-- v264 (lane A, Oct 15 2026, panel audit on plain white): reward values shrink to fit their card (iPad "+250 XP" overflowed), cards 220 wide / 20 apart,
-- draws + round-over show a grey empty-state box where the reward cards sit (the lone "NO REWARDS" line looked broken on plain white).
-- WinScreenV2 (Tab, gui2 lane round 2, Oct 14 2026): FULL redesign of the round-end / win screen.
-- Look: dimmed screen, the white Shop panel with "VICTORY!" hanging off the top and a tilted bobbing trophy, red round X.
-- A gold hero card with spinning rays holds the winner's headshot in a gold ring; their name in big Fredoka under it.
-- A white chip says LAST PILLAR STANDING! (or THAT'S YOU! when you won). Three reward cards (+1 WIN, +100 CASH, +250 XP:
-- "YOUR REWARDS" for the winner, "WINNER GETS" for everyone else) and a lime AWESOME! pill.
-- Signature: the crown (hud_crown) drops onto the headshot with a bounce, then pillar-coloured confetti (rounded ink squares in
-- the six pillar colours) falls and spins across the screen. Draws: grey card, "DRAW!", no confetti.
-- Same behaviour as RoundUI's WinnerModal (v55/v80): shown on RoundUIEvent "Winner" (text "<name> won the round!" /
-- "DRAW! ..." / "Draw / No Winner" / "Round ended early"), closes on AWESOME!, X, backdrop or after 7 s, survives the lobby
-- respawn (its own ResetOnSpawn=false ScreenGui; re-opened if the respawn closes it inside the 7 s window), and writes
-- shared.SOP_RoundMemo.winnerDismissedAt when closed. The old WinnerModal/WinnerBackdrop in RoundUI are kept hidden
-- (RoundUILocalScript itself is NOT edited). Victory sound still comes from RoundUI. No remotes fired, no DataStore code.
-- Custom icons only (night/ICON-IDS.json + SopUI art), FredokaOne only, centred below the top bar by SopUI's panel fit.
-- ROLLBACK: disable/delete StarterPlayer.StarterPlayerScripts.WinScreenV2 (the old modal comes back by itself).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local K = require(RS:WaitForChild("SopUI"))
local DP = require(RS:WaitForChild("DeviceProfile"))
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local ART = K.Art
local hex, WHITE, NAVY = K.hex, K.WHITE, K.NAVY
local otext, frame, corner, stroke, img, hit, new, ptext = K.otext, K.frame, K.corner, K.stroke, K.img, K.hit, K.new, K.ptext
local ICON = {
	hud_crown = "rbxassetid://91387803537919",
	hud_trophy = "rbxassetid://125136464314563",
	cur_cash = "rbxassetid://89949741033281",
	cur_xp = "rbxassetid://89540706322663",
	hud_alive = "rbxassetid://112165457602369",
}
local function tween(o, t, props, style, dir, delay)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out, 0, false, delay or 0), props)
	tw:Play()
	return tw
end

local old = pg:FindFirstChild("WinScreenGUI")
if old then old:Destroy() end
local gui = new("ScreenGui", { Name = "WinScreenGUI", ResetOnSpawn = false, Enabled = false, DisplayOrder = 55 })
gui.Parent = pg

local PHONE = DP.IsPhone
local function sopPolishOn() -- Nov 10 polish (task 53686cfc): ReplicatedStorage BoolValue "NewPlayerPolish"; missing or true = on, false = as before
	local v = RS:FindFirstChild("NewPlayerPolish")
	return not (v and v:IsA("BoolValue") and v.Value == false)
end
local W = PHONE and 880 or 820
local H = PHONE and 380 or 640
local ctx = K.panel(gui, { W = W, H = H, phoneH = H, title = "VICTORY!", icon = ICON.hud_trophy, iconSize = 130, iconRot = -10,
	titleX = 128, titleSize = 82, displayOrder = 55 })
local panel = ctx.panel
local IW, IH = W - 10, H - 10

-- ===== hero card (headshot, name) =====
local HX, HY, HW, HH
if PHONE then HX, HY, HW, HH = 20, 54, 400, IH - 54 - 16 else HX, HY, HW, HH = math.floor((IW - 460) / 2), 66, 460, 250 end
local hero = ctx.card(panel, HX, HY, HW, HH, "gold", { name = "HeroCard", hero = true })
local hfw, hfh = HW - 8, HH - 8
local HS = PHONE and 128 or 140
local hcy = PHONE and 104 or 92
local rays = img(hero.face, ART.rays_card, { Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(hfw / 2, hcy),
	Size = UDim2.fromOffset(HS * 2.6, HS * 2.6), ImageTransparency = 0.45, ScaleType = Enum.ScaleType.Stretch, ZIndex = 2 })
local glow = img(hero.face, ART.fx_softglow, { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(hfw / 2, hcy),
	Size = UDim2.fromOffset(HS * 1.8, HS * 1.8), ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 0.1, ZIndex = 3 })
-- headshot disc + gold ring live on the card slot (not the clipped face) so the crown can sit on top
local ringF = frame(hero.slot, { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(HW / 2, 4 + hcy), Size = UDim2.fromOffset(HS + 16, HS + 16),
	BackgroundColor3 = WHITE, ZIndex = 30 })
corner(ringF, (HS + 16) / 2) stroke(ringF, 4)
K.grad(ringF, "gold")
local discF = frame(ringF, { Name = "Disc", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(HS, HS),
	BackgroundColor3 = hex("DCE1EC"), ZIndex = 31 })
corner(discF, HS / 2) stroke(discF, 3)
local headshot = img(discF, "", { Name = "Headshot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 32 })
corner(headshot, HS / 2)
local fallback = img(discF, ART.ic_profile, { Name = "FallbackArt", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.82, 0.82),
	ZIndex = 33, Visible = false })
-- the crown (signature drop)
local CS = math.floor(HS * 0.78)
local crownRest = UDim2.fromOffset(HW / 2, 4 + hcy - HS / 2 - CS * 0.28)
local crown = K.shadowedImg(hero.slot, ICON.hud_crown, HW / 2 - CS / 2, 0, CS, CS, 36, 4, 0.6, "Crown")
crown.Position = crownRest
crown.Rotation = -8
local nameY = PHONE and 186 or 176
local _, setName = otext(hero.face, { name = "WinnerName", text = "", x = 6, y = nameY, w = hfw - 12, h = PHONE and 48 or 56, size = PHONE and 40 or 48, sw = 10, sh = 4, z = 12 })
local nameL = hero.face:FindFirstChild("WinnerName")

-- ===== sub chip =====
local subW = PHONE and 300 or 340
local subX, subY
if PHONE then subX, subY = HX + math.floor((HW - subW) / 2), HY + HH - 50 else subX, subY = math.floor((IW - subW) / 2), HY + HH + 14 end
local sub = frame(panel, { Name = "SubChip", Position = UDim2.fromOffset(subX, subY), Size = UDim2.fromOffset(subW, PHONE and 36 or 40), BackgroundColor3 = WHITE, ZIndex = 40 })
corner(sub, 14) stroke(sub, 3)
local subGrad = new("UIGradient", { Rotation = 90, Color = K.seq(K.cols3("grey"), { 0, 0.55, 1 }) }, sub)
local subDrop = frame(panel, { Name = "SubChipDrop", Position = UDim2.fromOffset(subX, subY + 3), Size = UDim2.fromOffset(subW, PHONE and 36 or 40), BackgroundColor3 = hex("0A0A19"),
	BackgroundTransparency = 0.6, ZIndex = 39 })
corner(subDrop, 14)
local subT = ptext(sub, { name = "SubText", text = "LAST PILLAR STANDING!", x = 0, y = 0, w = subW, h = PHONE and 36 or 40, size = PHONE and 18 or 21, color = NAVY, z = 41 })

-- ===== rewards =====
local RX, RY, RW, RH, RG
if PHONE then RX, RY, RW, RH, RG = HX + HW + 22, 92, IW - (HX + HW + 22) - 20, 60, 12 else RW, RH, RG = 220, 86, 20 RX, RY = math.floor((IW - (3 * RW + 2 * RG)) / 2), subY + 92 end -- v264: wider cards, 20 apart
local labelY = PHONE and 54 or RY - 34
local labelX = PHONE and RX or 0
local labelW = PHONE and RW or IW
local rewardLbl = ptext(panel, { name = "RewardsLabel", text = "WINNER GETS", x = labelX, y = labelY, w = labelW, h = 30, size = PHONE and 20 or 22, color = hex("24233A"), z = 8 })
local REW = {
	{ key = "Win", value = "+1 WIN", label = "VICTORY", icon = ICON.hud_trophy, pal = "gold" },
	{ key = "Cash", value = "+100", label = "CASH", icon = ICON.cur_cash, pal = (function() local g = RS:FindFirstChild("GuiLayoutNov11") return (g and g.Value == true) and "blue" or "green" end)() }, -- GuiLayoutNov11: one palette, no green
	{ key = "XP", value = "+250 XP", label = "PASS XP", icon = ICON.cur_xp, pal = "purple" },
}
local rewardCards = {}
for i, r in ipairs(REW) do
	local x, y = RX, RY
	if PHONE then y = RY + (i - 1) * (RH + RG) else x = RX + (i - 1) * (RW + RG) end
	local c = ctx.card(panel, x, y, RW, RH, r.pal, { name = "Reward_" .. r.key, radius = 18 })
	local fw, fh = RW - 8, RH - 8
	local is = fh + (PHONE and 6 or 10)
	K.shadowedImg(c.slot, r.icon, -10, math.floor((RH - is) / 2), is, is, 30, 3, 0.6, "RewardIcon")
	-- v264: the value shrinks to fit its card (iPad "+250 XP" ran past the chip on plain white)
	local vw = fw - is + 4
	local vs = PHONE and 26 or 32
	while vs > 18 and K.textW(r.value, vs) + 10 > vw do vs -= 1 end
	local _, setV = otext(c.face, { name = "RewardValue", text = r.value, x = is - 8, y = PHONE and 2 or 8, w = vw, h = PHONE and 30 or 38, size = vs, sw = 8, sh = 3, z = 12 })
	otext(c.face, { name = "RewardLabel", text = r.label, x = is - 8, y = PHONE and 30 or 46, w = fw - is + 4, h = 20, size = PHONE and 15 or 17, sw = 5, sh = 2, z = 12 })
	rewardCards[r.key] = { c = c, set = setV }
end
-- v264: draws / round-over get a proper empty state where the reward cards sit (the lone line looked broken on plain white)
local NRX, NRY, NRW, NRH
if PHONE then NRX, NRY, NRW, NRH = RX, RY, RW, 3 * RH + 2 * RG else NRX, NRY, NRW, NRH = RX, RY - 30, 3 * RW + 2 * RG, RH + 30 end
local noRew = frame(panel, { Name = "NoRewardsBox", Position = UDim2.fromOffset(NRX, NRY), Size = UDim2.fromOffset(NRW, NRH), BackgroundColor3 = hex("F1F3F8"),
	Visible = false, ZIndex = 7 })
corner(noRew, 20) stroke(noRew, 3, hex("D5D9E4"))
local noRewT = ptext(noRew, { name = "NoRewardsText", text = "NO REWARDS THIS ROUND", x = 0, y = math.floor(NRH / 2) - (PHONE and 30 or 32), w = NRW, h = 34,
	size = PHONE and 22 or 26, color = hex("24233A"), z = 8 })
local noRewS = ptext(noRew, { name = "NoRewardsSub", text = "Be the last one standing to win!", x = 0, y = math.floor(NRH / 2) + 4, w = NRW, h = 26,
	size = PHONE and 17 or 19, color = hex("5A6488"), z = 8 })

-- ===== AWESOME! =====
local PW, PH = PHONE and 260 or 300, PHONE and 58 or 66
local PX = PHONE and (RX + math.floor((RW - PW) / 2)) or math.floor((IW - PW) / 2)
local PY = IH - PH - (PHONE and 14 or 22)
local awesome = ctx.pill(panel, PX, PY, PW, PH, "AWESOME!", { pal = sopPolishOn() and "gold" or "lime", size = PHONE and 28 or 32, name = "AwesomeBtn", pulse = true })

-- ===== confetti (signature, part 2) =====
local confLayer = frame(gui, { Name = "Confetti", Size = UDim2.fromScale(1, 1), ZIndex = 80 })
local PILLAR = { "FF7A6B", "FFD43B", "7FF0C0", "6FB8FF", "B08CFF", "FF8FC8" }
local pieces = {}
local NC = (PHONE or K.lowGfx()) and 22 or 44
for k = 1, NC do
	local s = 10 + (k * 5) % 9
	local p = frame(confLayer, { Name = "Piece", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s, math.floor(s * 0.7)), BackgroundColor3 = hex(PILLAR[(k - 1) % 6 + 1]),
		ZIndex = 80, Visible = false })
	corner(p, 3) stroke(p, 2)
	table.insert(pieces, { o = p, x = ((k * 0.6180339) % 1), delay = ((k * 0.377) % 1) * 1.4, speed = 0.20 + ((k * 7) % 10) / 50, sway = 18 + (k % 5) * 6,
		spin = (k % 2 == 0 and 1 or -1) * (120 + (k * 37) % 200), ph = k * 0.7 })
end

-- ===== state =====
local shownAt, active, dismissed, isDraw, winToken = -100, false, false, false, 0
local loopConn = nil
local function memo()
	local m = shared.SOP_RoundMemo
	if type(m) ~= "table" then m = {} shared.SOP_RoundMemo = m end
	return m
end
local function parse(text)
	text = type(text) == "string" and text or ""
	-- A real win sentence wins over any fragment inside the username.
	local name = string.match(text, "^(.-) won the round!?$")
	if name and name ~= "" then return "win", name end
	if text == "DRAW! Nobody won this round" or text == "Draw / No Winner" or text == "Draw / No Winner (no opponents)" then return "draw", nil end
	return "over", text
end

local function stopLoop()
	if loopConn then loopConn:Disconnect() loopConn = nil end
	for _, p in ipairs(pieces) do p.o.Visible = false end
end
local function startLoop(fresh)
	stopLoop()
	if K.reduced() then return end
	local t0 = os.clock()
	local vp = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(1280, 720)
	local confettiOn = not isDraw
	loopConn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		rays.Rotation = (t * 14) % 360
		glow.ImageTransparency = 0.12 + 0.08 * math.sin(t * 2.4)
		if t > 0.6 then crown.Position = crownRest + UDim2.fromOffset(0, math.sin((t - 0.6) * 2.6) * 2.5) crown.Rotation = -8 + math.sin((t - 0.6) * 2.1) * 3 end
		if confettiOn and fresh then
			for _, p in ipairs(pieces) do
				local lt = t - 0.35 - p.delay
				if lt < 0 or lt * p.speed > 1.15 then
					p.o.Visible = false
				else
					p.o.Visible = true
					local f = lt * p.speed
					p.o.Position = UDim2.fromOffset(p.x * vp.X + math.sin(lt * 3 + p.ph) * p.sway, -20 + f * (vp.Y + 40))
					p.o.Rotation = (lt * p.spin) % 360
					p.o.BackgroundTransparency = f > 0.95 and math.min(1, (f - 0.95) * 5) or 0
				end
			end
		end
	end)
end

local function headshotFor(name)
	local plr = Players:FindFirstChild(name)
	if not plr then
		for _, q in ipairs(Players:GetPlayers()) do if q.DisplayName == name then plr = q break end end
	end
	if plr and plr.UserId and plr.UserId > 0 then
		return "rbxthumb://type=AvatarHeadShot&id=" .. tostring(plr.UserId) .. "&w=150&h=150", plr
	end
	return nil, plr
end

-- bug sweep Nov 2 (real client v620): the server names the winner by username / bot id ("CONK_XD7") while the podium, kill
-- feed and spectate show the display name ("mm2_30pmonslaB..."), so the VICTORY card and the podium looked like two different
-- winners. Show the same display name here; "THAT'S YOU" still matches by username.
local function winnerDisplay(name)
	local plr = Players:FindFirstChild(name)
	if plr and plr:IsA("Player") then return plr.DisplayName end
	local bots = workspace:FindFirstChild("Bots")
	if bots then
		for _, b in bots:GetChildren() do
			if b.Name == name or b:GetAttribute("BotName") == name then
				local d = b:GetAttribute("BotDisplayName")
				if type(d) == "string" and d ~= "" then return d end
			end
		end
	end
	return name
end

local function fill(text)
	local kind, who = parse(text)
	isDraw = kind ~= "win"
	-- v277: the server names the winner by USERNAME; display names aren't unique, so matching ours told players whose
	-- display name equals the winner's username that they had won (THAT'S YOU! + YOUR REWARDS)
	local me = kind == "win" and who == player.Name
	-- Nov 10 polish (task 53686cfc, after the journey QA): VICTORY! showed to everyone, losers and spectators too. Only the winner
	-- sees VICTORY! now; everyone else sees "<WINNER> WINS!" in the same title style (shrunk to fit, long names cut).
	-- Switch: NewPlayerPolish false = VICTORY! for everyone, as before.
	local ttl = kind == "win" and "VICTORY!" or (kind == "draw" and "DRAW!" or "ROUND OVER!")
	local tsz = 82
	if kind == "win" and not me and sopPolishOn() then
		local wn = string.upper(winnerDisplay(who))
		if utf8.len(wn) and utf8.len(wn) > 16 then wn = string.sub(wn, 1, utf8.offset(wn, 15) - 1) .. "..." end
		ttl = wn .. " WINS!"
		local tmax = W - 330
		local tw0 = K.textW(ttl, tsz)
		if tw0 > tmax then tsz = math.max(40, math.floor(tsz * tmax / tw0)) end
	end
	if ctx.title then ctx.title.TextSize = tsz end
	local tdrop = ctx.pop and ctx.pop:FindFirstChild("TitleDrop")
	if tdrop then tdrop.TextSize = tsz end
	ctx.setTitle(ttl)
	ctx.setPal(hero, kind == "win" and "gold" or "grey")
	crown.Visible = kind == "win"
	local shot = nil
	if kind == "win" then local ok, r = pcall(headshotFor, who) if ok then shot = r end end
	headshot.Image = shot or ""
	headshot.Visible = shot ~= nil
	fallback.Image = kind == "win" and ART.ic_profile or ICON.hud_alive
	fallback.Visible = shot == nil
	local nm = kind == "win" and string.upper(winnerDisplay(who)) or (kind == "draw" and "NOBODY WON" or "ROUND ENDED")
	local maxW = hfw - 24
	local sz = PHONE and 40 or 48
	local tw = K.textW(nm, sz)
	if tw > maxW then sz = math.max(22, math.floor(sz * maxW / tw)) end
	nameL.TextSize = sz
	local drop = hero.face:FindFirstChild("WinnerNameDrop")
	if drop then drop.TextSize = sz end
	setName(nm)
	subT.Text = me and "THAT'S YOU!" or (kind == "win" and "LAST PILLAR STANDING!" or (kind == "draw" and "TOO MANY SURVIVORS!" or "BACK TO THE LOBBY!"))
	subGrad.Color = K.seq(K.cols3(me and "gold" or "grey"), { 0, 0.55, 1 })
	subT.TextColor3 = NAVY
	-- rewards
	local coins = 100
	if me and player:GetAttribute("Pass_DoubleCoins") then coins *= 2 end
	if me and player:GetAttribute("Pass_VIPPass") then coins = math.floor(coins * 1.5) end
	rewardCards.Cash.set("+" .. coins)
	for _, r in pairs(rewardCards) do r.c.slot.Visible = kind == "win" end
	rewardLbl.Text = kind == "win" and (me and "YOUR REWARDS" or "WINNER GETS") or "NO REWARDS THIS ROUND"
	rewardLbl.Visible = kind == "win" -- v264: the empty-state box says it instead
	noRew.Visible = kind ~= "win"
end

local function crownDrop()
	if K.reduced() or not crown.Visible then crown.Position = crownRest return end
	crown.Position = crownRest - UDim2.fromOffset(0, PHONE and 160 or 220)
	crown.Rotation = -30
	tween(crown, 0.42, { Position = crownRest, Rotation = -8 }, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out, 0.12)
	-- the ring flinches when the crown lands
	task.delay(0.36, function()
		if not gui.Enabled then return end
		local sc = ringF:FindFirstChild("LandScale") or new("UIScale", { Name = "LandScale", Scale = 1 }, ringF)
		sc.Scale = 1
		tween(sc, 0.06, { Scale = 0.92 }).Completed:Connect(function() tween(sc, 0.14, { Scale = 1 }, Enum.EasingStyle.Back) end)
	end)
end

local freshOpen = false
local function show(text, carriedFrom)
	-- One round-end screen: RoundResults owns the result. Keep legacy-modal suppression below.
	if true then return end
	if parse(text) == "draw" then return end -- v333: a DRAW has its own screen now (RoundPodium's DRAW! / NO VICTORY + survivors)
	do -- v(Nov 11 polish): someone else won -> the podium says it (one screen, not two in a row). Switch: RS.PolishNov11
		local pv = RS:FindFirstChild("PolishNov11")
		local kind, who = parse(text)
		if pv and pv.Value == true and kind == "win" and who ~= player.Name and carriedFrom == nil then
			task.wait(0.3)
			if type(shared.SOP_PodiumAt) == "number" and os.clock() - shared.SOP_PodiumAt < 1.5 then return end
		end
	end
	winToken += 1
	local my = winToken
	shownAt = carriedFrom or os.clock()
	active, dismissed = true, false
	fill(text)
	freshOpen = carriedFrom == nil
	if gui.Enabled then gui.Enabled = false end
	gui.Enabled = true
	task.delay(math.max(1.5, 7 - (os.clock() - shownAt)), function()
		if my == winToken and gui.Enabled then ctx.close() end
	end)
end

ctx.opts.onOpen = function()
	startLoop(freshOpen)
	if freshOpen then crownDrop() else crown.Position = crownRest end
	freshOpen = false
end
-- (K.panel closes panels on CharacterAdded; a close caused by the lobby respawn is not a dismissal, see below)
ctx.opts.onClose = function() stopLoop() end
local respawning = false
local function dismiss()
	dismissed, active = true, false
	pcall(function() memo().winnerDismissedAt = os.clock() end)
end
awesome.btn.Activated:Connect(function() dismiss() ctx.close() end)
ctx.closeBtn.Activated:Connect(dismiss)
ctx.backdrop.MouseButton1Click:Connect(dismiss)
gui:GetAttributeChangedSignal("DP_Close"):Connect(dismiss)
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if not gui.Enabled and not respawning and os.clock() - shownAt >= 6.5 then active = false end
end)
player.CharacterAdded:Connect(function()
	-- K.panel closed us on respawn: re-open settled if the result is still inside its window
	respawning = true
	task.defer(function()
		respawning = false
		if active and not dismissed and os.clock() - shownAt < 6.5 and not gui.Enabled then
			freshOpen = false
			gui.Enabled = true
		end
	end)
end)

-- keep RoundUI's old WinnerModal / WinnerBackdrop hidden (RoundUILocalScript is not edited)
local function keepHidden(o)
	if not o:IsA("GuiObject") then return end
	if o.Name ~= "WinnerModal" and o.Name ~= "WinnerBackdrop" then return end
	o.Visible = false
	o:GetPropertyChangedSignal("Visible"):Connect(function() if o.Visible then o.Visible = false end end)
end
local function watchRoundUI(rg)
	if rg.Name ~= "RoundUI" then return end
	for _, c in ipairs(rg:GetChildren()) do keepHidden(c) end
	rg.ChildAdded:Connect(keepHidden)
end
for _, c in ipairs(pg:GetChildren()) do watchRoundUI(c) end
pg.ChildAdded:Connect(watchRoundUI)

-- the round event (RoundSystem fires "Winner" to every client)
local ev = RS:WaitForChild("RoundUIEvent", 10)
if ev then
	ev.OnClientEvent:Connect(function(action, text)
		if action == "Winner" then
			pcall(function() local m = memo() m.evWinnerAt = os.clock() m.evWinnerText = text end)
			show(text)
		end
	end)
end
-- a result shown just before this script (re)started (same memo RoundUI uses)
task.delay(0.15, function()
	pcall(function()
		local m = shared.SOP_RoundMemo
		if type(m) ~= "table" then return end
		local wAt, wText = m.winnerAt, m.winnerText
		if m.evWinnerAt and (not wAt or m.evWinnerAt > wAt) then wAt, wText = m.evWinnerAt, m.evWinnerText end
		local dis = m.winnerDismissedAt and wAt and m.winnerDismissedAt >= wAt
		if wAt and not dis and os.clock() - wAt < 5.5 and not gui.Enabled then show(wText or "", wAt) end
	end)
end)
ctx.ready()
````

## s0584-part-1

Path: `StarterPlayer/StarterPlayerScripts/WorldAimPreviews.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `42424212f2595a12ad38de658aca87ea5a44fdabce68edb14db9a413cc105147`.

````lua
-- World-space previews only. Never activates an ability, moves a body, selects a server target or changes an item.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local Workspace=game:GetService("Workspace")
local UIS=game:GetService("UserInputService")
local player=Players.LocalPlayer
local IS=RS:WaitForChild("ItemSystem")
local Plans=require(IS:WaitForChild("WorldAimPlans"))
local Defs=require(IS:WaitForChild("ItemDefs"))
local AC=require(IS:WaitForChild("AimController"))
local Meter=require(RS:WaitForChild("SOPMeterItem"))
local WHITE=Color3.new(1,1,1)
local folder,pool,tags=nil,{},{}
local cap=160
local function finite(v)
 return typeof(v)=="Vector3" and v.X==v.X and v.Y==v.Y and v.Z==v.Z and math.abs(v.X)<1e6 and math.abs(v.Y)<1e6 and math.abs(v.Z)<1e6
end
local function reset()
 if folder then folder:Destroy() end
 folder=nil;table.clear(pool);table.clear(tags)
end
local function ensure()
 local cam=Workspace.CurrentCamera
 if not cam then return nil end
 if not folder or not folder.Parent then reset();folder=Instance.new("Folder");folder.Name="SOPWorldAimPreviews";folder.Parent=cam end
 if folder.Parent~=cam then folder.Parent=cam end
 return folder
end
local function makePart(name)
 local p=Instance.new("Part");p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.Material=Enum.Material.Neon;p.Color=WHITE;p.Transparency=1;p.Parent=folder
 return p
end
local used=0
local function segment(a,b,alpha)
 if used>=cap or not finite(a) or not finite(b) or (b-a).Magnitude<.001 then return end
 used+=1;local p=pool[used]
 if not p or not p.Parent then p=makePart("Guide"..used);pool[used]=p end
 local distance=((a+b)/2-Workspace.CurrentCamera.CFrame.Position).Magnitude
 local width=math.clamp(distance*.0012,.055,.14)
 p.Size=Vector3.new(width,width,(b-a).Magnitude);p.CFrame=CFrame.lookAt((a+b)/2,b);p.Transparency=alpha or .2
end
local function path(points,alpha)
 for i=2,#points do segment(points[i-1],points[i],alpha) end
end
local function ring(at,r,alpha)
 for i=1,24 do local a=(i-1)/24*2*math.pi;local b=i/24*2*math.pi;segment(at+Vector3.new(math.cos(a)*r,0,math.sin(a)*r),at+Vector3.new(math.cos(b)*r,0,math.sin(b)*r),alpha) end
end
local function rectangle(a,b,width,alpha)
 local v=Vector3.new(b.X-a.X,0,b.Z-a.Z)
 if v.Magnitude<.01 then return end
 local side=Vector3.new(-v.Z,0,v.X).Unit*width/2
 path({a-side,b-side,b+side,a+side,a-side},alpha)
end
local function tag(key,at,text)
 if not finite(at) then return end
 local s=tags[key]
 if not s or not s.anchor.Parent then
  local a=makePart(key.."LabelAnchor");a.Size=Vector3.new(.1,.1,.1)
  local g=Instance.new("BillboardGui");g.Name="WorldLabel";g.Size=UDim2.fromOffset(240,40);g.StudsOffsetWorldSpace=Vector3.new(0,2.2,0);g.AlwaysOnTop=false;g.LightInfluence=0;g.MaxDistance=230;g.Adornee=a;g.Parent=a
  local t=Instance.new("TextLabel");t.Size=UDim2.fromScale(1,1);t.BackgroundTransparency=1;t.TextColor3=WHITE;t.TextStrokeColor3=Color3.fromRGB(20,25,30);t.TextStrokeTransparency=.25;t.Font=Enum.Font.GothamMedium;t.TextSize=14;t.TextWrapped=true;t.Parent=g
  s={anchor=a,gui=g,text=t};tags[key]=s
 end
 s.anchor.Position=at;s.text.Text=text;s.gui.Enabled=true
end
local function hide()
 for _,p in ipairs(pool)do p.Transparency=1 end
 for _,s in pairs(tags)do s.gui.Enabled=false end
end
local function flatUnit(v,fb)
 local f=Vector3.new(v.X,0,v.Z)
 return f.Magnitude>.05 and f.Unit or fb or Vector3.new(0,0,-1)
end
local function arrow(root,dir,text,key)
 local a=root.Position-Vector3.new(0,2.6,0)+dir*2
 local b=a+dir*7;local side=Vector3.new(-dir.Z,0,dir.X)
 segment(a,b,.15);segment(b,b-dir*1.8+side*1.1,.15);segment(b,b-dir*1.8-side*1.1,.15)
 tag(key,b,text)
end
local function equipped(char)
 for _,t in ipairs(char:GetChildren())do if t:IsA("Tool") then return t,Defs.idForTool(t) end end
end
-- Scope cues for effects without a fixed impact point. Random/global effects intentionally get no landing marker.
local itemModes={
 HoverBoard="Board: starting heading",N12_RocketRide="Starting heading - steerable",R11C_BigGust="Wind direction - all other fighters",
 R11C_StarShower="Stars over enemy-occupied pillars",R11C_SnowGlobe="Ice affects other fighters",R11C_Shuffle="Random swap: fighters on pillars",Shield="Hold to defend"
}
local function drawItem(id,root,dir)
 local text=itemModes[id] if not text then return end
 if id=="HoverBoard" then arrow(root,dir,text,"Item")
 elseif id=="N12_RocketRide" or id=="R11C_BigGust" then arrow(root,dir,text,"Item")
 elseif id=="Shield" then
  if Meter.Items.Shield.barrier then
   local f=flatUnit(root.CFrame.LookVector);local side=Vector3.new(-f.Z,0,f.X);local at=root.Position-Vector3.new(0,2.6,0)+f*3
   segment(at-side*3,at+side*3,.15);segment(at-side*3,at-side*3-f,.15);segment(at+side*3,at+side*3-f,.15);tag("Item",at,"Shield: facing direction")
  else ring(root.Position-Vector3.new(0,2.7,0),2,.3);tag("Item",root.Position,"Hold to block") end
 else tag("Item",root.Position,text) end
end
local cooldown={}
local remote=RS:WaitForChild("UseKitAbility",30)
if remote then remote.OnClientEvent:Connect(function(kit,seconds,status)
 if Plans[kit] or kit=="Web Shooter" then
  if type(seconds)=="number" then
   if seconds==0 then cooldown[kit]=nil
   elseif seconds>0 and (status==nil or status==true) then cooldown[kit]=os.clock()+seconds end
  end
 end
end) end
local cached,key,lastAt,lastPos,lastDir=nil,nil,0,nil,nil
local function compute(kit,char,root,cam)
 local aim=flatUnit(cam.CFrame.LookVector,flatUnit(root.CFrame.LookVector))
 if kit=="Builderman" then return Plans.Builderman.plan(char,root.Position,aim,root.AssemblyLinearVelocity)
 elseif kit=="Phoenix" then return Plans.Phoenix.plan(char,root,aim)
 elseif kit=="Web Shooter" then return Plans.WebShooter.plan(char,root.Position,aim)
 elseif kit=="Judas" then
  -- Match Judas's own mouse/controller/touch aim point, not the item screen-point offset.
  local vs=cam.ViewportSize;local x,y=vs.X/2,vs.Y*.42
  local input=UIS:GetLastInputType();local pad=input and input.Name:sub(1,7)=="Gamepad"
  if UIS.MouseEnabled and not UIS.TouchEnabled and not pad then local m=UIS:GetMouseLocation();x,y=m.X,m.Y end
  local ray=cam:ViewportPointToRay(x,y)
  return Plans.Judas.plan(char,root,{o=ray.Origin,d=ray.Direction.Unit})
 end
end
local function drawBlessing(kit,p,char,root,hasTool)
 if kit=="Builderman" then
  if p.pad then local at=p.center+Vector3.new(0,.1,0);rectangle(at-Vector3.new(0,0,6),at+Vector3.new(0,0,6),12,.28);tag("Blessing",at,"Builderman: rescue pad (preview)")
  else local a=p.start+Vector3.new(0,.12,0);local b=p.finish+Vector3.new(0,.12,0);rectangle(a,b,6,.24);tag("Blessing",b,p.ledge and "Builderman: ledge (preview)" or "Builderman: bridge (preview)") end
 elseif kit=="Phoenix" then
  if not hasTool then path(p.path.pts,.2) end
  local at=p.land-Vector3.new(0,2.8,0);ring(at,2.5,.16);tag("Blessing",at,p.self and "Phoenix: self dive (preview)" or "Phoenix: dive landing (preview)")
 elseif kit=="Web Shooter" then
  if not hasTool then segment(root.Position+Vector3.new(0,1.5,0),p.anchor,.4) end
  ring(p.anchor,1.1,.2)
  local target=p.target and p.target.top
  if target then local at=target.Position+Vector3.new(0,target.Size.Y/2+.2,0);ring(at,3,.3);tag("Blessing",at,p.mode=="rescue" and "Web: rescue target (preview)" or "Web: swing target (preview)")
  else tag("Blessing",p.anchor,"Web: free anchor (preview)") end
 elseif kit=="Judas" then
  local at=p.root.Position-Vector3.new(0,2.7,0);ring(at,3,.18);tag("Blessing",p.root.Position+Vector3.new(0,1.5,0),"Judas: homing target (preview)")
 end
end
local elapsed=0
RunService.RenderStepped:Connect(function(dt)
 elapsed+=dt
 local char=player.Character;local root=char and char:FindFirstChild("HumanoidRootPart");local hum=char and char:FindFirstChildOfClass("Humanoid");local cam=Workspace.CurrentCamera
 if not root or not hum or hum.Health<=0 or not cam or player:GetAttribute("InRound")~=true or player:GetAttribute("RoundFrozen") or player:GetAttribute("SOPSpectating") then hide();cached=nil;key=nil;return end
 if not ensure() then return end
 hide();used=0
 local tool,id=equipped(char);local dir=flatUnit(select(3,AC.aimRay()),flatUnit(root.CFrame.LookVector))
 drawItem(id,root,dir)
 local kit=player:GetAttribute("CurrentKit")
 local valid=kit=="Builderman" or kit=="Phoenix" or kit=="Web Shooter" or kit=="Judas"
 if not valid or os.clock()<(cooldown[kit] or 0) or char:GetAttribute("PhoenixDive") or char:GetAttribute("PhoenixEgg") or char:GetAttribute("WebSwing") then cached=nil;key=nil;return end
 if key~=kit or elapsed>=.25 then
  elapsed=0;local v=cam.CFrame.LookVector;local moved=not lastPos or(root.Position-lastPos).Magnitude>.75 or not lastDir or(v-lastDir).Magnitude>.012
  -- Judas target choice also changes with mouse position, so recheck at the bounded 4 Hz cadence.
  if key~=kit or moved or kit=="Judas" or os.clock()-lastAt>=1 then
   local ok,p=pcall(compute,kit,char,root,cam);cached=ok and p or nil;key=kit;lastAt=os.clock();lastPos=root.Position;lastDir=v
  end
 end
 if cached then drawBlessing(kit,cached,char,root,tool~=nil) end
end)
player.CharacterRemoving:Connect(function()reset();cached=nil;key=nil;table.clear(cooldown)end)
player:GetAttributeChangedSignal("InRound"):Connect(function()if not player:GetAttribute("InRound")then hide();cached=nil;key=nil;table.clear(cooldown)end end)
````

## s0585-part-1

Path: `Workspace/GrapplingSystem.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `7907e04d203cb49f1d15c22581d61dcbfea7fb8a68cfd35a2235c33d17d0f6f3`.

````lua
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local grappleMain = require(script:WaitForChild("grappleMain"))
require(script:WaitForChild("grappleUtils"))

local DefaultConfig = {
	Acceleration = 190,
	PullForce = 300,
	MaxSpeed = 600,
	ReelSpeed = 50,
	MinLength = 15,
	ArriveDistance = 24,
	InitialSlack = 8,
	RopeThickness = 0.15,
}

return function(Player: Player, Config: {})
	if not RunService:IsClient() then
		warn("Running grapple on server!")
		return
	end

	if not Player or not Player:IsA("Player") then
		warn("Invalid player")
		return
	end

	local Character = Player.Character or Player.CharacterAdded:Wait()
	local Mouse = Player:GetMouse()

	local FinalConfig = table.clone(DefaultConfig)

	if Config then
		for k, v in pairs(Config) do
			FinalConfig[k] = v
		end
	end

	local Grapple = grappleMain.new(Character, FinalConfig)

	Mouse.Button1Down:Connect(function()
		Grapple:Attach(Mouse.Hit.Position)
	end)

	Mouse.Button1Up:Connect(function()
		Grapple:Detach()
	end)

	return Grapple
end
````

## s0586-part-1

Path: `Workspace/GrapplingSystem/grappleMain.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `c9eefddc5bdc0d6af797ca9794ff9df67c32cbd89c39941228fe2d7a1acf2837`.

````lua
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local GrappleUtils = require(script.Parent:WaitForChild("grappleUtils"))

local grapple = {}
grapple.__index = grapple

function grapple.new(character: Model, config)
	local self = setmetatable({}, grapple)

	self.Character = character
	self.Root = character:WaitForChild("HumanoidRootPart")

	self.Attachment0 = Instance.new("Attachment")
	self.Attachment0.Name = "GrappleAttachment"
	self.Attachment0.Parent = self.Root

	self.Acceleration = config.Acceleration
	self.PullForce = config.PullForce
	self.MaxSpeed = config.MaxSpeed
	self.MaxLength = 700
	self.ReelSpeed = config.ReelSpeed
	self.MinLength = config.MinLength
	self.ArriveDistance = config.ArriveDistance
	self.InitialSlack = config.InitialSlack
	self.RopeThickness = config.RopeThickness
	self.LaunchBoost = config.LaunchBoost or 60
	self.LaunchUp = config.LaunchUp or 25
	self.JumpUsed = false
	self.JumpConn = nil

	self.Attachment1 = nil
	self.Anchor = nil
	self.Rope = nil
	self.Force = nil
	self.RopeVisual = nil
	self.Connection = nil

	self.TargetLength = nil
	self.HookPosition = nil

	return self
end

function grapple:Attach(position: Vector3)
	self:Detach()

	self.HookPosition = position

	self.Anchor = Instance.new("Part")
	self.Anchor.Name = "GrappleAnchor"
	self.Anchor.Anchored = true
	self.Anchor.CanCollide = false
	self.Anchor.CanQuery = false
	self.Anchor.CanTouch = false
	self.Anchor.Transparency = 1
	self.Anchor.Size = Vector3.one
	self.Anchor.CFrame = CFrame.new(position)
	self.Anchor.Parent = workspace

	self.Attachment1 = Instance.new("Attachment")
	self.Attachment1.Parent = self.Anchor

	local distance = (self.Root.Position - position).Magnitude
	if distance > self.MaxLength then
		self:Detach()
		return
	end
	-- NO physical RopeConstraint: we steer velocity directly, so a constraint would
	-- just fight the movement and cause shake. The rope below is VISUAL only.

	self.RopeVisual = Instance.new("Part")
	self.RopeVisual.Name = "GrappleRope"
	self.RopeVisual.Shape = Enum.PartType.Cylinder
	self.RopeVisual.Anchored = true
	self.RopeVisual.CanCollide = false
	self.RopeVisual.CanQuery = false
	self.RopeVisual.CanTouch = false
	self.RopeVisual.Material = Enum.Material.SmoothPlastic
	self.RopeVisual.Color = Color3.fromRGB(245, 245, 245)
	self.RopeVisual.Size = Vector3.new(distance, self.RopeThickness, self.RopeThickness)
	self.RopeVisual.Parent = workspace

	-- TAUT from the start: the web catches you IMMEDIATELY. (Slack made you free-fall
	-- until it caught = the 'heavy, immediately go down' feel.)
	self.RopeLength = distance

	-- Spider-Man leap: a forward + up kick on attach so it feels fast and dashy
	local startVel = self.Root.AssemblyLinearVelocity
	local flat = Vector3.new(startVel.X, 0, startVel.Z)
	local forward
	if flat.Magnitude > 2 then
		forward = flat.Unit
	else
		local lv = self.Root.CFrame.LookVector
		forward = Vector3.new(lv.X, 0, lv.Z)
		if forward.Magnitude < 0.01 then forward = Vector3.new(0, 0, -1) else forward = forward.Unit end
	end
	-- CRITICAL: PlatformStand = true. While standing on a pillar the humanoid is in its
	-- grounded Running state and its ground-mover forces velocity back to WalkSpeed every
	-- frame - that was the 'stuck in place' bug. PlatformStand disables that mover so our
	-- swing velocity actually sticks.
	local hum0 = self.Character:FindFirstChildOfClass("Humanoid")
	self.Humanoid = hum0
	if hum0 then
		-- Disable the grounded states so the humanoid's ground-mover stops overriding our
		-- velocity, then force Freefall. This is what makes the swing actually take off.
		hum0:SetStateEnabled(Enum.HumanoidStateType.Running, false)
		hum0:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
		hum0:ChangeState(Enum.HumanoidStateType.Freefall)
	end
	self.Root.AssemblyLinearVelocity = startVel + forward * self.LaunchBoost + Vector3.new(0, self.LaunchUp, 0)

	-- ONE jump per swing: press space for a single mid-air boost
	self.JumpUsed = false
	if self.JumpConn then self.JumpConn:Disconnect() end
	if RunService:IsClient() then
		self.JumpConn = UIS.InputBegan:Connect(function(input, gp)
			if gp then return end
			if input.KeyCode == Enum.KeyCode.Space and not self.JumpUsed and self.Root and self.Root.Parent then
				self.JumpUsed = true
				self.Root.AssemblyLinearVelocity = self.Root.AssemblyLinearVelocity + Vector3.new(0, 60, 0)
			end
		end)
	end

	-- SPIDER-MAN PENDULUM SWING (client-side): we keep the player's TANGENTIAL momentum
	-- (the swing arc) and only cancel the velocity pulling them AWAY from the anchor, so
	-- they swing past the web instead of stopping at it. Gravity + the arc = the classic
	-- sling. No force/constraint = no shake, no lag.
	self.StartTime = os.clock()
	self.MaxLifetime = 4
	self.Connection = RunService.RenderStepped:Connect(function(dt)
		local root = self.Root
		local humanoid = self.Character:FindFirstChildOfClass("Humanoid")

		-- always release after a short lifetime so a swing can never get stuck
		if os.clock() - self.StartTime > self.MaxLifetime then
			self:Detach()
			return
		end

		if not root or not root.Parent or not humanoid then
			self:Detach()
			return
		end

		-- keep them in Freefall every frame so the mover never fights the swing
		humanoid:ChangeState(Enum.HumanoidStateType.Freefall)

		local offset = self.HookPosition - root.Position
		local dist = offset.Magnitude

		if dist < 4 then
			self:Detach()
			return
		end

		local dir = offset.Unit -- toward the anchor
		local vel = root.AssemblyLinearVelocity

		-- FLOAT: cancel most of gravity so the swing feels LIGHT and agile, not heavy.
		-- (The engine applies gravity between frames; we push back up by 85% of it.)
		vel = vel + Vector3.new(0, workspace.Gravity * dt * 0.85, 0)

		-- pendulum: only when the web is taut. Cancel the OUTWARD radial velocity (the
		-- part trying to fly away from the web) and keep all the swing momentum.
		if dist >= self.RopeLength then
			-- cancel the outward radial velocity (flying AWAY from the web) so you keep all
			-- your tangential momentum and arc around the anchor
			local radial = vel:Dot(dir)
			if radial < 0 then
				vel = vel - dir * radial
			end
			-- reel in a touch so the rope stays taut and you gain height
			vel = vel + dir * (self.ReelSpeed * dt)
			-- extra tangential push so the swing keeps its speed around the arc
			local tang = vel - dir * vel:Dot(dir)
			if tang.Magnitude > 0.1 then
				vel = vel + tang.Unit * (self.Acceleration * 1.5 * dt)
			end
		end

		-- player steering (aim your arc with WASD)
		if humanoid.MoveDirection.Magnitude > 0 then
			vel = vel + humanoid.MoveDirection * (self.Acceleration * dt)
		end

		-- clamp so it stays fast but controllable
		if vel.Magnitude > self.MaxSpeed then
			vel = vel.Unit * self.MaxSpeed
		end

		root.AssemblyLinearVelocity = vel

		GrappleUtils.UpdateRopeVisual(
			self.RopeVisual,
			self.Attachment0.WorldPosition,
			self.Attachment1.WorldPosition,
			self.RopeThickness
		)
	end)
end

function grapple:Detach()
	
	if self.Connection then
		self.Connection:Disconnect()
		self.Connection = nil
	end

	if self.JumpConn then
		self.JumpConn:Disconnect()
		self.JumpConn = nil
	end

	-- hand control back to the humanoid when the swing ends
	if self.Humanoid and self.Humanoid.Parent then
		self.Humanoid:SetStateEnabled(Enum.HumanoidStateType.Running, true)
		self.Humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, true)
	end

	if self.Force then
		self.Force:Destroy()
	end

	if self.Rope then
		self.Rope:Destroy()
	end

	if self.RopeVisual then
		self.RopeVisual:Destroy()
	end

	if self.Attachment1 then
		self.Attachment1:Destroy()
	end

	if self.Anchor then
		self.Anchor:Destroy()
	end

	self.Force = nil
	self.Rope = nil
	self.RopeVisual = nil
	self.Attachment1 = nil
	self.Anchor = nil
	self.TargetLength = nil
	self.HookPosition = nil
end

return grapple
````

## s0587-part-1

Path: `Workspace/GrapplingSystem/grappleUtils.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `70c81c6678e7ae650f9765ef5aa3b44f19c2fb7c593c371e1a00bed6a194e42b`.

````lua
local Utils = {}

function Utils.ExpSmoothing(speed: number, dt: number)
	return 1 - math.exp(-speed * dt)
end

function Utils.ClampVelocity(root: BasePart, maxSpeed: number)
	local velocity = root.AssemblyLinearVelocity
	local speed = velocity.Magnitude

	if speed > maxSpeed then
		root.AssemblyLinearVelocity = velocity.Unit * maxSpeed
	end
end

function Utils.HeightLiftFactor(root: BasePart, maxHeight: number)
	local groundDist = Utils.GetGroundDistance(root, maxHeight)

	local t = math.clamp(groundDist / maxHeight, 0, 1)

	return 1 - t
end

function Utils.GetGroundDistance(root: BasePart, maxDistance: number)
	local origin = root.Position
	local direction = Vector3.new(0, -maxDistance, 0)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {root.Parent}

	local result = workspace:Raycast(origin, direction, params)

	if result then
		return (origin - result.Position).Magnitude
	end

	return maxDistance
end

function Utils.UpdateRopeVisual(visual: BasePart, p0: Vector3, p1: Vector3, thickness: number)
	local delta = p1 - p0
	local length = delta.Magnitude

	if length < 0.05 then
		return
	end

	local dir = delta.Unit
	local mid = (p0 + p1) * 0.5

	local up = Vector3.yAxis
	if math.abs(dir:Dot(up)) > 0.98 then
		up = Vector3.xAxis
	end

	local right = up:Cross(dir).Unit
	local back = dir:Cross(right).Unit

	visual.Size = Vector3.new(length, thickness, thickness)
	visual.CFrame = CFrame.fromMatrix(mid, dir, right, back)
end

function Utils.UpdateTargetLength(targetLength, reelSpeed, minLength, dt)
	return math.max(
		minLength,
		targetLength - reelSpeed * dt
	)
end

function Utils.CalculateDesiredLength(
	targetLength,
	distance,
	radialVelocity,
	minLength,
	maxLength,
	slackScale
)
	local desired = math.max(targetLength, distance + 2)

	if radialVelocity < 0 then
		desired += -radialVelocity * slackScale
	end

	return math.clamp(desired, minLength, maxLength)
end

function Utils.CalculateForce(
	direction,
	moveDirection,
	acceleration,
	pullForce,
	root,
	liftStrength,
	maxLiftHeight
)
	local force = direction * pullForce

	if moveDirection.Magnitude > 0 then
		force += moveDirection.Unit * acceleration
	else
		force += direction * (acceleration * 0.6)
	end

	local liftFactor = Utils.HeightLiftFactor(root, maxLiftHeight)
	force += Vector3.new(0, liftFactor * liftStrength, 0)

	return force
end

function Utils.GetRadialVelocity(root: BasePart, direction: Vector3)
	return root.AssemblyLinearVelocity:Dot(direction)
end

function Utils.UpdateRopeLength(rope, desiredLength, dt)
	local alpha = Utils.ExpSmoothing(12, dt)
	rope.Length += (desiredLength - rope.Length) * alpha
end

function Utils.Merge(defaults, config)
	local merged = table.clone(defaults)

	if config then
		for k,v in pairs(config) do
			merged[k] = v
		end
	end

	return merged
end

function Utils.GetMotor6D(character: Model, name: string)
	for _, v in ipairs(character:GetDescendants()) do
		if v:IsA("Motor6D") and v.Name == name then
			return v
		end
	end
end

function Utils.SmoothCFrame(a: CFrame, b: CFrame, alpha: number)
	return a:Lerp(b, alpha)
end

return Utils
````

