-- HotPotatoHUD (task d4ad5080, Oct 23 2026; the owner 3:46 PM: "improve Hot Potato's blessing UI"). Looks only, read-only (no remotes).
-- 1) Over every bomb holder's head (players and bots), seen by everyone: a big ticking fuse tag - bomb, seconds left, a fuse bar
--    that burns down, yellow -> orange -> red, pulsing and flashing red in the last 3 s.
-- 2) A side card on everyone's screen while a bomb is live: who has it ("YOU have the bomb!" / "<name> has the bomb") and the
--    seconds, red pulse near the boom.
-- 3) The holder's own screen edges pulse red in the last 3 s.
-- 4) For a Hot Potato: a target reticle on the nearest player/bot within throw range (KitAbilities range, 65 studs since Nov 9) so you know who the bomb will go
--    to (and "OUT OF RANGE" when nobody is close and you hold a bomb).
-- Reads the attributes HotPotatoServer already sets (HPBombUntil, HPBombLeft on the holder's model). The locked blessing button
-- (KitAbilityUI / SOPActionHUD) and HotPotatoClient's banner are untouched.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local RANGE, FUSE = 15, 8
pcall(function() local KA = require(RS:WaitForChild("KitAbilities", 10)) local d = KA["Hot Potato"] if d then RANGE = d.range or RANGE FUSE = d.fuse or FUSE end end)
local PLATE, PLATE2 = Color3.fromRGB(27, 34, 50), Color3.fromRGB(18, 22, 30)
local YEL, ORA, RED = Color3.fromRGB(255, 209, 102), Color3.fromRGB(255, 140, 40), Color3.fromRGB(255, 70, 70)
local function heat(left) return left > 5 and YEL or (left > 2.5 and ORA or RED) end
local function secondsLeft(m)
	local paused = m:GetAttribute("HPBombLeft")
	if type(paused) == "number" then return paused end
	local u = m:GetAttribute("HPBombUntil")
	if type(u) ~= "number" then return nil end
	return math.max(0, u - workspace:GetServerTimeNow())
end

-- ===== 1) over-head fuse tags =====
local tags = {} -- [Model] = { bb, num, bar, fill }
local function makeTag(m)
	local head = m:FindFirstChild("Head") or m:FindFirstChild("HumanoidRootPart")
	if not head then return nil end
	local bb = Instance.new("BillboardGui") bb.Name = "HPFuseTag" bb.Adornee = head bb.AlwaysOnTop = true bb.LightInfluence = 0
	bb.Size = UDim2.fromOffset(120, 64) bb.StudsOffset = Vector3.new(0, 4.2, 0) bb.MaxDistance = 260 bb.ResetOnSpawn = false bb.Parent = pg
	local plate = Instance.new("Frame") plate.Size = UDim2.fromScale(1, 0.72) plate.BackgroundColor3 = PLATE plate.BackgroundTransparency = 0.05 plate.Parent = bb
	Instance.new("UICorner", plate).CornerRadius = UDim.new(0, 12)
	local st = Instance.new("UIStroke") st.Color = YEL st.Thickness = 3 st.Parent = plate
	local grad = Instance.new("UIGradient") grad.Color = ColorSequence.new(PLATE, PLATE2) grad.Rotation = 90 grad.Parent = plate
	local icon = Instance.new("TextLabel") icon.BackgroundTransparency = 1 icon.Size = UDim2.fromScale(0.42, 1) icon.Text = "💣" icon.TextScaled = true icon.Font = Enum.Font.FredokaOne icon.Parent = plate
	local num = Instance.new("TextLabel") num.BackgroundTransparency = 1 num.Position = UDim2.fromScale(0.42, 0) num.Size = UDim2.fromScale(0.56, 1)
	num.Font = Enum.Font.FredokaOne num.TextScaled = true num.TextColor3 = YEL num.Text = "8" num.Parent = plate
	local ns = Instance.new("UIStroke") ns.Color = Color3.fromRGB(10, 10, 14) ns.Thickness = 2 ns.Parent = num
	local bar = Instance.new("Frame") bar.Position = UDim2.fromScale(0.06, 0.8) bar.Size = UDim2.fromScale(0.88, 0.16) bar.BackgroundColor3 = PLATE2 bar.Parent = bb
	Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
	local fill = Instance.new("Frame") fill.Size = UDim2.fromScale(1, 1) fill.BackgroundColor3 = YEL fill.Parent = bar
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
	local spark = Instance.new("TextLabel") spark.BackgroundTransparency = 1 spark.AnchorPoint = Vector2.new(0.5, 0.5) spark.Size = UDim2.fromOffset(18, 18)
	spark.Position = UDim2.fromScale(1, 0.5) spark.Text = "✦" spark.TextScaled = true spark.TextColor3 = Color3.fromRGB(255, 240, 180) spark.Font = Enum.Font.FredokaOne spark.Parent = fill
	local sc = Instance.new("UIScale") sc.Parent = bb
	return { bb = bb, num = num, fill = fill, stroke = st, scale = sc, spark = spark, shown = -1 }
