-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: ReplicatedStorage.ItemSystem.ItemFeel (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- ItemFeel (ReplicatedStorage.ItemSystem, ModuleScript) - Tab, v287 HIT FEEL + item sound pass, Oct 15 2026.
-- CLIENT FEEL ONLY. Nothing here touches damage, knockback, range, hit size, cooldowns or ammo; the server never reads it.
-- the owner (Oct 15, 4:59 PM): hit feel on all 23 items first, then sound synced to the hits.
--  * HIT[item] = weight class (light / medium / heavy / huge). CLASS[class] = the hit feel for it:
--      freeze  = hit-stop in ms (40..80): the attacker's swing animation AND the impact sparks hold still that long
--      kick    = camera kick for the attacker, degrees (a quick tilt that eases back; never stacks)
--      flash   = how long the target's white blink lasts (one pooled Highlight per target, gone right after)
--      sparks  = impact spark burst at the contact point, in the item's palette284 colour
--      shake   = a tiny camera shake for the VICTIM (heavy / huge only)
--  * Feel.hit(item, model, pos, attackerId, power, big) runs all of it; the impact sound plays on the hit-stop frame.
--  * Settings: Reduced Motion or Camera Shake off = no kick, no freeze, no victim shake. Visual Effects off = no flash and no
--    sparks. Low Detail = no sparks (the flash is one Highlight, it stays).
--  * SETS: every one of the 23 round items has its own sound set (swing/use and impact), each layer with its own pitch range.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local RS = game:GetService("ReplicatedStorage")

local Feel = {}

-- ===================== hit feel =====================
Feel.CLASS = {
	light  = { freeze = 40, kick = 0.35, flash = 0.10, sparks = 8,  shake = 0 },
	medium = { freeze = 55, kick = 0.60, flash = 0.13, sparks = 12, shake = 0 },
	heavy  = { freeze = 68, kick = 0.90, flash = 0.16, sparks = 16, shake = 0.6 },
	huge   = { freeze = 80, kick = 1.20, flash = 0.18, sparks = 22, shake = 0.9 },
}
-- all 23 round items (the v287 test checks every item in ServerStorage.Items has an entry)
Feel.HIT = {
	Sword = "light", ShadowKnife = "light", Longbow = "light", PhoenixFeather = "light", GustFan = "light",
	TurboSoda = "light", BubbleWand = "light", BananaPeel = "light", SwapBlaster = "light", FreezeRay = "light",
	Shield = "light", LaunchPad = "light",
	Hookshot = "medium", WindSword = "medium", CycloneMachete = "medium", SpringGlove = "medium", Fireball = "medium",
	FrostAxe = "heavy", MagmaWrench = "heavy", BlackHoleBomb = "heavy",
	SlamHammer = "huge", CometGauntlet = "huge", ThunderBat = "huge",
	FireworkRocket = "medium", RubberBall = "light", JellyWall = "medium", MirrorDecoy = "medium", -- v362/v363 new items
}
-- palette284 (v284 rev3 look): RevampFX REV3 colours + LabFX main colours; fire items = their neon fire orange
Feel.COLOR = {
	Sword = Color3.fromRGB(255, 179, 26), SlamHammer = Color3.fromRGB(214, 122, 58), Longbow = Color3.fromRGB(70, 190, 110),
	FreezeRay = Color3.fromRGB(159, 227, 255), Hookshot = Color3.fromRGB(230, 161, 36), SwapBlaster = Color3.fromRGB(20, 194, 180),
	BlackHoleBomb = Color3.fromRGB(43, 240, 255), BananaPeel = Color3.fromRGB(255, 210, 30), LaunchPad = Color3.fromRGB(255, 194, 26),
	Shield = Color3.fromRGB(255, 179, 26), GustFan = Color3.fromRGB(60, 200, 150), TurboSoda = Color3.fromRGB(140, 242, 26),
	ThunderBat = Color3.fromRGB(255, 220, 60), FrostAxe = Color3.fromRGB(140, 215, 255), ShadowKnife = Color3.fromRGB(160, 64, 255),
	MagmaWrench = Color3.fromRGB(255, 110, 30), WindSword = Color3.fromRGB(58, 168, 255), CycloneMachete = Color3.fromRGB(255, 90, 170),
	BubbleWand = Color3.fromRGB(255, 122, 217), CometGauntlet = Color3.fromRGB(255, 179, 26), SpringGlove = Color3.fromRGB(255, 70, 70),
	Fireball = Color3.fromRGB(255, 140, 40), PhoenixFeather = Color3.fromRGB(255, 150, 50),
	FireworkRocket = Color3.fromRGB(255, 196, 70), RubberBall = Color3.fromRGB(255, 90, 160), -- v362
	JellyWall = Color3.fromRGB(110, 255, 170), MirrorDecoy = Color3.fromRGB(170, 230, 255), -- v363
}
local WHITE = Color3.new(1, 1, 1)

function Feel.class(itemId) return Feel.HIT[itemId or ""] or "medium" end
-- the plan for one hit (pure: the tests read it). s = settings table { ReducedMotion, CameraShake, LowDetailMode, DisableVisualEffects }
function Feel.plan(itemId, big, s)
	s = s or {}
	local c = Feel.CLASS[Feel.class(itemId)]
	local motionOff = s.ReducedMotion == true or s.CameraShake == false
	local vfxOff = s.DisableVisualEffects == true
	local low = s.LowDetailMode == true
	local freeze = math.clamp(c.freeze + (big and 10 or 0), 40, 80)
	return {
		class = Feel.class(itemId),
		freeze = motionOff and 0 or freeze / 1000,
		kick = motionOff and 0 or c.kick * (big and 1.25 or 1),
		flash = vfxOff and 0 or c.flash + (big and 0.03 or 0),
		sparks = (vfxOff or low) and 0 or c.sparks + (big and 4 or 0),
		shake = motionOff and 0 or c.shake * (big and 1.2 or 1),
		color = Feel.COLOR[itemId or ""] or WHITE,
	}
end
local function lp() return Players.LocalPlayer end
function Feel.settings()
	local p = lp()
	if not p then return { ReducedMotion = true, DisableVisualEffects = true } end
	return { ReducedMotion = p:GetAttribute("ReducedMotion"), CameraShake = p:GetAttribute("CameraShake"),
		LowDetailMode = p:GetAttribute("LowDetailMode"), DisableVisualEffects = p:GetAttribute("DisableVisualEffects") }
end
function Feel.motionOff() local s = Feel.settings() return s.ReducedMotion == true or s.CameraShake == false end
function Feel.flashOff() local s = Feel.settings() return s.LowDetailMode == true or s.DisableVisualEffects == true end

-- camera kick (attacker) + tiny shake (victim): one render step, never stacks (a second hit only tops it up)
local kick = { amp = 0, t0 = 0, dur = 0, yaw = 0 }
local shk = { mag = 0, t0 = 0, dur = 0 }
Feel.kickState = kick
function Feel.kickNow()
	if kick.amp <= 0 then return 0 end
	local t = os.clock() - kick.t0
	if t >= kick.dur then return 0 end
	local k = 1 - t / kick.dur
	return kick.amp * k * k
end
local function shakeNow()
	local t = os.clock() - shk.t0
	if shk.mag <= 0 or t >= shk.dur then return 0 end
	return shk.mag * (1 - t / shk.dur)
end
local stepping = false
-- v289 BUG FIX (camera creep): Roblox's camera scripts read the camera's own CFrame back every frame to know where you are
-- looking, so a kick written on top of it after they run used to STAY: every landed hit tipped your view up a few degrees
-- for good (heavy weapons ~4-5 degrees per hit). Now the kick is taken back off just before the camera scripts run each
-- frame (only if nothing else moved the camera since), so the view snaps back exactly where it was. Same kick, same feel.
local applied = nil -- { cam = camera, set = the CFrame we wrote, off = the offset inside it }
local function sameCF(a, b)
	return (a.Position - b.Position).Magnitude < 1e-3 and a.LookVector:Dot(b.LookVector) > 0.999999 and a.UpVector:Dot(b.UpVector) > 0.999999
end
local function undo()
	local ap = applied
	applied = nil
	if not ap then return end
	local cam = Workspace.CurrentCamera
	if cam and cam == ap.cam and sameCF(cam.CFrame, ap.set) then cam.CFrame = ap.set * ap.off:Inverse() end
end
Feel.undoKick = undo
local function step()
	local a, m = Feel.kickNow(), shakeNow()
	if a <= 0 and m <= 0 then return end
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local rx, ry = math.rad(a), math.rad(a * kick.yaw)
	if m > 0 then rx += math.rad((math.random() - 0.5) * m) ry += math.rad((math.random() - 0.5) * m) end
	local off = CFrame.Angles(rx, ry, 0)
	local set = cam.CFrame * off
	cam.CFrame = set
	applied = { cam = cam, set = set, off = off }
end
local function bindStep()
	if stepping or not RunService:IsClient() then return end
	stepping = true
	local ok = pcall(function()
		RunService:BindToRenderStep("SOPHitFeelUndo", Enum.RenderPriority.Camera.Value - 1, undo) -- v289
		RunService:BindToRenderStep("SOPHitFeel", Enum.RenderPriority.Camera.Value + 3, step)
	end)
	if not ok then RunService.Heartbeat:Connect(step) end
end
function Feel.kick(amp, w)
	if amp <= 0 then return false end
	if amp > Feel.kickNow() then
		kick.amp, kick.t0, kick.dur = amp, os.clock(), 0.08 + 0.08 * (w or 0.5)
		kick.yaw = (math.random() - 0.5) * 0.4
	end
	bindStep()
	return true
end
function Feel.victimShake(mag)
	if mag <= 0 then return false end
	if mag > shakeNow() then shk.mag, shk.t0, shk.dur = mag, os.clock(), 0.14 end
	bindStep()
	return true
end

-- hit-stop: hold the attacker's own action animations still for `dur` seconds, then let them go
function Feel.hitstop(char, dur)
	if not char or dur <= 0 then return 0 end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not animator then return 0 end
	local held = {}
	for _, tr in ipairs(animator:GetPlayingAnimationTracks()) do
		local v = tr.Priority.Value
		if v >= Enum.AnimationPriority.Action.Value and v <= Enum.AnimationPriority.Action4.Value and tr.Speed ~= 0 then
			table.insert(held, { tr, tr.Speed })
			tr:AdjustSpeed(0)
		end
	end
	task.delay(dur, function()
		for _, e in ipairs(held) do pcall(function() e[1]:AdjustSpeed(e[2]) end) end
	end)
	return #held
end

-- the white blink: ONE pooled Highlight per target (named SOPHitFlash), reused on the next hit, destroyed right after.
-- Roblox draws at most 31 Highlights, so the pool is also capped (MAXFLASH live at once).
-- v289: 6, was 12. Every player's outline (CharacterHighlight) already takes up to 12 of Roblox's 31, the item status
-- effects (freeze, paint, ...) take more, so 12 blinks from one big AOE pushed past 31 and Roblox silently stopped drawing
-- some outlines/blinks. 6 blinks at once is still every target of a normal hit.
local MAXFLASH = 6
local live = {}
local function liveCount() local n = 0 for m, h in pairs(live) do if h.Parent then n += 1 else live[m] = nil end end return n end
function Feel.flash(model, color, dur, hold)
	if not model or not model.Parent or (dur or 0) <= 0 then return nil end
	local h = live[model]
	if not (h and h.Parent == model) then
		if liveCount() >= MAXFLASH then return nil end
		h = Instance.new("Highlight")
		h.Name = "SOPHitFlash"
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = model
		live[model] = h
	end
	local token = (h:GetAttribute("T") or 0) + 1
	h:SetAttribute("T", token)
	h.FillColor = color or WHITE
	h.OutlineColor = color or WHITE
	h.FillTransparency = 0
	h.OutlineTransparency = 0.2
	task.delay(hold or 0, function()
		if h.Parent and h:GetAttribute("T") == token then
			TweenService:Create(h, TweenInfo.new(dur), { FillTransparency = 1, OutlineTransparency = 1 }):Play()
		end
	end)
	task.delay((hold or 0) + dur + 0.05, function()
		if h.Parent and h:GetAttribute("T") == token then h:Destroy() live[model] = nil end
	end)
	return h
end

-- impact sparks at the contact point; frozen (TimeScale 0) for the hit-stop, then they fly
local function sparkFolder()
	local f = Workspace:FindFirstChild("SOPHitFX")
	if not f then f = Instance.new("Folder") f.Name = "SOPHitFX" f.Parent = Workspace end
	return f
end
function Feel.sparks(pos, color, n, freeze, dir)
	if not pos or n <= 0 then return nil end
	local p = Instance.new("Part")
	p.Name = "SOPSpark"
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.CFrame = (dir and dir.Magnitude > 0.1) and CFrame.lookAt(pos, pos + dir) or CFrame.new(pos)
	p.Parent = sparkFolder()
	local function em(col, count, speed, size, life, spread, tex)
		local e = Instance.new("ParticleEmitter")
		e.Texture = tex
		e.Rate = 0
		e.EmissionDirection = Enum.NormalId.Front
		e.Lifetime = NumberRange.new(life * 0.6, life)
		e.Speed = NumberRange.new(speed * 0.5, speed)
		e.SpreadAngle = Vector2.new(spread, spread)
		e.Drag = 7
		e.LightEmission = 1
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
		e.Color = ColorSequence.new(col)
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
		e.TimeScale = (freeze or 0) > 0 and 0 or 1
		e.Parent = p
		e:Emit(count)
		return e
	end
	local a = em(color or WHITE, n, 34, 0.45, 0.3, dir and 55 or 180, "rbxasset://textures/particles/sparkles_main.dds")
	local b = em(WHITE, math.ceil(n / 2), 22, 0.3, 0.22, dir and 70 or 180, "rbxasset://textures/particles/sparkles_main.dds")
	if (freeze or 0) > 0 then task.delay(freeze, function() a.TimeScale = 1 b.TimeScale = 1 end) end
	Debris:AddItem(p, 1.2)
	return p
end

Feel.lastHit = nil -- (what the tests read)
-- the whole hit: model = who got hit, pos = contact point, attackerId = the hitter's UserId (nil = unknown).
-- Flash + sparks show for everyone who sees the hit; kick + hit-stop only for the attacker; the small shake only for the victim.
-- opt.noFlash = the caller already flashed; opt.noSound = the caller plays its own impact sound.
function Feel.hit(itemId, model, pos, attackerId, power, big, opt)
	opt = opt or {}
	big = big or (power or 0) >= 55
	local plan = Feel.plan(itemId, big, Feel.settings())
	local me = lp()
	local myChar = me and me.Character
	local mine = me ~= nil and attackerId == me.UserId and model ~= myChar
	local info = { id = itemId, plan = plan, mine = mine, froze = 0, kicked = false, flashed = false, sparked = false, shook = false }
	Feel.lastHit = info
	local freeze = mine and plan.freeze or 0
	if mine then
		if freeze > 0 then info.froze = Feel.hitstop(myChar, freeze) end
		info.kicked = Feel.kick(plan.kick, Feel.CLASS[plan.class].kick / 1.2)
	end
	if not opt.noVictim and model and myChar and model == myChar then info.shook = Feel.victimShake(plan.shake) end
	if not opt.noFlash and plan.flash > 0 and model then info.flashed = Feel.flash(model, WHITE, plan.flash, freeze) ~= nil end
	if plan.sparks > 0 and pos then
		local dir = nil
		if mine and myChar then
			local r = myChar:FindFirstChild("HumanoidRootPart")
			if r then dir = Vector3.new(pos.X - r.Position.X, 0, pos.Z - r.Position.Z) end
		end
		info.sparked = Feel.sparks(pos, plan.color, plan.sparks, freeze, dir) ~= nil
	end
	-- the impact sound lands on the hit-stop frame (now), not after it
	if not opt.noSound then info.sound = Feel.play(itemId, "hit", pos) end
	return info
end
-- an attacker-only confirm (a blast that hit people, no single target): kick + freeze
function Feel.confirm(itemId, big)
	local plan = Feel.plan(itemId, big, Feel.settings())
	local me = lp()
	local info = { id = itemId, plan = plan, kicked = Feel.kick(plan.kick, 0.8), froze = 0 }
	if me and me.Character and plan.freeze > 0 then info.froze = Feel.hitstop(me.Character, plan.freeze) end
	Feel.lastConfirm = info
	return info
end

-- ===================== item sounds =====================
-- the sound pool: name -> id (every id already used in this game; all verified loadable live, v287/sndcheck287.json)
local ID = {
	SwordSwing = "rbxassetid://9120742729", SwordHit = "rbxassetid://9119746598", BowFire = "rbxassetid://9114000974",
	ArrowHit = "rbxassetid://9113162463", ArrowWhoosh = "rbxassetid://9113166206", HeavyWhoosh = "rbxassetid://9126229255",
	Pan = "rbxassetid://9125782644", Drum = "rbxassetid://9125514370", LabFire = "rbxassetid://9117985933",
	Boom = "rbxassetid://9117982785", Chain = "rbxassetid://9113763590", Reel = "rbxassetid://9114452629",
	Flap = "rbxassetid://9120776015", Boing = "rbxassetid://2772396665", Wind = "rbxassetid://9114374049",
	Swap = "rbxassetid://9116421550", Warp = "rbxassetid://9125648137", CanOpen = "rbxassetid://6315580910",
	Sling = "rbxassetid://9119215650", Splat = "rbxassetid://9117283181", Squeak = "rbxassetid://9125994570",
	Whoosh = "rbxassetid://9126229490", LabFreeze = "rbxassetid://9125611419", LabIceCrack = "rbxassetid://9114858583",
	ShieldUp = "rbxassetid://9116418035", ShieldBlock = "rbxassetid://9119072674", BatHit = "rbxassetid://9125380872",
	LabZap = "rbxassetid://9114277757", SnowHit = "rbxassetid://9119312304", LabStab = "rbxassetid://9116197517",
	LabClang = "rbxassetid://9125672562", LabWind = "rbxassetid://9120769331", Bubbles = "rbxassetid://9112872239",
	BubblePop = "rbxassetid://9113263647", Rocket = "rbxassetid://12222065", Punch = "rbxassetid://9117969687",
	BodyImpact = "rbxassetid://9113524237", GravHum = "rbxassetid://9125550012",
}
Feel.ID = ID
local function L(n, v, lo, hi) return { n = n, id = ID[n], vol = v, lo = lo, hi = hi } end
Feel.SETS = {
	Sword = { swing = { L("SwordSwing", 0.5, 1.02, 1.12) }, hit = { L("SwordHit", 0.6, 1.0, 1.1) } },
	SlamHammer = { swing = { L("HeavyWhoosh", 0.5, 0.72, 0.8) }, hit = { L("Pan", 0.6, 0.7, 0.78), L("Drum", 0.4, 0.75, 0.85), L("BodyImpact", 0.3, 0.85, 0.95) } },
	Longbow = { swing = { L("BowFire", 0.55, 0.96, 1.06) }, hit = { L("ArrowHit", 0.6, 0.95, 1.08) } },
	Fireball = { swing = { L("LabFire", 0.45, 1.1, 1.22) }, hit = { L("LabFire", 0.5, 0.9, 1.0), L("Boom", 0.3, 1.35, 1.5) } },
	Hookshot = { swing = { L("Chain", 0.45, 0.95, 1.08) }, hit = { L("Reel", 0.6, 0.95, 1.06) } },
	PhoenixFeather = { swing = { L("Flap", 0.45, 0.92, 1.1) } },
	LaunchPad = { swing = { L("Drum", 0.35, 1.25, 1.4) }, hit = { L("Boing", 0.38, 0.95, 1.1) } },
	GustFan = { swing = { L("Wind", 0.5, 0.95, 1.08) }, hit = { L("Whoosh", 0.35, 0.9, 1.0) } },
	SwapBlaster = { swing = { L("Swap", 0.55, 0.95, 1.08) }, hit = { L("Warp", 0.4, 1.15, 1.3) } },
	TurboSoda = { swing = { L("CanOpen", 0.55, 0.95, 1.08) } },
	BlackHoleBomb = { swing = { L("Sling", 0.5, 0.85, 0.95) }, hit = { L("Warp", 0.45, 0.7, 0.8), L("GravHum", 0.3, 0.9, 1.0) } },
	BananaPeel = { swing = { L("Splat", 0.35, 1.4, 1.6) }, hit = { L("Squeak", 0.5, 0.95, 1.12), L("Whoosh", 0.3, 1.1, 1.25) } },
	FreezeRay = { swing = { L("LabFreeze", 0.45, 1.15, 1.28) }, hit = { L("LabIceCrack", 0.5, 1.0, 1.12) } },
	Shield = { swing = { L("ShieldUp", 0.4, 0.95, 1.06) }, hit = { L("ShieldBlock", 0.5, 0.92, 1.06) } },
	ThunderBat = { swing = { L("HeavyWhoosh", 0.5, 0.82, 0.9) }, hit = { L("BatHit", 0.6, 0.92, 1.02), L("LabZap", 0.45, 0.95, 1.1) } },
	FrostAxe = { swing = { L("ArrowWhoosh", 0.4, 0.75, 0.85) }, hit = { L("SwordHit", 0.55, 0.78, 0.88), L("SnowHit", 0.45, 1.0, 1.12) } },
	ShadowKnife = { swing = { L("SwordSwing", 0.4, 1.3, 1.45) }, hit = { L("LabStab", 0.7, 0.95, 1.08) } },
	MagmaWrench = { swing = { L("HeavyWhoosh", 0.5, 0.7, 0.78) }, hit = { L("LabClang", 0.55, 0.82, 0.92), L("LabFire", 0.35, 1.0, 1.1) } },
	WindSword = { swing = { L("SwordSwing", 0.5, 1.05, 1.15), L("LabWind", 0.25, 1.2, 1.35) }, hit = { L("SwordHit", 0.6, 1.08, 1.18) } },
	CycloneMachete = { swing = { L("LabWind", 0.55, 0.86, 0.96) }, hit = { L("SwordHit", 0.55, 0.88, 0.98), L("LabWind", 0.25, 1.2, 1.3) } },
	BubbleWand = { swing = { L("Bubbles", 0.4, 1.1, 1.22) }, hit = { L("BubblePop", 0.45, 0.9, 1.05) } },
	CometGauntlet = { swing = { L("Rocket", 0.35, 1.05, 1.15) }, hit = { L("Punch", 0.6, 0.8, 0.9), L("Boom", 0.35, 1.25, 1.4) } },
	SpringGlove = { swing = { L("Boing", 0.35, 1.12, 1.25) }, hit = { L("Punch", 0.6, 1.05, 1.15), L("Boing", 0.25, 1.35, 1.5) } },
	FireworkRocket = { swing = { L("Rocket", 0.45, 1.15, 1.3) }, hit = { L("Boom", 0.45, 1.1, 1.25), L("BodyImpact", 0.3, 0.95, 1.05) } }, -- v362
	RubberBall = { swing = { L("Whoosh", 0.35, 1.2, 1.35) }, hit = { L("Boing", 0.45, 1.05, 1.2), L("Squeak", 0.35, 1.0, 1.15) } }, -- v362
	JellyWall = { swing = { L("Sling", 0.4, 1.1, 1.2) }, hit = { L("Boing", 0.45, 0.8, 0.9), L("Splat", 0.35, 0.9, 1.0) } }, -- v363
	MirrorDecoy = { swing = { L("Whoosh", 0.35, 1.3, 1.45) }, hit = { L("BubblePop", 0.5, 0.85, 0.95), L("Boom", 0.3, 1.3, 1.45) } }, -- v363
}
function Feel.has(itemId, role)
	local s = itemId and Feel.SETS[itemId]
	return s ~= nil and s[role] ~= nil and #s[role] > 0
end
function Feel.weight(itemId)
	local c = Feel.class(itemId)
	return (c == "light" and 0.3) or (c == "medium" and 0.55) or (c == "heavy" and 0.8) or 1
end
-- a pitch inside the layer's range that is never (almost) the same as the last one this layer played
local lastPitch = {}
function Feel.pitch(layer, key)
	local p = layer.lo + math.random() * (layer.hi - layer.lo)
	local prev = key and lastPitch[key]
	if prev and math.abs(p - prev) < (layer.hi - layer.lo) * 0.15 then
		p = layer.lo + ((p - layer.lo) + (layer.hi - layer.lo) * 0.5) % (layer.hi - layer.lo)
	end
	if key then lastPitch[key] = p end
	return p
end
local SOPA = nil
local function sfxGroup()
	if SOPA == nil then
		SOPA = false
		pcall(function() local m = RS:FindFirstChild("SOPAudio") if m then SOPA = require(m) end end)
	end
	return SOPA and SOPA.group and SOPA.group("SFX") or nil
end
-- play an item's sound set. at = Vector3 / Instance / nil (2D). Returns the first Sound, or nil when the item has no
-- such set (the caller then plays its old sound).
-- v289 BUG FIX (AOE blast): a weapon that hits several targets at once fires one hit per target, and each played the whole
-- layered impact set (Slam Hammer = 3 sounds), so a 6-target slam was 18 impact sounds in one frame. Now one impact set per
-- weapon per 0.06 s; the extra targets reuse it (and the old fallback sound stays quiet too).
local lastHitSet = {}
Feel.HIT_GAP = 0.06
function Feel.play(itemId, role, at, volMul)
	local s = itemId and Feel.SETS[itemId]
	local set = s and s[role]
	if not set or #set == 0 then return nil end
	if role == "hit" then
		local prev = lastHitSet[itemId]
		if prev and os.clock() - prev.t < Feel.HIT_GAP and prev.s and prev.s.Parent then return prev.s end
	end
	local holder = nil
	if typeof(at) == "Vector3" then
		holder = Instance.new("Attachment")
		holder.WorldPosition = at
		holder.Parent = Workspace.Terrain
		Debris:AddItem(holder, 4)
	end
	local grp = sfxGroup()
	local first = nil
	for i, layer in ipairs(set) do
		local snd = Instance.new("Sound")
		snd.Name = "SOPFeel_" .. itemId .. "_" .. role
		snd.SoundId = layer.id
		snd.Volume = layer.vol * (volMul or 1)
		snd.PlaybackSpeed = Feel.pitch(layer, itemId .. role .. i)
		snd.RollOffMinDistance = 12
		snd.RollOffMaxDistance = 160
		if grp then snd.SoundGroup = grp end -- set BEFORE parenting (Settings' Effects group then leaves it alone)
		if holder then snd.Parent = holder
		elseif typeof(at) == "Instance" then snd.Parent = at
		else snd.Parent = Workspace.CurrentCamera end
		pcall(function() snd:Play() end)
		Debris:AddItem(snd, 4)
		first = first or snd
	end
	if role == "hit" and first then lastHitSet[itemId] = { t = os.clock(), s = first } end
	return first
end

return Feel
