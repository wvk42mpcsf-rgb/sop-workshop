-- MyItemsNov13Client (TEMPLATE): a LocalScript in StarterPlayer.StarterPlayerScripts. LOOK ONLY (never decides hits).
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local fxEv = RS:WaitForChild("N13ItemsFX", 30)
if not fxEv then return end
local SOUNDS = { "rbxassetid://0", "rbxassetid://0", "rbxassetid://0" } -- reuse sounds ALREADY in the place (no audio uploads)

local function playHitSound(at)
	local s = Instance.new("Sound")
	s.SoundId = SOUNDS[math.random(#SOUNDS)]
	s.PlaybackSpeed = 0.92 + math.random() * 0.16 -- pitch 0.92-1.08
	s.Volume = 0.8
	local a = Instance.new("Attachment") a.WorldPosition = at a.Parent = workspace.Terrain
	s.Parent = a s:Play()
	Debris:AddItem(a, 2)
end

local function flash(model)
	-- white flash 3-5 frames: a Highlight that fades
	local h = Instance.new("Highlight")
	h.FillColor = Color3.new(1, 1, 1) h.FillTransparency = 0 h.OutlineTransparency = 1
	h.Parent = model
	task.delay(0.07, function() h:Destroy() end)
end

fxEv.OnClientEvent:Connect(function(kind, id, char, pos, hits)
	if kind == "n13use" then
		playHitSound(pos)
		-- add a ring / puff here (see ReplicatedStorage.ItemFXNov12Lib shapes and ItemSystem.ItemFXNov12 for examples)
	end
end)
-- Per-target hits also arrive on RS.Nov9ItemsFX as ("n9hit", id, model, pos, ownerId, dir, power, kind):
local n9 = RS:WaitForChild("Nov9ItemsFX", 30)
if n9 then
	n9.OnClientEvent:Connect(function(kind, id, model, pos, ownerId, dir, power)
		if kind ~= "n9hit" or id ~= "MyItem_Nov13" then return end
		if model then flash(model) end
		playHitSound(pos)
	end)
end
