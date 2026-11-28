# v1388 source pack 04

Dated Nov 28, 2026 reference, exported Nov 28. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0058-part-1

Path: `ReplicatedStorage/ItemSystem/ItemFeel.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `74fc1a3d9aefd3407da7677ef53dc7112d7723ddbc3d384c13c12f3fb0fc8add`.

````lua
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
	if Feel.motionOff() then kick.amp = 0 shk.mag = 0 undo() return end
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
	if Feel.motionOff() then return false end
	if amp <= 0 then return false end
	if amp > Feel.kickNow() then
		kick.amp, kick.t0, kick.dur = amp, os.clock(), 0.08 + 0.08 * (w or 0.5)
		kick.yaw = (math.random() - 0.5) * 0.4
	end
	bindStep()
	return true
end
function Feel.victimShake(mag)
	if Feel.motionOff() then return false end
	if mag <= 0 then return false end
	if mag > shakeNow() then shk.mag, shk.t0, shk.dur = mag, os.clock(), 0.14 end
	bindStep()
	return true
end

-- hit-stop: hold the attacker's own action animations still for `dur` seconds, then let them go
local knockHolds=setmetatable({},{__mode="k"})
function Feel.hitstop(char, dur)
 local flag=RS:FindFirstChild("KnockFeelNov12")
 if flag and flag.Value and char and dur>0 then
  local hum=char:FindFirstChildOfClass("Humanoid")
  local animator=hum and hum:FindFirstChildOfClass("Animator")
  if not animator then return 0 end
  local count=0
  for _,tr in ipairs(animator:GetPlayingAnimationTracks()) do
   if tr.Priority.Value>=Enum.AnimationPriority.Action.Value and tr.Priority.Value<=Enum.AnimationPriority.Action4.Value then
    local state=knockHolds[tr]
    if state then
     state.untilT=math.max(state.untilT,os.clock()+dur)
     -- Playing a cached track again sets its new speed even when it was held.
     -- Re-freeze that replay, then restore the speed requested for this play.
     if tr.Speed~=0 then state.speed=tr.Speed;tr:AdjustSpeed(0) end
    elseif tr.Speed~=0 then
     state={speed=tr.Speed,untilT=os.clock()+dur};knockHolds[tr]=state;tr:AdjustSpeed(0)
     local function restore()
      if knockHolds[tr]~=state then return end
      if os.clock()<state.untilT then task.delay(state.untilT-os.clock(),restore);return end
      knockHolds[tr]=nil
      pcall(function() if tr.IsPlaying and tr.Speed==0 then tr:AdjustSpeed(state.speed) end end)
     end
     task.delay(dur,restore)
    end
    count+=1
   end
  end
  return count
 end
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

-- Shared impact paint: one pooled Highlight per target. Confirmed own item hits reuse it,
-- with a short red contour taking priority over overlapping ordinary body flashes.
-- No extra Highlight, GUI, camera effect, sound or gameplay message is created.
local MAXFLASH = 6
local live = {}
local flashTweens = setmetatable({}, { __mode = "k" })
local confirmedUntil = setmetatable({}, { __mode = "k" })
local CONFIRM_LIFE = 0.16
local CONFIRM_RED = Color3.fromRGB(255, 77, 87)
local function dropFlash(model, h)
	local tw = flashTweens[h]
	if tw then tw:Cancel() flashTweens[h] = nil end
	if live[model] == h then live[model] = nil confirmedUntil[model] = nil end
	if h.Parent then h:Destroy() end
end
local function liveCount()
	local n = 0
	for m, h in pairs(live) do
		if h.Parent then n += 1 else live[m] = nil confirmedUntil[m] = nil flashTweens[h] = nil end
	end
	return n
end
local function paintFlash(model, color, dur, hold, style, confirmed)
	if not model or not model.Parent or (dur or 0) <= 0 then return nil end
	local h = live[model]
	-- A later public hit effect must not recolor or extend MY already-confirmed contour.
	if not confirmed and confirmedUntil[model] and os.clock() < confirmedUntil[model] and h and h.Parent == model then return h end
	if not (h and h.Parent == model) then
		if liveCount() >= MAXFLASH then return nil end
		h = Instance.new("Highlight")
		h.Name = "SOPHitFlash"
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Adornee = model
		h.Parent = model
		live[model] = h
	end
	local oldTween = flashTweens[h]
	if oldTween then oldTween:Cancel() flashTweens[h] = nil end
	local token = (h:GetAttribute("T") or 0) + 1
	h:SetAttribute("T", token)
	confirmedUntil[model] = confirmed and (os.clock() + dur) or nil
	style = style or {}
	h.FillColor = color or WHITE
	h.OutlineColor = style.outlineColor or color or WHITE
	h.FillTransparency = confirmed and 1 or (style.fillTransparency or 0)
	h.OutlineTransparency = confirmed and 0 or (style.outlineTransparency or 0.2)
	task.delay(hold or 0, function()
		if h.Parent and h:GetAttribute("T") == token then
			local tw = TweenService:Create(h, TweenInfo.new(dur), { FillTransparency = 1, OutlineTransparency = 1 })
			flashTweens[h] = tw
			tw:Play()
		end
	end)
	task.delay((hold or 0) + dur + 0.05, function()
		if live[model] == h and h:GetAttribute("T") == token then dropFlash(model, h) end
	end)
	return h
end
function Feel.flash(model, color, dur, hold, style)
	return paintFlash(model, color, dur, hold, style, false)
end
local function confirmationOff()
	local p = lp()
	return not p or p:GetAttribute("LowDetailMode") == true or p:GetAttribute("DisableVisualEffects") == true
		or p:GetAttribute("ScreenFlash") == false or p:GetAttribute("InRound") ~= true or p:GetAttribute("RoundFrozen") == true
end
function Feel.confirmedHit(model)
	if confirmationOff() then return nil end
	return paintFlash(model, CONFIRM_RED, CONFIRM_LIFE, 0, nil, true)
end
local function clearConfirmed()
	for model in pairs(confirmedUntil) do
		local h = live[model]
		if h then dropFlash(model, h) else confirmedUntil[model] = nil end
	end
end
local confirmPlayer = lp()
if confirmPlayer then
	for _, name in ipairs({ "LowDetailMode", "DisableVisualEffects", "ScreenFlash", "InRound", "RoundFrozen" }) do
		confirmPlayer:GetAttributeChangedSignal(name):Connect(function() if confirmationOff() then clearConfirmed() end end)
	end
	confirmPlayer.CharacterRemoving:Connect(clearConfirmed)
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
	if not opt.noFlash and plan.flash > 0 and model then info.flashed = Feel.flash(model, Color3.fromRGB(255,77,87), plan.flash, freeze) ~= nil end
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
````

## s0059-part-1

Path: `ReplicatedStorage/ItemSystem/ItemModels.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `bb89e19b5ad5c6a0f91eddc2f75b9a79abb15893754fbc39aefaff5f18ca82c8`.

````lua
-- ItemModels. Pure decisions for the uploaded AI models. No game services.
-- Roster20Tools loads a Model with InsertService and welds the MeshPart.
-- A missing id, or a load that returns nothing, keeps the procedural parts.
local M = {}

M.SLUG = {
	["Bonk Hammer"] = "bonk_hammer",
	["Boom Blaster"] = "boom_blaster",
	["Punch Glove Gun"] = "punch_glove_gun",
	["Thunder Staff"] = "thunder_staff",
	["Stomp Boots"] = "stomp_boots",
	["Rocket Dash"] = "rocket_dash",
	["Grapple Hook"] = "grapple_hook",
	["Bounce Pad"] = "bounce_pad",
	["Blink Crystal"] = "blink_crystal",
	["Banana Peel"] = "banana_peel",
	["Snap Trap"] = "snap_trap",
	["Spring Mine"] = "spring_mine",
	["Fake Item Box"] = "fake_item_box",
	["Giant Potion"] = "giant_potion",
	["Bubble Shield"] = "bubble_shield",
	["Speed Soda"] = "speed_soda",
	["Angel Wings"] = "angel_wings",
	["Ice Wall"] = "ice_wall",
	["Meteor Strike"] = "meteor_strike",
	["Tornado Fan"] = "tornado_fan",
}

-- No uploaded model for these four. Bubble Shield may get a model later;
-- its in-game bubble is still a VFX dome around a small emitter.
M.UNMADE = {
	speed_soda = true,
	angel_wings = true,
	ice_wall = true,
	meteor_strike = true,
}

-- POLISH v1162 (the owner: items held wrong, too big). The 15 AI-model items now carry an explicit Tool.Grip per rig.
-- The mesh is welded to the Handle with its centre on the Handle origin and its native orientation (GLB imports as -Z forward, +Y up).
-- grip15 / grip6 are Tool.Grip as CFrame components {x, y, z, r11 r12 r13 r21 r22 r23 r31 r32 r33}, solved against the RightGripAttachment
-- of the R15 RightHand and the R6 Right Arm with the exact hold pose in ItemAnims_Roster20 (equip), so the item sits in the fist.
-- target is the longest side in studs. worn15 / worn6 place worn items (Rocket Dash on the back, Stomp Boots on the feet).
-- pose is the hold animation style. Disabled slugs (see EnabledItems) keep their old rows.
M.GRIP = {
	stomp_boots = { attach = "feet", pose = "stomp", target = 1.963, size = { 1.196, 0.8982, 1.9627 }, hold = { 0, 0, 0 }, pos = { 0, 0, 0 }, rot = { 0, 0, 0 },
		-- One boot per foot. CFrame is the boot centre relative to LeftFoot / RightFoot (R15) or Left Leg / Right Leg (R6); the bottom 0.9 stud of each leg.
		worn15 = { 0, 0.2931, -0.3975, 1, 0, 0, 0, 1, 0, 0, 0, 1 },
		worn6 = { 0, -0.5509, -0.3975, 1, 0, 0, 0, 1, 0, 0, 0, 1 } },
	bonk_hammer = { attach = "hand", pose = "heavy", target = 2.7, hold = { 0, 0, 0 }, pos = { 0, 0, 0 }, rot = { 0, 0, 0 },
		grip15 = { 0, -0.4812, 0.7692, 1, 0, 0, 0, 0.9481, -0.3179, 0, 0.3179, 0.9481 },
		grip6 = { 0, -0.548, 0.7703, 1, 0, 0, 0, 0.9369, 0.3496, 0, -0.3496, 0.9369 } },
	boom_blaster = { attach = "hand", pose = "pistol", target = 2.0, hold = { 0, 0, 0 }, pos = { 0, 0, 0 }, rot = { 0, 0, 0 },
		grip15 = { 0.3989, -0.4239, 0, 0, -0.1341, -0.991, 0, 0.991, -0.1341, 1, 0, 0 },
		grip6 = { 0.4, -0.4385, 0, 0, -0.0124, -0.9999, 0, 0.9999, -0.0124, 1, 0, 0 } },
	punch_glove_gun = { attach = "hand", pose = "pistol", target = 2.1, hold = { 0, 0, 0 }, pos = { 0, 0, 0 }, rot = { 0, 0, 0 },
		grip15 = { 0, -0.4879, 0.5111, 1, 0, 0, 0, 0.991, -0.1341, 0, 0.1341, 0.991 },
		grip6 = { 0, -0.5025, 0.51, 1, 0, 0, 0, 0.9999, -0.0124, 0, 0.0124, 0.9999 } },
	thunder_staff = { attach = "hand", pose = "staff", target = 3.2, hold = { 0, 0, 0 }, pos = { 0, 0, 0 }, rot = { 0, 0, 0 },
		grip15 = { 0, -0.3257, -0.235, 1, 0, 0, 0, 0.4304, -0.9026, 0, 0.9026, 0.4304 },
		grip6 = { 0, -0.3537, -0.2703, 1, 0, 0, 0, 0.7825, -0.6226, 0, 0.6226, 0.7825 } },
	rocket_dash = { attach = "back", pose = "pistol", target = 1.4, hold = { 0, 0, 0 }, pos = { 0, 0, 0 }, rot = { 0, 0, 0 },
		-- Jetpack: tank axis stood upright, nozzles down, straps toward the back. CFrame is the mesh centre relative to UpperTorso (R15) or Torso (R6).
		worn15 = { -0.0286, 0.2538, 0.94, -0.9869, -0.1612, 0, -0.091, 0.5568, -0.8257, 0.1331, -0.8149, -0.5642 },
		worn6 = { -0.0286, 0.3038, 0.94, -0.9869, -0.1612, 0, -0.091, 0.5568, -0.8257, 0.1331, -0.8149, -0.5642 },
		-- nozzle tips in mesh-local studs at the target size (flames come out of these while dashing)
		nozzles = { L = { 0.2743, -0.496, 0.6688 }, R = { -0.2097, -0.5151, 0.4247 } } },
	grapple_hook = { attach = "hand", pose = "pistol", target = 1.9, hold = { 0, 0, 0 }, pos = { 0, 0, 0 }, rot = { 0, 0, 0 },
		grip15 = { 0, -0.4589, 0.5081, 1, 0, 0, 0, 0.991, -0.1341, 0, 0.1341, 0.991 },
		grip6 = { 0, -0.4735, 0.507, 1, 0, 0, 0, 0.9999, -0.0124, 0, 0.0124, 0.9999 } },
	bounce_pad = { attach = "hand", pose = "throw", target = 1.4, hold = { 0, 0, 0 }, pos = { 0, 0, 0 }, rot = { 0, 0, 0 },
		grip15 = { 0, -0.342, 0.3334, 1, 0, 0, 0, 0.866, -0.5, 0, 0.5, 0.866 },
		grip6 = { 0, -0.4076, 0.3212, 1, 0, 0, 0, 0.9877, 0.1564, 0, -0.1564, 0.9877 } },
	blink_crystal = { attach = "hand", pose = "palm", target = 0.95, hold = { 0, 0, 0 }, pos = { 0, 0, 0 }, rot = { 0, 0, 0 },
		grip15 = { 0, -0.349, -0.0866, 1, 0, 0, 0, 0.866, -0.5, 0, 0.5, 0.866 },
		grip6 = { 0, -0.4146, -0.0988, 1, 0, 0, 0, 0.9877, 0.1564, 0, -0.1564, 0.9877 } },
	banana_peel = { attach = "hand", pose = "throw", target = 1.1, hold = { 0, 0, 0 }, pos = { 0, 0, 0 }, rot = { 0, 0, 0 },
		grip15 = { 0, -0.225, 0.1334, 1, 0, 0, 0, 0.866, -0.5, 0, 0.5, 0.866 },
		grip6 = { 0, -0.2906, 0.1212, 1, 0, 0, 0, 0.9877, 0.1564, 0, -0.1564, 0.9877 } },
	snap_trap = { attach = "hand", pose = "throw", target = 1.4, hold = { 0, 0, 0 }, pos = { 0, 0, 0 }, rot = { 0, 0, 0 },
		grip15 = { 0, 0.05, 0.5014, 1, 0, 0, 0, 0.866, -0.5, 0, 0.5, 0.866 },
		grip6 = { 0, -0.0156, 0.4892, 1, 0, 0, 0, 0.9877, 0.1564, 0, -0.1564, 0.9877 } },
	spring_mine = { attach = "hand", pose = "throw", target = 1.3, hold = { 0, 0, 0 }, pos = { 0, 0, 0 }, rot = { 0, 0, 0 },
		grip15 = { 0, -0.314, 0.2774, 1, 0, 0, 0, 0.866, -0.5, 0, 0.5, 0.866 },
		grip6 = { 0, -0.3796, 0.2652, 1, 0, 0, 0, 0.9877, 0.1564, 0, -0.1564, 0.9877 } },
	fake_item_box = { attach = "hand", pose = "throw", target = 1.4, hold = { 0, 0, 0 }, pos = { 0, 0, 0 }, rot = { 0, 0, 0 },
		grip15 = { 0, -0.37, 0.3334, 1, 0, 0, 0, 0.866, -0.5, 0, 0.5, 0.866 },
		grip6 = { 0, -0.4356, 0.3212, 1, 0, 0, 0, 0.9877, 0.1564, 0, -0.1564, 0.9877 } },
	giant_potion = { attach = "hand", pose = "drink", target = 1.0, hold = { 0, 0, 0 }, pos = { 0, 0, 0 }, rot = { 0, 0, 0 },
		grip15 = { 0, -0.05, 0.1934, 1, 0, 0, 0, 0.866, -0.5, 0, 0.5, 0.866 },
		grip6 = { 0, -0.1156, 0.1812, 1, 0, 0, 0, 0.9877, 0.1564, 0, -0.1564, 0.9877 } },
	tornado_fan = { attach = "hand", pose = "fan", target = 1.7, hold = { 0, 0, 0 }, pos = { 0, 0, 0 }, rot = { 0, 0, 0 },
		grip15 = { 0.323, -0.5543, 0.2486, 1, 0, 0, 0, 0.9135, -0.4067, 0, 0.4067, 0.9135 },
		grip6 = { 0.323, -0.5985, 0.2401, 1, 0, 0, 0, 0.9994, 0.0349, 0, -0.0349, 0.9994 } },
	bubble_shield = { attach = "hand", pose = "self", hold = { 0, 0.15, 0.2 }, pos = { 0.1, -0.12, -0.22 }, rot = { -64, 96, -8 } },
	speed_soda = { attach = "hand", pose = "drink", hold = { 0, 0.38, 0 }, pos = { -0.02, -0.05, -0.04 }, rot = { -8, 40, -6 } },
	angel_wings = { attach = "back", pose = "self", hold = { 0, 0.35, 0.55 }, pos = { 0, 0.2, 0.7 }, rot = { 0, 180, 0 } },
	ice_wall = { attach = "hand", pose = "throw", hold = { 0, 0.3, 0.04 }, pos = { 0.12, -0.2, -0.34 }, rot = { -36, 12, 20 } },
	meteor_strike = { attach = "hand", pose = "staff", hold = { 0, 0.4, 0.1 }, pos = { 0, -0.16, -0.2 }, rot = { -74, -24, 12 } },
}

function M.normalizeSlug(slug)
	if type(slug) ~= "string" then
		return ""
	end
	return string.lower((string.gsub(slug, "-", "_")))
end

function M.slugFor(toolName)
	return M.SLUG[toolName]
end

function M.idOf(ids, slug)
	if type(ids) ~= "table" then
		return 0
	end
	local n = ids[M.normalizeSlug(slug)]
	if type(n) ~= "number" or n ~= math.floor(n) or n <= 0 then
		return 0
	end
	return n
end

function M.shouldLoad(id)
	return type(id) == "number" and id > 0
end

-- "model" only when LoadAsset actually produced a MeshPart.
-- A failed load ignores any leftover MeshId and uses the procedural parts.
function M.visualPlan(modelId, loadedOk, meshId)
	if M.shouldLoad(modelId) then
		if loadedOk then
			return "model"
		end
		return "procedural"
	end
	if type(meshId) == "string" and meshId ~= "" then
		return "mesh"
	end
	return "procedural"
end

-- Longest axis of the gameplay box. The grip sits at one end of that axis.
function M.boundsHold(meshSize)
	local x, y, z = M.scaleOf(meshSize)
	local best, len, hold = "y", y, { 0, y * 0.5, 0 }
	if x > len then
		best, len, hold = "x", x, { x * 0.5, 0, 0 }
	end
	if z > len then
		best, len, hold = "z", z, { 0, 0, -z * 0.5 }
	end
	return hold, best
end

function M.gripFor(slug, meshSize)
	local g = M.GRIP[M.normalizeSlug(slug)]
	if g then
		return g
	end
	local hold, axis = M.boundsHold(meshSize)
	return {
		attach = "hand",
		pose = "melee",
		hold = hold,
		pos = { 0, -0.1, -0.2 },
		rot = { -90, 0, 0 },
		axis = axis,
	}
end

-- Uniform scale so the longest axis of a loaded mesh equals targetLength. Zero axes stay at least 0.05.
function M.fitSize(native, targetLength)
	local x = 1
	local y = 1
	local z = 1
	if typeof(native) == "Vector3" then
		-- v1162: a MeshPart.Size is a Vector3. The old check only accepted a table, so every loaded model was fitted as a 1x1x1 cube
		-- and stretched into a box of side targetLength (the AI models were distorted and far too big).
		x, y, z = native.X, native.Y, native.Z
	elseif type(native) == "table" then
		x = native.X or native[1] or 1
		y = native.Y or native[2] or 1
		z = native.Z or native[3] or 1
	end
	local longest = math.max(x, y, z, 0.05)
	local want = (type(targetLength) == "number" and targetLength > 0) and targetLength or 4
	local s = want / longest
	return math.max(x * s, 0.05), math.max(y * s, 0.05), math.max(z * s, 0.05), s
end

function M.scaleOf(meshSize)
	if type(meshSize) ~= "table" then
		return 2, 2, 2
	end
	local x = (type(meshSize[1]) == "number" and meshSize[1] > 0) and meshSize[1] or 2
	local y = (type(meshSize[2]) == "number" and meshSize[2] > 0) and meshSize[2] or 2
	local z = (type(meshSize[3]) == "number" and meshSize[3] > 0) and meshSize[3] or 2
	return x, y, z
end

return M
````

## s0060-part-1

