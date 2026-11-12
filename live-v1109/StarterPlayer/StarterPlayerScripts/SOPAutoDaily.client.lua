-- SOPAutoDaily (assistant, Nov 10 2026, v947): Settings "Auto-Claim Daily" (AutoClaimDaily, default OFF, saved in SOPSettings_v1).
-- the owner asked for it Nov 9 8:39 PM. When on, today's daily reward is claimed for you as soon as it is ready: right after you join
-- (once your save has loaded) and when the day rolls over (UTC midnight, the same clock the Daily panel counts down to).
-- HOW (no locked or reward script edited): it fires the SAME remote the Daily panel's CLAIM button fires
-- (ReplicatedStorage.ClaimDailyReward:FireServer(), no arguments), and only when the server's own replicated state says the reward
-- is claimable (DataLoaded = true and DailyRewardLastClaimDate is not today). The server (DailyRewardManager) still decides
-- everything: amounts, streak, cooldown, its in-flight lock and its rate limit are unchanged. The usual claim feedback runs off the
-- server's "Claimed" answer (sound, Daily panel, HUD badge, the claim confetti); this adds one small toast. Never claims mid-round.
-- Free Rolls, the Battle Pass and the Daily Spin wheel are not touched.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local player = Players.LocalPlayer

local claimEvent = RS:WaitForChild("ClaimDailyReward", 30)
if not (claimEvent and claimEvent:IsA("RemoteEvent")) then return end

local function on() return player:GetAttribute("AutoClaimDaily") == true end
local function today()
	local t = os.time()
	pcall(function() t = math.floor(workspace:GetServerTimeNow()) end)
	return os.date("!%Y-%m-%d", t)
end
local function claimable()
	if player:GetAttribute("DataLoaded") ~= true then return false end
	local last = player:GetAttribute("DailyRewardLastClaimDate")
	return last ~= today()
end

-- ===== small toast (white pill, navy FredokaOne, the HUD's own Daily "31" icon) =====
local hex = Color3.fromHex
local NAVY, SLATE, LINE, GOLD = hex("1E2A4A"), hex("5A6785"), hex("E3E8F0"), hex("F5B73B")
local gui, pill, pillScale, msgL, subL
local function new(c, props, parent)
	local o = Instance.new(c)
	for k, v in pairs(props or {}) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function build()
	if gui and gui.Parent then return end
	gui = new("ScreenGui", { Name = "SOPAutoDailyToast", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 310, Enabled = true }, player:WaitForChild("PlayerGui"))
	pill = new("Frame", { Name = "Toast", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -120), Size = UDim2.fromOffset(380, 76),
		BackgroundColor3 = Color3.new(1, 1, 1), Visible = false }, gui)
	new("UICorner", { CornerRadius = UDim.new(0, 38) }, pill)
	new("UIStroke", { Thickness = 2.5, Color = GOLD, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pill)
	pillScale = new("UIScale", { Scale = 1 }, pill)
	new("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(60, 60),
		Image = "rbxassetid://124958364850954", ScaleType = Enum.ScaleType.Fit }, pill)
	msgL = new("TextLabel", { Name = "Title", BackgroundTransparency = 1, Position = UDim2.fromOffset(82, 10), Size = UDim2.new(1, -100, 0, 30),
		Font = Enum.Font.FredokaOne, Text = "Daily reward claimed!", TextSize = 24, TextColor3 = NAVY, TextXAlignment = Enum.TextXAlignment.Left }, pill)
	subL = new("TextLabel", { Name = "Reward", BackgroundTransparency = 1, Position = UDim2.fromOffset(82, 40), Size = UDim2.new(1, -100, 0, 24),
		Font = Enum.Font.FredokaOne, Text = "", TextSize = 18, TextColor3 = SLATE, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, pill)
end
local showGen = 0
local function toast(label)
	build()
	showGen += 1
	local my = showGen
	local okDP, DP = pcall(require, RS:FindFirstChild("DeviceProfile"))
	local s = 1
	if okDP and DP and DP.HudScale then s = math.clamp(DP.HudScale, 0.6, 1.3) end
	pillScale.Scale = s
	local top = 58
	pcall(function() local r = GuiService.TopbarInset if r and r.Height > 0 then top = r.Max.Y end end)
	subL.Text = (type(label) == "string" and label ~= "") and ("+" .. label .. " (Auto-Claim is on)") or "Auto-Claim is on"
	pill.Visible = true
	local reduced = player:GetAttribute("ReducedMotion") == true
	local shown = UDim2.new(0.5, 0, 0, top + 10)
	if reduced then pill.Position = shown
	else
		pill.Position = UDim2.new(0.5, 0, 0, -120)
		TweenService:Create(pill, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = shown }):Play()
	end
	task.delay(3.4, function()
		if my ~= showGen then return end
		if reduced then pill.Visible = false return end
		local tw = TweenService:Create(pill, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.new(0.5, 0, 0, -120) })
		tw:Play()
		tw.Completed:Once(function() if my == showGen then pill.Visible = false end end)
	end)
end

-- ===== the auto-claim =====
local waitingAnswer = false -- a claim WE sent and the server has not answered yet
local lastFire = -math.huge
local tries, triesDay = 0, ""
local function try()
	if not on() or not claimable() then return end
	if player:GetAttribute("InRound") == true then return end -- after the round, in the lobby
	if os.clock() - lastFire < 20 then return end -- the server allows 4 claims a minute; this sends at most 3
	local d = today()
	if d ~= triesDay then triesDay, tries = d, 0 end
	if tries >= 4 then return end -- the server said no 4 times today (it stays quiet on a "no"): stop until tomorrow
	tries += 1
	lastFire = os.clock()
	waitingAnswer = true
	claimEvent:FireServer()
	task.delay(8, function() waitingAnswer = false end)
end
claimEvent.OnClientEvent:Connect(function(action, _dayIndex, label)
	if action ~= "Claimed" then return end
	if waitingAnswer then
		waitingAnswer = false
		toast(label)
	end
end)
for _, a in ipairs({ "AutoClaimDaily", "DataLoaded", "DailyRewardLastClaimDate", "InRound" }) do
	player:GetAttributeChangedSignal(a):Connect(function() task.delay(1.5, try) end)
end
task.spawn(function()
	while true do
		task.wait(5) -- also catches the UTC-midnight roll-over (the same moment the Daily panel's timer hits "Ready now!")
		pcall(try)
	end
end)
print("[SOPAutoDaily] ready")