end
local function holders()
	local out = {}
	for _, p in ipairs(Players:GetPlayers()) do local c = p.Character if c and type(c:GetAttribute("HPBombUntil")) == "number" then table.insert(out, { m = c, p = p }) end end
	local bots = workspace:FindFirstChild("Bots")
	if bots then for _, b in ipairs(bots:GetChildren()) do if b:IsA("Model") and type(b:GetAttribute("HPBombUntil")) == "number" then table.insert(out, { m = b }) end end end
	return out
end

-- ===== 2) side card + 3) red edges =====
local gui = Instance.new("ScreenGui") gui.Name = "HotPotatoHUD" gui.ResetOnSpawn = false gui.IgnoreGuiInset = true gui.DisplayOrder = 5 gui.Parent = pg
local card = Instance.new("Frame") card.Name = "BombCard" card.AnchorPoint = Vector2.new(0, 0.5) card.Position = UDim2.new(0, 14, 0.52, 0)
-- Nov 2 2026 (overnight job B, lane gui2b; the owner Nov 1: every GUI in the Shop GUI's colour scheme): the side card is the Shop's
-- white face + ink outline now, navy words; the seconds keep their yellow -> orange -> red heat with an ink outline. Look only.
card.Size = UDim2.fromOffset(250, 62) card.BackgroundColor3 = Color3.new(1, 1, 1) card.Visible = false card.Parent = gui
Instance.new("UICorner", card).CornerRadius = UDim.new(0, 14)
local cst = Instance.new("UIStroke") cst.Color = Color3.fromRGB(21, 19, 31) cst.Thickness = 3.5 cst.Parent = card
local cg = Instance.new("UIGradient") cg.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 233, 222)) cg.Rotation = 90 cg.Parent = card
local accent = Instance.new("Frame") accent.Size = UDim2.new(0, 6, 1, -16) accent.Position = UDim2.fromOffset(8, 8) accent.BackgroundColor3 = YEL accent.BorderSizePixel = 0 accent.Parent = card
Instance.new("UICorner", accent).CornerRadius = UDim.new(1, 0)
local cIcon = Instance.new("TextLabel") cIcon.BackgroundTransparency = 1 cIcon.Position = UDim2.fromOffset(20, 6) cIcon.Size = UDim2.fromOffset(50, 50) cIcon.Text = "💣" cIcon.TextScaled = true cIcon.Font = Enum.Font.FredokaOne cIcon.Parent = card
local cWho = Instance.new("TextLabel") cWho.BackgroundTransparency = 1 cWho.Position = UDim2.fromOffset(74, 8) cWho.Size = UDim2.new(1, -140, 0, 26)
cWho.Font = Enum.Font.FredokaOne cWho.TextScaled = true cWho.TextXAlignment = Enum.TextXAlignment.Left cWho.TextColor3 = Color3.fromRGB(27, 31, 59) cWho.Text = "" cWho.Parent = card
local cSub = Instance.new("TextLabel") cSub.BackgroundTransparency = 1 cSub.Position = UDim2.fromOffset(74, 34) cSub.Size = UDim2.new(1, -140, 0, 20)
cSub.Font = Enum.Font.FredokaOne cSub.TextScaled = true cSub.TextXAlignment = Enum.TextXAlignment.Left cSub.TextColor3 = Color3.fromRGB(107, 112, 144) cSub.Text = "" cSub.Parent = card
local cNum = Instance.new("TextLabel") cNum.BackgroundTransparency = 1 cNum.AnchorPoint = Vector2.new(1, 0) cNum.Position = UDim2.new(1, -10, 0, 6) cNum.Size = UDim2.fromOffset(54, 50)
cNum.Font = Enum.Font.FredokaOne cNum.TextScaled = true cNum.TextColor3 = YEL cNum.Text = "" cNum.Parent = card
do local ns = Instance.new("UIStroke") ns.Color = Color3.fromRGB(21, 19, 31) ns.Thickness = 2.5 ns.Parent = cNum end
local cScale = Instance.new("UIScale") cScale.Parent = card
local edges = {}
for i, spec in ipairs({ { UDim2.new(1, 0, 0, 90), UDim2.new(0, 0, 0, 0), 90 }, { UDim2.new(1, 0, 0, 90), UDim2.new(0, 0, 1, -90), -90 }, { UDim2.new(0, 90, 1, 0), UDim2.new(0, 0, 0, 0), 0 }, { UDim2.new(0, 90, 1, 0), UDim2.new(1, -90, 0, 0), 180 } }) do
	local f = Instance.new("Frame") f.Size = spec[1] f.Position = spec[2] f.BackgroundColor3 = RED f.BorderSizePixel = 0 f.BackgroundTransparency = 1 f.Parent = gui
	local g = Instance.new("UIGradient") g.Rotation = spec[3] g.Transparency = NumberSequence.new(0, 1) g.Parent = f
	edges[i] = f
