-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterPlayer.StarterPlayerScripts.SOPAudioDirector (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- SOPAudioDirector (StarterPlayerScripts, LocalScript) - Tab, v287 whole-game sound pass, Oct 15 2026.
-- The sounds no other script owns, all client-side and through ReplicatedStorage.SOPAudio's mix:
--  * button hover (mouse only, soft, 50 ms throttle)      * Shop open / close (SOUND ONLY: the Shop itself is untouched)
--  * purchase finished = a purchase chime (sound only; no purchase logic is read or changed)
--  * wind at pillar height (louder the higher you are above the water and the faster you fall; in a round only)
--  * a splash-out when you climb out of the water         * a soft cloth whoosh on jump, a thud on a real landing
--  * a coin jingle when your Coins go up (0.4 s throttle)
-- Settings: UI Sounds off = no hover / shop / purchase sounds; Ambience Muted = no wind; sliders via SOPAudio's groups.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local MPS = game:GetService("MarketplaceService")

local player = Players.LocalPlayer
local m = RS:WaitForChild("SOPAudio", 20)
if not m then return end
local okA, A = pcall(require, m)
if not okA or type(A) ~= "table" then return end
local Director = { hovered = 0, shop = 0, coins = 0, wind = 0 }
_G.SOPAudioDirector = Director -- (test handle)

-- ===== hover (mouse only) =====
local lastHover = 0
local function hookButton(b)
	if not b:IsA("GuiButton") or b:GetAttribute("SOPHover") then return end
	b:SetAttribute("SOPHover", true)
	b.MouseEnter:Connect(function()
		if not UIS.MouseEnabled or UIS.TouchEnabled and not UIS.KeyboardEnabled then return end
		local t = os.clock()
		if t - lastHover < 0.05 then return end
		lastHover = t
		Director.hovered += 1
		A.play("Hover", { kind = "UI", vol = 0.12, var = 0.04 })
	end)
end
local pg = player:WaitForChild("PlayerGui")
task.spawn(function()
	for _, d in ipairs(pg:GetDescendants()) do hookButton(d) end
	pg.DescendantAdded:Connect(hookButton)
end)

-- ===== Shop open / close (sound only) =====
local function hookShop(sg)
	if not sg:IsA("ScreenGui") or sg.Name ~= "ShopGui" then return end
	local was, last = sg.Enabled, 0
	sg:GetPropertyChangedSignal("Enabled"):Connect(function()
		if sg.Enabled == was then return end
		was = sg.Enabled
		local t = os.clock()
		if t - last < 0.25 then return end
		last = t
		Director.shop += 1
		A.play(sg.Enabled and "PanelOpen" or "PanelClose", { kind = "UI", vol = 0.32, var = 0.03 })
	end)
end
for _, c in ipairs(pg:GetChildren()) do hookShop(c) end
pg.ChildAdded:Connect(hookShop)

-- ===== purchase finished (sound only) =====
local function bought() A.play("Purchase", { kind = "UI", vol = 0.45, var = 0 }) end
pcall(function() MPS.PromptProductPurchaseFinished:Connect(function(uid, _, ok) if ok and uid == player.UserId then bought() end end) end)
pcall(function() MPS.PromptGamePassPurchaseFinished:Connect(function(p, _, ok) if ok and p == player then bought() end end) end)
pcall(function() MPS.PromptPurchaseFinished:Connect(function(p, _, ok) if ok and p == player then bought() end end) end)

-- ===== coins =====
local lastCoin = 0
task.spawn(function()
	local ls = player:WaitForChild("leaderstats", 30)
	local coins = ls and ls:WaitForChild("Coins", 30)
	if not (coins and coins:IsA("ValueBase")) then return end
	local prev = tonumber(coins.Value) or 0
	coins.Changed:Connect(function()
		local v = tonumber(coins.Value) or 0
		if v > prev and os.clock() - lastCoin >= 0.4 then
			lastCoin = os.clock()
			Director.coins += 1
			A.play("CoinJingle", { kind = "UI", vol = 0.3, var = 0.05 })
		end
		prev = v
	end)
end)

-- ===== character: jump / land / splash-out =====
local function hookChar(char)
	local hum = char:WaitForChild("Humanoid", 10)
	local root = char:WaitForChild("HumanoidRootPart", 10)
	if not (hum and root) then return end
	local lastLand = 0
	hum.StateChanged:Connect(function(old, new)
		if new == Enum.HumanoidStateType.Jumping then
			A.play("ClothWhoosh", { kind = "SFX", vol = 0.2, var = 0.07, at = root })
		elseif new == Enum.HumanoidStateType.Landed then
			local fall = -root.AssemblyLinearVelocity.Y
			if fall > 25 and os.clock() - lastLand > 0.3 then
				lastLand = os.clock()
				A.play("FallThud1", { kind = "SFX", vol = math.clamp(0.15 + fall / 200, 0.15, 0.4), var = 0.07, at = root })
			end
		elseif old == Enum.HumanoidStateType.Swimming and new ~= Enum.HumanoidStateType.Dead then
			A.play("SplashOut", { kind = "SFX", vol = 0.35, var = 0.06, at = root })
		end
	end)
end
if player.Character then task.spawn(hookChar, player.Character) end
player.CharacterAdded:Connect(hookChar)

-- ===== wind at height (in a round) =====
local wind = nil
local function waterY()
	local w = Workspace:FindFirstChild("SOPWaterSurface")
	if w and w:IsA("BasePart") then return w.Position.Y end
	if w and w:IsA("Model") then return w:GetPivot().Position.Y end
	return 0
end
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.1 then return end
	local step = acc
	acc = 0
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local target = 0
	if root and player:GetAttribute("InRound") == true and player:GetAttribute("AmbienceMuted") ~= true then
		local h = root.Position.Y - waterY()
		local fall = math.max(0, -root.AssemblyLinearVelocity.Y)
		target = math.clamp((h - 12) / 70, 0, 1) * 0.25 + math.clamp((fall - 30) / 70, 0, 1) * 0.35
	end
	if target > 0.01 and not wind then
		wind = A.play("WindLoop", { kind = "Ambience", vol = 0, var = 0, looped = true })
	end
	if wind then
		local v = wind.Volume + (target - wind.Volume) * math.clamp(step * 3, 0, 1)
		wind.Volume = v
		Director.wind = v
		if target <= 0.01 and v < 0.01 then wind:Destroy() wind = nil end
	end
end)