Path: `ReplicatedStorage/ItemSystem/ItemPhase1.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `5fb97916fc110157fa2c046fa419c46c2b6e1bbb4ed4ed3e89edab2f06ccad7c`.

````lua
-- ItemPhase1 (ModuleScript, ReplicatedStorage.ItemSystem)
-- Phase 1 roster, economy, nerf tuning, and the pure helpers behind the Nov 15 bugfixes.
-- No game services and no Instances: Lune tests require this file directly.
-- Switches (created by ItemPhase1Boot, default on, flip off to restore the previous behaviour):
--   ReplicatedStorage.ItemRoster24   BoolValue  shelve every Tool that is not one of the 20
--   ReplicatedStorage.ItemEconomy    BoolValue  cap 4, pause while full, no force-equip, role bag
--   ReplicatedStorage.ItemPhase1Tune BoolValue  halfway Shockwave / Whale / Boomerang numbers + Leaf Blower re-tier
-- Centre loot is not changed here. With the roster switch on, ServerStorage.Items is the 20.
-- Timed draws can roll an EVENT from the FLEX slot (rare). The centre orb still rolls uniformly.
local function loadSibling(name)
	if typeof(script) == "Instance" then
		return require(script.Parent:WaitForChild(name))
	end
	return require("./" .. name)
end

local R20 = loadSibling("ItemRoster20")
local M = {}
M.Roster20 = R20

M.CAP_ON = 4
M.CAP_OFF = 6
M.INTERVAL = 5
M.TIER_WEIGHT = { Common = 14, Rare = 7, Epic = 3.5, Legendary = 0 }

-- Halfway between the redesign plan's cited def and its target. Edit these.
-- ExtraDefs_Phase1 copies them onto the defs. Shockwave and Whale hits do not always use that def:
-- KnockFixNov10c (when on) substitutes OrbPower / WhalePower, default 56. blendToPlan halves
-- whatever number the hit would have used, so the tune cannot raise a knockfix that is already lower.
local function halfway(old, planned)
	return (old + planned) / 2
end

M.NERF_NOTES = {
	["Shockwave Orb"] = {
		power = { old = 98, planned = 48, shipped = halfway(98, 48) },
		radius = { old = 20, planned = 14, shipped = halfway(20, 14) },
	},
	["Whale Call"] = {
		power = { old = 85, planned = 56, shipped = halfway(85, 56) },
		warn = { old = 1.1, planned = 1.5, shipped = halfway(1.1, 1.5) },
	},
	["Boomerang"] = {
		outPower = { old = 46, planned = 30, shipped = halfway(46, 30) },
		backPower = { old = 46, planned = 20, shipped = halfway(46, 20) },
	},
}

M.TUNING = {
	["Shockwave Orb"] = {
		power = M.NERF_NOTES["Shockwave Orb"].power.shipped,
		radius = M.NERF_NOTES["Shockwave Orb"].radius.shipped,
	},
	["Whale Call"] = {
		power = M.NERF_NOTES["Whale Call"].power.shipped,
		warn = M.NERF_NOTES["Whale Call"].warn.shipped,
	},
	["Boomerang"] = {
		outPower = M.NERF_NOTES["Boomerang"].outPower.shipped,
		backPower = M.NERF_NOTES["Boomerang"].backPower.shipped,
	},
}

-- BotAI reads def.cooldown; the server spends def.lab.cooldown. They disagreed (1.3 vs 2.0) and bots were refused.
-- Always applied, including when ItemPhase1Tune is off. The item stays shelved; the def is corrected so a restore is honest.
M.PARITY = {
	["Geyser Whistle"] = { cooldown = 2.0 },
}

-- Live roster is the 20. anims/sounds are never written by overlay.
-- Leaf Blower's rarity still moves Epic -> Rare when the tune switch is on, even though it is shelved,
-- so flipping the roster off does not bring the old Epic label back.
M.ROSTER = R20.cards()
M.SHELVED = R20.SHELVED
M.RETIER = { ["Leaf Blower"] = "Rare" }

M.BAG = { "KNOCK", "KNOCK", "MOVE", "CONTROL", "GUARD", "FLEX" }

function M.inRoster(name)
	return M.ROSTER[name] ~= nil
end

function M.rosterNames()
	local names = {}
	for name in pairs(M.ROSTER) do
		names[#names + 1] = name
	end
	table.sort(names)
	return names
end

function M.roleCounts()
	local counts = { MOVE = 0, KNOCK = 0, CONTROL = 0, GUARD = 0, EVENT = 0 }
	for _, card in pairs(M.ROSTER) do
		counts[card.role] = (counts[card.role] or 0) + 1
	end
	return counts
end

function M.cap(economyOn)
	return economyOn and M.CAP_ON or M.CAP_OFF
end

function M.heldCount(tools)
	local n = 0
	for _, t in ipairs(tools or {}) do
		if type(t) == "table" then
			if not t.starter then n += 1 end
		elseif t ~= nil then
			n += 1
		end
	end
	return n
end

function M.isFull(tools, economyOn)
	return M.heldCount(tools) >= M.cap(economyOn)
end

-- Starter sword never enters the random pool. Roster switch keeps only the 24 names.
function M.allowedInPool(name, rosterOn, starter)
	if starter then return false end
	if not rosterOn then return true end
	return M.inRoster(name)
end

-- tools: { name, starter, shelved, phase1 }. phase1 marks a Tool this switch parked.
-- roster20 tools are the new 20. They live in Items while the switch is on, and park on the shelf when it is off.
-- phase1 shelves (the old pool) come back only when the switch is off, and never if they are a roster20 tool.
function M.planShelfMoves(tools, rosterOn)
	local moves = {}
	for _, t in ipairs(tools or {}) do
		if rosterOn then
			if t.roster20 and t.shelved and M.inRoster(t.name) then
				moves[#moves + 1] = { name = t.name, to = "items" }
			elseif not t.starter and not t.shelved and not M.inRoster(t.name) then
				moves[#moves + 1] = { name = t.name, to = "shelf" }
			end
		else
			if t.shelved and t.phase1 and not t.roster20 then
				moves[#moves + 1] = { name = t.name, to = "items" }
			elseif (not t.shelved) and t.roster20 then
				moves[#moves + 1] = { name = t.name, to = "shelf" }
			end
		end
	end
	return moves
end

function M.placeGrant(handBusy, economyOn)
	if economyOn and handBusy then return "backpack" end
	if economyOn then return "equip" end
	return "force"
end

-- live is the number the hit would use today (a KnockFix attribute, or nil to use the def's old value).
function M.blendToPlan(name, field, live)
	local item = M.NERF_NOTES[name]
	local row = item and item[field]
	if not row then return live end
	local base = (type(live) == "number") and live or row.old
	return (base + row.planned) / 2
end

-- Outbound leg is s < 0.5. Missing split fields fall back to the single power (old behaviour).
function M.boomerangPower(lab, s)
	if type(lab) ~= "table" then return nil end
	if (s or 0) < 0.5 then return lab.outPower or lab.power end
	return lab.backPower or lab.power
end

function M.newGrantState(nextAt)
	return { nextAt = nextAt, paused = false, remain = nil, bag = {}, draws = 0 }
end

local function captureRemain(state, now, interval)
	if state.nextAt and state.nextAt > now then
		state.remain = state.nextAt - now
	else
		state.remain = state.remain or interval
	end
end

-- Timer pauses while held >= cap. The stored remainder is not eaten by later paused ticks.
-- A grant that fills the bag should be followed by another stepGrant so the new interval is captured whole.
function M.stepGrant(state, now, held, opts)
	local interval = opts.interval
	local cap = opts.cap
	if held >= cap then
		if not state.paused then
			state.paused = true
			captureRemain(state, now, interval)
		end
		return { grant = false, wasted = false, paused = true, pillAt = now + (state.remain or interval) }
	end
	if state.paused then
		state.paused = false
		state.nextAt = now + (state.remain or interval)
		state.remain = nil
	end
	if state.nextAt == nil then
		state.nextAt = now + interval
		return { grant = false, wasted = false, paused = false, pillAt = state.nextAt }
	end
	if now + 1e-6 < state.nextAt then
		return { grant = false, wasted = false, paused = false, pillAt = state.nextAt }
	end
	state.nextAt = now + interval
	return { grant = true, wasted = false, paused = false, pillAt = state.nextAt }
end

-- Old drip: the deadline keeps moving while the bag is full, and that grant is wasted.
function M.legacyTick(state, now, held, opts)
	if state.nextAt == nil then state.nextAt = now + opts.interval end
	if now + 1e-6 < state.nextAt then
		return { grant = false, wasted = false, pillAt = state.nextAt }
	end
	state.nextAt = now + opts.interval
	if held >= opts.cap then
		return { grant = false, wasted = true, pillAt = state.nextAt }
	end
	return { grant = true, wasted = false, pillAt = state.nextAt }
end

function M.refillBag(state, rng)
	local bag = {}
	for i, role in ipairs(M.BAG) do
		bag[i] = role
	end
	for i = #bag, 2, -1 do
		local j = math.floor(rng() * i) + 1
		bag[i], bag[j] = bag[j], bag[i]
	end
	state.bag = bag
end

function M.pickWeighted(cands, rng)
	local total = 0
	for _, c in ipairs(cands) do
		total += c.w
	end
	if total <= 0 then return nil end
	local r = rng() * total
	for _, c in ipairs(cands) do
		r -= c.w
		if r <= 0 then return c.name end
	end
	return cands[#cands].name
end

local function tierWeight(card, spawn)
	if not card then return 0 end
	-- Untimed events stay out of the drip. Timed events (Meteor, Tornado) use their tier weight.
	if card.role == "EVENT" and card.timed ~= true then return 0 end
	if spawn and (card.tier == "Epic" or card.tier == "Legendary") then return 0 end
	return M.TIER_WEIGHT[card.tier] or 0
end

-- economyOn: role bag. FLEX sometimes draws a timed EVENT. First draw of a state (or opts.spawn) is never Epic.
-- economy off: uniform over the names the caller already filtered.
function M.pickName(state, names, opts)
	opts = opts or {}
	local rng = opts.rng or math.random
	if #names == 0 then return nil end
	if not opts.economyOn then
		return names[math.floor(rng() * #names) + 1]
	end
	state.draws = (state.draws or 0) + 1
	local spawn = opts.spawn == true or state.draws == 1
	local function candidates(role)
		local out = {}
		for _, name in ipairs(names) do
			local card = M.ROSTER[name]
			if card and card.role == role then
				local w = tierWeight(card, spawn)
				if w > 0 then out[#out + 1] = { name = name, w = w } end
			end
		end
		return out
	end
	for _ = 1, 8 do
		if not state.bag or #state.bag == 0 then M.refillBag(state, rng) end
		local role = table.remove(state.bag, 1)
		if role == "FLEX" then
			role = R20.flexRole(rng)
		end
		local picked = M.pickWeighted(candidates(role), rng)
		if picked then return picked end
	end
	local rest = {}
	for _, name in ipairs(names) do
		local card = M.ROSTER[name]
		local w = tierWeight(card, spawn)
		if w > 0 then rest[#rest + 1] = { name = name, w = w } end
	end
	return M.pickWeighted(rest, rng)
end

function M.rngFrom(seed)
	local s = seed % 2147483647
	if s <= 0 then s += 2147483646 end
	return function()
		s = (1103515245 * s + 12345) % 2147483648
		return s / 2147483648
	end
end

-- Copy role cards and (when tune is on) the halfway numbers onto defs. Never touches anims or sounds.
function M.overlay(Defs, opts)
	opts = opts or {}
	local tune = opts.tune ~= false
	Defs.Roster = {}
	for name, card in pairs(M.ROSTER) do
		Defs.Roster[name] = card
	end
	Defs.Phase1Shelved = {}
	for _, name in ipairs(M.SHELVED) do
		Defs.Phase1Shelved[name] = true
	end
	if type(Defs.Items) ~= "table" then return Defs end
	for _, d in pairs(Defs.Items) do
		if type(d) == "table" and type(d.tool) == "string" then
			local card = M.ROSTER[d.tool]
			if card then
				d.role = card.role
				d.tier = card.tier
				d.counter = card.counter
				d.telegraph = card.telegraph
				d.timed = card.timed
				d.category = card.category
			end
			-- Knock fixes stay on the old defs even after those tools leave the live roster.
			local numbers = M.TUNING[d.tool]
			if tune and numbers and type(d.lab) == "table" then
				for k, v in pairs(numbers) do
					d.lab[k] = v
				end
			end
			if tune and M.RETIER[d.tool] and d.ui then
				d.ui.rarity = M.RETIER[d.tool]
			end
			local parity = M.PARITY[d.tool]
			if parity then
				d.cooldown = parity.cooldown
				if type(d.lab) == "table" then d.lab.cooldown = parity.cooldown end
			end
		end
	end
	return Defs
end

-- Projectile step: callers iterate step.keys, and spawns during the step go to step.born.
function M.beginStep(live)
	local keys = {}
	for key, on in pairs(live) do
		if on then keys[#keys + 1] = key end
	end
	return { keys = keys, born = {} }
end

function M.noteSpawn(step, obj)
	step.born[#step.born + 1] = obj
end

function M.endStep(live, step)
	for _, obj in ipairs(step.born) do
		live[obj] = true
	end
end

function M.shouldFireStrike(situation)
	if situation.stopped or not situation.genMatch or not situation.liveOn then return false end
	if situation.hasOwner and not situation.ownerActive then return false end
	return true
end

function M.newStrike()
	return { cancelled = false, fired = false }
end

function M.cancelStrike(strike, onCancel)
	if strike.fired or strike.cancelled then return false end
	strike.cancelled = true
	if onCancel then onCancel() end
	return true
end

function M.releaseStrike(strike, situation)
	if strike.fired or strike.cancelled then return "noop" end
	if not M.shouldFireStrike(situation) then
		M.cancelStrike(strike, situation.onCancel)
		return "cancel"
	end
	strike.fired = true
	return "fire"
end

-- A shielded trip returns false from onTrip. The trap stays armed; anything else consumes it.
function M.trapShouldConsume(tripRejected)
	return tripRejected ~= true
end

function M.losExclude(rayExcludeList, target)
	local out = {}
	for _, inst in ipairs(rayExcludeList or {}) do
		out[#out + 1] = inst
	end
	if target ~= nil then
		local seen = false
		for _, inst in ipairs(out) do
			if inst == target then seen = true break end
		end
		if not seen then out[#out + 1] = target end
	end
	return out
end

function M.ownedIndexes(list, owner)
	local indexes = {}
	for i, entry in ipairs(list or {}) do
		if entry.owner == owner then indexes[#indexes + 1] = i end
	end
	return indexes
end

function M.bodiesToHook(playerChars, botModels)
	local out = {}
	for _, char in ipairs(playerChars or {}) do
		out[#out + 1] = char
	end
	for _, bot in ipairs(botModels or {}) do
		out[#out + 1] = bot
	end
	return out
end

return M
````

## s0061-part-1

Path: `ReplicatedStorage/ItemSystem/ItemRoster20.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `d5dbad8d384baeb5f9227999ac3608889656c0da5d8d6418845f4fcaf99b332c`.

````lua
-- ItemRoster20. The live 20-item roster. Pure data: no game services, no Instances.
-- ItemPhase1.ROSTER is built from this table. ExtraDefs_Roster20 copies the numbers onto ItemDefs.
-- Each item has its own SFX keys. M.SFX maps those keys onto existing clips. Nothing here uploads audio.
local M = {}

M.POWER_CAP = { Common = 42, Rare = 48, Epic = 54, Legendary = 56 }
M.VERTICAL_CAP = 80
M.CC_CAP = 1.5
-- FLEX draws: 15% event, otherwise the old even split of knock and move.
M.FLEX_EVENT = 0.15

local function lab(mech, fields, cd)
	fields.mech = mech
	fields.cooldown = cd
	return fields
end

local function rules(a, b, c, d, e, f, g, h, i, j)
	return { a, b, c, d, e, f, g, h, i, j }
end

