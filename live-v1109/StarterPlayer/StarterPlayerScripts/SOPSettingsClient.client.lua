-- SOPSettingsClient (assistant, Nov 10 2026, Settings remake): applies the NEW settings on this screen. Client-side looks only.
--  * Chat Bubbles (BubbleChat): the chat bubbles over players' heads (TextChatService bubble chat) on / off for you.
--  * Hide Others' Effects (HideOthersFX): trails, auras, sparkles and other particle effects on OTHER players are switched off for
--    you (your own stay). Each effect's own on/off state is remembered and put back exactly when you turn it off again. Works with
--    Low Detail / Particle FX (an effect those keep off stays off).
--  * Game Volume = the master: it now also scales the music (the SOP_Music group; SOPAudio leaves it at its base 0.8).
-- Values come from the server (SOPSettingsServer, saved in SOPSettings_v1); the Settings panel sets them through RS.SOPSettingsSet.
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local TextChatService = game:GetService("TextChatService")
local player = Players.LocalPlayer

-- v952: the server answers a change it dropped (too many taps in 10 s) with its own value: show that one
task.spawn(function()
	local rem = game:GetService("ReplicatedStorage"):WaitForChild("SOPSettingsSet", 30)
	if rem and rem:IsA("RemoteEvent") then
		rem.OnClientEvent:Connect(function(k, v)
			if type(k) == "string" and (v == nil or type(v) == "boolean" or type(v) == "string" or type(v) == "number") then
				player:SetAttribute(k, v)
			end
		end)
	end
end)

-- ===== chat bubbles =====
local function applyBubbles()
	local on = player:GetAttribute("BubbleChat") ~= false
	pcall(function()
		local cfg = TextChatService:FindFirstChildOfClass("BubbleChatConfiguration")
		if cfg then cfg.Enabled = on end
	end)
end
player:GetAttributeChangedSignal("BubbleChat"):Connect(applyBubbles)
task.defer(applyBubbles)
TextChatService.ChildAdded:Connect(function(c) if c:IsA("BubbleChatConfiguration") then task.defer(applyBubbles) end end)

-- ===== hide other players' effects =====
local FX = { ParticleEmitter = true, Trail = true, Beam = true, Fire = true, Smoke = true, Sparkles = true }
local MARK = "__SOPHideOthers"
local function fxOn() return player:GetAttribute("HideOthersFX") == true end
local function keepOffByOthers() return player:GetAttribute("LowDetailMode") == true or player:GetAttribute("DisableVisualEffects") == true end
local function hideOne(d)
	if not FX[d.ClassName] then return end
	if d:GetAttribute(MARK) == nil then d:SetAttribute(MARK, d.Enabled) end
	pcall(function() d.Enabled = false end)
end
local function showOne(d)
	if not FX[d.ClassName] then return end
	local orig = d:GetAttribute(MARK)
	if orig == nil then return end
	d:SetAttribute(MARK, nil)
	if keepOffByOthers() then
		-- Low Detail / Particle FX off holds it now: hand them its real state so they bring it back later
		if d:GetAttribute("__origEnabled_LD") == nil and player:GetAttribute("LowDetailMode") == true then d:SetAttribute("__origEnabled_LD", orig) end
		if d:GetAttribute("__origEnabled") == nil and player:GetAttribute("DisableVisualEffects") == true then d:SetAttribute("__origEnabled", orig) end
		return
	end
	pcall(function() d.Enabled = orig end)
end
local charConns = {}
local function watchChar(p, ch)
	if charConns[p] then charConns[p]:Disconnect() charConns[p] = nil end
	if not ch then return end
	if fxOn() then for _, d in ipairs(ch:GetDescendants()) do hideOne(d) end end
	charConns[p] = ch.DescendantAdded:Connect(function(d)
		if fxOn() and FX[d.ClassName] then task.defer(function() if d.Parent and fxOn() then hideOne(d) end end) end
	end)
end
local function hookPlayer(p)
	if p == player then return end
	p.CharacterAdded:Connect(function(ch) watchChar(p, ch) end)
	if p.Character then watchChar(p, p.Character) end
end
for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
Players.PlayerAdded:Connect(hookPlayer)
Players.PlayerRemoving:Connect(function(p) if charConns[p] then charConns[p]:Disconnect() charConns[p] = nil end end)
local function applyHide()
	local on = fxOn()
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player and p.Character then
			for _, d in ipairs(p.Character:GetDescendants()) do
				if on then hideOne(d) else showOne(d) end
			end
		end
	end
end
player:GetAttributeChangedSignal("HideOthersFX"):Connect(applyHide)
task.defer(applyHide)

-- ===== Game Volume on the music =====
local MUSIC_BASE = 0.8 -- SOPAudio.BASE.Music
local function applyMusicMaster()
	local m = SoundService:FindFirstChild("SOPMaster")
	local g = m and m:FindFirstChild("SOP_Music")
	if not (g and g:IsA("SoundGroup")) then return end
	local v = player:GetAttribute("GameVolume")
	v = type(v) == "number" and math.clamp(v, 0, 1) or 1
	g.Volume = MUSIC_BASE * v
end
for _, a in ipairs({ "GameVolume", "SFXVolume", "AmbienceMuted" }) do
	-- SOPAudio.applyVolumes resets the music group to its base on these; this runs after it
	player:GetAttributeChangedSignal(a):Connect(function() task.defer(applyMusicMaster) end)
end
task.delay(1, applyMusicMaster)
task.delay(6, applyMusicMaster)
