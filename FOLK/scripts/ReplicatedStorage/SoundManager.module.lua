-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: ReplicatedStorage.SoundManager (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- SoundManager: handles all music and SFX playback
-- Respects player volume attributes set in Settings

local SoundManager = {}
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

-- v287 (Tab, whole-game sound pass): every SoundManager sound goes through ReplicatedStorage.SOPAudio's SoundGroups
-- (menu sounds -> SOP_UI, round / game sounds -> SOP_Round, the music player -> SOP_Music, all under SOPMaster's
-- compressor) and repeated sounds get a small pitch variation (VARY) so they never sound robotic. Optional: without
-- SOPAudio everything plays exactly as before.
local SOPA = nil
pcall(function()
	local m = game:GetService("ReplicatedStorage"):FindFirstChild("SOPAudio")
	if m and RunService:IsClient() then SOPA = require(m) end
end)
-- pitch +- per sound name (0 = stingers / beeps keep their exact pitch)
SoundManager.VARY = { Click = 0.05, Hit = 0.07, KO = 0.06, Whoosh = 0.07, Splash = 0.06, Claim = 0.04, Unlock = 0.04, Equip = 0.05,
	Roll = 0.03, PanelOpen = 0.03, PanelClose = 0.03, Beep = 0, Success = 0, Rare = 0, Victory = 0 }
local HIT_BODY = "rbxassetid://9113524237" -- v287: a soft body impact under the damage "Hit" (verified, ProSoundEffects library)

-- ===== STATE =====
local currentMusic = nil
local musicTween = nil
local pendingMusicId = nil -- v271: track a playMusic call is fading toward
local musicGen = 0
local sfxFolder = nil
local musicFolder = nil

-- ===== MUSIC TRACKS (asset IDs - will be set up by SoundSystem) =====
SoundManager.Tracks = {
	Lobby = "rbxassetid://15689444712",
	Battle = "rbxassetid://9047131592", -- v407: the owner's pick (Oct 22, 3:32 PM directive): Track 2 of the 5 sent Oct 17 = "Omotenashi A" (APM, Roblox-licensed music, free); was rbxassetid://105105608518242
	Victory = "rbxassetid://1837762472", -- v288: "Victory Dance (sting a)" (APM, Roblox-licensed music, 10.8 s, verified live); was the lobby track
	-- v224: Intermission (rbxassetid://132319769870114) removed: the asset is gone from Roblox and nothing ever played it.
}

SoundManager.SFX = {
	Click    = "rbxassetid://87437544236708",
	Roll     = "rbxassetid://78639523732426",
	Whoosh   = "rbxassetid://9126229255",
	Equip    = "rbxassetid://105224765745546",
	Claim    = "rbxassetid://93529351909119",
	Unlock   = "rbxassetid://93529351909119",
	Success  = "rbxassetid://83905358972606",
	Rare     = "rbxassetid://134464238316794",
	Hit      = "rbxassetid://96359585058783",
	KO       = "rbxassetid://79476956608476",
	Beep     = "rbxassetid://7743999789",
	Victory  = "rbxassetid://3454671965",
	Splash   = "rbxassetid://126105529228330",
	-- v252 (Tab, lane A, Oct 14): panel open / close. Roblox's own free UI library sounds (creator: Roblox), short + soft,
	-- checked to load on the live server (Roblox_UI_Whoosh_04 0.35 s, Roblox_UI_Cute_Goodbye 0.28 s).
	PanelOpen  = "rbxassetid://15675012262",
	PanelClose = "rbxassetid://15675081158",
}

-- v252: the Settings "UI Sounds" switch (player attribute UISounds; nil = on). Menu sounds (clicks, panel open/close,
-- claims, roll reveal) ask SoundManager:uiOn() first; round / item / music sounds never do.
function SoundManager:uiOn()
	local p = Players.LocalPlayer
	return not (p and p:GetAttribute("UISounds") == false)
end
function SoundManager:playUI(sfxName, volume, speed)
	if not self:uiOn() then return nil end
	local s = self:playSFX(sfxName, volume, true) -- v266: the UI Volume slider scales menu sounds
	if s and speed then s.PlaybackSpeed = speed end
	return s
end
-- v252: one click per press. Every button got the global click from SoundSystem AND most panels play their own click
-- on the same press, so a tap played two clicks on top of each other. A second "Click" inside 60 ms is dropped.
local lastClickAt = -1

-- ===== INIT =====
function SoundManager:init(player)
	sfxFolder = Instance.new("Folder")
	sfxFolder.Name = "SFX"
	sfxFolder.Parent = player:WaitForChild("PlayerGui", 5) or player

	musicFolder = Instance.new("Folder")
	musicFolder.Name = "Music"
	musicFolder.Parent = sfxFolder.Parent

	-- Create music player
	local music = Instance.new("Sound")
	music.Name = "MusicPlayer"
	music.Looped = true
	music.Volume = player:GetAttribute("MusicVolume") or 1
	if SOPA then pcall(function() music.SoundGroup = SOPA.group("Music") end) end -- v287
	music.Parent = musicFolder
	currentMusic = music
end

-- ===== MUSIC CONTROLS =====
function SoundManager:playMusic(trackName, fadeTime)
	if not currentMusic then return end
	fadeTime = fadeTime or 1.5
	local assetId = self.Tracks[trackName]
	if not assetId then return end
	
	if currentMusic.IsPlaying and currentMusic.SoundId == assetId then return end
	-- v271: RoundSystem asks for "Battle" every second; a second ask while the first is still fading the old track out
	-- stacked another fade and restarted the Battle track once. An ask for the track already on its way is dropped, and
	-- an older ask that a newer one superseded during its fade gives way.
	if pendingMusicId == assetId then return end
	musicGen += 1
	local gen = musicGen
	pendingMusicId = assetId
	
	if currentMusic.IsPlaying then
		-- Fade out current
		musicTween = TweenService:Create(currentMusic, TweenInfo.new(fadeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Volume = 0})
		musicTween:Play()
		musicTween.Completed:Wait()
		if gen ~= musicGen then return end
		currentMusic:Stop()
	end
	pendingMusicId = nil
	
	currentMusic.SoundId = assetId
	currentMusic.Volume = 0
	local player = Players.LocalPlayer
	local targetVol = player:GetAttribute("MusicVolume") or 1
	currentMusic:Play()
	musicTween = TweenService:Create(currentMusic, TweenInfo.new(fadeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Volume = targetVol})
	musicTween:Play()
end

function SoundManager:stopMusic(fadeTime)
	if not currentMusic or not currentMusic.IsPlaying then return end
	musicGen += 1; pendingMusicId = nil -- v271: a stop supersedes a fade in progress
	fadeTime = fadeTime or 1
	musicTween = TweenService:Create(currentMusic, TweenInfo.new(fadeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Volume = 0})
	musicTween:Play()
	-- v290: a track started during this fade (it bumps musicGen) is not stopped by this old timer
	local gen = musicGen
	task.delay(fadeTime, function() if gen == musicGen then currentMusic:Stop() end end)
end

function SoundManager:setMusicVolume(v)
	if currentMusic then
		if musicTween then musicTween:Cancel() end
		musicTween = TweenService:Create(currentMusic, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Volume = v})
		musicTween:Play()
	end
end

-- ===== SFX CONTROLS =====
-- v266 (lane A, Oct 15): Settings "Effects Volume" (SFXVolume) scales game sounds, "UI Volume" (UIVolume) scales menu
-- sounds; both 0..1, nil = 1 (older saves), on top of the master GameVolume as before.
local function catVol(ui)
	local p = Players.LocalPlayer
	local v = p and p:GetAttribute(ui and "UIVolume" or "SFXVolume")
	if type(v) ~= "number" then return 1 end
	return math.clamp(v, 0, 1)
end
SoundManager.catVol = catVol
-- v271: cleanup used to rely on Sound.Ended only. A sound whose asset fails to load (deleted/moderated, as happened to
-- the Intermission track in v224) never fires Ended, so each play leaked a Sound. Safety net: 30 s after playing, a
-- one-shot that never loaded or is no longer playing is destroyed. Looped or still-playing loaded sounds are left alone.
local function reapLater(sfx)
	task.delay(30, function()
		if sfx.Parent and not sfx.Looped and (not sfx.IsLoaded or not sfx.IsPlaying) then sfx:Destroy() end
	end)
end
function SoundManager:playSFX(sfxName, volume, _ui)
	if not sfxFolder then return end
	local assetId = self.SFX[sfxName]
	if not assetId then return end
	if sfxName == "Click" then
		local now = os.clock()
		if now - lastClickAt < 0.06 then return nil end
		lastClickAt = now
	end
	local player = Players.LocalPlayer
	local masterVol = player:GetAttribute("GameVolume") or 1
	local sfx = Instance.new("Sound")
	sfx.Name = sfxName
	sfx.SoundId = assetId
	sfx.Volume = (volume or 1) * masterVol * catVol(_ui)
	if _ui then sfx:SetAttribute("SOPUISound", true) end
	if SOPA then -- v287: mix group + pitch variation
		pcall(function() sfx.SoundGroup = SOPA.group(_ui and "UI" or "Round") end)
		local v = self.VARY[sfxName]
		if v and v > 0 then sfx.PlaybackSpeed = 1 + (math.random() * 2 - 1) * v end
	end
	sfx.Parent = sfxFolder
	sfx:Play()
	sfx.Ended:Connect(function() sfx:Destroy() end)
	reapLater(sfx)
	if SOPA and sfxName == "Hit" then -- v287: damage taken = the hit + a soft body thump under it
		pcall(function() SOPA.play(HIT_BODY, { kind = "Round", vol = 0.25 * (volume or 1), var = 0.07 }) end)
	end
	return sfx
end

function SoundManager:playSFXFromId(assetId, volume)
	if not sfxFolder then return end
	local player = Players.LocalPlayer
	local masterVol = player:GetAttribute("GameVolume") or 1
	local sfx = Instance.new("Sound")
	sfx.SoundId = assetId
	sfx.Volume = (volume or 1) * masterVol * catVol(false)
	sfx.Parent = sfxFolder
	sfx:Play()
	sfx.Ended:Connect(function() sfx:Destroy() end)
	reapLater(sfx)
	return sfx
end

return SoundManager
