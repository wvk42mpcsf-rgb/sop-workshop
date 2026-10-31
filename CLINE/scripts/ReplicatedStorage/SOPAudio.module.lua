-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: ReplicatedStorage.SOPAudio (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- SOPAudio (ReplicatedStorage, ModuleScript) - Tab, v287 whole-game sound pass, Oct 15 2026.
-- One place for the game's mix. CLIENT presentation only (no gameplay, purchase, DataStore or Battle Pass logic).
--  * SoundService groups (made in the place by v287 and re-made here if missing; idempotent):
--      SOPMaster (1.0, CompressorSoundEffect so nothing blasts: threshold -14 dB, ratio 3, attack 0.01, release 0.15)
--        SOP_SFX      items / hits / world  = 0.85 x Effects Volume x Game Volume
--        SOP_UI       menus                 = 0.7  (SoundManager already scales menu sounds by Game x UI volume)
--        SOP_Round    round stingers        = 0.85 (SoundManager / play() scale by Game x Effects volume)
--        SOP_Ambience wind at height        = 0.6 x Game Volume (0 when AmbienceMuted)
--        SOP_Music    the music player      = 0.8  (the music keeps its own Music Volume)
--    Other scripts (the v288 kit sounds too) reuse these names: SOPA.group("SFX"|"UI"|"Round"|"Ambience"|"Music").
--  * LIB: every new sound id, all verified loadable live (w/v287/sndcheck287.json: Roblox / ProSoundEffects free library).
--  * play(key, opt) / vary(snd, pct) / dress(snd, name) / round(action, text) / reveal(rank).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local A = {}
A.GROUPS = { SFX = "SOP_SFX", UI = "SOP_UI", Round = "SOP_Round", Ambience = "SOP_Ambience", Music = "SOP_Music" }
A.BASE = { SFX = 0.85, UI = 0.7, Round = 0.85, Ambience = 0.6, Music = 0.8 }
A.COMP = { Threshold = -14, Ratio = 3, Attack = 0.01, Release = 0.15 }
A.PITCH = 0.06 -- +-6 % pitch jitter for repeated sounds

local function id(n) return "rbxassetid://" .. tostring(n) end
A.LIB = {
	-- existing game sounds (SoundManager.SFX / ItemDefs.Sounds)
	Click = id(87437544236708), Roll = id(78639523732426), Claim = id(93529351909119), Success = id(83905358972606),
	Rare = id(134464238316794), Beep = id(7743999789), Victory = id(3454671965), KO = id(79476956608476),
	Whoosh = id(9126229255), PanelOpen = id(15675012262), PanelClose = id(15675081158), Boing = id(2772396665),
	-- new (verified)
	Hover = id(17208339919), Notify = id(17208372272), Purchase = id(17208380755), TonalStinger = id(15675043410),
	MagicStinger = id(9125641284), BellDing = id(9126073001), Chime = id(9116395089), Whistle = id(9118113825),
	GongWhoosh = id(9114631615), Rumble = id(9118749929), Charge = id(9125980435), DrumRoll = id(9116512298),
	PowerDown = id(9117869243), Cheer = id(9112766176), MagicSwoosh = id(9116412767), MetalClick = id(16480551554),
	BodyImpact2 = id(9113524237), FallThud1 = id(9113480917), ClothWhoosh = id(9113840530), WindLoop = id(9114057104),
	SplashOut = id(9126173160), CoinJingle = id(9113849492),
}

local isClient = RunService:IsClient()
local function lp() return Players.LocalPlayer end
local function attr(a, default)
	local p = lp()
	local v = p and p:GetAttribute(a)
	if type(v) ~= "number" then return default end
	return math.clamp(v, 0, 1)
end

-- ===================== groups =====================
local master, groups = nil, {}
local function ensure(parent, name, vol)
	local g = parent:FindFirstChild(name)
	if not (g and g:IsA("SoundGroup")) then
		g = Instance.new("SoundGroup")
		g.Name = name
		g.Volume = vol
		g.Parent = parent
	end
	return g
end
function A.ensureGroups()
	if master and master.Parent then return master end
	master = ensure(SoundService, "SOPMaster", 1)
	local c = master:FindFirstChildOfClass("CompressorSoundEffect")
	if not c then
		c = Instance.new("CompressorSoundEffect")
		c.Name = "SOPLimiter"
		c.Threshold, c.Ratio, c.Attack, c.Release = A.COMP.Threshold, A.COMP.Ratio, A.COMP.Attack, A.COMP.Release
		c.Parent = master
	end
	for k, n in pairs(A.GROUPS) do groups[k] = ensure(master, n, A.BASE[k]) end
	return master
end
function A.group(kind)
	if not isClient then
		local m = SoundService:FindFirstChild("SOPMaster")
		return m and m:FindFirstChild(A.GROUPS[kind] or "") or nil
	end
	A.ensureGroups()
	return groups[kind]
end
function A.applyVolumes()
	if not isClient then return end
	A.ensureGroups()
	local game_ = attr("GameVolume", 1)
	groups.SFX.Volume = A.BASE.SFX * attr("SFXVolume", 1) * game_
	groups.UI.Volume = A.BASE.UI
	groups.Round.Volume = A.BASE.Round
	local p = lp()
	groups.Ambience.Volume = (p and p:GetAttribute("AmbienceMuted") == true) and 0 or A.BASE.Ambience * game_
	groups.Music.Volume = A.BASE.Music
end
if isClient then
	pcall(A.applyVolumes)
	local p = lp()
	if p then
		for _, a in ipairs({ "GameVolume", "SFXVolume", "AmbienceMuted" }) do
			p:GetAttributeChangedSignal(a):Connect(function() pcall(A.applyVolumes) end)
		end
	end
end

-- ===================== play =====================
function A.uiOn()
	local p = lp()
	return not (p and p:GetAttribute("UISounds") == false)
end
function A.vary(snd, pct)
	pct = pct or A.PITCH
	if snd and pct > 0 then snd.PlaybackSpeed = snd.PlaybackSpeed * (1 + (math.random() * 2 - 1) * pct) end
	return snd
end
-- key = A.LIB name or an rbxassetid. opt = { kind = "SFX"|"UI"|"Round"|"Ambience", vol, speed, var (pitch +-), at, fade, looped }
function A.play(key, opt)
	if not isClient then return nil end
	opt = opt or {}
	local kind = opt.kind or "SFX"
	if kind == "UI" and not A.uiOn() then return nil end
	local sid = A.LIB[key] or key
	if type(sid) ~= "string" then return nil end
	local s = Instance.new("Sound")
	s.Name = "SOPA_" .. tostring(key)
	s.SoundId = sid
	local v = opt.vol or 0.5
	-- UI / round sounds scale by the Settings sliders here (their groups are flat), like SoundManager does
	if kind == "UI" then v *= attr("GameVolume", 1) * attr("UIVolume", 1)
	elseif kind == "Round" then v *= attr("GameVolume", 1) * attr("SFXVolume", 1) end
	s.Volume = v
	s.PlaybackSpeed = opt.speed or 1
	A.vary(s, opt.var == nil and A.PITCH or opt.var)
	s.Looped = opt.looped == true
	s.SoundGroup = A.group(kind) -- before parenting (Settings' Effects group then leaves it alone)
	if typeof(opt.at) == "Instance" then s.Parent = opt.at
	elseif typeof(opt.at) == "Vector3" then
		local a = Instance.new("Attachment")
		a.WorldPosition = opt.at
		a.Parent = Workspace.Terrain
		s.Parent = a
		Debris:AddItem(a, opt.life or 6)
	else
		s.Parent = SoundService
	end
	s:Play()
	if opt.fade then
		task.delay(opt.fade[1], function() if s.Parent then TweenService:Create(s, TweenInfo.new(opt.fade[2]), { Volume = 0 }):Play() end end)
		Debris:AddItem(s, opt.fade[1] + opt.fade[2] + 0.1)
	elseif not s.Looped then
		Debris:AddItem(s, opt.life or 8)
	end
	return s
end

-- dress an item / lab sound right before it plays (ItemClient.sound, LabFX.sound): the SOP_SFX group, and the attacker's
-- hit-confirm tick ("HitMarker", was the menu click) becomes a short metal click with its own pitch range.
function A.dress(snd, name)
	if not (isClient and snd and snd:IsA("Sound")) then return snd end
	if snd.SoundGroup == nil then snd.SoundGroup = A.group("SFX") end
	if name == "HitMarker" then
		snd.SoundId = A.LIB.MetalClick
		snd.Volume = snd.Volume * 0.8
		snd.PlaybackSpeed = 0.95 + math.random() * 0.13
	end
	return snd
end

-- ===================== round stingers (RoundUILocalScript asks; true = handled, the old sound is skipped) =====================
function A.iWon(text)
	local p = lp()
	if not p then return false end
	text = tostring(text or "")
	if p:GetAttribute("InRound") == true then return true end
	return string.find(text, p.Name, 1, true) ~= nil or (p.DisplayName ~= "" and string.find(text, p.DisplayName, 1, true) ~= nil)
end
A.CHEER_DELAY = 0.7 -- v290: the crowd waits for the win sting to land
A.CHEER_VOL = 0.2 -- v290: was 0.35 on top of the sting
local CD = { ["3"] = 0.94, ["2"] = 1.0, ["1"] = 1.08 }
function A.round(action, text)
	if not isClient then return false end
	if action == "Countdown" then
		if CD[text] then -- 3-2-1 builds up: the beep climbs, a metal click under it
			A.play("Beep", { kind = "Round", vol = 0.42, speed = CD[text], var = 0 })
			A.play("MetalClick", { kind = "Round", vol = 0.22, speed = CD[text], var = 0 })
			return true
		elseif text == "GO!" then
			A.play("Success", { kind = "Round", vol = 0.6, var = 0 })
			A.play("Whistle", { kind = "Round", vol = 0.3, var = 0 })
			return true
		end
		return false
	elseif action == "Final3" then
		A.play("Whoosh", { kind = "Round", vol = 0.5, var = 0.04 })
		A.play("GongWhoosh", { kind = "Round", vol = 0.35, var = 0 })
		return true
	elseif action == "Final2" then
		A.play("TonalStinger", { kind = "Round", vol = 0.5, var = 0 })
		A.play("DrumRoll", { kind = "Round", vol = 0.35, var = 0, fade = { 1.6, 0.6 } })
		return true
	elseif action == "SuddenDeath" then
		A.play("Charge", { kind = "Round", vol = 0.45, var = 0 })
		A.play("TonalStinger", { kind = "Round", vol = 0.45, speed = 0.8, var = 0 })
		return true
	elseif action == "WaterRising" then
		A.play("Rumble", { kind = "Round", vol = 0.3, var = 0, fade = { 1.5, 1.5 } }) -- v313 calmer water (v312 0.45)
		return true
	elseif action == "Winner" then
		if A.iWon(text) then
			-- v290: staggered so nothing piles up: the win sting lands alone, the crowd comes in quieter just after it, and
			-- SoundSystem fades the Victory track up underneath at 1.2 s (v287 fired sting + cheer + track in one frame)
			A.play("Victory", { kind = "Round", vol = 0.6, var = 0 })
			task.delay(A.CHEER_DELAY, function()
				A.play("Cheer", { kind = "Round", vol = A.CHEER_VOL, var = 0, fade = { 2, 1.5 } })
			end)
		else
			A.play("PowerDown", { kind = "Round", vol = 0.4, var = 0 })
			A.play("TonalStinger", { kind = "Round", vol = 0.35, speed = 0.7, var = 0 })
		end
		return true
	elseif action == "ResetToLobby" then
		A.play("MagicSwoosh", { kind = "Round", vol = 0.35, var = 0.03 })
		return true
	end
	return false
end

-- ===================== Roll reveal tiers (RollView asks; rank 1 Common .. 6+ Celestial) =====================
function A.reveal(rk)
	if not isClient then return false end
	if not A.uiOn() then return true end -- UI Sounds off: silent, and the old sound is skipped too
	rk = tonumber(rk) or 1
	if rk >= 6 then
		A.play("Rare", { kind = "UI", vol = 0.7, var = 0 })
		A.play("MagicStinger", { kind = "UI", vol = 0.5, var = 0 })
		task.delay(0.35, function() A.play("BellDing", { kind = "UI", vol = 0.4, var = 0 }) end)
	elseif rk == 5 then
		A.play("Rare", { kind = "UI", vol = 0.7, var = 0 })
		A.play("MagicStinger", { kind = "UI", vol = 0.45, var = 0 })
	elseif rk == 4 then
		A.play("Rare", { kind = "UI", vol = 0.65, var = 0 })
		A.play("BellDing", { kind = "UI", vol = 0.35, var = 0 })
	elseif rk == 3 then
		A.play("Success", { kind = "UI", vol = 0.5, var = 0 })
		A.play("Chime", { kind = "UI", vol = 0.3, var = 0 })
	elseif rk == 2 then
		A.play("Success", { kind = "UI", vol = 0.5, var = 0.03 })
	else
		A.play("Claim", { kind = "UI", vol = 0.4, var = 0.04 })
	end
	return true
end

return A