-- One card per live tool. `power` is the horizontal knock used for the tier cap (nil when the item does not knock).
-- `vertical` is a launch, capped separately. `windup` is the anticipation before the hit.
-- `marked` strikes warn longer than 0.5 s so a pillar can be left. `trap` items are visible on the ground before they fire.
M.ITEMS = {
	{
		id = "R20_BonkHammer", tool = "Bonk Hammer", category = "Combat", role = "KNOCK", tier = "Common", timed = true,
		uses = 4, cooldown = 0.7, power = 40, windup = 0.28, melee = true, cc = 0,
		control = "Click. Aim with the camera.",
		verb = "smash and launch whoever you hit",
		counter = "step back out of the hammer",
		telegraph = "the hammer cocks, then a crack ring hits the ground",
		source = "Foam Bat",
		mech = "n15_foambat",
		action = "act_sword", anim = "N15Slam",
		sounds = { swing = "Whoosh", hit = "BatHit", equip = "Equip" },
		color = { 214, 122, 48 }, accent = { 72, 220, 255 }, dark = { 62, 40, 28 },
		vfx = "bonk",
		desc = "A giant hammer smash. Whoever it hits is launched, and a crack ring bursts at your feet.",
		bot = { use = "melee", range = 8 },
		lab = lab("n15_foambat", { range = 14, dot = 0.05, power = 40, lift = 0.9 }, 0.7),
		rules = rules(
			"Volume is a smash wedge plus a ground crack ring. Sparks are the only particles.",
			"Crack marks are hard bars, on or off, never a soft disc.",
			"The smash wedge scales from 0 to full in 0.06 s (Back Out).",
			"The crack and the chips shrink to nothing as they fade.",
			"Anticipation 0.28 s hammer glow, then a white flash, shake and FOV kick, then 0.55 s shrink.",
			"Orange hammer, cyan crack. One accent.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Slate chips fly out of the crack and shrink as they fall.",
			"The crack ring is stuck to the ground at your feet.",
			"A cyan orbit ring spins on the hammer head while it is held."
		),
	},
	{
		id = "R20_BoomBlaster", tool = "Boom Blaster", category = "Combat", role = "KNOCK", tier = "Common", timed = true,
		uses = 2, cooldown = 1.0, power = 40, windup = 0.5, cc = 0,
		control = "Click to lob. Aim with the camera.",
		verb = "lob a bouncy bomb that blows up",
		counter = "run out of the ring while the fuse burns",
		telegraph = "the bomb bounces, then a shrinking fuse ring",
		source = "Cherry Bomb",
		mech = "r20_boom",
		action = "act_throw", anim = "N15Throw",
		sounds = { swing = "Throw", hit = "Boom", equip = "Equip" },
		color = { 214, 48, 56 }, accent = { 255, 196, 48 }, dark = { 48, 18, 22 },
		vfx = "boom",
		desc = "Lob a bouncy bomb. It hops, burns a fuse, then pops a shockwave dome.",
		bot = { use = "zap", range = 40, min = 10 },
		lab = lab("r20_boom", { speed = 46, grav = 70, blastR = 10, power = 40, lift = 0.75, fuse = 0.5, bounces = 2 }, 1.0),
		rules = rules(
			"The blast is a cluster of hard low-poly spheres. Embers are particles.",
			"Each bubble in the cloud is a hard shell.",
			"The dome snaps to full size in 0.06 s.",
			"The cloud shrinks away instead of only fading.",
			"Fuse ring 0.5 s, then flash, shake and FOV kick, then 0.55 s shrink.",
			"Crimson bomb, gold fuse.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Brick chunks fly out and shrink.",
			"A shockwave ring sits on the ground under the dome.",
			"The fuse tip orbits a tiny ember while the bomb is held."
		),
	},
	{
		id = "R20_PunchGlove", tool = "Punch Glove Gun", category = "Combat", role = "KNOCK", tier = "Rare", timed = true,
		uses = 3, cooldown = 0.85, power = 46, windup = 0.22, cc = 0,
		control = "Click. Aim with the camera.",
		verb = "fire one huge boxing glove",
		counter = "sidestep the traveling fist; cover stops it",
		telegraph = "the spring coils, then the glove flies",
		source = "Tide Trident",
		mech = "r20_glove",
		action = "act_aim", anim = "N15Uppercut",
		sounds = { swing = "Whoosh", hit = "Pow", equip = "Equip" },
		color = { 220, 48, 52 }, accent = { 255, 210, 64 }, dark = { 28, 28, 32 },
		vfx = "glove",
		desc = "A spring glove travels along your aim and hits the first body or cover. One outbound hit, then it snaps back.",
		bot = { use = "melee", range = 16 },
		lab = lab("r20_glove", { range = 18, dot = 0.72, power = 46, lift = 0.5 }, 0.85),
		rules = rules(
			"The glove is a mesh that extends. The impact is a hard punch disc, not a particle puff.",
			"The disc is a hard-edged cylinder.",
			"The punch disc snaps open in 0.06 s.",
			"Glove and disc shrink back to the barrel.",
			"Spring gather 0.22 s, flash and shake on the hit, then 0.55 s shrink.",
			"Red glove, black gun, gold spring.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Small hard star chips burst at the fist.",
			"A contact ring stamps the ground under the person who was hit.",
			"A gold ring orbits the barrel while the gun is held."
		),
	},
	{
		id = "R20_ThunderStaff", tool = "Thunder Staff", category = "Combat", role = "KNOCK", tier = "Rare", timed = true,
		uses = 3, cooldown = 1.0, power = 34, windup = 0.4, cc = 0.55,
		control = "Click. Aim with the camera.",
		verb = "zap the nearest rival in front",
		counter = "leave the marked circle before the bolt lands",
		telegraph = "a fixed circle marks the strike before the bolt",
		source = "Storm Rod",
		mech = "r20_thunder",
		action = "act_aim", anim = "N15Point",
		sounds = { swing = "Zap", hit = "Thunder", equip = "Equip" },
		color = { 54, 64, 82 }, accent = { 88, 214, 255 }, dark = { 24, 28, 38 },
		vfx = "thunder",
		desc = "A bolt zaps the nearest rival you are facing, stuns them briefly, and pops them backward.",
		bot = { use = "zap", range = 36 },
		lab = lab("r20_thunder", { range = 38, dot = 0.62, power = 34, lift = 0.65, stun = 0.55 }, 1.0),
		rules = rules(
			"The bolt is a chain of flat jagged meshes. A thin beam is only the core accent.",
			"Each lightning shard is a hard wedge.",
			"The bolt snaps in over 0.06 s.",
			"Shards shrink out.",
			"Fixed ground marker for 0.4 s; leave its circle to dodge. The bolt strikes the marked spot.",
			"Cyan bolt on a dark staff, gold bands.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Crystal shards spit out of the impact and shrink.",
			"The warning rune is flat on the ground under the target.",
			"The crystal on the staff orbits while held."
		),
	},
	{
		id = "R20_StompBoots", tool = "Stomp Boots", category = "Combat", role = "KNOCK", tier = "Epic", timed = true,
		uses = 2, cooldown = 1.2, power = 50, windup = 0.42, cc = 0,
		control = "Click to jump, then you slam.",
		verb = "jump and slam a shockwave",
		counter = "leave the ring or jump as you land",
		telegraph = "you leave the ground, then the ring",
		source = "Shockwave Orb",
		mech = "r20_stomp",
		action = "act_slam", anim = "N15OrbSlam",
		sounds = { swing = "Whoosh", hit = "Pow", equip = "Equip" },
		color = { 245, 196, 48 }, accent = { 255, 92, 36 }, dark = { 48, 32, 24 },
		vfx = "stomp",
		desc = "Jump, then slam. A shockwave ring launches everyone around the landing.",
		bot = { use = "pulse", range = 14 },
		lab = lab("r20_stomp", { radius = 15, power = 50, lift = 0.85, hop = 62, air = 0.42 }, 1.2),
		rules = rules(
			"The shockwave is a mesh ring plus short ground pillars. Dust motes are particles.",
			"The ring and pillars are hard shells.",
			"The ring snaps to full radius in 0.06 s.",
			"Ring and pillars shrink into the ground.",
			"The jump is the 0.42 s anticipation, then flash, shake and FOV kick, then 0.55 s shrink.",
			"Yellow boot, orange shock.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Rock chunks burst outward and shrink as they fall.",
			"The ring is anchored to the landing point.",
			"An orange rune orbits the sole while the boot is held."
		),
	},
	{
		id = "R20_RocketDash", tool = "Rocket Dash", category = "Mobility", role = "MOVE", tier = "Common", timed = true,
		uses = 3, cooldown = 0.7, power = 26, windup = 0.2, cc = 0,
		control = "Click. You dash where the camera looks.",
		verb = "jet forward on a fire trail",
		counter = "step off the fire line",
		telegraph = "the nozzle flares, then you go",
		source = "Dash Sneakers",
		mech = "n15_dash",
		action = "act_dash", anim = "N15Swing",
		sounds = { swing = "Rocket", hit = "Whoosh", equip = "Equip" },
		color = { 236, 240, 244 }, accent = { 255, 106, 32 }, dark = { 40, 40, 46 },
		vfx = "rocket",
		desc = "A forward jet burst with a fire trail. Anyone in the lane gets bumped.",
		bot = { use = "plow", range = 22 },
		lab = lab("n15_dash", { dist = 32, width = 7, power = 36, lift = 0.55 }, 0.7),
		rules = rules(
			"The trail is a row of hard flame meshes. Embers are particles.",
			"Each flame chunk has a hard edge.",
			"The ignition puff snaps open in 0.06 s.",
			"Flame chunks shrink behind you.",
			"Nozzle gather 0.2 s, flash, then the trail shrinks over 0.55 s.",
			"White body, orange fire.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Ember chunks drop and shrink.",
			"A scorch line of hard marks sticks to the ground along the dash.",
			"An orange ring orbits the nozzle while held."
		),
	},
	{
		id = "R20_GrappleHook", tool = "Grapple Hook", category = "Mobility", role = "MOVE", tier = "Rare", timed = true,
		uses = 2, cooldown = 0.75, windup = 0.2, cc = 0,
		control = "Click. Aim at a surface or a player.",
		verb = "pull yourself to a surface, or yank a player",
		counter = "break the line of sight before it latches",
		telegraph = "the hook flies, then you zip",
		source = "Grapple Plunger",
		mech = "r20_grapple",
		action = "act_aim", anim = "N15Throw",
		sounds = { swing = "Whoosh", hit = "Chain", equip = "Equip" },
		color = { 36, 168, 156 }, accent = { 255, 204, 72 }, dark = { 24, 48, 52 },
		vfx = "grapple",
		desc = "A rope pulls you to the hook. Hitting a player yanks them to you. A miss keeps the use.",
		bot = { use = "zap", range = 80 },
		lab = lab("r20_grapple", { range = 180 }, 0.75),
		rules = rules(
			"The hook and the rope are meshes. A beam is only the bright core of the rope.",
			"The rope is a hard segmented bar.",
			"The latch flash snaps in over 0.06 s.",
			"The rope shrinks away after you arrive.",
			"A 0.2 s aim glint, latch flash and shake, then the rope shrinks over 0.55 s.",
			"Teal hook, gold spool.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"A few chips pop off the latch point and shrink.",
			"A rune ring stamps the surface you grabbed.",
			"A gold ring orbits the spool while held."
		),
	},
	{
		id = "R20_BouncePad", tool = "Bounce Pad", category = "Mobility", role = "MOVE", tier = "Common", timed = true,
		uses = 2, cooldown = 0.8, vertical = 78, windup = 0.2, cc = 0,
		control = "Click to drop it in front of you.",
		verb = "drop a spring that launches anyone up",
		counter = "do not land on the pad",
		telegraph = "the pad sits there, coil glowing",
		source = "Trampoline",
		mech = "r20_bounce",
		action = "act_place", anim = "N15Place",
		sounds = { swing = "Boing", hit = "Boing", equip = "Equip" },
		color = { 255, 92, 168 }, accent = { 255, 220, 64 }, dark = { 72, 24, 48 },
		vfx = "bounce",
		desc = "Drop a spring pad. Anyone who lands on it, including you, is launched upward.",
		bot = { use = "decoy" },
		lab = lab("r20_bounce", { life = 10, radius = 4.5, up = 78 }, 0.8),
		rules = rules(
			"The coil is a mesh that squashes and pops. Confetti cubes are physical parts.",
			"The pop ring is a hard disc.",
			"The launch ring snaps open in 0.06 s.",
			"The ring and the cubes shrink.",
			"Coil squash 0.2 s as someone lands, flash, then 0.55 s shrink.",
			"Pink pad, yellow spring.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Hard cubes fly up and shrink.",
			"The pad is a placed model sitting on the ground.",
			"A yellow ring orbits the spring while the pad is held, and while it sits."
		),
	},
	{
		id = "R20_BlinkCrystal", tool = "Blink Crystal", category = "Mobility", role = "MOVE", tier = "Rare", timed = true,
		uses = 2, cooldown = 0.65, windup = 0.2, cc = 0,
		control = "Click. You blink where the camera looks.",
		verb = "teleport a short step forward",
		counter = "hit them in the gather before they vanish",
		telegraph = "the crystal flares, then two sparkle pops",
		source = "Warp Pearl",
		mech = "r20_blink",
		action = "act_use", anim = "N15Use",
		sounds = { swing = "Warp", hit = "Warp", equip = "Equip" },
		color = { 168, 92, 255 }, accent = { 255, 230, 120 }, dark = { 36, 20, 56 },
		vfx = "blink",
		desc = "A short forward teleport. A sparkle pop marks where you left and where you arrive.",
		bot = { use = "self", range = 16 },
		lab = lab("r20_blink", { dist = 18 }, 0.65),
		rules = rules(
			"Each end is a burst of crystal meshes, not a soft glow ball.",
			"Crystals are hard facets.",
			"Both pops snap to full size in 0.06 s.",
			"Crystals shrink to a point.",
			"Gather 0.2 s on the held crystal, flash at both ends, then 0.55 s shrink.",
			"Void purple crystal, gold cap.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Crystal shards scatter and shrink at both ends.",
			"A rune ring marks the ground at the departure and the arrival.",
			"A gold ring orbits the crystal while it is held."
		),
	},
	{
		id = "R20_BananaPeel", tool = "Banana Peel", category = "Trap", role = "CONTROL", tier = "Common", timed = true,
		uses = 3, cooldown = 0.6, windup = 0.2, trap = true, cc = 0.8,
		control = "Click to drop it in front of you.",
		verb = "drop a peel that spins them",
		counter = "walk around the peel",
		telegraph = "a bright peel is sitting on the ground",
		source = "Soap Bar",
		mech = "r20_banana",
		action = "act_place", anim = "N15Place",
		sounds = { swing = "Squeak", hit = "Splat", equip = "Equip" },
		color = { 255, 214, 48 }, accent = { 120, 72, 32 }, dark = { 92, 64, 16 },
		vfx = "banana",
		desc = "Drop a banana peel. Anyone who steps on it spins and slides.",
		bot = { use = "decoy" },
		lab = lab("r20_banana", { life = 8, radius = 2.4, slide = 36, spin = 14 }, 0.6),
		rules = rules(
			"The peel is a placed mesh. The slip is a swirl of hard ribbon meshes.",
			"Ribbons are hard curves, not soft smoke.",
			"The swirl snaps open in 0.06 s when someone slips.",
			"Ribbons shrink as they spin out.",
			"The peel itself is the tell. The slip flash is instant, then 0.55 s of shrinking ribbons.",
			"Yellow peel, brown stem.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Peel bits fly out and shrink.",
			"The peel lies flat on the ground where everyone can see it.",
			"A small ring orbits the stem while it is held."
		),
	},
	{
		id = "R20_SnapTrap", tool = "Snap Trap", category = "Trap", role = "CONTROL", tier = "Common", timed = true,
		uses = 2, cooldown = 0.9, windup = 0.6, trap = true, cc = 1.5,
		control = "Click to plant it in front of you.",
		verb = "clamp someone for 1.5 seconds",
		counter = "walk around the jaws, or block the snap",
		telegraph = "open jaws and an armed ring",
		source = "Snap Trap",
		mech = "n15_snaptrap",
		action = "act_place", anim = "N15Place",
		sounds = { swing = "Squeak", hit = "TrapSnap", equip = "Equip" },
		color = { 168, 174, 184 }, accent = { 220, 48, 48 }, dark = { 48, 52, 58 },
		vfx = "snap",
		desc = "Plant a trap. The first rival who steps on it is clamped in place for 1.5 seconds.",
		bot = { use = "decoy" },
		lab = lab("n15_snaptrap", { arm = 0.45, life = 20, trig = 4.5, root = 1.5 }, 0.9),
		rules = rules(
			"The jaws are meshes that clamp shut. A ring on the ground shows the trigger.",
			"Jaw edges stay hard.",
			"The jaws snap shut in 0.06 s.",
			"When the trap ends, the jaws shrink away.",
			"Armed ring while it waits. On trip: flash and shake, then the clamp, then shrink.",
			"Steel jaws, red base.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Metal chips spit out when the jaws close.",
			"The trap model sits on the ground, visible to everyone.",
			"A red ring orbits the jaws while held."
		),
	},
	{
		id = "R20_SpringMine", tool = "Spring Mine", category = "Trap", role = "CONTROL", tier = "Rare", timed = true,
		uses = 2, cooldown = 1.0, vertical = 72, windup = 0.35, trap = true, cc = 0,
		control = "Click to plant it in front of you.",
		verb = "launch someone sky-high",
		counter = "do not step on the mine",
		telegraph = "a coiled mine with a glowing cap",
		source = "Jack Box",
		mech = "r20_spring",
		action = "act_place", anim = "N15Place",
		sounds = { swing = "Squeak", hit = "Boing", equip = "Equip" },
		color = { 150, 72, 220 }, accent = { 255, 220, 48 }, dark = { 40, 24, 56 },
		vfx = "spring",
		desc = "Plant a mine. The first rival who steps on it is launched sky-high.",
		bot = { use = "decoy" },
		lab = lab("r20_spring", { arm = 0.35, life = 18, trig = 2.6, upPower = 72, lift = 1.15 }, 1.0),
		rules = rules(
			"The coil is a mesh that punches upward. The casing bursts into pieces.",
			"Casing pieces are hard chunks.",
			"The launch ring snaps open in 0.06 s.",
			"Casing pieces shrink as they fall.",
			"The glowing cap is the tell. Trip flash, shake, then 0.55 s shrink.",
			"Purple mine, yellow coil.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"The casing throws real chunks that shrink.",
			"The mine sits on the ground in plain sight.",
			"A yellow ring orbits the cap while held and while armed."
		),
	},
	{
		id = "R20_FakeBox", tool = "Fake Item Box", category = "Trap", role = "CONTROL", tier = "Rare", timed = true,
		uses = 1, cooldown = 1.2, power = 36, windup = 0.2, trap = true, cc = 0,
		control = "Click to place the fake loot.",
		verb = "place a gift that explodes if grabbed",
		counter = "do not touch the gift",
		telegraph = "it looks like loot, then a short squash",
		source = "Boombox",
		mech = "r20_fake",
		action = "act_place", anim = "N15Place",
		sounds = { swing = "Equip", hit = "Boom", equip = "Equip" },
		color = { 255, 196, 48 }, accent = { 255, 92, 168 }, dark = { 72, 48, 16 },
		vfx = "fake",
		desc = "Place a gift box that looks like loot. Whoever grabs it gets a shockwave.",
		bot = { use = "decoy" },
		lab = lab("r20_fake", { life = 16, blastR = 8, power = 36, lift = 0.6, grace = 0.8 }, 1.2),
		rules = rules(
			"The box is a real placed mesh. The blast is a hard sphere cluster.",
			"Box panels and blast bubbles are hard-edged.",
			"The blast dome snaps open in 0.06 s.",
			"The dome and the panels shrink.",
			"The box sits as the tell. A 0.2 s squash, then flash, shake, then 0.55 s shrink.",
			"Gold box, pink ribbon. It reads as loot.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Panel bricks fly out and shrink.",
			"The crate sits on the ground. A crack ring stamps the floor on the blast.",
			"A pink ring orbits the question mark while held and while the box waits."
		),
	},
	{
		id = "R20_GiantPotion", tool = "Giant Potion", category = "Buff", role = "GUARD", tier = "Rare", timed = true,
		uses = 1, cooldown = 1.0, windup = 0.25, cc = 0,
		control = "Click to drink.",
		verb = "grow big, hit harder, get knocked less",
		counter = "wait it out, or knock them before they drink",
		telegraph = "you visibly grow and a rune rings your feet",
		source = "new",
		mech = "r20_giant",
		action = "act_use", anim = "N15Use",
		sounds = { swing = "Drink", hit = "Pow", equip = "Equip" },
		color = { 64, 200, 72 }, accent = { 180, 255, 96 }, dark = { 24, 64, 32 },
		vfx = "giant",
		desc = "Drink it to grow for 8 seconds. Hit harder and get knocked back less.",
		bot = { use = "self" },
		lab = lab("r20_giant", { time = 8, scale = 1.45, hitMult = 1.35, kbMult = 0.55 }, 1.0),
		rules = rules(
			"The growth is the volume. A rune ring on the ground is a mesh, not a particle circle.",
			"The rune is hard wedges.",
			"The growth ring snaps out in 0.06 s as you scale up.",
			"When the buff ends, the ring shrinks and you shrink back.",
			"Bottle glow 0.25 s, flash as you grow, ring holds, then shrinks.",
			"Toxic green bottle and aura.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Green droplets pop off and shrink when you drink.",
			"The rune stays on the ground under your feet for the buff.",
			"A green ring orbits the bottle while held, and orbits you while you are big."
		),
	},
	{
		id = "R20_BubbleShield", tool = "Bubble Shield", category = "Buff", role = "GUARD", tier = "Rare", timed = true,
		uses = 1, cooldown = 0.8, power = 34, windup = 0.2, cc = 0,
		control = "Click to raise the bubble.",
		verb = "block one hit and bounce them",
		counter = "wait for the pop, then hit",
		telegraph = "a big bubble is around you",
		source = "Shield",
		mech = "r20_bubble",
		action = "act_use", anim = "N15Shield",
		sounds = { swing = "Equip", hit = "Pow", equip = "Equip" },
		color = { 120, 220, 255 }, accent = { 255, 255, 255 }, dark = { 24, 64, 88 },
		vfx = "bubble",
		desc = "A bubble blocks the next knockback from any source and bounces the attacker. One hit, then it pops.",
		bot = { use = "defend" },
		lab = lab("r20_bubble", { time = 8, reflect = 34, lift = 0.6 }, 0.8),
		rules = rules(
			"The bubble is a faceted mesh sphere around you.",
			"Facets stay hard. Transparency steps, it does not blur.",
			"The bubble snaps to full size in 0.06 s.",
			"On the pop, shards shrink to nothing.",
			"Shimmer 0.2 s, pop flash and shake, then 0.55 s of shrinking shards.",
			"Cyan bubble, white flash.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Shard meshes fly out of the pop.",
			"A ring sits on the ground under the bubble.",
			"A white ring orbits the charm while held, and the bubble idles with a slow spin."
		),
	},
	{
		id = "R20_SpeedSoda", tool = "Speed Soda", category = "Buff", role = "GUARD", tier = "Common", timed = true,
		uses = 2, cooldown = 0.7, windup = 0.2, cc = 0,
		control = "Click to drink.",
		verb = "run fast with speed lines",
		counter = "you are still hittable; aim where they are going",
		telegraph = "speed lines trail off you",
		source = "new",
		mech = "r20_speed",
		action = "act_use", anim = "N15Use",
		sounds = { swing = "SpeedSodaSip", hit = "Whoosh", equip = "Equip" },
		color = { 220, 40, 56 }, accent = { 88, 220, 255 }, dark = { 40, 16, 24 },
		vfx = "speed",
		desc = "Drink it and you run fast for 5 seconds, with speed lines trailing behind you.",
		bot = { use = "self" },
		lab = lab("r20_speed", { time = 5, mult = 1.7 }, 0.7),
		rules = rules(
			"Speed lines are stretched hard meshes behind you. Streak particles are only accents.",
			"Each line is a hard bar.",
			"The first burst of lines snaps out in 0.06 s.",
			"Lines shrink as they fall behind.",
			"Can flash 0.2 s, then lines for the buff, then they shrink off.",
			"Red can, cyan lines.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Droplet meshes hop off the can and shrink.",
			"Short tick marks stamp the ground under the run.",
			"A cyan ring orbits the can while held."
		),
	},
	{
		id = "R20_AngelWings", tool = "Angel Wings", category = "Buff", role = "GUARD", tier = "Epic", timed = true,
		uses = 1, cooldown = 1.0, windup = 0.3, cc = 0,
		control = "Click to wear the wings.",
		verb = "one save that floats you back up",
		counter = "bait the save, then hit them again",
		telegraph = "wings are on your back",
		source = "Anchor Line",
		mech = "r20_wings",
		action = "act_use", anim = "N15Feather",
		sounds = { swing = "Wind", hit = "Wind", equip = "Equip" },
		color = { 245, 245, 250 }, accent = { 255, 214, 96 }, dark = { 64, 56, 40 },
		vfx = "wings",
		desc = "One save. If a knock carries you off the pillar within 12 seconds, the wings float you back up.",
		bot = { use = "self" },
		lab = lab("r20_wings", { time = 12, drop = 10, up = 74 }, 1.0),
		rules = rules(
			"The wings are meshes. The save is stacked hard rings, like a short ascension.",
			"Rings are hard tori, not soft glows.",
			"The rings snap in over 0.06 s when the save fires.",
			"Rings shrink as you rise.",
			"Wings unfold over 0.3 s. The save is a flash, shake, then 0.55 s of shrinking rings.",
			"White wings, gold halo.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Feather meshes drift off and shrink.",
			"A gold ring stamps the ground where the save catches you.",
			"A halo orbits above the charm while held, and above you while the save is armed."
		),
	},
	{
		id = "R20_IceWall", tool = "Ice Wall", category = "Buff", role = "GUARD", tier = "Rare", timed = true,
		uses = 2, cooldown = 1.1, windup = 0.25, cc = 0,
		control = "Click. The wall appears in front of you.",
		verb = "raise a wall that blocks shots",
		counter = "walk around it",
		telegraph = "the wall grows up out of the ground",
		source = "Ice Wall",
		mech = "r20_wall",
		action = "act_use", anim = "N15Throw",
		sounds = { swing = "Whoosh", hit = "SnowHit", equip = "Equip" },
		color = { 186, 230, 248 }, accent = { 120, 210, 255 }, dark = { 40, 72, 96 },
		vfx = "wall",
		desc = "An ice wall pops up in front of you and blocks shots and people for 6 seconds.",
		bot = { use = "decoy" },
		lab = lab("r20_wall", { width = 10, height = 6.5, thick = 1.3, life = 6, ahead = 4.5 }, 1.1),
		rules = rules(
			"The wall is a stack of ice-brick meshes that rise.",
			"Brick edges are hard.",
			"Bricks snap up to full height in 0.06 s after a short rise.",
			"When it ends, bricks shrink and drop.",
			"A ground line for 0.25 s, rise, flash, then the wall holds and later shrinks.",
			"Ice cyan, white frost.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Ice bricks spill out and shrink when the wall breaks.",
			"The wall is planted on the ground. A frost rune marks its base.",
			"A cyan ring orbits the held ice seed."
		),
	},
	{
		id = "R20_MeteorStrike", tool = "Meteor Strike", category = "Event", role = "EVENT", tier = "Epic", timed = true,
		uses = 1, cooldown = 1.6, power = 52, windup = 1.2, marked = true, cc = 0,
		control = "Click the spot you are aiming at.",
		verb = "drop a meteor on a marked spot",
		counter = "leave the warning circle",
		telegraph = "a warning circle fills, then the meteor",
		source = "Comet Caller",
		mech = "n15_comet",
		action = "act_aim", anim = "N15Point",
		sounds = { swing = "GravHum", hit = "Thunder", equip = "Equip" },
		color = { 48, 36, 40 }, accent = { 255, 120, 32 }, dark = { 24, 16, 18 },
		vfx = "meteor",
		desc = "Mark a spot. A warning circle fills, then a meteor hits and blasts everyone there.",
		bot = { use = "cannon", range = 60 },
		lab = lab("n15_comet", { range = 70, delay = 1.2, blastR = 11, power = 52, lift = 0.7 }, 1.6),
		rules = rules(
			"The meteor is a mesh that dives in. Lava cracks are meshes. Sparks are accents.",
			"Cracks are hard glowing bars.",
			"The impact crater snaps to full size in 0.06 s.",
			"Meteor chunks and the crater shrink.",
			"Warning circle fills for 1.2 s (long enough to leave), then flash, heavy shake, FOV kick, then 0.55 s shrink.",
			"Dark rock, orange lava, gold ring.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Rock debris throws out and shrinks as it falls.",
			"The warning circle and the lava cracks are flat on the ground.",
			"A gold ring orbits the held charm."
		),
	},
	{
		id = "R20_TornadoFan", tool = "Tornado Fan", category = "Event", role = "EVENT", tier = "Epic", timed = true,
		uses = 1, cooldown = 1.4, power = 18, windup = 0.25, cc = 0,
		control = "Click. The wind goes where the camera looks.",
		verb = "blow everyone in a cone",
		counter = "step sideways out of the cone",
		telegraph = "a wind cone pours out of the fan",
		source = "Leaf Blower",
		mech = "r20_fan",
		action = "act_aim", anim = "N15Point",
		sounds = { swing = "Wind", hit = "Wind", equip = "Equip" },
		color = { 48, 180, 96 }, accent = { 210, 255, 220 }, dark = { 20, 48, 32 },
		vfx = "fan",
		desc = "A wind volume pushes everyone in the cone for as long as it blows.",
		bot = { use = "pulse", range = 22 },
		lab = lab("r20_fan", { length = 24, dot = 0.55, time = 1.6, every = 0.4, power = 18, lift = 0.2, ticks = 4 }, 1.4),
		rules = rules(
			"The tornado is a low-poly funnel mesh with cubes orbiting it. Gust particles are accents.",
			"Funnel panels and cubes are hard.",
			"The funnel snaps out to full length in 0.06 s.",
			"The funnel shrinks back into the fan.",
			"Gather 0.25 s, flash at the muzzle, shake, wind holds, then 0.55 s shrink.",
			"Toxic green fan, white blades.",
			"No outline. Silhouette, smooth bevels, colour contrast, and one emissive accent carry the read.",
			"Leaf cubes orbit out and shrink.",
			"A swirl ring stays on the ground along the cone.",
			"A pale ring orbits the fan hub while it is held."
		),
	},
}

-- One short line on the hotbar tooltip and the equip shout. Name is added by the tool.
M.SHOUT = {
	R20_BonkHammer = "SMASH: launch everyone near",
	R20_BoomBlaster = "LOB: bomb that blows up",
	R20_PunchGlove = "PUNCH: fire a huge glove",
	R20_ThunderStaff = "ZAP: shock the one ahead",
	R20_StompBoots = "STOMP: slam a shockwave",
	R20_RocketDash = "DASH: jet straight forward",
	R20_GrappleHook = "PULL: reel to a surface",
	R20_BouncePad = "LAUNCH: spring anyone upward",
	R20_BlinkCrystal = "BLINK: step instantly forward",
	R20_BananaPeel = "SLIP: spin them off course",
	R20_SnapTrap = "CLAMP: freeze whoever steps",
	R20_SpringMine = "POP: fling them skyward",
	R20_FakeBox = "TRICK: gift that explodes",
	R20_GiantPotion = "GROW: get huge and heavy",
	R20_BubbleShield = "BLOCK: bounce the next hit",
	R20_SpeedSoda = "SPRINT: run much faster",
	R20_AngelWings = "SAVE: float back onto land",
	R20_IceWall = "WALL: raise a shot blocker",
	R20_MeteorStrike = "METEOR: bomb the marked spot",
	R20_TornadoFan = "BLOW: push the cone away",
}

M.BY_TOOL = {}
M.BY_ID = {}
-- Each item keeps its own sound keys. The value is the existing clip those keys play
-- until a dedicated upload replaces it. ItemPhase1.overlay does not rewrite this table.
M.SFX = {}
for _, item in ipairs(M.ITEMS) do
	item.shout = M.SHOUT[item.id] or item.verb
	M.BY_TOOL[item.tool] = item
	M.BY_ID[item.id] = item
	local slug = string.lower(string.gsub(item.id, "^R20_", ""))
	local src = item.sounds
	item.sounds = {
		swing = "r20_" .. slug .. "_swing",
		hit = "r20_" .. slug .. "_hit",
		equip = "r20_" .. slug .. "_equip",
	}
	M.SFX[item.sounds.swing] = src.swing
	M.SFX[item.sounds.hit] = src.hit
	M.SFX[item.sounds.equip] = src.equip
end

function M.resolveSfx(key)
	if type(key) ~= "string" then
		return key
	end
	return M.SFX[key] or key
end

-- Everything that must leave the live pool. The 28 Phase 1 cuts, minus Banana Peel (it is back),
-- plus the 11 owner deletes and the old tool names this roster replaces.
-- 27 + 11 + 11 = 49. planShelfMoves also shelves any other non-roster Tool.
M.SHELVED = {
	"Rocket Ride", "Fishing Rod", "Bubble Wand",
	"Anchor Line", "Balloon Buddy", "Boombox", "Coco Cannon", "Dash Sneakers", "Echo Bell",
	"Firework Jar", "Frost Shard", "Geyser Whistle", "Gum Wad", "Jack Box", "Magnet Mitt",
	"Party Popper", "Pogo Stick", "Slime Puddle", "Smoke Puff", "Snowball Roll", "Spring Boots",
	"Storm Rod", "Tether Ball", "Tide Trident", "Tornado Totem", "Web Shot", "Zippy Bee",
	"Swap", "Decoy Duck", "Shuffle", "Snow Globe", "Star Shower", "Whale Call", "Rolling Log",
	"Boomerang", "Meteor Mitt", "Hover Board", "Bridge Roll",
	"Foam Bat", "Cherry Bomb", "Shockwave Orb", "Grapple Plunger", "Warp Pearl", "Trampoline",
	"Soap Bar", "Shield", "Comet Caller", "Leaf Blower", "Big Gust",
}

M.DELETED = {
	"Swap", "Decoy Duck", "Shuffle", "Snow Globe", "Star Shower", "Whale Call", "Rolling Log",
	"Boomerang", "Meteor Mitt", "Hover Board", "Bridge Roll",
}

function M.get(name)
	return M.BY_TOOL[name]
end