end
local function compact() local cam = workspace.CurrentCamera return cam and cam.ViewportSize.X < 700 end

-- ===== 4) target reticle =====
local ring = Instance.new("Part") ring.Name = "HPReticle" ring.Anchored = true ring.CanCollide = false ring.CanQuery = false ring.CanTouch = false ring.CastShadow = false
ring.Shape = Enum.PartType.Cylinder ring.Material = Enum.Material.Neon ring.Color = ORA ring.Size = Vector3.new(0.15, 7, 7) ring.Transparency = 1
local hole = Instance.new("Part") hole.Name = "HPReticleIn" hole.Anchored = true hole.CanCollide = false hole.CanQuery = false hole.CanTouch = false hole.CastShadow = false
hole.Shape = Enum.PartType.Cylinder hole.Material = Enum.Material.SmoothPlastic hole.Color = PLATE2 hole.Size = Vector3.new(0.17, 5.6, 5.6) hole.Transparency = 1
local rbb = Instance.new("BillboardGui") rbb.Name = "HPTargetTag" rbb.AlwaysOnTop = true rbb.Size = UDim2.fromOffset(110, 30) rbb.StudsOffset = Vector3.new(0, 3.2, 0) rbb.Enabled = false
local rt = Instance.new("TextLabel") rt.Size = UDim2.fromScale(1, 1) rt.BackgroundColor3 = PLATE rt.BackgroundTransparency = 0.1 rt.Font = Enum.Font.FredokaOne rt.TextScaled = true rt.TextColor3 = ORA rt.Text = "🎯 TARGET" rt.Parent = rbb
Instance.new("UICorner", rt).CornerRadius = UDim.new(0, 8)
local function placeReticle() if not ring.Parent then local f = workspace:FindFirstChild("HPLocal") or Instance.new("Folder") f.Name = "HPLocal" f.Parent = workspace ring.Parent = f hole.Parent = f end if not rbb.Parent then rbb.Parent = pg end end
local function nearestTarget(myRoot, myChar)
	local best, bd = nil, RANGE
	local function consider(m)
		if m == myChar then return end
		local r = m:FindFirstChild("HumanoidRootPart") local h = m:FindFirstChildOfClass("Humanoid")
		if not r or not h or h.Health <= 0 then return end
		local d = (r.Position - myRoot.Position).Magnitude
		if d <= bd then best, bd = m, d end
	end
	for _, p in ipairs(Players:GetPlayers()) do if p.Character and p ~= player and p:GetAttribute("InRound") == true then consider(p.Character) end end
	local bots = workspace:FindFirstChild("Bots") if bots then for _, b in ipairs(bots:GetChildren()) do if b:IsA("Model") then consider(b) end end end
	return best
end

local out = Instance.new("TextLabel") out.Name = "OutOfRange" out.AnchorPoint = Vector2.new(0.5, 0) out.Position = UDim2.new(0.5, 0, 0.34, 0) out.Size = UDim2.fromOffset(240, 30)
out.BackgroundColor3 = PLATE out.BackgroundTransparency = 0.1 out.Font = Enum.Font.FredokaOne out.TextScaled = true out.TextColor3 = Color3.fromRGB(200, 205, 220)
out.Text = ("Nobody within %d studs - get closer!"):format(RANGE) out.Visible = false out.Parent = gui
Instance.new("UICorner", out).CornerRadius = UDim.new(0, 10)

