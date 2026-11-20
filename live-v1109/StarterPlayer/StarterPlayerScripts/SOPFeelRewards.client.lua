-- SOPFeelRewards (StarterPlayerScripts, LocalScript) - assistant, v944 "juice everything" pass, Nov 9 2026. CLIENT LOOK/SOUND ONLY.
-- Reads only: leaderstats.Coins, the claim remotes' own answers to this client (ClaimDailyReward "Claimed", InviteRewards
-- "claimed", BattlePassClaimed) and MarketplaceService's client "purchase finished" signals. No purchase, reward, amount,
-- data or remote logic is touched or sent.
--  * CASH: when your coins go up, the HUD cash number rolls up to the new amount (~0.5 s) instead of jumping; the final
--    number is exactly what CurrencyUpdater shows. (The "+N" pop beside the box is HudFeel's, the coin jingle is
--    SOPAudioDirector's, both already in the game.) Spending still updates at once.
--  * CLAIMS (Daily reward, Free Rolls, Battle Pass tier): a white pop ring + a gold edge glow + a short confetti burst/rain
--    + a soft bell on top of each panel's own claim sound (the Battle Pass already has its own confetti, so it gets the
--    ring + glow + bell only).
--  * PURCHASE FINISHED (game pass or product, wasPurchased = true): pop ring + gold flash + confetti burst + rain (the
--    purchase chime is SOPAudioDirector's; the cash/rolls fly-to-counter is ShopRewardFX's).
-- Settings: Disable Visual Effects = no confetti/rings; UI Sounds off = no bell. ROLLBACK: delete (place v943).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local player = Players.LocalPlayer
if not player then return end
local F = require(RS:WaitForChild("SOPFeelCore", 20))
local pg = player:WaitForChild("PlayerGui")
local joinedAt = os.clock()

-- ===== cash count-up =====
local function formatNumber(n) -- same as HUD.CurrencyContainer.CurrencyUpdater
	if n >= 1000000 then
		local m = n / 1000000
		if m == math.floor(m) then return string.format("%dM", m) else return string.format("%.1fM", m) end
	elseif n >= 100000 then
		return string.format("%dK", math.floor(n / 1000))
	else
		local s = tostring(math.floor(n))
		local f = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
		if f:sub(1, 1) == "," then f = f:sub(2) end
		return f
	end
end
task.spawn(function()
	local ls = player:WaitForChild("leaderstats", 60)
	local coins = ls and ls:WaitForChild("Coins", 60)
	if not coins then return end
	local last = coins.Value
	local tok = 0
	coins.Changed:Connect(function(v)
		local from = last
		last = v
		tok += 1
		local my = tok
		local hud = pg:FindFirstChild("HUD")
		local lbl = hud and hud:FindFirstChild("CurrencyContainer") and hud.CurrencyContainer:FindFirstChild("CashBar")
		lbl = lbl and lbl:FindFirstChild("Amount")
		if not (lbl and lbl:IsA("TextLabel")) then return end
		if type(v) ~= "number" or type(from) ~= "number" or v <= from or os.clock() - joinedAt < 10 or F.reduced()
			or not hud.Enabled or not lbl.Visible then
			lbl.Text = formatNumber(v)
			return
		end
		task.spawn(function()
			local steps = 12
			for k = 0, steps do
				if my ~= tok then return end
				local u = k / steps
				u = 1 - (1 - u) * (1 - u)
				lbl.Text = formatNumber(math.floor(from + (v - from) * u + 0.5))
				if k < steps then task.wait(0.04) end
			end
			if my == tok then lbl.Text = formatNumber(v) end
		end)
	end)
end)

-- ===== celebrations =====
local function center()
	local cam = workspace.CurrentCamera
	local vs = cam and cam.ViewportSize or Vector2.new(1280, 720)
	return Vector2.new(vs.X / 2, vs.Y * 0.42)
end
local lastCel = 0
local function celebrate(kind)
	local now = os.clock()
	if now - lastCel < 0.4 then return end
	lastCel = now
	local o = center()
	F.ring(o, F.WHITE, 300, 0.45)
	task.delay(0.08, function() F.ring(o, F.GOLD, 380, 0.55) end)
	F.edge(F.GOLD, 0.35, 0.6)
	if kind == "purchase" then
		F.flash(F.GOLD, 0.16, 0.35)
		F.confetti(50, o, nil, { spread = 300, life = 1.3 })
		task.delay(0.2, function() F.confetti(35, nil, nil, { life = 1.3 }) end)
	elseif kind == "bp" then
		F.sound("BellDing", 0.3, "UI")
	else
		F.flash(F.WHITE, 0.12, 0.25)
		F.confetti(40, o, nil, { spread = 260, life = 1.2 })
		F.sound("BellDing", 0.3, "UI")
	end
end

task.spawn(function()
	local ev = RS:WaitForChild("ClaimDailyReward", 30)
	if ev and ev:IsA("RemoteEvent") then
		ev.OnClientEvent:Connect(function(action) if action == "Claimed" then celebrate("daily") end end)
	end
end)
task.spawn(function()
	local ev = RS:WaitForChild("InviteRewards", 30)
	if ev and ev:IsA("RemoteEvent") then
		ev.OnClientEvent:Connect(function(status) if status == "claimed" then celebrate("freerolls") end end)
	end
end)
task.spawn(function()
	local ev = RS:WaitForChild("BattlePassClaimed", 30)
	if ev and ev:IsA("RemoteEvent") then
		ev.OnClientEvent:Connect(function(results)
			if type(results) == "table" and next(results) == nil then return end
			celebrate("bp")
		end)
	end
end)
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(plr, _, wasPurchased)
	if plr == player and wasPurchased == true then celebrate("purchase") end
end)
MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, _, isPurchased)
	if userId == player.UserId and isPurchased == true then celebrate("purchase") end
end)