function M.toolNames()
	local names = {}
	for _, item in ipairs(M.ITEMS) do
		names[#names + 1] = item.tool
	end
	return names
end

-- Phase 1 card shape (role, tier, counter, telegraph, timed) plus the category for the HUD.
function M.cards()
	local out = {}
	for _, item in ipairs(M.ITEMS) do
		out[item.tool] = {
			role = item.role,
			tier = item.tier,
			counter = item.counter,
			telegraph = item.telegraph,
			timed = item.timed,
			category = item.category,
			id = item.id,
		}
	end
	return out
end

function M.flexRole(rng)
	local roll = rng()
	if roll < M.FLEX_EVENT then return "EVENT" end
	if roll < 0.15 + 0.425 then return "KNOCK" end
	return "MOVE"
end

function M.powerOk(item)
	if item.power == nil then return true end
	local cap = M.POWER_CAP[item.tier] or 56
	return item.power <= cap
end

function M.verticalOk(item)
	if item.vertical == nil then return true end
	return item.vertical <= M.VERTICAL_CAP
end

function M.ccOk(item)
	return (item.cc or 0) <= M.CC_CAP
end

function M.windupOk(item)
	local w = item.windup or 0
	if item.marked then return w >= 1.0 end
	if item.trap then return w >= 0.2 and w <= 0.8 end
	return w >= 0.2 and w <= 0.5
end

function M.rulesOk(item)
	if type(item.rules) ~= "table" or #item.rules ~= 10 then return false end
	for i = 1, 10 do
		if type(item.rules[i]) ~= "string" or item.rules[i] == "" then return false end
	end
	return true
end

return M
````

## s0062-part-1

Path: `ReplicatedStorage/ItemSystem/ItemSteeringCandidate.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `f600919c8aaee8fd869e3249699801dacda3ebe4fab71a936847ac3c7d6a3684`.

````lua
-- Separate offline candidate. Geometry-independent bounded yaw at the existing caller's turn rate.
-- No velocity, damage, fuel, collision, input binding or camera changes live here.
local M = {}
local function finite(n) return type(n)=='number' and n==n and math.abs(n)<math.huge end
local function unit(v)
 if typeof(v)~='Vector3' or not finite(v.X) or not finite(v.Z) then return nil end
 local f=Vector3.new(v.X,0,v.Z)
 return f.Magnitude>1e-6 and f.Unit or nil
end
function M.turn(heading,want,maxRadians)
 local h=unit(heading)
 if not h then return heading end
 local w=unit(want)
 if not w or not finite(maxRadians) or maxRadians<=0 then return h end
 local dot=math.clamp(h:Dot(w),-1,1)
 local cross=h:Cross(w).Y
 -- The exactly-opposite target has two equal shortest routes. Consistently choose +yaw.
 local angle=(dot<0 and math.abs(cross)<1e-10) and math.pi or math.atan2(cross,dot)
 if math.abs(angle)<=maxRadians then return w end
 local step=math.clamp(angle,-maxRadians,maxRadians)
 local c,s=math.cos(step),math.sin(step)
 return Vector3.new(c*h.X+s*h.Z,0,-s*h.X+c*h.Z).Unit
end
return M
````

## s0063-part-1

Path: `ReplicatedStorage/ItemSystem/ItemVFX.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `e43b8933f0b997b94afbf72f3d7785ee28421cad74adcec2cc22bee570d93842`.

````lua
-- ItemVFX (ReplicatedStorage.ItemSystem, ModuleScript) - overnight job B, vfx lane, Nov 2 2026.
-- ONE shared, budgeted toolkit for item effects (the owner, Nov 1: "improve the vfx of every item to make it crazier").
-- CLIENT LOOK ONLY: nothing here is read by the server, changes a number, or replicates (every part is made locally under
-- Workspace.SOPItemVFX and removed by Debris). On the server every function is a harmless no-op.
-- Textures: Roblox built-ins (rbxasset://textures/particles/sparkles_main|fire_main|smoke_main.dds, already used by this place)
-- and the item lab's own uploaded textures/meshes (ItemSystem.LabFX.TEX, ItemSystem.LabAssets Ring) - nothing new.
-- Budget: every effect AND every moment (all effects started in the same frame) is capped (60 particles on phones,
-- 90 per effect / 120 per moment on PC, half that in low mode) and the module keeps a running count of its
-- own live particles (cap 160 phones / low, 360 PC): past it, extra layers are dropped, never queued. Low mode = Settings Low
-- Detail / Particles Low / graphics 1-3 / frame rate under 35 (the same rule SOPPerfGuard uses): 40% particles, no debris,
-- no lights. Settings > Disable Visual Effects = none of these extras at all. Camera shake obeys Camera Shake off / Reduced
-- Motion, is tiny, never stacks, and goes through ItemFeel's creep-safe camera step.
-- API (documented in the vfx lane's VFX-API.md):
--   V.burst(pos, color, size, opts)        spark + glow burst (size 1 = a normal hit)
--   V.ring(pos, radius, color, opts)       expanding shockwave ring (flat on the ground unless opts.cf / opts.normal)
--   V.shockwave(pos, radius, color, dir)   ground ring + an upright ring facing dir + a quick dome
--   V.flash(pos, color, size)              hot core pop + light flash
--   V.sparks(pos, color, n, dir, opts)     falling sparks (gravity), optionally a cone along dir
--   V.debris(pos, color, n, size, opts)    small chunks thrown up that fall and fade
--   V.smoke(pos, color, size, opts)        soft puffs
--   V.trail(part, color, opts) -> Trail    bright trail on a moving part (removed with it)
--   V.rays(pos, color, size, opts)         anime impact lines out of a hit point
--   V.cracks(pos, radius, color, n)        neon ground cracks that flash and fade
--   V.beam(a, b, color, width, dur)        straight energy beam that flashes and thins
--   V.dust(pos, color, size)               landing / launch dust + ring
--   V.muzzle(pos, dir, color, size)        launch burst: cone of streaks + ring + flash
--   V.charge(target, color, opts) -> stop  energy sucked in to a part/attachment until stop() (or opts.dur)
--   V.hitFeedback(model, color, power)     victim: white blink, ring around them, sparks
--   V.impact(pos, color, weight, opts)     preset: "light" | "medium" | "heavy" | "huge" (layers + shake)
--   V.explosion(pos, radius, color, opts)  big preset for bombs / slams
--   V.shake(intensity, pos, radius)        light camera shake (0.2 tiny .. 1.5 big), falls off with distance from pos
--   V.sound(name, at, vol, pitch)          a Defs.Sounds sound at a point/part
--   V.colors(itemId) -> main, hot          the item's palette (ItemFeel / LabFX / Defs colours)
--   V.low(), V.off(), V.stats()
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local UIS = game:GetService("UserInputService")

local V = { VERSION = "ovnB-vfx-1" }
local IS = script.Parent
local isClient = RunService:IsClient()
local player = isClient and Players.LocalPlayer or nil
local WHITE = Color3.new(1, 1, 1)

local Defs = nil
local function defs()
	if Defs == nil then Defs = false pcall(function() Defs = require(IS:WaitForChild("ItemDefs", 5)) end) end
	return Defs or nil
end
local FX, Feel = nil, nil
local function labfx()
	if FX == nil then FX = false pcall(function() local m = IS:FindFirstChild("LabFX") if m then FX = require(m) end end) end
	return FX or nil
end
local function feel()
	if Feel == nil then Feel = false pcall(function() local m = IS:FindFirstChild("ItemFeel") if m then Feel = require(m) end end) end
	return Feel or nil
end

V.TEX = {
	spark = "rbxasset://textures/particles/sparkles_main.dds",
	fire = "rbxasset://textures/particles/fire_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	-- the item lab's uploaded textures (already in this place, LabFX.TEX); fall back to built-ins if LabFX is missing
	glow = "rbxassetid://115262059642167", star = "rbxassetid://124784219008813", streak = "rbxassetid://97065097549905",
	snow = "rbxassetid://74317651776869", puff = "rbxassetid://96133699881625",
}

-- ===================== settings / perf =====================
local mobile = isClient and UIS.TouchEnabled and not UIS.KeyboardEnabled
V.mobile = mobile
V.CAP_EFFECT = mobile and 60 or 90
V.CAP_TOTAL = mobile and 160 or 360
local fpsLow = false
local stats = { live = 0, effects = 0, dropped = 0, emitted = 0, parts = 0 }
V._stats = stats
local function attr(n) return player and player:GetAttribute(n) end
function V.off() return isClient == false or attr("DisableVisualEffects") == true end
local function quality()
	local ok, q = pcall(function() return UserSettings().GameSettings.SavedQualityLevel.Value end)
	return ok and q or 0
end
function V.low()
	if attr("LowDetailMode") == true or attr("ParticleQuality") == "Low" or fpsLow then return true end
	local q = quality()
	return q >= 1 and q <= 3
end
function V.motionOff() return attr("CameraShake") == false or attr("ReducedMotion") == true end
function V.stats() return table.clone(stats) end
if isClient then
	local frames, acc, slow, fast = 0, 0, 0, 0
	RunService.Heartbeat:Connect(function(dt)
		frames += 1 acc += dt
		if acc < 2 then return end
		local fps = frames / acc
		frames, acc = 0, 0
		if fps < 35 then slow += 1 fast = 0 elseif fps > 50 then fast += 1 slow = 0 end
		if slow >= 2 then fpsLow = true elseif fast >= 3 then fpsLow = false end
	end)
end

-- an effect's particle allowance: E = budget(); grant(E, n, life) -> how many of n may be emitted now
-- one moment (everything started in the same ~1/60 s, e.g. a firework's 4 bursts) shares V.CAP_MOMENT particles
V.CAP_MOMENT = mobile and 60 or 120
local moment = { key = -1, left = 0 }
local function budget()
	stats.effects += 1
	return { left = V.CAP_EFFECT * (V.low() and 0.5 or 1) }
end
local function grant(E, n, life)
	n = math.floor(n + 0.5)
	if V.low() then n = math.ceil(n * 0.4) end
	local mk = math.floor(os.clock() * 60)
	if mk ~= moment.key then moment.key = mk moment.left = V.CAP_MOMENT * (V.low() and 0.5 or 1) end
	local room = math.min(E.left, V.CAP_TOTAL - stats.live, moment.left)
	if n > room then stats.dropped += n - math.max(room, 0) n = math.max(0, math.floor(room)) end
	if n <= 0 then return 0 end
	E.left -= n
	moment.left -= n
	stats.live += n
	stats.emitted += n
	task.delay(life or 0.5, function() stats.live = math.max(0, stats.live - n) end)
	return n
end
V._grant, V._budget = grant, budget

-- ===================== instances =====================
local folder
function V.folder()
	if folder and folder.Parent then return folder end
	folder = Workspace:FindFirstChild("SOPItemVFX")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "SOPItemVFX"
		folder.Parent = Workspace
	end
	return folder
end
local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
V.tween = tween
-- vfx3: a global cap on live effect parts (a chaotic round on a phone can't pile up hundreds of neon parts): past it, a new
-- part is made but never parented (invisible, no render cost; callers' "if p.Parent" checks skip their tweens)
V.CAP_PARTS = mobile and 120 or 260
stats.liveParts, stats.partsDropped, stats.maxLiveParts = 0, 0, 0
local function part(props, life)
	if not props.Parent and stats.liveParts >= V.CAP_PARTS * (V.low() and 0.5 or 1) then
		stats.partsDropped += 1
		local q = Instance.new("Part")
		q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false
		for k, v in pairs(props) do if k ~= "Parent" then pcall(function() q[k] = v end) end end
		Debris:AddItem(q, life or 1)
		return q
	end
	stats.liveParts += 1
	if stats.liveParts > stats.maxLiveParts then stats.maxLiveParts = stats.liveParts end
	task.delay(life or 1, function() stats.liveParts = math.max(0, stats.liveParts - 1) end)
	local p = Instance.new("Part")
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	for k, v in pairs(props) do if k ~= "Parent" then p[k] = v end end
	p.Parent = props.Parent or V.folder()
	stats.parts += 1
	Debris:AddItem(p, life or 1)
	return p
end
V.part = part
local function holder(cf, life)
	return part({ Transparency = 1, CFrame = cf, Name = "VFXHolder" }, life)
end
local function seq(a, b) return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) }) end
-- one emitter on h, emits up to o.n (budgeted)
local function emit(h, E, o)
	local life = o.life or 0.4
	local n = grant(E, o.n or 10, life)
	if n <= 0 then return nil end
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = V.TEX[o.tex or "spark"] or o.tex
	pe.Color = ColorSequence.new(o.color or WHITE, o.color2 or o.color or WHITE)
	pe.LightEmission = o.light or 1
	pe.LightInfluence = 0
	pe.Size = o.sizeSeq or seq(o.size or 0.6, o.size1 or 0)
	pe.Transparency = o.transSeq or NumberSequence.new({ NumberSequenceKeypoint.new(0, o.t0 or 0), NumberSequenceKeypoint.new(0.6, math.min(1, (o.t0 or 0) + 0.2)), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(life * 0.55, life)
	pe.Speed = NumberRange.new((o.speed or 20) * (o.speedMin or 0.45), o.speed or 20)
	pe.SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180)
	pe.Drag = o.drag or 5
	pe.Acceleration = o.accel or Vector3.zero
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = NumberRange.new(-(o.rot or 160), o.rot or 160)
	pe.EmissionDirection = Enum.NormalId.Front
	pe.Orientation = o.orient or Enum.ParticleOrientation.FacingCamera
	pe.ZOffset = o.z or 0.5
	if o.squash then pe.Squash = NumberSequence.new(o.squash) end
	pe.Rate = 0
	pe.Enabled = false
	pe.Parent = h
	pe:Emit(n)
	return pe
end
V._emit = emit
-- CFrame.lookAt with a safe up vector (a straight-up / straight-down look with the default up is degenerate)
local function lookAt(pos, dir)
	local u = dir.Unit
	if math.abs(u.Y) > 0.98 then return CFrame.lookAt(pos, pos + u, Vector3.new(1, 0, 0)) end
	return CFrame.lookAt(pos, pos + u)
end
V.lookAt = lookAt
local function cfAt(pos, dir)
	if typeof(dir) == "Vector3" and dir.Magnitude > 0.01 then return lookAt(pos, dir) end
	return CFrame.new(pos)
end
local function okPos(p) return typeof(p) == "Vector3" and p.X == p.X and p.Y == p.Y and p.Z == p.Z and p.Magnitude < 1e6 end
local function hotOf(c) return c:Lerp(WHITE, 0.65) end
local function wr(fn) -- every public effect: client only, settings-aware, never throws into the caller
	return function(...)
		if not isClient or V.off() then return nil end
		local ok, r = pcall(fn, ...)
		if not ok then stats.errors = (stats.errors or 0) + 1 stats.lastError = tostring(r) return nil end
		return r
	end
end

-- ===================== colours =====================
function V.colors(itemId)
	local f = feel()
	local main = (f and f.COLOR and f.COLOR[itemId or ""])
	local lab = labfx()
	local lc = lab and lab.COL and lab.COL[itemId or ""]
	if lc then main = main or lc.main end
	if not main then
		local d = defs()
		local it = d and d.Items and d.Items[itemId or ""]
		main = (it and typeof(it.color) == "Color3") and it.color or nil
	end
	main = main or Color3.fromRGB(255, 220, 120)
	return main, (lc and lc.hot) or hotOf(main)
end

-- ===================== effects =====================
V.flash = wr(function(pos, color, size)
	if not okPos(pos) then return end
	size = size or 1
	color = color or WHITE
	local core = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * (1.0 * size), CFrame = CFrame.new(pos), Color = hotOf(color), Transparency = 0.2 }, 0.4)
	tween(core, 0.14, { Size = Vector3.one * (3 * size), Transparency = 1 })
	local halo = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * (2 * size), CFrame = CFrame.new(pos), Color = color, Transparency = 0.55 }, 0.5)
	halo.Material = Enum.Material.ForceField
	tween(halo, 0.28, { Size = Vector3.one * (6 * size), Transparency = 1 })
	if not V.low() then
		local l = Instance.new("PointLight")
		l.Color = color l.Brightness = 4 + 2 * size l.Range = math.clamp(10 * size, 8, 40) l.Shadows = false
		l.Parent = core
		tween(l, 0.3, { Brightness = 0 })
	end
	return core
end)

V.ring = wr(function(pos, radius, color, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	radius = math.clamp(radius or 4, 0.5, 60)
	local cf = opts.cf
	if not cf and typeof(opts.normal) == "Vector3" and opts.normal.Magnitude > 0.01 then
		cf = lookAt(pos, opts.normal) * CFrame.Angles(math.rad(90), 0, 0)
	end
	cf = cf or CFrame.new(pos)
	local dur = opts.dur or 0.35
	local thick = opts.thick or 0.35
	local lab = labfx()
	local m
	if lab and lab.mesh then
		m = lab.mesh("Ring", Vector3.new(radius * 0.5, thick, radius * 0.5), cf, color or WHITE, opts.t0 or 0.05)
		Debris:AddItem(m, dur + 0.1)
	else -- no lab mesh: a thin neon disc (cylinder lying flat)
		m = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(thick * 0.3, radius * 0.5, radius * 0.5), CFrame = cf * CFrame.Angles(0, 0, math.rad(90)), Color = color or WHITE, Transparency = 0.3 }, dur + 0.1)
	end
	tween(m, dur, { Size = Vector3.new(radius * 2, thick * 0.3, radius * 2), Transparency = 1 }, Enum.EasingStyle.Quart)
	return m
end)

V.burst = wr(function(pos, color, size, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	size = math.clamp(size or 1, 0.2, 5)
	color = color or WHITE
	local hot = opts.hot or hotOf(color)
	local E = opts.E or budget()
	local h = holder(cfAt(pos, opts.dir), 1.4)
	local cone = opts.dir and (opts.spread or 50) or 180
	emit(h, E, { tex = "spark", n = 14 * size, color = hot, color2 = color, size = 0.55 * size, speed = 38 * size, life = 0.32, spread = cone, drag = 7 })
	emit(h, E, { tex = "glow", n = 6 * size, color = color, size = 1.5 * size, speed = 10 * size, life = 0.26, spread = 180, drag = 9, t0 = 0.1 })
	emit(h, E, { tex = "streak", n = 7 * size, color = hot, color2 = color, size = 1.1 * size, speed = 50 * size, life = 0.22, spread = cone, drag = 10,
		orient = Enum.ParticleOrientation.VelocityParallel })
	return h
end)

V.sparks = wr(function(pos, color, n, dir, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	color = color or Color3.fromRGB(255, 200, 90)
	local E = opts.E or budget()
	local h = holder(cfAt(pos, dir or Vector3.new(0, 1, 0)), 2)
	emit(h, E, { tex = "spark", n = n or 12, color = hotOf(color), color2 = color, size = opts.size or 0.35, speed = opts.speed or 34, life = opts.life or 0.7,
		spread = dir and (opts.spread or 60) or 75, drag = 1.5, accel = Vector3.new(0, -60, 0), orient = Enum.ParticleOrientation.VelocityParallel,
		squash = { NumberSequenceKeypoint.new(0, -1.2), NumberSequenceKeypoint.new(1, -0.6) } })
	return h
end)

V.smoke = wr(function(pos, color, size, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	size = size or 1
	local E = opts.E or budget()
	local h = holder(CFrame.new(pos), 2.2)
	emit(h, E, { tex = "smoke", n = opts.n or 7 * size, color = color or Color3.fromRGB(200, 200, 205), size = 2.4 * size, size1 = 4 * size, speed = 9 * size, life = opts.life or 1.1,
		spread = 180, drag = 4, accel = Vector3.new(0, 5, 0), light = 0, t0 = 0.35, rot = 40 })
	return h
end)

V.debris = wr(function(pos, color, n, size, opts)
	if not okPos(pos) or V.low() then return end
	opts = opts or {}
	n = math.clamp(math.floor(n or 6), 0, mobile and 6 or 10)
	n = math.min(n, (mobile and 12 or 28) - (stats.chunks or 0)) -- live chunks cap across all effects
	if n <= 0 then return end
	stats.chunks = (stats.chunks or 0) + n
	task.delay(1.3, function() stats.chunks = math.max(0, (stats.chunks or 0) - n) end)
	size = size or 0.45
	local made = {}
	for i = 1, n do
		local s = size * (0.6 + math.random() * 0.7)
		local p = part({ Size = Vector3.new(s, s, s), CFrame = CFrame.new(pos + Vector3.new(math.random() - 0.5, 0.3, math.random() - 0.5)) * CFrame.Angles(math.random() * 6, math.random() * 6, 0),
			Color = (i % 3 == 0) and hotOf(color or WHITE) or (color or WHITE), Material = (i % 2 == 0) and Enum.Material.Neon or Enum.Material.SmoothPlastic, Name = "VFXChunk" }, 1.3)
		p.Anchored = false
		p.Massless = true
		local a = math.random() * math.pi * 2
		local up = (opts.up or 28) * (0.7 + math.random() * 0.5)
		local out = (opts.out or 16) * (0.5 + math.random() * 0.7)
		p.AssemblyLinearVelocity = Vector3.new(math.cos(a) * out, up, math.sin(a) * out)
		p.AssemblyAngularVelocity = Vector3.new(math.random() * 20 - 10, math.random() * 20 - 10, math.random() * 20 - 10)
		task.delay(0.55, function() if p.Parent then tween(p, 0.6, { Transparency = 1, Size = p.Size * 0.3 }) end end)
		table.insert(made, p)
	end
	return made
end)

V.trail = wr(function(target, color, opts)
	opts = opts or {}
	if typeof(target) ~= "Instance" or not target:IsA("BasePart") then return nil end
	if target:FindFirstChild("VFXTrail") then return target.VFXTrail end
	local w = opts.width or 0.6
	local a0 = Instance.new("Attachment") a0.Name = "VFXTrailA" a0.Position = Vector3.new(0, w / 2, 0) a0.Parent = target
	local a1 = Instance.new("Attachment") a1.Name = "VFXTrailB" a1.Position = Vector3.new(0, -w / 2, 0) a1.Parent = target
	local tr = Instance.new("Trail")
	tr.Name = "VFXTrail"
	tr.Attachment0, tr.Attachment1 = a0, a1
	color = color or WHITE
	tr.Color = ColorSequence.new(hotOf(color), color)
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(1, 1) })
	tr.WidthScale = seq(1, 0.05)
	tr.Lifetime = (V.low() and 0.6 or 1) * (opts.life or 0.28)
	tr.LightEmission = 1
	tr.LightInfluence = 0
	tr.FaceCamera = true
	tr.MinLength = 0.05
	tr.Parent = target
	if opts.sparkle ~= false and not V.low() then -- a few glitter specks shed along the path (continuous, so very low rate)
		local pe = Instance.new("ParticleEmitter")
		pe.Name = "VFXTrailSparkle"
		pe.Texture = V.TEX.spark
		pe.Color = ColorSequence.new(hotOf(color), color)
		pe.LightEmission = 1 pe.LightInfluence = 0
		pe.Size = seq(0.35 * (opts.sparkSize or 1), 0)
		pe.Lifetime = NumberRange.new(0.15, 0.3)
		pe.Speed = NumberRange.new(0.5, 2)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Rate = opts.rate or 22 -- at most ~7 alive at once
		pe.Parent = a0
	end
	return tr
end)

V.muzzle = wr(function(pos, dir, color, size)
	if not okPos(pos) then return end
	size = math.clamp(size or 1, 0.2, 4)
	color = color or WHITE
	local E = budget()
	local d = (typeof(dir) == "Vector3" and dir.Magnitude > 0.01) and dir.Unit or Vector3.new(0, 0, -1)
	local h = holder(lookAt(pos, d), 1)
	emit(h, E, { tex = "streak", n = 8 * size, color = hotOf(color), color2 = color, size = 0.9 * size, speed = 40 * size, life = 0.18, spread = 22, drag = 12,
		orient = Enum.ParticleOrientation.VelocityParallel })
	emit(h, E, { tex = "spark", n = 8 * size, color = hotOf(color), color2 = color, size = 0.4 * size, speed = 26 * size, life = 0.25, spread = 35, drag = 6 })
	emit(h, E, { tex = "glow", n = 3, color = color, size = 1.6 * size, speed = 2, life = 0.14, spread = 10 })
	V.ring(pos + d * 0.6, 1.4 * size, color, { normal = d, dur = 0.18, thick = 0.25 })
	if not V.low() then
		local l = Instance.new("PointLight")
		l.Color = color l.Brightness = 3 l.Range = 9 * size l.Shadows = false l.Parent = h
		tween(l, 0.15, { Brightness = 0 })
	end
	return h
end)

V.charge = function(target, color, opts)
	local noop = function() end
	if not isClient or V.off() then return noop end
	opts = opts or {}
	local base, at
	if typeof(target) == "Instance" and target:IsA("Attachment") and target.Parent and target.Parent:IsA("BasePart") then base, at = target.Parent, target.WorldPosition
	elseif typeof(target) == "Instance" and target:IsA("BasePart") then base, at = target, target.Position + (opts.offset or Vector3.zero)
	else return noop end
	color = color or WHITE
	local sz = math.clamp(opts.size or 1, 0.3, 5)
	-- an invisible ball around the point: particles are born on its surface and fly INWARD to the centre (energy sucked in)
	local orb = Instance.new("Part")
	orb.Name = "VFXChargeOrb"
	orb.Shape = Enum.PartType.Ball
	orb.Size = Vector3.one * (3 * sz)
	orb.Transparency = 1
	orb.CanCollide = false orb.CanQuery = false orb.CanTouch = false orb.CastShadow = false orb.Massless = true
	orb.CFrame = CFrame.new(at)
	if base.Anchored then orb.Anchored = true
	else
		orb.Anchored = false
		local wc = Instance.new("WeldConstraint") wc.Part0 = orb wc.Part1 = base wc.Parent = orb
	end
	orb.Parent = V.folder()
	stats.parts += 1
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "VFXCharge"
	pe.Texture = V.TEX.spark
	pe.Color = ColorSequence.new(color, hotOf(color))
	pe.LightEmission = 1 pe.LightInfluence = 0
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12 * sz), NumberSequenceKeypoint.new(0.7, 0.35 * sz), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.1), NumberSequenceKeypoint.new(1, 0.3) })
	pe.Lifetime = NumberRange.new(0.26, 0.3)
	pe.Speed = NumberRange.new(4.8 * sz, 5.4 * sz) -- radius / lifetime: they arrive at the centre as they die
	pe.SpreadAngle = Vector2.new(0, 0)
	pe.Shape = Enum.ParticleEmitterShape.Sphere
	pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	pe.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	pe.Orientation = Enum.ParticleOrientation.VelocityParallel
	pe.LockedToPart = true
	pe.Rate = V.low() and 14 or 34 -- ~10 alive at once (x2 when full)
	pe.Parent = orb
	local glow = Instance.new("ParticleEmitter")
	glow.Name = "VFXChargeGlow"
	glow.Texture = V.TEX.glow
	glow.Color = ColorSequence.new(color)
	glow.LightEmission = 1 glow.LightInfluence = 0
	glow.Size = seq(0.6 * sz, 1.3 * sz)
	glow.Transparency = seq(0.35, 1)
	glow.Lifetime = NumberRange.new(0.2)
	glow.Speed = NumberRange.new(0)
	glow.Shape = Enum.ParticleEmitterShape.Box
	glow.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	glow.Rate = 10
	glow.LockedToPart = true
	local core = Instance.new("Attachment") core.Name = "VFXChargeCore" core.Parent = orb -- the glow sits at the centre, not over the ball
	glow.Parent = core
	local light
	if not V.low() then
		light = Instance.new("PointLight") light.Color = color light.Brightness = 0.5 light.Range = 6 light.Shadows = false light.Parent = orb
	end
	local t0 = os.clock()
	local done = false
	local function stop(fire)
		if done then return end
		done = true
		pe.Enabled = false glow.Enabled = false
		if light then light.Enabled = false end
		if fire and orb.Parent then V.burst(orb.Position, color, 0.6 * sz) end
		Debris:AddItem(orb, 0.35)
	end
	task.spawn(function() -- it builds: faster and brighter the longer it is held (full at opts.full seconds), gold when full
		local full = math.max(opts.full or 1, 0.05)
		while not done and orb.Parent and base.Parent do
			local k = math.clamp((os.clock() - t0) / full, 0, 1)
			pe.Rate = (V.low() and 14 or 34) * (1 + k)
			if light then light.Brightness = 0.5 + 2.5 * k end
			if k >= 1 and not opts.noFullColor then glow.Color = ColorSequence.new(Color3.fromRGB(255, 215, 90)) end
			if opts.dur and os.clock() - t0 >= opts.dur then break end
			if os.clock() - t0 > 12 then break end -- never leak
			task.wait(0.1)
		end
		stop(false)
	end)
	return stop