local t0 = os.clock()
-- LagFixNov11 (assistant, Nov 11 2026): with no bomb anywhere and no Hot Potato aiming, this ran a full scan every frame for nothing;
-- now it checks 10 times a second while idle (a new bomb shows within 0.1 s) and every frame while anything is live.
local lfIdleUntil = 0
local function lagFixOn() local v = game:GetService("ReplicatedStorage"):FindFirstChild("LagFixNov11") return v ~= nil and v:IsA("BoolValue") and v.Value end
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	if now < lfIdleUntil then return end
	local inRound = player:GetAttribute("InRound") == true
	-- 1) tags
	local hs = holders()
	local live = {}
	for _, h in ipairs(hs) do
		local m = h.m
		live[m] = true
		local tg = tags[m]
		if not tg then tg = makeTag(m) tags[m] = tg if tg then tg.scale.Scale = 0.4 TweenService:Create(tg.scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play() end end
		if tg then
			local left = secondsLeft(m) or 0
			local n = math.ceil(left)
			local col = heat(left)
			tg.num.Text = tostring(n) tg.num.TextColor3 = col
			tg.fill.Size = UDim2.fromScale(math.clamp(left / FUSE, 0, 1), 1) tg.fill.BackgroundColor3 = col
			local flash = left <= 3 and (now * 5) % 1 < 0.5
			tg.stroke.Color = flash and Color3.new(1, 1, 1) or col
			tg.spark.Rotation = (now * 720) % 360
			if n ~= tg.shown then tg.shown = n if left <= 3 then tg.scale.Scale = 1.25 TweenService:Create(tg.scale, TweenInfo.new(0.2), { Scale = 1 }):Play() end end
		end
	end
	for m, tg in pairs(tags) do if not live[m] or not m.Parent then tg.bb:Destroy() tags[m] = nil end end
	-- 2) side card: the bomb closest to boom
	local pick, pl = nil, math.huge
	for _, h in ipairs(hs) do local l = secondsLeft(h.m) if l and l < pl then pick, pl = h, l end end
	if pick and inRound then
		if not card.Visible then card.Visible = true cScale.Scale = 0.7 TweenService:Create(cScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play() end
		local mine = pick.m == player.Character
		local name = pick.p and (pick.p.DisplayName or pick.p.Name) or pick.m.Name
		cWho.Text = mine and "YOU have the bomb!" or (name .. " has the bomb")
		cSub.Text = mine and (player:GetAttribute("CurrentKit") == "Hot Potato" and "Throw it before it blows!" or "Run into someone to pass it!") or (#hs > 1 and (#hs .. " bombs live") or "Stay away from them!")
		cNum.Text = tostring(math.ceil(pl)) cNum.TextColor3 = heat(pl) accent.BackgroundColor3 = heat(pl)
		cst.Color = (pl <= 3 and (now * 5) % 1 < 0.5) and RED or Color3.fromRGB(70, 80, 100)
		card.Size = compact() and UDim2.fromOffset(200, 52) or UDim2.fromOffset(250, 62)
		local myLeft = mine and pl or nil
		local a = (myLeft and myLeft <= 3) and (0.55 + 0.35 * math.sin(now * 14)) or 1
		for _, f in ipairs(edges) do f.BackgroundTransparency = a end
	else
		card.Visible = false
		for _, f in ipairs(edges) do f.BackgroundTransparency = 1 end
	end
	-- 4) reticle for a Hot Potato
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local isHP = player:GetAttribute("CurrentKit") == "Hot Potato" and inRound
	local target = (isHP and root) and nearestTarget(root, char) or nil
	if target then
		placeReticle()
		local tr = target:FindFirstChild("HumanoidRootPart")
		local p = tr.Position - Vector3.new(0, 2.8, 0)
		local spin = CFrame.Angles(0, (now * 2) % (2 * math.pi), 0)
		local pulse = 1 + 0.08 * math.sin(now * 8)
		ring.CFrame = CFrame.new(p) * spin * CFrame.Angles(0, 0, math.rad(90)) ring.Size = Vector3.new(0.15, 7 * pulse, 7 * pulse) ring.Transparency = 0.15
		hole.CFrame = CFrame.new(p + Vector3.new(0, 0.02, 0)) * CFrame.Angles(0, 0, math.rad(90)) hole.Size = Vector3.new(0.17, 5.6 * pulse, 5.6 * pulse) hole.Transparency = 0.25
		rbb.Adornee = target:FindFirstChild("Head") or tr rbb.Enabled = true
		out.Visible = false
	else
		ring.Transparency = 1 hole.Transparency = 1 rbb.Enabled = false
		out.Visible = isHP and char ~= nil and type(char:GetAttribute("HPBombUntil")) == "number"
	end
	if #hs == 0 and next(tags) == nil and not isHP and lagFixOn() then lfIdleUntil = now + 0.1 end
end)