end

V.shake = function(intensity, pos, radius)
	if not isClient or V.motionOff() then return false end
	intensity = math.clamp(tonumber(intensity) or 0.4, 0, 1.5)
	if typeof(pos) == "Vector3" then
		local cam = Workspace.CurrentCamera
		local ch = player and player.Character
		local r = ch and ch:FindFirstChild("HumanoidRootPart")
		local from = (r and r.Position) or (cam and cam.Focus.Position)
		if not from then return false end
		local d = (from - pos).Magnitude
		radius = radius or 30
		if d >= radius then return false end
		intensity *= (1 - d / radius)
	end
	if intensity < 0.05 then return false end
	local f = feel()
	if f and f.victimShake then return f.victimShake(intensity) end
	local lab = labfx()
	if lab and lab.shake then lab.shake(intensity, 0.14) return true end
	return false
end

V.sound = function(name, at, vol, pitch)
	if not isClient then return nil end
	local lab = labfx()
	if lab and lab.sound then
		local ok, s = pcall(lab.sound, name, at, vol, pitch)
		return ok and s or nil
	end
	return nil
end

V.hitFeedback = wr(function(model, color, power)
	if typeof(model) ~= "Instance" then return end
	local root = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChildWhichIsA("BasePart")
	if not root then return end
	color = color or WHITE
	local f = feel()
	if f and f.flash and not V.low() then pcall(f.flash, model, WHITE, 0.12) end
	local big = (tonumber(power) or 0) >= 45
	V.ring(root.Position - Vector3.new(0, 0.4, 0), big and 4.2 or 3, color, { dur = 0.25, thick = 0.3 })
	local E = budget()
	local h = holder(CFrame.new(root.Position), 1)
	emit(h, E, { tex = "star", n = big and 10 or 6, color = hotOf(color), color2 = color, size = 0.7, speed = 18, life = 0.35, spread = 180, drag = 6 })
end)

local WEIGHT = {
	light = { size = 0.9, ring = 2.8, shake = 0.15, debris = 0, sparks = 8, rays = 6 },
	medium = { size = 1.2, ring = 4, shake = 0.3, debris = 3, sparks = 12, rays = 8 },
	heavy = { size = 1.55, ring = 5.5, shake = 0.55, debris = 5, sparks = 16, rays = 10 },
	huge = { size = 2, ring = 7.5, shake = 0.8, debris = 7, sparks = 22, rays = 12 },
}
V.WEIGHT = WEIGHT
V.impact = wr(function(pos, color, weight, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	local w = WEIGHT[weight or "medium"] or WEIGHT.medium
	color = color or WHITE
	local E = budget()
	V.flash(pos, color, w.size * 0.5)
	V.rays(pos, color, w.size * 0.8, { E = E, n = w.rays })
	V.burst(pos, color, w.size, { E = E, dir = opts.dir })
	V.ring(pos, w.ring, color, { normal = opts.dir, dur = 0.3, thick = 0.4 })
	if w.sparks > 0 then V.sparks(pos, color, w.sparks * 0.6, opts.dir and opts.dir + Vector3.new(0, 0.6, 0), { E = E }) end
	if w.debris > 0 and opts.debris ~= false then V.debris(pos, opts.debrisColor or color, w.debris, 0.35 + 0.1 * w.size) end
	if opts.shake ~= false then V.shake(w.shake * (opts.shakeMul or 1), pos, opts.shakeRadius or 22) end
end)

V.shockwave = wr(function(pos, radius, color, dir)
	if not okPos(pos) then return end
	radius = radius or 8
	color = color or WHITE
	V.ring(pos, radius, color, { dur = 0.4, thick = 0.6 })
	V.ring(pos + Vector3.new(0, 0.25, 0), radius * 0.6, hotOf(color), { dur = 0.28, thick = 0.35 })
	if typeof(dir) == "Vector3" and dir.Magnitude > 0.01 then
		V.ring(pos + Vector3.new(0, 2, 0), radius * 0.45, color, { normal = dir, dur = 0.3, thick = 0.3 })
	end
	local dome = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * radius * 0.4, CFrame = CFrame.new(pos), Color = color, Transparency = 0.6, Material = Enum.Material.ForceField }, 0.5)
	tween(dome, 0.35, { Size = Vector3.one * radius * 1.6, Transparency = 1 })
end)

V.explosion = wr(function(pos, radius, color, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	radius = math.clamp(radius or 8, 2, 40)
	color = color or Color3.fromRGB(255, 130, 40)
	local s = math.clamp(radius / 8, 0.6, 2.2)
	local E = budget()
	V.flash(pos, color, s * 1.3)
	V.shockwave(pos - Vector3.new(0, opts.groundDrop or 0, 0), radius * 1.1, color)
	local h = holder(CFrame.new(pos), 2.2)
	emit(h, E, { tex = opts.fire == false and "glow" or "fire", n = 14 * s, color = hotOf(color), color2 = color, size = 2.6 * s, size1 = 0.5, speed = 22 * s, life = 0.45, spread = 180, drag = 5, accel = Vector3.new(0, 14, 0) })
	emit(h, E, { tex = "spark", n = 16 * s, color = hotOf(color), color2 = color, size = 0.5, speed = 60 * s, life = 0.5, spread = 180, drag = 3, accel = Vector3.new(0, -40, 0),
		orient = Enum.ParticleOrientation.VelocityParallel })
	emit(h, E, { tex = "smoke", n = 8 * s, color = opts.smoke or Color3.fromRGB(70, 66, 72), size = 3 * s, size1 = 6 * s, speed = 10 * s, life = 1.2, spread = 180, drag = 3, accel = Vector3.new(0, 7, 0), light = 0, t0 = 0.3, rot = 40 })
	if opts.fire ~= false then
		local col = holder(lookAt(pos, Vector3.new(0, 1, 0)), 2)
		emit(col, E, { tex = "fire", n = 8 * s, color = hotOf(color), color2 = color, size = 3 * s, size1 = 1, speed = 26 * s, life = 0.55, spread = 18, drag = 4, accel = Vector3.new(0, 10, 0) })
	end
	V.rays(pos, color, s, { E = E, n = 12 })
	task.delay(0.08, function() V.ring(pos, radius * 1.6, hotOf(color), { dur = 0.45, thick = 0.3 }) end)
	V.debris(pos, opts.debrisColor or color, 6 + math.floor(2 * s), 0.6 * s, { up = 40, out = 22 * s })
	V.shake(opts.shake or (0.5 + 0.3 * s), pos, radius * 3.5)
end)

-- anime impact lines: a few thick bright streaks shooting straight out of the hit point (very readable, cheap)
V.rays = wr(function(pos, color, size, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	size = math.clamp(size or 1, 0.3, 4)
	local E = opts.E or budget()
	local h = holder(cfAt(pos, opts.dir), 0.8)
	emit(h, E, { tex = "streak", n = (opts.n or 9) * math.min(size, 1.6), color = WHITE, color2 = color or WHITE, size = 2.2 * size, size1 = 0.4 * size,
		speed = 70 * size, speedMin = 0.8, life = 0.14, spread = opts.dir and (opts.spread or 70) or 180, drag = 14,
		orient = Enum.ParticleOrientation.VelocityParallel, squash = { NumberSequenceKeypoint.new(0, -2.5), NumberSequenceKeypoint.new(1, -1.2) } })
	return h
end)

-- ground cracks: thin neon lines radiating over the floor from pos that flash and fade (slams, crashes, big landings)
V.cracks = wr(function(pos, radius, color, n)
	if not okPos(pos) then return end
	radius = math.clamp(radius or 6, 1, 30)
	n = math.clamp(n or 7, 3, mobile and 6 or 9)
	color = color or WHITE
	local a0 = math.random() * math.pi * 2
	for i = 1, n do
		local a = a0 + (i / n) * math.pi * 2 + (math.random() - 0.5) * 0.4
		local len = radius * (0.55 + math.random() * 0.45)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local mid = pos + dir * (len / 2) + Vector3.new(0, 0.06, 0)
		local p = part({ Size = Vector3.new(0.22, 0.08, len), CFrame = CFrame.lookAt(mid, mid + dir), Color = hotOf(color), Transparency = 0.05, Name = "VFXCrack" }, 0.9)
		tween(p, 0.12, { Color = color })
		task.delay(0.25, function() if p.Parent then tween(p, 0.5, { Transparency = 1, Size = Vector3.new(0.05, 0.05, len) }) end end)
	end
end)

-- a straight energy beam a -> b (neon core + colour glow) that flashes and thins out
V.beam = wr(function(a, b, color, width, dur)
	if not okPos(a) or not okPos(b) then return end
	local d = (b - a).Magnitude
	if d < 0.05 or d > 600 then return end
	width = width or 0.35
	dur = dur or 0.18
	color = color or WHITE
	local cf = lookAt((a + b) / 2, b - a)
	local core = part({ Size = Vector3.new(width * 0.45, width * 0.45, d), CFrame = cf, Color = hotOf(color), Transparency = 0 }, dur + 0.1)
	local glow = part({ Size = Vector3.new(width * 1.6, width * 1.6, d), CFrame = cf, Color = color, Transparency = 0.45 }, dur + 0.1)
	tween(core, dur, { Size = Vector3.new(0.02, 0.02, d), Transparency = 1 })
	tween(glow, dur, { Size = Vector3.new(0.05, 0.05, d), Transparency = 1 })
	return core
end)

-- a short ground-dust puff + ring where something lands / launches
V.dust = wr(function(pos, color, size)
	if not okPos(pos) then return end
	size = size or 1
	local E = budget()
	local h = holder(lookAt(pos, Vector3.new(0, 1, 0)), 1.6)
	emit(h, E, { tex = "smoke", n = 8 * size, color = color or Color3.fromRGB(220, 215, 205), size = 1.4 * size, size1 = 3 * size, speed = 14 * size, life = 0.7, spread = 85, drag = 6, light = 0, t0 = 0.3, rot = 60 })
	V.ring(pos + Vector3.new(0, 0.1, 0), 3.2 * size, color or WHITE, { dur = 0.3, thick = 0.25 })
end)


-- ===================== feel2 r2 (Nov 2 2026): signature-moment shapes =====================
-- So each item's big moment has its OWN look (not the same burst recoloured): crystal shards, ground spikes, a forked
-- lightning bolt, a comic POW star, an inward vortex, a crescent slash, confetti, bubbles, feathers, a squashy splat and a
-- collapsing ring. Same rules as everything above: client only, never throws, particles budgeted, parts capped
-- (8 on phones / 11 on PC per call, half in low mode), everything removed by Debris within ~1.5 s.
V.VERSION = "ovnB-vfx3-2"
local function pcap(n)
	local c = mobile and n or math.floor(n * 1.4)
	if V.low() then c = math.max(2, math.floor(c * 0.5)) end
	return c
end
V._pcap = pcap
local function camFacing(pos)
	local cam = Workspace.CurrentCamera
	local f = cam and (cam.CFrame.Position - pos) or Vector3.new(0, 0, 1)
	if f.Magnitude < 0.01 then f = Vector3.new(0, 0, 1) end
	return lookAt(pos, f)
end
V.camFacing = camFacing

-- crystal / ice / glass shards flying out and tumbling (FreezeRay, MirrorDecoy, Hookshot clamp)
V.shards = wr(function(pos, color, n, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	color = color or WHITE
	local s = opts.size or 1
	n = math.min(pcap(opts.max or 8), math.max(1, math.floor(n or 8)))
	local mat = opts.glass and Enum.Material.Glass or Enum.Material.Neon
	local a0 = math.random() * math.pi * 2
	for i = 1, n do
		local a = a0 + (i / n) * math.pi * 2 + (math.random() - 0.5) * 0.5
		local dir = Vector3.new(math.cos(a), (opts.up or 0.45) * (0.3 + math.random()), math.sin(a)).Unit
		if typeof(opts.dir) == "Vector3" and opts.dir.Magnitude > 0.01 then dir = (dir * 0.7 + opts.dir.Unit).Unit end
		local len = s * (0.9 + math.random() * 0.9)
		local w = s * (0.16 + math.random() * 0.12)
		local p = part({ Size = Vector3.new(w, w * 0.6, len), CFrame = lookAt(pos, dir), Color = (i % 2 == 0) and hotOf(color) or color,
			Transparency = opts.glass and 0.25 or 0.05, Material = mat, Name = "VFXShard" }, 0.9)
		local fly = (opts.dist or 6) * s * (0.6 + math.random() * 0.6)
		local endPos = pos + dir * fly + Vector3.new(0, -fly * 0.25, 0)
		tween(p, 0.55, { CFrame = lookAt(endPos, dir) * CFrame.Angles(math.random() * 3, math.random() * 3, 0), Transparency = 1, Size = Vector3.new(w * 0.4, w * 0.3, len * 0.5) })
	end
end)

-- crystal spikes erupting out of the floor in a ring, holding a beat, then sinking (FrostAxe, MagmaWrench)
V.spikes = wr(function(pos, color, n, radius, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	color = color or WHITE
	radius = math.clamp(radius or 3, 0.5, 20)
	n = math.min(pcap(opts.max or 7), math.max(1, math.floor(n or 7)))
	local h0 = opts.height or 3.2
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + math.random() * 0.4
		local r = radius * (0.55 + math.random() * 0.45)
		local base = pos + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local tilt = CFrame.Angles(math.rad(-12 + math.random() * 24), 0, math.rad(-18 + math.random() * 36))
		local hh = h0 * (0.6 + math.random() * 0.6)
		local w = 0.35 + math.random() * 0.35
		local cf0 = CFrame.new(base) * tilt
		local p = part({ Size = Vector3.new(w, 0.1, w), CFrame = cf0, Color = (i % 2 == 0) and hotOf(color) or color, Transparency = 0.1,
			Material = opts.glass and Enum.Material.Glass or Enum.Material.Neon, Name = "VFXSpike" }, 1.3)
		tween(p, 0.09, { Size = Vector3.new(w, hh, w), CFrame = cf0 * CFrame.new(0, hh / 2, 0) }, Enum.EasingStyle.Back)
		task.delay(0.45 + math.random() * 0.1, function()
			if p.Parent then tween(p, 0.35, { Size = Vector3.new(w * 0.4, 0.1, w * 0.4), CFrame = cf0, Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
		end)
	end
end)

-- a forked lightning bolt a -> b: jagged neon segments that flicker twice and fade (ThunderBat)
V.bolt = wr(function(a, b, color, opts)
	if not okPos(a) or not okPos(b) then return end
	opts = opts or {}
	color = color or Color3.fromRGB(140, 200, 255)
	local d = b - a
	if d.Magnitude < 0.5 or d.Magnitude > 400 then return end
	local segs = math.min(pcap(opts.segs or 7), 9)
	local side = d:Cross(Vector3.new(0, 1, 0))
	if side.Magnitude < 0.01 then side = Vector3.new(1, 0, 0) end
	side = side.Unit
	local side2 = d.Unit:Cross(side).Unit
	local jag = math.min(d.Magnitude * 0.08, 3) * (opts.jag or 1)
	local pts = { a }
	for i = 1, segs - 1 do
		local t = i / segs
		table.insert(pts, a + d * t + side * (math.random() - 0.5) * 2 * jag + side2 * (math.random() - 0.5) * 2 * jag)
	end
	table.insert(pts, b)
	local made = {}
	local w = opts.width or 0.32
	for i = 1, #pts - 1 do
		local p0, p1 = pts[i], pts[i + 1]
		local len = (p1 - p0).Magnitude
		local p = part({ Size = Vector3.new(w, w, len + w), CFrame = lookAt((p0 + p1) / 2, p1 - p0), Color = hotOf(color), Transparency = 0, Name = "VFXBolt" }, 0.6)
		table.insert(made, p)
	end
	-- one short fork off the middle
	if not V.low() and #pts >= 4 then
		local m = pts[math.floor(#pts / 2)]
		local fe = m + (side * (math.random() > 0.5 and 1 or -1) + d.Unit * 0.6).Unit * math.min(d.Magnitude * 0.25, 8)
		local len = (fe - m).Magnitude
		table.insert(made, part({ Size = Vector3.new(w * 0.7, w * 0.7, len), CFrame = lookAt((m + fe) / 2, fe - m), Color = color, Transparency = 0.1, Name = "VFXBolt" }, 0.6))
	end
	task.spawn(function()
		for k = 1, 2 do
			task.wait(0.04)
			for _, p in ipairs(made) do if p.Parent then p.Transparency = 0.85 end end
			task.wait(0.03)
			for _, p in ipairs(made) do if p.Parent then p.Transparency = 0 p.Color = (k == 2) and color or hotOf(color) end end
		end
		for _, p in ipairs(made) do if p.Parent then tween(p, 0.22, { Transparency = 1, Size = Vector3.new(0.05, 0.05, p.Size.Z) }) end end
	end)
end)

-- a comic "POW" star facing the camera: spikes that punch out, spin a little and pop (SpringGlove, BananaPeel, SlamHammer)
V.pow = wr(function(pos, color, size, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	size = math.clamp(size or 1, 0.3, 3)
	color = color or Color3.fromRGB(255, 220, 60)
	local n = math.min(pcap(opts.points or 6), 8)
	local cf = camFacing(pos)
	local a0 = math.random() * math.pi
	for i = 1, n do
		local a = a0 + (i / n) * math.pi * 2
		local len = size * ((i % 2 == 0) and 2.2 or 1.5)
		local dir = cf:VectorToWorldSpace(Vector3.new(math.cos(a), math.sin(a), 0))
		local p = part({ Size = Vector3.new(0.5 * size, 0.12, 0.2), CFrame = lookAt(pos + dir * 0.4 * size, dir), Color = (i % 2 == 0) and color or WHITE, Transparency = 0, Name = "VFXPow" }, 0.6)
		local e = pos + dir * (len * 0.5 + 0.8 * size)
		tween(p, 0.1, { Size = Vector3.new(0.5 * size, 0.12, len), CFrame = lookAt(e, dir) }, Enum.EasingStyle.Back)
		task.delay(0.14, function() if p.Parent then tween(p, 0.2, { Size = Vector3.new(0.05, 0.05, len * 0.3), Transparency = 1, CFrame = lookAt(e + dir * len * 0.4, dir) }) end end)
	end
	local core = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.6 * size, CFrame = CFrame.new(pos), Color = WHITE, Transparency = 0 }, 0.4)
	tween(core, 0.16, { Size = Vector3.one * 2.4 * size, Transparency = 1 })
end)

-- dizzy stars circling a point (a head) for `dur` s (BananaPeel slip, SlamHammer bonk). Tween legs (no per-frame script):
-- each 0.12 s leg re-reads the head, so the ring follows them while they fly.
V.dizzy = wr(function(at, color, dur, opts)
	opts = opts or {}
	local n = math.min(pcap(opts.n or 4), 5)
	dur = math.clamp(dur or 1.2, 0.2, 3)
	local function centre()
		if typeof(at) == "Instance" then return at.Parent and at.Position or nil end
		return okPos(at) and at or nil
	end
	local c0 = centre()
	if not c0 then return end
	local LEG = 0.12
	local legs = math.floor(dur / LEG)
	for i = 1, n do
		local ph = (i / n) * math.pi * 2
		local function spot(c, k) local a = ph + k * LEG * 7 return CFrame.new(c + Vector3.new(math.cos(a) * 1.3, 1.4 + math.sin(k + i) * 0.15, math.sin(a) * 1.3)) end
		local s = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.45, CFrame = spot(c0, 0), Color = (i % 2 == 0) and WHITE or (color or Color3.fromRGB(255, 225, 90)), Transparency = 0, Name = "VFXDizzy" }, dur + 0.5)
		task.spawn(function()
			for k = 1, legs do
				local c = centre()
				if not c or not s.Parent then break end
				tween(s, LEG, { CFrame = spot(c, k) }, Enum.EasingStyle.Linear)
				task.wait(LEG)
			end
			if s.Parent then tween(s, 0.2, { Transparency = 1, Size = Vector3.one * 0.1 }) end
		end)
	end
end)

-- sparks / motes spiralling INTO a point over `dur` s, then (opts.pop ~= false) a dark pop (BlackHoleBomb). Tween legs, no per-frame script.
V.vortex = wr(function(pos, color, radius, dur, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	radius = math.clamp(radius or 8, 1, 40)
	dur = math.clamp(dur or 0.6, 0.15, 3)
	color = color or Color3.fromRGB(150, 90, 255)
	local n = math.min(pcap(opts.n or 7), 10)
	local LEGS = 5
	for i = 1, n do
		local a0 = (i / n) * math.pi * 2
		local r0 = radius * (0.75 + math.random() * 0.35)
		local y0 = (math.random() - 0.3) * radius * 0.35
		local function at(t) local k = 1 - t * t local a = a0 + t * 9 return CFrame.new(pos + Vector3.new(math.cos(a) * r0 * k, y0 * k, math.sin(a) * r0 * k)) end
		local m = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.3, CFrame = at(0), Color = (i % 2 == 0) and hotOf(color) or color, Transparency = 0.1, Name = "VFXMote" }, dur + 0.3)
		task.spawn(function()
			for L = 1, LEGS do
				if not m.Parent then return end
				local t = L / LEGS
				tween(m, dur / LEGS, { CFrame = at(t), Size = Vector3.one * (0.3 + 0.5 * t) }, Enum.EasingStyle.Linear)
				task.wait(dur / LEGS)
			end
			if m.Parent then m:Destroy() end
		end)
	end
	if opts.pop ~= false then
		task.delay(dur, function()
			local core = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 1.2, CFrame = CFrame.new(pos), Color = Color3.fromRGB(12, 6, 24), Transparency = 0, Material = Enum.Material.SmoothPlastic }, 0.6)
			tween(core, 0.25, { Size = Vector3.one * radius * 0.5, Transparency = 1 })
		end)
	end
end)

-- a ring that starts wide and COLLAPSES inward (implosions, gravity wells)
V.collapse = wr(function(pos, radius, color, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	radius = math.clamp(radius or 6, 0.5, 60)
	local dur = opts.dur or 0.4
	local thick = opts.thick or 0.45
	local cf = CFrame.new(pos)
	local lab = labfx()
	local m
	if lab and lab.mesh then
		m = lab.mesh("Ring", Vector3.new(radius * 2, thick, radius * 2), cf, color or WHITE, 0.1)
		Debris:AddItem(m, dur + 0.1)
	else
		m = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(thick * 0.3, radius * 2, radius * 2), CFrame = cf * CFrame.Angles(0, 0, math.rad(90)), Color = color or WHITE, Transparency = 0.3 }, dur + 0.1)
	end
	tween(m, dur, { Size = (lab and lab.mesh) and Vector3.new(0.2, thick * 0.3, 0.2) or Vector3.new(thick * 0.3, 0.2, 0.2), Transparency = 0.6 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	return m
end)

-- a crescent slash: neon arc segments that sweep across in ~0.08 s and fade (WindSword, ShadowKnife, FrostAxe)
V.slash = wr(function(pos, dir, color, size, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	size = math.clamp(size or 1, 0.3, 3)
	color = color or WHITE
	local fwd = (typeof(dir) == "Vector3" and dir.Magnitude > 0.01) and dir.Unit or Vector3.new(0, 0, -1)
	local base = lookAt(pos, fwd) * CFrame.Angles(0, 0, math.rad(opts.roll or (math.random() * 60 - 30)))
	local n = math.min(pcap(opts.segs or 8), 11)
	local R = 3 * size
	local arc = math.rad(opts.arc or 150)
	for i = 1, n do
		local a2 = -arc / 2 + arc * i / n
		local a1 = -arc / 2 + arc * (i - 1) / n
		local p0 = base:PointToWorldSpace(Vector3.new(math.sin(a1) * R, 0, -math.cos(a1) * R + R * 0.6))
		local p1 = base:PointToWorldSpace(Vector3.new(math.sin(a2) * R, 0, -math.cos(a2) * R + R * 0.6))
		local thick = 0.35 * size * math.sin(math.pi * (i - 0.5) / n) + 0.06
		local mid = (p0 + p1) / 2
		local out = (mid - pos)
		out = out.Magnitude > 0.01 and out.Unit or fwd
		task.delay((i - 1) * (0.08 / n), function() -- each segment appears in turn: the sweep
			local seg = part({ Size = Vector3.new(thick, 0.1, (p1 - p0).Magnitude + 0.05), CFrame = lookAt(mid, p1 - p0), Color = hotOf(color), Transparency = 0, Name = "VFXSlash" }, 0.6)
			tween(seg, 0.08, { Color = color })
			task.delay(0.06, function() if seg.Parent then tween(seg, 0.22, { Transparency = 1, CFrame = seg.CFrame + out * 1.2 * size, Size = Vector3.new(0.04, 0.04, seg.Size.Z) }) end end)
		end)
	end
end)

-- confetti: three colours of flakes that burst up and flutter down (FireworkRocket)
V.confetti = wr(function(pos, n, colors)
	if not okPos(pos) then return end
	colors = colors or { Color3.fromRGB(255, 80, 120), Color3.fromRGB(80, 210, 255), Color3.fromRGB(255, 225, 70) }
	local E = budget()
	local h = holder(CFrame.new(pos), 2.2)
	local each = (n or 24) / #colors
	for _, c in ipairs(colors) do
		emit(h, E, { tex = "glow", n = each, color = c, size = 0.45, size1 = 0.35, speed = 30, life = 1.6, spread = 180, drag = 2.5, accel = Vector3.new(0, -14, 0), rot = 400, light = 0.6,
			squash = { NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(0.5, -1.5), NumberSequenceKeypoint.new(1, 1.5) } })
	end
end)

-- soap bubbles that pop out and float up wobbling (BubbleWand, TurboSoda fizz)
V.bubbles = wr(function(pos, color, n, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	local E = opts.E or budget()
	local h = holder(CFrame.new(pos), 2)
	emit(h, E, { tex = "glow", n = n or 12, color = WHITE, color2 = color or Color3.fromRGB(170, 230, 255), size = opts.size or 0.9, size1 = (opts.size or 0.9) * 1.4,
		speed = opts.speed or 12, life = opts.life or 1.1, spread = 180, drag = 3, accel = Vector3.new(0, opts.rise or 6, 0), light = 0.35, t0 = 0.25, rot = 30 })
	emit(h, E, { tex = "spark", n = (n or 12) * 0.5, color = WHITE, size = 0.35, speed = 16, life = 0.3, spread = 180, drag = 8 })
end)

-- feathers drifting down slowly, tumbling (PhoenixFeather)
V.feathers = wr(function(pos, color, n)
	if not okPos(pos) then return end
	local E = budget()
	local h = holder(CFrame.new(pos), 2.6)
	emit(h, E, { tex = "streak", n = n or 8, color = hotOf(color or Color3.fromRGB(255, 150, 60)), color2 = color, size = 0.9, size1 = 0.7, speed = 9, life = 1.8, spread = 180, drag = 4,
		accel = Vector3.new(0, -3, 0), rot = 220, light = 0.7, t0 = 0.1 })
end)

-- a squashy splat on a surface: a disc that slaps out and wobbles, plus droplets (JellyWall, BananaPeel, RubberBall)
V.splat = wr(function(pos, color, size, normal, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	size = math.clamp(size or 1, 0.3, 4)
	color = color or Color3.fromRGB(120, 230, 120)
	local n = (typeof(normal) == "Vector3" and normal.Magnitude > 0.01) and normal.Unit or Vector3.new(0, 1, 0)
	-- cylinder axis (X) along the normal, built explicitly (vfx3: no lookAt special case for a straight-up normal)
	local tq = math.abs(n.Y) < 0.9 and Vector3.new(0, 1, 0) or Vector3.new(1, 0, 0)
	local cf = CFrame.fromMatrix(pos + n * 0.05, n, n:Cross(tq).Unit)
	local disc = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.15, 0.4 * size, 0.4 * size), CFrame = cf, Color = color, Transparency = 0.15,
		Material = opts.mat or Enum.Material.SmoothPlastic, Name = "VFXSplat" }, 1.2)
	tween(disc, 0.12, { Size = Vector3.new(0.12, 3.4 * size, 3.4 * size) }, Enum.EasingStyle.Back)
	task.delay(0.12, function() if disc.Parent then tween(disc, 0.14, { Size = Vector3.new(0.12, 2.6 * size, 2.9 * size) }, Enum.EasingStyle.Sine) end end)
	task.delay(0.3, function() if disc.Parent then tween(disc, 0.6, { Size = Vector3.new(0.05, 2.2 * size, 2.2 * size), Transparency = 1 }) end end)
	local drops = (opts.drops == 0) and 0 or math.min(pcap(opts.drops or 6), 8)
	local side = n:Cross(Vector3.new(0, 1, 0))
	if side.Magnitude < 0.01 then side = Vector3.new(1, 0, 0) end
	side = side.Unit
	local side2 = n:Cross(side).Unit
	for i = 1, drops do
		local a = (i / drops) * math.pi * 2 + math.random() * 0.4
		local out = side * math.cos(a) + side2 * math.sin(a)
		local d = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * (0.35 + math.random() * 0.25) * size, CFrame = CFrame.new(pos + n * 0.3), Color = (i % 2 == 0) and hotOf(color) or color,
			Transparency = 0.1, Material = opts.mat or Enum.Material.SmoothPlastic, Name = "VFXDrop" }, 0.9)
		local mid = pos + n * 1.6 * size + out * 1.8 * size
		local fin = pos + out * 3.2 * size - Vector3.new(0, 1.2 * size, 0)
		tween(d, 0.18, { CFrame = CFrame.new(mid) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		task.delay(0.18, function() if d.Parent then tween(d, 0.3, { CFrame = CFrame.new(fin), Transparency = 1, Size = d.Size * 0.5 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end end)
	end
end)

-- a shield dome that pulses out from a point (Shield block, Wind Sword parry)
V.dome = wr(function(pos, color, size, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	size = math.clamp(size or 1, 0.3, 4)
	local d = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2 * size, CFrame = CFrame.new(pos), Color = color or WHITE, Transparency = 0.25, Material = Enum.Material.ForceField, Name = "VFXDome" }, 0.7)
	tween(d, 0.35, { Size = Vector3.one * 6.5 * size, Transparency = 1 })
	local hexes = math.min(pcap(opts.n or 6), 8)
	for i = 1, hexes do
		local dir = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5)
		dir = dir.Magnitude > 0.01 and dir.Unit or Vector3.new(0, 1, 0)
		local p = part({ Size = Vector3.new(0.9, 0.08, 0.9) * size, CFrame = lookAt(pos + dir * 2 * size, dir) * CFrame.Angles(math.rad(90), 0, math.rad(45)), Color = hotOf(color or WHITE), Transparency = 0.1, Name = "VFXHex" }, 0.6)
		tween(p, 0.32, { CFrame = p.CFrame + dir * 1.6 * size, Transparency = 1 })
	end
end)

-- a column of rings rising up (LaunchPad, spring launches)
V.ringColumn = wr(function(pos, color, n, height, opts)
	if not okPos(pos) then return end
	opts = opts or {}
	n = math.min(pcap(n or 4), 5)
	height = height or 10
	for i = 1, n do
		task.delay((i - 1) * 0.05, function()
			local r = (opts.radius or 3) * (1 - (i - 1) * 0.15)
			local m = V.ring(pos + Vector3.new(0, 0.3, 0), r, (i % 2 == 0) and hotOf(color or WHITE) or color, { dur = 0.45, thick = 0.3 })
			if m and m.Parent then
				local cf = m.CFrame
				tween(m, 0.45, { CFrame = cf + Vector3.new(0, height * (0.4 + 0.6 * i / n), 0) })
			end
		end)
	end
end)

return V
````

## s0064-part-1

Path: `ReplicatedStorage/ItemSystem/ItemVFXData.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `21c7b04435548cb6ec82b068e53d6d640fdd35481a5c33c8a014c85ab6eee2c8`.

````lua
-- ItemVFXData. Pure timings and shape lists for the 20 item effects.
-- The Roblox player is ItemVFX_Roster20 (ModuleScript). This file is what the Lune tests check.
-- Snap is 1–2 frames (~0.06 s). Dissipation is a shrink, at least 0.5 s.
-- Marked strikes (meteor) warn longer than the usual 0.2–0.5 s anticipation so you can leave the circle.
local M = {}

M.SNAP = 0.06
M.HOLD = 0.08
M.DISSIPATE = 0.55

local function comp(anticipation, shapes, palette, marked)
	return {
		anticipation = anticipation,
		snap = M.SNAP,
		hold = M.HOLD,
		dissipate = M.DISSIPATE,
		shapes = shapes,
		palette = palette,
		marked = marked == true,
		cast = shapes[1],
		impact = "flash",
		ending = "shrink",
	}
end

-- shapes: the first entries are meshes (volume). "sparks" / "embers" are the particle accents.
M.COMPOSITIONS = {
	bonk = comp(0.28, { "smash", "crack", "debris", "flash", "sparks" }, "orange-cyan", false),
	boom = comp(0.5, { "dome", "ring", "debris", "flash", "embers" }, "crimson-gold", false),
	glove = comp(0.22, { "glove", "disc", "debris", "flash", "sparks" }, "red-gold", false),
	thunder = comp(0.24, { "bolt", "rune", "debris", "flash", "sparks" }, "cyan-gold", false),
	stomp = comp(0.42, { "ring", "pillars", "debris", "flash", "sparks" }, "yellow-orange", false),
	rocket = comp(0.2, { "flames", "scorch", "debris", "flash", "embers" }, "white-orange", false),
	grapple = comp(0.2, { "rope", "rune", "debris", "flash", "sparks" }, "teal-gold", false),
	bounce = comp(0.2, { "coil", "ring", "debris", "flash", "sparks" }, "pink-yellow", false),
	blink = comp(0.2, { "crystals", "rune", "debris", "flash", "sparks" }, "purple-gold", false),
	banana = comp(0.2, { "peel", "ribbons", "debris", "flash", "sparks" }, "yellow-brown", false),
	snap = comp(0.6, { "jaws", "ring", "debris", "flash", "sparks" }, "steel-red", false),
	spring = comp(0.35, { "coil", "ring", "debris", "flash", "sparks" }, "purple-yellow", false),
	fake = comp(0.2, { "crate", "dome", "debris", "flash", "embers" }, "gold-pink", false),
	giant = comp(0.25, { "rune", "droplets", "flash", "sparks" }, "toxic-green", false),
	bubble = comp(0.2, { "bubble", "ring", "debris", "flash", "sparks" }, "cyan-white", false),
	speed = comp(0.2, { "lines", "ticks", "debris", "flash", "sparks" }, "red-cyan", false),
	wings = comp(0.3, { "wings", "rings", "debris", "flash", "sparks" }, "white-gold", false),
	wall = comp(0.25, { "bricks", "rune", "debris", "flash", "sparks" }, "ice-cyan", false),
	meteor = comp(1.2, { "meteor", "cracks", "debris", "flash", "embers" }, "lava-gold", true),
	fan = comp(0.25, { "funnel", "cubes", "ring", "flash", "sparks" }, "toxic-green", false),
}

function M.get(name)
	return M.COMPOSITIONS[name]
end

function M.timingOk(comp)
	if type(comp) ~= "table" then return false end
	if comp.snap ~= M.SNAP then return false end
	if comp.dissipate < 0.5 then return false end
	if comp.marked then
		if comp.anticipation < 1.0 then return false end
	elseif comp.anticipation < 0.2 or comp.anticipation > 0.8 then
		return false
	end
	if type(comp.shapes) ~= "table" or #comp.shapes < 3 then return false end
	if type(comp.cast) ~= "string" or type(comp.impact) ~= "string" or type(comp.ending) ~= "string" then
		return false
	end
	return true
end

return M
````

## s0065-part-1

Path: `ReplicatedStorage/ItemSystem/ItemVFXNew.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `63e9c07c4bea2a924dad02d14f9ccccba60393aa5e0dac9da854913cd6911bb9`.

````lua
-- ItemVFXNew (ReplicatedStorage.ItemSystem, ModuleScript) - overnight job B, lane vfx3, Nov 2 2026.
-- The owner (Nov 1): "work on the effects and improve the vfx of every item to make it crazier". This adds ONE distinct
-- signature moment to each of tonight's new items (lanes itemsM/itemsM2 = movement, itemsC/itemsC2 = combat + unique), on top
-- of the looks their own clients (MovementItemsClient / CombatItemsClient) already draw. LOOK ONLY: it listens to the same
-- LabItemsFX broadcasts the servers already send (through ItemVFXBoost's dispatcher, Boost.LabH), sends nothing, changes no
-- number, and every part it makes is local, budgeted by ItemVFX (8 parts/call phones, 11 PC, half in low mode; 60 particles per
-- moment on phones) and gone in ~1.5 s. Settings > Disable Visual Effects = none of it; Camera Shake off / Reduced Motion = no
-- shake; low mode = fewer layers. Nothing big or opaque is ever put near the local camera (the Smoke Bomb lesson): looping
-- effects only run within VIEW studs of the camera and never on the local player's own body for the see-through-blocking kinds.
-- Usage (ItemVFXBoost, last lines): require(ItemSystem.ItemVFXNew)(Boost, V). ROLLBACK: delete this ModuleScript.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local UP = Vector3.new(0, 1, 0)
local WHITE = Color3.new(1, 1, 1)
local C = Color3.fromRGB
local GOLD = C(255, 205, 70)
local VIEW = 160 -- looping effects only near the camera

return function(Boost, V)
	local LabH = Boost.LabH
	assert(type(LabH) == "table", "ItemVFXBoost.LabH missing")
	local player = Players.LocalPlayer
	local N = { VERSION = "vfx3-r9", counts = {}, kinds = {} }
	Boost.New = N
	local function count(k) N.counts[k] = (N.counts[k] or 0) + 1 end
	local function col(id) local c = V.colors(id) return c or WHITE end
	local function v3(p) return typeof(p) == "Vector3" and p.X == p.X and p.Y == p.Y and p.Z == p.Z and p or nil end
	local function rootOf(m) return typeof(m) == "Instance" and m:FindFirstChild("HumanoidRootPart") or nil end
	local function posOf(m) local r = rootOf(m) return r and r.Position or nil end
	local function headOf(m) return typeof(m) == "Instance" and (m:FindFirstChild("Head") or m:FindFirstChild("HumanoidRootPart")) or nil end
	local function feetOf(m) local r = rootOf(m) return r and (r.Position - Vector3.new(0, 2.9, 0)) or nil end
	local function isMe(char) return player ~= nil and char ~= nil and player.Character == char end
	local function flat(d) d = v3(d) if not d then return nil end d = Vector3.new(d.X, 0, d.Z) return d.Magnitude > 1e-3 and d.Unit or nil end
	local function camPos() local cam = Workspace.CurrentCamera return cam and cam.CFrame.Position or nil end
	local function near(pos, r)
		local c = camPos()
		return pos ~= nil and (c == nil or (c - pos).Magnitude <= (r or VIEW))
	end
	local function shake(i, pos, r) V.shake(i, pos, r or 18) end
	-- every character that can ride a trampoline / vent: players + the round's bots (Workspace.Bots, BotManager's folder)
	local function fighters()
		local out = {}
		for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(out, p.Character) end end
		local bf = Workspace:FindFirstChild("Bots")
		if bf then for _, m in ipairs(bf:GetChildren()) do if m:IsA("Model") then table.insert(out, m) end end end
		return out
	end
	N.fighters = fighters
	local function mine(pos, r) local me = posOf(player and player.Character) return me ~= nil and pos ~= nil and (me - pos).Magnitude <= (r or 20) end
	-- every handler is wrapped: counted, never throws into the dispatcher, chains to whatever was already there
	local function on(kind, fn)
		local prev = LabH[kind]
		N.kinds[kind] = true
		LabH[kind] = function(...)
			if prev then pcall(prev, ...) end
			count(kind)
			local ok, e = pcall(fn, ...)
			if not ok then N.lastError = kind .. ": " .. tostring(e) count("errors") end
		end
	end
	N.on = on
	-- WHERE DID THAT COME FROM (feel2 r4's chevron) for the new combat items: when the local player is the one shoved,
	-- point at the source: the attacker when the event names them, else the spot the push came from
	local function hitMe(model, from)
		if not (player and model and model == player.Character) then return end
		if typeof(from) == "Instance" then from = posOf(from) end
		if typeof(from) ~= "Vector3" then return end
		if Boost.hitDir then pcall(Boost.hitDir, from) count("hitDir") end
	end
	N.hitMe = hitMe
	-- a quick launch pop at the thrower's hand toward where it is going (thrown combat items)
	local function throwPop(id, char, from, spot)
		from, spot = v3(from), v3(spot)
		local r = rootOf(char)
		from = from or (r and r.Position + UP * 1.5)
		if not from or not spot or not near(from) then return end
		local d = spot - from
		if d.Magnitude < 0.1 then return end
		V.muzzle(from, d.Unit, col(id), 0.6)
	end
	N.throwPop = throwPop
	-- a few timed beats (a looping effect without a per-frame script); stops early when alive() says so
	local function beats(n, gap, fn, alive)
		for i = 1, n do
			task.delay((i - 1) * gap, function()
				if alive and not alive() then return end
				pcall(fn, i)
			end)
		end
	end
	N.beats = beats
	-- BOUNCE WATCH: while a ride / window lasts, every sharp upward kick of this character (a pogo bounce, an air jump,
	-- a trampoline bounce) calls cb(nth, vy, feet). One Heartbeat connection per character, gone when it ends.
	local watching = setmetatable({}, { __mode = "k" })
	local function watchBounce(char, dur, cb, tag)
		local r = rootOf(char)
		if not r then return end
		local key = char
		if watching[key] then watching[key].stop() end
		local last = nil
		local nth, t0 = 0, os.clock()
		local lastKick = -1
		local conn
		local st = {}
		st.stop = function() if conn then conn:Disconnect() conn = nil end if watching[key] == st then watching[key] = nil end end
		watching[key] = st
		conn = RunService.Heartbeat:Connect(function()
			local t = os.clock() - t0
			if t > (dur or 8) or not r.Parent then st.stop() return end
			local vy = r.AssemblyLinearVelocity.Y
			if last and vy - last > 24 and vy > 18 and os.clock() - lastKick > 0.2 then
				lastKick = os.clock()
				nth += 1
				if near(r.Position) then pcall(cb, nth, vy, r.Position - Vector3.new(0, 2.9, 0)) end
			end
			last = vy
		end)
		return st
	end
	N.watchBounce = watchBounce
	-- LANDING: after a flight, the first hard touch-down (falling fast, then stopped) gets a dust ring sized by the fall
	-- speed (+ a tiny shake for your own landing). One Heartbeat check per flying character, gone at the landing or maxT.
	local landing = setmetatable({}, { __mode = "k" })
	local function watchLand(char, maxT, color, minFall)
		local r = rootOf(char)
		if not r then return end
		if landing[char] then landing[char]() end
		local t0, last, peak = os.clock(), nil, 0
		local conn
		local function stop() if conn then conn:Disconnect() conn = nil end if landing[char] == stop then landing[char] = nil end end
		landing[char] = stop
		conn = RunService.Heartbeat:Connect(function()
			if os.clock() - t0 > (maxT or 4) or not r.Parent then stop() return end
			local vy = r.AssemblyLinearVelocity.Y
			if vy < peak then peak = vy end
			if last and last < -(minFall or 28) and vy > -6 then
				stop()
				if not near(r.Position) then return end
				local f = r.Position - Vector3.new(0, 2.9, 0)
				local k = math.clamp((-peak - 28) / 40, 0, 1)
				V.ring(f, 4 + 4 * k, color or WHITE, { dur = 0.3, thick = 0.35 + 0.25 * k })
				V.dust(f, C(215, 205, 190), 0.6 + 0.6 * k)
				if k > 0.5 then V.cracks(f, 3 + 2 * k, color or WHITE, 5) end
				if isMe(char) then shake(0.12 + 0.2 * k, f) end
				count("landing")
			end
			last = vy
		end)
		return stop
	end
	N.watchLand = watchLand

	-- =========================================================================================================
	-- MOVEMENT (lanes itemsM + itemsM2)
	-- =========================================================================================================
	-- BLINK CRYSTAL: a violet IMPLOSION where you leave (the air collapses into a point) and a crystal EXPLOSION where
	-- you appear (glass shards + an upright ring), a crack of lightning between them
	on("mvBlink", function(id, char, from, to)
		from, to = v3(from), v3(to)
		if not from or not to then return end
		local c = col(id)
		local hot = C(235, 205, 255)
		V.collapse(from, 6, hot, { dur = 0.18, thick = 0.4 })
		V.vortex(from, c, 4, 0.25, { n = 6, pop = false })
		task.delay(0.06, function()
			V.shards(to, hot, 7, { glass = true, size = 1.1, dist = 7 })
			local d = flat(to - from) or Vector3.new(0, 0, -1)
			V.ring(to, 4.5, c, { normal = d, dur = 0.3, thick = 0.35 })
			V.ring(to - Vector3.new(0, 2.8, 0), 6, WHITE, { dur = 0.35, thick = 0.25 })
		end)
		if (to - from).Magnitude > 3 then V.bolt(from, to, hot, { segs = 6, width = 0.25, jag = 1.2 }) end
		if isMe(char) then shake(0.2, to) end
	end)
	-- the flights (Spring Boots, Dash Boots, Jetpack, Balloons, Frog Charm, Pillar Cannon, Pogo, Claws, Moon Milk,
	-- Hover Board, Swing Hook, Zipline ride ...) all arrive as mvUse with the flight's kind
	local USE = {}
	-- SPRING BOOTS: the spring COILS (rings squash down) then a white shock ring blasts out of the ground as you launch
	USE.spring = function(id, char, root, c, dur, dir)
		local f = root.Position - Vector3.new(0, 2.9, 0)
		V.collapse(f + Vector3.new(0, 0.3, 0), 4, c, { dur = 0.12 })
		task.delay(0.08, function()
			V.ring(f, 7, WHITE, { dur = 0.3, thick = 0.5 })
			V.ringColumn(f, c, 4, 7, { radius = 1.8 })
			V.rays(f + Vector3.new(0, 0.5, 0), WHITE, 0.9, { dir = UP, spread = 25, n = 6 })
		end)
		Boost.rootTrail(char, c, math.min(tonumber(dur) or 1, 1.4), 1.2)
		if isMe(char) then shake(0.2, f) end
	end
	-- DASH BOOTS: a sonic BOOM ring standing up where you burst off + streaks behind you + a speed trail
	USE.dash = function(id, char, root, c, dur, dir)
		local d = flat(dir) or flat(root.CFrame.LookVector) or Vector3.new(0, 0, -1)
		V.ring(root.Position + d * 1.5, 3.2, WHITE, { normal = d, dur = 0.22, thick = 0.3 })
		task.delay(0.05, function() V.ring(root.Position, 5, c, { normal = d, dur = 0.3, thick = 0.25 }) end)
		V.rays(root.Position, c, 1.3, { dir = -d, spread = 14, n = 8 })
		Boost.rootTrail(char, c, math.min(tonumber(dur) or 0.4, 0.8) + 0.2, 2)
	end
	-- JETPACK: an ignition BLAST under you + a long flame trail + smoke puffs left in the air along the path
	USE.jet = function(id, char, root, c, dur, dir)
		local f = root.Position - Vector3.new(0, 3, 0)
		local flame = C(255, 140, 40)
		V.flash(f, C(255, 220, 140), 0.9)
		V.ring(f, 5.5, flame, { dur = 0.3, thick = 0.45 })
		V.sparks(f, C(255, 190, 80), 10, -UP, { speed = 30, spread = 35 })
		Boost.rootTrail(char, flame, math.clamp(tonumber(dur) or 1, 0.3, 3), 1.4)
		if not isMe(char) and not V.low() then -- puffs left in the air behind someone else (never in your own camera's face)
			beats(4, 0.22, function()
				local r = rootOf(char)
				if r and near(r.Position, 100) then V.smoke(r.Position - Vector3.new(0, 2.5, 0), C(90, 90, 100), 0.5, { n = 3, life = 0.8 }) end
			end)
		end
		if isMe(char) then shake(0.25, f) end
	end
	-- BALLOON BUNDLE: a confetti pop as the balloons tie on, and a soft ring column lifting you
	USE.float = function(id, char, root, c, dur, dir)
		V.confetti(root.Position + Vector3.new(0, 6, 0), 12)
		V.ringColumn(root.Position - Vector3.new(0, 2.8, 0), C(255, 150, 200), 3, 5, { radius = 2.2 })
	end
	-- FROG CHARM: a lily-pad green splat under you; every air jump in its window kicks off a green ring + droplets
	USE.airjump = function(id, char, root, c, dur, dir)
		local green = C(110, 220, 90)
		V.splat(root.Position - Vector3.new(0, 2.9, 0), green, 1, UP, { drops = 5 })
		watchBounce(char, math.clamp(tonumber(dur) or 6, 1, 20), function(nth, vy, f)
			V.ring(f, 3.5, green, { dur = 0.25, thick = 0.3 })
			V.bubbles(f, green, 5, { size = 0.5, rise = 2 })
		end)
	end
	-- PILLAR CANNON: a cannon BOOM (flash + a ring of smoke puffs rolling out on the ground + a big shock ring), speed lines
	-- pointing where you fly, a fire trail on you, and a dust crater where you land
	USE.arc = function(id, char, root, c, dur, dir)
		local f = root.Position - Vector3.new(0, 3, 0)
		local d = flat(dir) or flat(root.CFrame.LookVector) or Vector3.new(0, 0, -1)
		local fire = C(255, 150, 50)
		V.flash(f + UP, C(255, 220, 150), 1.4)
		V.ring(f, 9, WHITE, { dur = 0.35, thick = 0.6 })
		if not V.low() then
			for i = 0, 5 do
				local a = i * math.pi / 3
				V.smoke(f + Vector3.new(math.cos(a) * 3.5, 0.6, math.sin(a) * 3.5), C(150, 145, 140), 0.55, { n = 2, life = 0.9 })
			end
		end
		V.rays(root.Position, WHITE, 1.4, { dir = (d + UP * 0.8).Unit, spread = 16, n = 8 })
		Boost.rootTrail(char, fire, math.clamp(tonumber(dur) or 1, 0.4, 3), 1.8)
		if mine(f, 30) then shake(0.45, f, 30) end
		task.delay(math.clamp(tonumber(dur) or 1, 0.3, 4), function()
			local r = rootOf(char)
			if not r or not near(r.Position) then return end
			local g = r.Position - Vector3.new(0, 2.9, 0)
			V.ring(g, 6, WHITE, { dur = 0.3, thick = 0.4 })
			V.cracks(g, 4, fire, 5)
			V.debris(g, C(130, 125, 120), 5, 0.6)
			if isMe(char) then shake(0.3, g) end
		end)
	end
	-- POGO STICK: every bounce gets its own BOING ring, bigger each time; from the 4th bounce on a white star pops too
	USE.pogo = function(id, char, root, c, dur, dir)
		watchBounce(char, math.clamp(tonumber(dur) or 8, 1, 12), function(nth, vy, f)
			local k = math.min(nth, 6)
			V.ring(f, 2.5 + k * 0.6, c, { dur = 0.25, thick = 0.3 })
			if nth % 2 == 0 then V.dust(f, C(220, 210, 190), 0.6) end
			if nth >= 4 then V.pow(f + Vector3.new(0, 1, 0), WHITE, 0.6 + k * 0.05, { points = 6 }) end
		end)
	end
	-- CLIMBING CLAWS: a triple claw SWIPE (three parallel slashes) + metal glints as they snap on
	USE.claws = function(id, char, root, c, dur, dir)
		local d = flat(root.CFrame.LookVector) or Vector3.new(0, 0, -1)
		local p = root.Position + d * 2
		for i = -1, 1 do
			task.delay((i + 1) * 0.04, function()
				V.slash(p + root.CFrame.RightVector * i * 0.7, d, i == 0 and WHITE or c, 0.7, { roll = 70, arc = 90 })
			end)
		end
		V.shards(p, C(210, 215, 225), 4, { size = 0.5, dist = 3 })
	end
	-- MOON MILK: you go weightless: a slow silver ring column floating up around you + drifting bubbles
	USE.moon = function(id, char, root, c, dur, dir)
		local silver = C(225, 225, 255)
		V.ringColumn(root.Position - Vector3.new(0, 2.8, 0), silver, 4, 8, { radius = 2.6 })
		V.bubbles(root.Position, silver, 8, { size = 0.6, rise = 4, life = 1.4 })
		V.collapse(root.Position, 5, c, { dur = 0.2 })
	end
	-- HOVER BOARD: a cyan thruster ring + a low cyan trail along the ride
	USE.board = function(id, char, root, c, dur, dir)
		local cyan = C(120, 240, 255)
		local f = root.Position - Vector3.new(0, 3.2, 0)
		V.ring(f, 5, cyan, { dur = 0.3, thick = 0.35 })
		V.sparks(f, cyan, 8, -UP, { speed = 18, spread = 70, size = 0.25 })
		Boost.rootTrail(char, cyan, math.clamp(tonumber(dur) or 6, 0.5, 8), 1)
	end
	-- SWING HOOK: a whip crack of speed lines + a trail on the swing
	USE.swing = function(id, char, root, c, dur, dir)
		local d = flat(dir) or flat(root.CFrame.LookVector) or Vector3.new(0, 0, -1)
		V.rays(root.Position + UP * 2, WHITE, 1, { dir = (d + UP).Unit, spread = 20, n = 6 })
		-- the swing's arc drawn as a big crescent in the swing plane, then a whip crack ring at the hand
		V.slash(root.Position + d * 6 + UP * 4, d, c, 1.6, { arc = 150, roll = 90 })
		V.ring(root.Position + UP * 3, 2.4, WHITE, { normal = d, dur = 0.2, thick = 0.25 })
		Boost.rootTrail(char, c, math.clamp(tonumber(dur) or 1.5, 0.5, 3), 1.4)
	end
	-- the zipline ride (if the server names it with a flight) gets a spark trail
	USE.zip = function(id, char, root, c, dur, dir)
		Boost.rootTrail(char, c, math.clamp(tonumber(dur) or 1.5, 0.5, 4), 1.2)
		V.sparks(root.Position + UP * 2.5, C(255, 220, 140), 8, nil, { size = 0.25 })
	end
	N.USE = USE
	on("mvUse", function(id, char, kind, dur, dir)
		local root = rootOf(char)
		if not root then return end
		local f = USE[kind]
		if not f then return end
		if not near(root.Position) then return end
		f(id, char, root, col(id), dur, dir)
		-- a landing thump after the flights that end in a fall (not the pogo / board / claws, which have their own rhythm)
		if kind == "spring" or kind == "dash" or kind == "jet" or kind == "swing" or kind == "zip" or kind == "float" or kind == "moon" or kind == "airjump" then
			local T = math.clamp(tonumber(dur) or 1, 0.3, 10)
			task.delay(math.min(0.25, T * 0.5), function() watchLand(char, T + 4, col(id), kind == "moon" and 20 or 28) end)
		end
	end)
	-- CLOUD IN A BOTTLE: the cloud POOFS into being: a soft white ring, puffs and a sparkle crown
	on("mvCloud", function(id, char, part, top, size, life)
		local p = v3(top) or (typeof(part) == "Instance" and part:IsA("BasePart") and part.Position) or nil
		if not p or not near(p) then return end
		local s = math.clamp(tonumber(size) or 8, 4, 16)
		V.ring(p, s * 0.8, WHITE, { dur = 0.35, thick = 0.5 })
		V.bubbles(p + UP, C(235, 245, 255), 8, { size = 0.9, rise = 3 })
		V.sparks(p + UP * 1.5, C(200, 235, 255), 8, UP, { speed = 20, spread = 60, size = 0.25 })
	end)
	on("mvCloudEnd", function(id, part)
		local p = typeof(part) == "Instance" and part:IsA("BasePart") and part.Position or nil
		if p and near(p) then V.ring(p, 4, WHITE, { dur = 0.25 }) end
	end)
	-- PLANK BRIDGE: the planks SLAM down one after another from you to the far side (a dust puff + a thud ring rolling
	-- across), wood chips at the far end
	on("mvBridge", function(id, char, model, from, to, life, warn, reached)
		from, to = v3(from), v3(to)
		if not from or not to or not near((from + to) / 2, VIEW + 40) then return end
		local wood = C(190, 140, 80)
		local n = V.low() and 3 or 5
		beats(n, 0.07, function(i)
			local p = from:Lerp(to, (i - 0.5) / n)
			V.dust(p, C(210, 185, 150), 0.5)
			V.ring(p, 3, wood, { dur = 0.22, thick = 0.25 })
		end)
		task.delay(n * 0.07, function() V.debris(to, wood, 5, 0.45) end)
	end)
	-- RECALL BELL: the mark rings out (gold ripples), the chime charges, and the recall is a gold implosion at the old
	-- spot + a column of rings at the mark
	on("mvMark", function(id, char, pos)
		pos = v3(pos) if not pos or not near(pos) then return end
		V.ring(pos, 5, GOLD, { dur = 0.4, thick = 0.4 })
		task.delay(0.12, function() V.ring(pos, 7, WHITE, { dur = 0.4, thick = 0.25 }) end)
		V.sparks(pos + UP, GOLD, 8, UP, { speed = 18, spread = 40, size = 0.25 })
	end)
	on("mvChime", function(id, char, windup)
		local r = rootOf(char) if not r or not near(r.Position) then return end
		local w = math.clamp(tonumber(windup) or 0.5, 0.1, 2)
		V.vortex(r.Position, GOLD, 4, w, { n = 8, pop = false })
	end)
	on("mvRecall", function(id, char, from, to)
		from, to = v3(from), v3(to)
		if from and near(from) then V.collapse(from, 5, GOLD, { dur = 0.16 }) end
		if to and near(to) then
			V.ringColumn(to - Vector3.new(0, 2.8, 0), GOLD, 4, 7, { radius = 2.2 })
			V.pow(to + UP, C(255, 235, 150), 0.8, { points = 8 })
		end
		if isMe(char) and to then shake(0.15, to) end
	end)
	-- SKY STAIRS: a glint runs up the staircase step by step as it builds, a sparkle crown on the landing
	local function stepParts(model)
		local out = {}
		if typeof(model) ~= "Instance" then return out end
		for _, q in ipairs(model:GetDescendants()) do if q:IsA("BasePart") then table.insert(out, q) end end
		table.sort(out, function(a, b) return a.Position.Y < b.Position.Y end)
		return out
	end
	on("mvStairs", function(id, char, model, n)
		local steps = stepParts(model)
		if #steps == 0 or not near(steps[1].Position) then return end
		local c = col(id)
		local pick = {}
		local want = V.low() and 4 or 7
		for i = 1, want do pick[i] = steps[math.max(1, math.floor(#steps * i / want + 0.5))] end
		beats(#pick, 0.09, function(i)
			local s = pick[i]
			if s and s.Parent then V.flash(s.Position + UP * 0.4, c, 0.35) end
		end)
		task.delay(#pick * 0.09, function()
			local top = steps[#steps]
			if top and top.Parent then V.ring(top.Position + UP * 0.3, 4, WHITE, { dur = 0.35 }) V.sparks(top.Position + UP, c, 8, UP, { speed = 16, size = 0.25 }) end
		end)
	end)
	on("mvStairsEnd", function(id, model)
		local steps = stepParts(model)
		local mid = steps[math.max(1, math.floor(#steps / 2))]
		if mid and near(mid.Position) then V.shards(mid.Position, C(200, 235, 255), 6, { glass = true, size = 0.9 }) end
	end)
	-- ZIPLINE GUN: the line SHOOTS across: muzzle blast, a flash along the whole line, the far anchor bites in (metal chips)
	on("mvZip", function(id, char, model, a, b)
		a, b = v3(a), v3(b)
		if not a or not b or not near((a + b) / 2, VIEW + 40) then return end
		local c = col(id)
		local d = (b - a).Magnitude > 0.1 and (b - a).Unit or Vector3.new(0, 0, -1)
		V.muzzle(a, d, c, 0.9)
		V.beam(a, b, WHITE, 0.35, 0.2)
		task.delay(0.12, function()
			V.shards(b, C(210, 215, 225), 6, { dir = -d, size = 0.6, dist = 4 })
			V.ring(b, 3, c, { normal = d, dur = 0.25 })
		end)
	end)
	-- WARP PADS: both pads light up with a ring column; every warp = a portal collapse where you go in and a burst of
	-- rings where you come out
	on("mvWarpPads", function(id, char, model, gA, gB)
		for _, g in ipairs({ v3(gA), v3(gB) }) do
			if g and near(g) then V.ringColumn(g, col(id), 3, 5, { radius = 2.4 }) end
		end
	end)
	on("mvWarp", function(id, who, from, to)
		from, to = v3(from), v3(to)
		local c = col(id)
		if from and near(from) then V.collapse(from, 4, c, { dur = 0.14 }) V.vortex(from, c, 3, 0.2, { n = 5, pop = false }) end
		if to and near(to) then V.ring(to, 5, WHITE, { normal = UP, dur = 0.3, thick = 0.4 }) V.sparks(to + UP, c, 10, UP, { speed = 22, size = 0.25 }) end
	end)
	-- UPDRAFT VENT: wind rings rising up the column every second while it blows (only near your camera)
	on("mvVent", function(id, char, model, spot, life)
		spot = v3(spot) if not spot then return end
		local L = math.clamp(tonumber(life) or 9, 1, 15)
		local alive = function() return typeof(model) ~= "Instance" or model.Parent ~= nil end
		V.ring(spot, 6, WHITE, { dur = 0.35, thick = 0.4 })
		beats(math.floor(L / 1.1), 1.1, function()
			if not near(spot, 120) then return end
			V.ringColumn(spot, C(220, 245, 255), 3, 12, { radius = 3.2 })
			-- anyone riding the wind gets streaks rushing up past them (max 3 riders per beat)
			local n = 0
			for _, ch in ipairs(fighters()) do
				local r = rootOf(ch)
				if r and n < 3 then
					local dp = r.Position - spot
					if Vector2.new(dp.X, dp.Z).Magnitude < 5.5 and dp.Y > 1 and dp.Y < 24 then
						n += 1
						V.rays(r.Position - Vector3.new(0, 2.5, 0), WHITE, 0.8, { dir = UP, spread = 12, n = 5 })
						count("ventRider")
					end
				end
			end
		end, alive)
	end)
	-- TRAMPOLINE: it pops up with a BOING ring; every bounce on it fires a ring column (bigger with each bounce in a row)
	on("mvTramp", function(id, char, model, g, life)
		g = v3(g) if not g then return end
		local c = col(id)
		if near(g) then V.ring(g, 5, c, { dur = 0.3 }) V.pow(g + UP * 1.5, WHITE, 0.6, { points = 6 }) end
		local L = math.clamp(tonumber(life) or 12, 1, 20)
		local t0 = os.clock()
		local last = {}
		local lastKick = {}
		local conn
		conn = RunService.Heartbeat:Connect(function()
			if os.clock() - t0 > L or (typeof(model) == "Instance" and not model.Parent) then conn:Disconnect() return end
			if not near(g, 140) then return end
			for _, ch in ipairs(fighters()) do
				local r = rootOf(ch)
				if r then
					local d = r.Position - g
					local vy = r.AssemblyLinearVelocity.Y
					local lv = last[r]
					last[r] = vy
					if lv and Vector2.new(d.X, d.Z).Magnitude < 7 and d.Y < 10 and vy - lv > 24 and vy > 18 and os.clock() - (lastKick[r] or -1) > 0.25 then
						lastKick[r] = os.clock()
						local k = math.clamp((vy - 60) / 12, 0, 4)
						V.ringColumn(g + UP * 0.5, c, 2 + math.floor(k / 2), 5 + k * 2, { radius = 2.4 })
						V.ring(g + UP * 0.3, 4 + k, WHITE, { dur = 0.25, thick = 0.3 })
						count("trampBounce")
					end
				end
			end
		end)
	end)
	-- ROPE LADDER: the ladder UNROLLS down the side: a dust puff at the edge, then little flashes running down its length
	on("mvLadder", function(id, char, model, edgeP, n, len)
		edgeP = v3(edgeP) if not edgeP or not near(edgeP) then return end
		local c = C(200, 160, 100)
		V.dust(edgeP, C(210, 190, 160), 0.7)
		local L = math.clamp(tonumber(len) or 30, 6, 60)
		local k = V.low() and 3 or 5
		beats(k, 0.08, function(i) V.flash(edgeP - Vector3.new(0, L * i / k, 0), c, 0.3) end)
	end)
	on("mvSwingEnd", function(id, model)
		if typeof(model) ~= "Instance" then return end
		local p = model:FindFirstChildWhichIsA("BasePart", true)
		if p and near(p.Position) then V.shards(p.Position, C(210, 215, 225), 4, { size = 0.5, dist = 3 }) end
	end)

	-- IN-FLIGHT TRAILS for the thrown combat items: CombatItemsClient flies its own prop (glue bottle, flash can, sticky bomb,
	-- spud, bola, falling anvil) inside Workspace.CombatFX; the newest matching prop gets a bright trail for its flight
	local recent = {}
	local function watchFolder(f)
		f.ChildAdded:Connect(function(c)
			table.insert(recent, 1, { i = c, t = os.clock() })
			if #recent > 12 then table.remove(recent) end
		end)
	end
	do
		local f = Workspace:FindFirstChild("CombatFX")
		if not f then f = Instance.new("Folder") f.Name = "CombatFX" f.Parent = Workspace end -- same name: CombatItemsClient reuses it
		watchFolder(f)
		N.combatFolder = f
	end
	local function newest(pred)
		local now = os.clock()
		for _, e in ipairs(recent) do
			if now - e.t > 0.15 then break end
			if e.i.Parent and pred(e.i) then return e.i end
		end
		return nil
	end
	local function mainPart(i)
		if i:IsA("BasePart") then return i end
		if i:IsA("Model") then return i.PrimaryPart or i:FindFirstChildWhichIsA("BasePart", true) end
		return nil
	end
	local function trailOn(pred, color, dur, width)
		task.delay(0.03, function() -- after CombatItemsClient's own handler made the prop (the two listeners run in any order)
			local i = newest(pred)
			local p = i and mainPart(i)
			if not p or not near(p.Position) then return end
			local tr = V.trail(p, color, { width = width or 0.6, life = 0.25, rate = 14 })
			if not tr then return end
			count("flightTrail")
			task.delay(math.clamp(tonumber(dur) or 0.6, 0.1, 3), function()
				if tr.Parent then tr.Enabled = false end
				local a0 = tr.Attachment0
				local sp = a0 and a0:FindFirstChild("VFXTrailSparkle") if sp then sp.Enabled = false end
			end)
		end)
	end
	N.trailOn = trailOn
	local function named(n) return function(i) return i.Name == n end end
	-- Nov 8 (job B, real client): IsA("Part"), not IsA("BasePart"): a MeshPart has no Shape, so a MeshPart among the newest CombatFX props
	-- (e.g. the Tornado Jar ring) threw "Shape is not a valid member of MeshPart" and the Glue Bottle / Flash Bomb flight trail was lost
	local function cyl(mat) return function(i) return i:IsA("Part") and i.Shape == Enum.PartType.Cylinder and i.Material == mat end end

	-- HUD: the hit-direction chevron for the new combat items (runs even with Visual Effects off, like the old items' hits)
	Boost.HUD = Boost.HUD or {}
	local HUD = Boost.HUD
	local function back(pos, dir, k) pos = v3(pos) local d = v3(dir) if not pos then return nil end if not d or d.Magnitude < 1e-3 then return nil end return pos - d.Unit * (k or 8) end
	HUD.cwreckHit = function(id, model, pos, dir) hitMe(model, back(pos, dir, 10)) end
	HUD.cbowlHit = function(id, model, pos, dir) hitMe(model, back(pos, dir, 8)) end
	HUD.cbumperHit = function(id, token, model, spot, ok) if ok ~= false then hitMe(model, v3(spot)) end end
	HUD.ctripped = function(id, token, model, pos, dir) hitMe(model, back(pos, dir, 6)) end
	HUD.cplowShove = function(id, char, model) hitMe(model, char) end
	HUD.ccactusPrick = function(id, char, model) hitMe(model, char) end
	HUD.ctornadoFling = function(id, model, pos, dir) hitMe(model, back(pos, dir, 5)) end
	HUD.cgrab = function(id, char, model) hitMe(model, char) end
	HUD.classo = function(id, char, target, dur) if (tonumber(dur) or 0) <= 0 then hitMe(target, char) end end
	HUD.cbola = function(id, char, model) hitMe(model, char) end
	HUD.cpotato = function(id, char, model) hitMe(model, char) end
	HUD.ctornadoCatch = function(id, model, token, spinTime, ownerId)
		if tonumber(ownerId) and player and model == player.Character and Boost.hitDir then pcall(Boost.hitDir, tonumber(ownerId)) count("hitDir") end
	end
	N.HUD = HUD
	local clouds = {} -- Thunder Cloud token -> { pos, h } (telegraph, see below)
	-- SPUD BOMB telegraph: the last ~0.7 s of the fuse, the potato FIZZES on whoever is holding it (hot sparks spraying up)
	local spuds = {}
	local function spudFuse(token, holder, left)
		local rec = { holder = holder }
		spuds[token] = rec
		local L = tonumber(left)
		if not L then return end
		for _, dt in ipairs({ 0.7, 0.45, 0.2 }) do
			if L > dt then
				task.delay(L - dt, function()
					if spuds[token] ~= rec then return end
					local h = headOf(rec.holder)
					if h and near(h.Position) then count("fizz") V.sparks(h.Position + UP * 1.5, C(255, 170, 60), 6, UP, { speed = 16, spread = 40, size = 0.22 }) end
				end)
			end
		end
	end
	N.spuds = spuds

	-- =========================================================================================================
	-- COMBAT + UNIQUE (lanes itemsC + itemsC2)
	-- =========================================================================================================
	-- SHOCKWAVE DRUM: a drum BOOM (a star on the drum), two thick rings chasing the server's wave, ground cracks
	on("cdrum", function(id, char, center, radius, speed, delay)
		center = v3(center) if not center or not near(center) then return end
		local c = col(id)
		local R = math.clamp(tonumber(radius) or 18, 4, 40)
		local dl = math.clamp(tonumber(delay) or 0.12, 0, 1)
		local r = rootOf(char)
		V.pow((r and r.Position + UP * 1.5) or center + UP * 3, GOLD, 1, { points = 8 })
		task.delay(dl, function()
			V.cracks(center, math.min(R * 0.4, 7), c, 6)
			V.ring(center, R * 0.6, WHITE, { dur = 0.3, thick = 0.6 })
			task.delay(0.1, function() V.ring(center, R, c, { dur = 0.45, thick = 0.45 }) end)
			shake(0.35, center, R + 6)
		end)
	end)
	-- a dodge (jumped over the wave): a little white "whiff" ring + sparkles
	on("cdrumDodge", function(id, model, pos)
		pos = v3(pos) if not pos or not near(pos) then return end
		V.ring(pos - Vector3.new(0, 2.6, 0), 2.6, WHITE, { dur = 0.25 })
		V.sparks(pos, C(200, 255, 220), 6, UP, { speed = 14, size = 0.25 })
	end)
	-- ANVIL DROP: a DUST CRATER: ground cracks, a fat shockwave ring, chunks of floor kicked up, a gold CLANG star
	on("canvilHit", function(id, spot, radius)
		spot = v3(spot) if not spot or not near(spot) then return end
		local R = math.clamp(tonumber(radius) or 5.5, 2, 14)
		V.cracks(spot + UP * 0.1, R * 1.2, C(255, 160, 60), 7)
		V.ring(spot + UP * 0.2, R * 1.8, C(225, 215, 195), { dur = 0.4, thick = 0.7 })
		V.debris(spot + UP * 0.5, C(150, 140, 125), 7, 0.7, { up = 30, out = 18 })
		V.pow(spot + UP * 3, C(255, 230, 120), 1.2, { points = 9 })
		shake(0.45, spot, 26)
	end)
	-- TORNADO JAR: a debris SWIRL spinning along with the tornado (motes spiralling in + chunks thrown round), a fling =
	-- streaks along the throw, the end = the funnel bursts apart
	on("ctornado", function(id, char, start, dir, speed, life)
		start = v3(start) if not start then return end
		local d = v3(dir) or Vector3.new(0, 0, -1)
		local sp = tonumber(speed) or 10
		local L = math.clamp(tonumber(life) or 5, 0.5, 12)
		local t0 = os.clock()
		local gap = V.low() and 0.9 or (V.mobile and 0.8 or 0.55) -- phones: fewer, lighter beats (r9 budget trim)
		local k = 0
		beats(math.floor(L / gap), gap, function()
			local p = start + d * sp * (os.clock() - t0)
			if not near(p, 130) then return end
			k += 1
			V.vortex(p + UP * 3, C(200, 230, 245), 4.5, 0.45, { n = V.mobile and 4 or 6, pop = false })
			if not V.low() and (not V.mobile or k % 2 == 1) then V.debris(p + UP * 1.5, C(150, 135, 110), 3, 0.4, { up = 18, out = 10 }) end
		end)
	end)
	on("ctornadoFling", function(id, model, pos, dir)
		pos = v3(pos) if not pos or not near(pos) then return end
		local d = v3(dir) or UP
		V.rays(pos, WHITE, 1.2, { dir = d, spread = 20, n = 7 })
		V.ring(pos, 3.5, col(id), { normal = d, dur = 0.25 })
	end)
	on("ctornadoEnd", function(id, token, pos)
		pos = v3(pos) if not pos or not near(pos) then return end
		V.ring(pos + UP, 7, C(220, 240, 250), { dur = 0.4, thick = 0.4 })
		V.debris(pos + UP * 2, C(150, 135, 110), 5, 0.45)
	end)
	-- BOWLING BALL: STRIKE: a POW star, the "pins" (white shards) flying along the roll, confetti on a 2+ pin strike
	on("cbowlHit", function(id, model, pos, dir, pins)
		pos = v3(pos) if not pos or not near(pos) then return end
		local d = flat(dir) or UP
		V.pow(pos + UP, WHITE, 1.1, { points = 7 })
		V.shards(pos, C(245, 245, 250), 6, { dir = d, size = 0.8, dist = 8 })
		V.rays(pos, col(id), 1.1, { dir = d, spread = 30, n = 6 })
		shake(0.3, pos)
	end)
	on("cbowlEnd", function(id, token, pos, why, pins)
		pos = v3(pos) if not pos or not near(pos) then return end
		if (tonumber(pins) or 0) >= 2 then V.confetti(pos + UP * 4, 16) end
	end)
	-- KICK ME SIGN: a red BULLSEYE pulses around the marked player (two rings + a POW), a block = a shield dome
	on("ckickme", function(id, char, target, duration)
		local r = rootOf(target) if not r or not near(r.Position) then return end
		local red = C(230, 40, 40)
		V.ring(r.Position, 3, red, { normal = UP, dur = 0.35, thick = 0.4 })
		task.delay(0.12, function() V.ring(r.Position, 5, WHITE, { dur = 0.35, thick = 0.3 }) end)
		task.delay(0.24, function() V.ring(r.Position, 7, red, { dur = 0.35, thick = 0.4 }) end)
		local h = headOf(target)
		V.pow((h and h.Position or r.Position) + UP * 2, red, 0.7, { points = 6 })
	end)
	on("ckickmeBlock", function(id, char, target, pos)
		pos = v3(pos) or posOf(target) if pos and near(pos) then V.dome(pos, C(180, 230, 255), 1) end
	end)
	-- IRON ANCHOR: a heavy THUD: cracks round your feet, a low grey shock ring, dust
	on("canchor", function(id, char)
		local f = feetOf(char) if not f or not near(f) then return end
		V.cracks(f + UP * 0.1, 4.5, C(140, 150, 170), 6)
		V.ring(f, 6, C(120, 130, 150), { dur = 0.35, thick = 0.7 })
		V.dust(f, C(170, 165, 155), 0.9)
		shake(0.3, f, 16)
	end)
	-- LIFE BUOY: the save: a water SPLASH where you were pulled out (blue splat + bubbles), a red/white ring column where
	-- you land, and a confetti pop
	on("cbuoy", function(id, char)
		local r = rootOf(char) if not r or not near(r.Position) then return end
		V.ring(r.Position - Vector3.new(0, 1, 0), 2.8, C(255, 90, 70), { dur = 0.3, thick = 0.4 })
	end)
	on("cbuoySave", function(id, char, pos, target)
		pos, target = v3(pos), v3(target)
		if pos and near(pos) then
			V.splat(pos, C(80, 170, 255), 1.3, UP, { drops = 8 })
			V.bubbles(pos, C(150, 210, 255), 10, { size = 0.7, rise = 5 })
		end
		if target and near(target) then
			V.ringColumn(target - Vector3.new(0, 2.8, 0), C(255, 90, 70), 3, 6, { radius = 2.4 })
			V.ring(target - Vector3.new(0, 2.6, 0), 5, WHITE, { dur = 0.35 })
			task.delay(0.15, function() V.confetti(target + UP * 3, 10) end)
		end
	end)
	-- LASSO: the loop TIGHTENS round the caught player (a ring collapsing on them) + a whip crack of lines
	on("classo", function(id, char, target, dur)
		local r = rootOf(target) if not r or not near(r.Position) then return end
		if (tonumber(dur) or 0) <= 0 then
			V.collapse(r.Position, 6, C(230, 190, 120), { dur = 0.18, thick = 0.45 })
			task.delay(0.08, function() V.collapse(r.Position + UP * 0.8, 4.5, WHITE, { dur = 0.15, thick = 0.3 }) end)
			V.rays(r.Position, WHITE, 0.9, { n = 6 })
			V.pow(r.Position + UP * 3, C(255, 220, 120), 0.7, { points = 6 })
		end
	end)
	on("classoMiss", function(id, char, o, d, range)
		o = v3(o) local dd = v3(d)
		if o and dd and near(o) then V.dust(o + dd.Unit * math.clamp(tonumber(range) or 30, 4, 60), C(210, 190, 150), 0.5) end
	end)
	-- WRECKING BALL: IMPACT: a POW, metal debris + rock chunks along the swing, streaks, a hard shake near you
	on("cwreckHit", function(id, model, pos, dir)
		pos = v3(pos) if not pos or not near(pos) then return end
		local d = flat(dir) or UP
		V.pow(pos + UP, C(255, 220, 90), 1.5, { points = 9 })
		V.ring(pos, 5, WHITE, { normal = d, dur = 0.28, thick = 0.5 })
		V.debris(pos, C(110, 110, 120), 7, 0.9, { up = 24, out = 26 })
		V.shards(pos, C(200, 205, 215), 6, { dir = d, size = 1.1, dist = 9 })
		V.rays(pos, WHITE, 1.5, { dir = d, spread = 25, n = 8 })
		shake(0.45, pos, 22)
	end)
	-- GLUE BOTTLE: a gooey SPLAT where it lands (after its flight) + goo bubbles on anyone stuck
	on("cglue", function(id, char, from, spot, flight, radius)
		throwPop(id, char, from, spot)
		trailOn(cyl(Enum.Material.Glass), C(255, 240, 170), flight, 0.55)
		spot = v3(spot) if not spot then return end
		local R = math.clamp(tonumber(radius) or 6, 2, 14)
		task.delay(math.clamp(tonumber(flight) or 0.5, 0, 3), function()
			if not near(spot) then return end
			V.splat(spot + UP * 0.1, C(250, 235, 160), R / 4, UP, { drops = 8 })
			V.ring(spot, R, C(255, 245, 200), { dur = 0.3 })
		end)
	end)
	on("cglueStuck", function(id, model, pos)
		pos = v3(pos) or posOf(model) if not pos or not near(pos) then return end
		V.bubbles(pos - Vector3.new(0, 2, 0), C(250, 235, 160), 6, { size = 0.6, rise = 2 })
	end)
	-- STICKY BOMB: a red blink ring when it sticks to someone; the blast leaves a scorch mark + rays + chunks
	on("csticky", function(id, char, from, spot, flight) throwPop(id, char, from, spot) trailOn(named("CombatSticky"), C(255, 90, 80), flight, 0.6) end)
	on("cflash", function(id, char, from, spot, flight) throwPop(id, char, from, spot) trailOn(cyl(Enum.Material.Neon), WHITE, flight, 0.55) end)
	on("cpotato", function(id, char, model, fly, fuse, token)
		local r, t = rootOf(char), posOf(model)
		if r and t then throwPop(id, char, r.Position + UP * 1.5, t + UP) end
		if token ~= nil then spudFuse(token, model, (tonumber(fly) or 0) + (tonumber(fuse) or 0)) end
		trailOn(named("CombatPotato"), C(255, 170, 70), fly, 0.7)
	end)
	on("canvilMark", function(id, char, spot, radius, delay)
		trailOn(named("CombatAnvil"), C(230, 235, 245), math.clamp(tonumber(delay) or 0.85, 0.2, 2), 1.2)
	end)
	on("cstickyOn", function(id, token, model, pos)
		pos = v3(pos) or posOf(model) if not pos or not near(pos) then return end
		V.ring(pos, 2.5, C(255, 60, 60), { normal = UP, dur = 0.25 })
		V.pow(pos + UP * 2.5, C(255, 80, 80), 0.6, { points = 5 })
	end)
	on("cstickyEnd", function(id, token, pos, blew, radius)
		pos = v3(pos) if not pos or not blew or not near(pos) then return end
		local R = math.clamp(tonumber(radius) or 8, 3, 16)
		V.splat(pos - Vector3.new(0, 1, 0), C(40, 30, 30), R / 4, UP, { drops = 0 })
		V.rays(pos, C(255, 180, 80), 1.4, { n = 9 })
		V.debris(pos, C(90, 80, 75), 5, 0.5)
		shake(0.4, pos, R + 10)
	end)
	-- BUMPER POST: BOING: the post springs up with a ring column; a bounce off it = concentric pink rings + a POW
	on("cbumper", function(id, char, spot)
		spot = v3(spot) if not spot or not near(spot) then return end
		V.ringColumn(spot, col(id), 3, 5, { radius = 2 })
	end)
	on("cbumperHit", function(id, token, model, spot, ok)
		local p = posOf(model) or v3(spot) if not p or not near(p) or ok == false then return end
		local c = col(id)
		V.ring(p, 3, WHITE, { normal = UP, dur = 0.2, thick = 0.35 })
		task.delay(0.07, function() V.ring(p, 5, c, { dur = 0.25 }) end)
		V.pow(p + UP, c, 0.9, { points = 7 })
	end)
	-- BEAR TRAP: SNAP: steel jaws spike up round the foot, sparks fly, a white POW, a jolt for the trapped player
	on("ctrapSnap", function(id, token, model, spot)
		local f = feetOf(model) or v3(spot) if not f or not near(f) then return end
		V.spikes(f, C(200, 205, 215), 7, 1.6, { height = 2.4, max = 8 })
		V.sparks(f + UP, C(255, 230, 150), 12, UP, { speed = 30, spread = 50, size = 0.3 })
		V.pow(f + UP * 2.5, WHITE, 0.9, { points = 8 })
		if isMe(model) then shake(0.35, f) end
	end)
	-- THUNDER CLOUD: the STRIKE: a forked bolt out of the cloud (and a second thinner fork), a white flash, scorch cracks
	on("ccloudStrike", function(id, token, pos, radius, height)
		if token ~= nil then clouds[token] = nil end
		pos = v3(pos) if not pos or not near(pos, VIEW + 40) then return end
		local h = math.clamp(tonumber(height) or 14, 6, 40)
		local R = math.clamp(tonumber(radius) or 6, 2, 14)
		local yel = C(255, 240, 120)
		V.bolt(pos + UP * h, pos, yel, { segs = 8, width = 0.5, jag = 1.6 })
		task.delay(0.05, function()
			local off = Vector3.new((math.random() - 0.5) * R, 0, (math.random() - 0.5) * R)
			V.bolt(pos + UP * h, pos + off, WHITE, { segs = 6, width = 0.25 })
		end)
		V.flash(pos + UP, C(240, 245, 255), 1.4)
		V.cracks(pos + UP * 0.1, R, yel, 7)
		shake(0.4, pos, R + 14)
	end)
	-- THUNDER CLOUD telegraph: the last ~0.6 s before the strike, the cloud CRACKLES (thin white sparks jumping inside it +
	-- falling sparks) so everyone under it can read "it's about to hit". Follows the cloud's hunted position (ccloudPos).
	on("ccloud", function(id, char, spot, height, form, hunt, radius, token)
		spot = v3(spot) if not spot or token == nil then return end
		local h = math.clamp(tonumber(height) or 11, 4, 40)
		local tStrike = (tonumber(form) or 0.5) + (tonumber(hunt) or 2.4)
		local rec = { pos = spot, h = h }
		clouds[token] = rec
		for _, dt in ipairs({ 0.6, 0.32 }) do
			task.delay(math.max(0, tStrike - dt), function()
				if clouds[token] ~= rec or not near(rec.pos) then return end
				local top = rec.pos + UP * rec.h
				local a = top + Vector3.new((math.random() - 0.5) * 4, -0.5, (math.random() - 0.5) * 4)
				local b = top + Vector3.new((math.random() - 0.5) * 4, -1.8, (math.random() - 0.5) * 4)
				count("crackle")
				V.bolt(a, b, WHITE, { segs = 4, width = 0.15, jag = 0.8 })
				V.sparks(top - UP * 1.5, C(255, 245, 160), 6, -UP, { speed = 14, spread = 30, size = 0.2 })
			end)
		end
		task.delay(tStrike + 1, function() if clouds[token] == rec then clouds[token] = nil end end)
	end)
	on("ccloudPos", function(id, token, pos) local rec = clouds[token] pos = v3(pos) if rec and pos then rec.pos = pos end end)

	-- BLOCKED (a shield / parry stopped a new combat item): the same force-field dome + hex chips the old items show on a block
	local function blocked(id, char, model, pos)
		pos = v3(pos) or posOf(model)
		if pos and near(pos) then V.dome(pos, C(180, 230, 255), 1) count("block") end
	end
	for _, k in ipairs({ "classoBlock", "cbolaBlock", "cgrabBlock", "cpotatoBlock" }) do on(k, blocked) end
	-- TORNADO catch: the caught player spins: dizzy stars + a ring whipping round them
	on("ctornadoCatch", function(id, model, token, spinTime)
		local h = headOf(model)
		local r = rootOf(model)
		if not r or not near(r.Position) then return end
		if h then V.dizzy(h, C(220, 240, 255), math.clamp(tonumber(spinTime) or 1, 0.4, 2.5)) end
		V.ring(r.Position, 3.2, WHITE, { dur = 0.3, thick = 0.3 })
	end)
	-- ARMED: a Bear Trap / Trip Wire glints once when it arms (readable: "this is live now"); the wire flashes end to end
	on("ctrap", function(id, char, spot, arm)
		spot = v3(spot) if not spot then return end
		task.delay(math.clamp(tonumber(arm) or 0.6, 0, 3), function()
			if near(spot) then V.flash(spot + UP * 0.5, C(255, 240, 200), 0.4) V.ring(spot + UP * 0.2, 2.2, C(255, 220, 120), { dur = 0.25, thick = 0.2 }) count("armed") end
		end)
	end)
	on("cwire", function(id, char, a, b, arm)
		a, b = v3(a), v3(b) if not a or not b then return end
		task.delay(math.clamp(tonumber(arm) or 0.6, 0, 3), function()
			if near((a + b) / 2) then V.beam(a + UP * 0.6, b + UP * 0.6, C(255, 240, 200), 0.18, 0.2) count("armed") end
		end)
	end)
	-- WIND-UP CHOMPER: it's wound up and set down: a little spring of sparkles + a ring as it starts walking
	on("cchomp", function(id, char, pos)
		pos = v3(pos) if not pos or not near(pos) then return end
		V.ring(pos, 2.4, col(id), { dur = 0.25 })
		V.sparks(pos + UP, C(255, 230, 150), 6, UP, { speed = 14, size = 0.22 })
	end)

	-- SMOKE BOMB: a ninja POOF ring low on the ground + sparks (nothing opaque: the cloud itself is the item's own look)
	on("csmoke", function(id, char, spot, radius)
		spot = v3(spot) if not spot or not near(spot) then return end
		local R = math.clamp(tonumber(radius) or 10, 3, 20)
		V.ring(spot + UP * 0.2, R, WHITE, { dur = 0.4, thick = 0.4 })
		V.collapse(spot + UP * 1.2, R * 0.6, C(150, 150, 170), { dur = 0.14, thick = 0.3 })
		V.rays(spot + UP * 0.8, C(220, 220, 235), 1.1, { dir = UP, spread = 85, n = 8 })
		V.sparks(spot + UP, C(200, 200, 210), 8, UP, { speed = 18, spread = 80, size = 0.25 })
	end)
	-- BOLA: the cords WRAP: two small rings whip round the caught player's legs + metal chips
	on("cbola", function(id, char, model, fly)
		local fl = math.clamp(tonumber(fly) or 0.3, 0, 2)
		trailOn(named("CombatBola"), C(230, 190, 120), fl, 0.5)
		task.delay(fl, function()
			local f = feetOf(model) if not f or not near(f) then return end
			V.collapse(f + UP * 1, 4.5, C(240, 200, 120), { dur = 0.16, thick = 0.4 })
			task.delay(0.06, function() V.collapse(f + UP * 1.8, 4, C(170, 120, 70), { dur = 0.16, thick = 0.4 }) end)
			V.shards(f + UP, C(160, 160, 170), 5, { size = 0.5, dist = 4 })
			V.pow(f + UP * 3.5, C(255, 220, 120), 0.7, { points = 6 })
		end)
	end)
	-- FRYING PAN: a gold GLINT on the pan as the parry window opens (an upright ring + a sparkle star)
	on("cpan", function(id, char)
		local r = rootOf(char) if not r or not near(r.Position) then return end
		local d = flat(r.CFrame.LookVector) or Vector3.new(0, 0, -1)
		V.ring(r.Position + d * 2, 3.4, GOLD, { normal = d, dur = 0.3, thick = 0.4 })
		task.delay(0.06, function() V.ring(r.Position + d * 2.4, 2.2, WHITE, { normal = d, dur = 0.22, thick = 0.25 }) end)
		V.pow(r.Position + d * 2 + UP, C(255, 235, 140), 0.75, { points = 4 })
	end)
	-- FLASH BOMB: a starburst of white rays + a sharp ring (the blinding itself is the item's own screen effect)
	on("cflashPop", function(id, token, pos, radius)
		pos = v3(pos) if not pos or not near(pos) then return end
		local R = math.clamp(tonumber(radius) or 12, 3, 24)
		V.rays(pos, WHITE, 1.6, { n = 10 })
		V.ring(pos, R * 0.7, WHITE, { dur = 0.3, thick = 0.4 })
		V.collapse(pos, 3, C(255, 250, 200), { dur = 0.1 })
	end)
	-- GRABBY HAND: a POW on the grab; the throw = streaks + a trail on the thrown player
	on("cgrab", function(id, char, model)
		local p = posOf(model) if not p or not near(p) then return end
		V.pow(p + UP, col(id), 0.8, { points = 6 })
		V.collapse(p, 3.5, WHITE, { dur = 0.15 })
	end)
	on("cgrabEnd", function(id, model, thrown, dir)
		local p = posOf(model) if not p or not thrown or not near(p) then return end
		local d = v3(dir) or UP
		V.rays(p, WHITE, 1.1, { dir = -d, spread = 18, n = 6 })
		Boost.rootTrail(model, col(id), 0.9, 1.4)
	end)
	-- SPUD BOMB: every pass = a hot spark hop; the BOOM = a scorch, potato chunks flying, a POW and a hard shake
	on("cpotatoPass", function(id, token, from, to, left)
		if token ~= nil then spudFuse(token, to, left) end
		local a, b = posOf(from), posOf(to)
		if b and near(b) then V.sparks(b + UP * 2, C(255, 160, 60), 8, UP, { speed = 16, size = 0.25 }) end
		if a and b and near(b) then V.beam(a + UP, b + UP, C(255, 190, 90), 0.2, 0.15) end
	end)
	on("cpotatoEnd", function(id, token, why, model, pos)
		if token ~= nil then spuds[token] = nil end
		if why ~= "boom" then return end
		pos = v3(pos) or posOf(model) if not pos or not near(pos) then return end
		V.splat(pos - Vector3.new(0, 2.8, 0), C(50, 35, 25), 1.4, UP, { drops = 0 })
		V.debris(pos, C(200, 160, 90), 7, 0.6, { up = 30, out = 16 })
		V.pow(pos + UP * 1.5, C(255, 200, 80), 1.2, { points = 9 })
		shake(0.5, pos, 24)
	end)
	-- WIND-UP CHOMPER: CHOMP: a ring of teeth (white spikes) snaps up round the bitten player + a POW
	on("cchompEnd", function(id, token, pos, why, model)
		pos = v3(pos) if not pos or not near(pos) then return end
		if why == "chomp" then
			local f = feetOf(model) or pos
			V.spikes(f, WHITE, 6, 1.5, { height = 2, max = 7 })
			V.pow(f + UP * 3, C(255, 100, 100), 0.9, { points = 7 })
		elseif why == "fell" then
			V.splat(pos, C(80, 170, 255), 0.9, UP, { drops = 6 })
		else
			V.debris(pos, C(200, 60, 60), 4, 0.4)
		end
	end)
	-- CACTUS SUIT: green spikes burst out all round you as you put it on; a prick = green needles + a small POW
	on("ccactus", function(id, char)
		local f = feetOf(char) if not f or not near(f) then return end
		V.spikes(f, C(90, 190, 80), V.mobile and 5 or 7, 2.2, { height = 3, max = V.mobile and 5 or 8 })
	end)
	on("ccactusPrick", function(id, char, model, pos)
		pos = v3(pos) or posOf(model) if not pos or not near(pos) then return end
		local r = posOf(char)
		local d = r and (pos - r).Magnitude > 0.1 and (pos - r).Unit or nil
		V.shards(pos, C(110, 210, 90), V.mobile and 3 or 5, { dir = d, size = 0.5, dist = 4 })
		V.pow(pos + UP, C(160, 240, 120), 0.6, { points = 6 })
	end)
	-- TRIP WIRE: TWANG: a slash along the wire + dizzy stars on whoever tripped
	on("ctripped", function(id, token, model, pos, dir)
		pos = v3(pos) or posOf(model) if not pos or not near(pos) then return end
		local d = flat(dir) or Vector3.new(0, 0, -1)
		V.slash(pos - Vector3.new(0, 1.5, 0), d, WHITE, 0.8, { roll = 0, arc = 120 })
		V.pow(pos + UP * 1.5, C(255, 230, 120), 0.7, { points = 6 })
		local h = headOf(model)
		if h then V.dizzy(h, C(255, 230, 100), 1) end
		task.delay(0.35, function() V.dust(pos + d * 3 - Vector3.new(0, 2.6, 0), C(215, 205, 190), 0.7) end) -- the faceplant
	end)
	on("cwireEnd", function(id, token, snapped)
		-- a snapped wire has no position in the event; nothing extra
	end)
	-- SNOW PLOW: a snow spray trail on the plow; every shove throws snow chunks + a white ring; a heave = a snow dust cloud
	on("cplow", function(id, char, time)
		local r = rootOf(char) if not r or not near(r.Position) then return end
		Boost.rootTrail(char, C(235, 245, 255), math.clamp(tonumber(time) or 2, 0.4, 5), 1.6)
	end)
	on("cplowShove", function(id, char, model, pos)
		pos = v3(pos) or posOf(model) if not pos or not near(pos) then return end
		local r = posOf(char)
		local d = r and flat(pos - r) or nil
		V.debris(pos, C(240, 248, 255), 6, 0.5, { up = 20, out = 14 })
		V.rays(pos, WHITE, 1, { dir = d, spread = 30, n = 6 })
	end)
	on("cplowEnd", function(id, char, heaved)
		if not heaved then return end
		local r = rootOf(char) if not r or not near(r.Position) then return end
		local d = flat(r.CFrame.LookVector) or Vector3.new(0, 0, -1)
		V.dust(r.Position + d * 4 - Vector3.new(0, 2.8, 0), C(240, 248, 255), 1.1)
	end)
	return N
end
````
