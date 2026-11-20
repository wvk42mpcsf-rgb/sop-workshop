-- v335 (assistant worker 3fff780a, Oct 19 2026; real Roblox app s07: a stray default "Label" text flashed by the ability button on the first
-- Super Jump): every TextLabel here now starts with Text = "" (Roblox's default text is "Label"). Look only.
-- AbilityFeel (assistant, Oct 10 2026, SOP Test v55): LOOK-ONLY feel for the in-round ability button (KitAbilityUI.AbilityBtn).
-- Nothing about the ability, cooldown, Q binding or remotes changes. Adds: a press squish, a punch when the ability fires
-- (the cooldown overlay appears), a gold ring + pop when it's READY again (the overlay goes away), a small shake on the
-- "No target!" fail text. Honors Settings > Reduced Motion. ROLLBACK: StarterPlayerScripts.AbilityFeel.Disabled = true.
local Players = game:GetService("Players")
local TS = game:GetService("TweenService")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local gui = pg:WaitForChild("KitAbilityUI", 60)
local btn = gui and gui:WaitForChild("AbilityBtn", 20)
local cd = btn and btn:WaitForChild("Cooldown", 20)
if not (btn and cd) then return end

local function reduced() return player:GetAttribute("ReducedMotion") == true end
local function tw(o, t, props, style, dir)
	local x = TS:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	x:Play()
	return x
end

local sc = btn:FindFirstChild("FeelScale") or Instance.new("UIScale")
sc.Name = "FeelScale"
sc.Scale = 1
sc.Parent = btn

-- press squish (same feel as the HUD tiles / shop buttons)
local down = false
btn.MouseButton1Down:Connect(function() down = true tw(sc, 0.07, { Scale = 0.9 }) end)
btn.MouseButton1Up:Connect(function() if down then down = false tw(sc, 0.14, { Scale = 1 }, Enum.EasingStyle.Back) end end)
btn.MouseLeave:Connect(function() if down then down = false tw(sc, 0.2, { Scale = 1 }) end end)

-- READY ring
local ring = Instance.new("Frame")
ring.Name = "FeelReadyRing"
ring.AnchorPoint = Vector2.new(0.5, 0.5)
ring.Position = UDim2.fromScale(0.5, 0.5)
ring.Size = UDim2.fromScale(1, 1)
ring.BackgroundTransparency = 1
ring.ZIndex = 15
ring.Visible = false
ring.Active = false
ring.Parent = btn
local rc = Instance.new("UICorner") rc.CornerRadius = UDim.new(0, 18) rc.Parent = ring
local rs = Instance.new("UIStroke") rs.Thickness = 4 rs.Color = Color3.fromRGB(255, 226, 58) rs.Parent = ring

local seq = 0
local function ready()
	if not btn.Visible then return end
	seq += 1
	local my = seq
	ring.Visible = true
	ring.Size = UDim2.fromScale(1, 1)
	rs.Transparency = 0
	if not reduced() then
		tw(ring, 0.45, { Size = UDim2.fromScale(1.5, 1.5) })
		sc.Scale = 1.15
		tw(sc, 0.15, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	tw(rs, 0.45, { Transparency = 1 }).Completed:Connect(function()
		if my == seq then ring.Visible = false end
	end)
end
local function cast()
	if reduced() or not btn.Visible then return end
	sc.Scale = 0.85
	tw(sc, 0.15, { Scale = 1 }, Enum.EasingStyle.Back)
end
local was = cd.Visible
cd:GetPropertyChangedSignal("Visible"):Connect(function()
	local now = cd.Visible
	if now and not was then cast() elseif was and not now then ready() end
	was = now
end)

-- "No target!" shake
task.spawn(function()
	local toast = btn:WaitForChild("AbilityFailToast", 30)
	if not toast then return end
	toast:GetPropertyChangedSignal("Text"):Connect(function()
		if reduced() or toast.Text == "" then return end
		task.spawn(function()
			for _, r in ipairs({ -6, 6, -4, 4, 0 }) do
				toast.Rotation = r
				task.wait(0.04)
			end
		end)
	end)
end)

-- v57: Necromancer's skeleton charges as a small badge on the button ("x3"), so "Can't raise right now!" makes sense.
local badge = Instance.new("TextLabel")
badge.Name = "FeelChargeBadge"
badge.AnchorPoint = Vector2.new(0, 1)
badge.Position = UDim2.new(0, -6, 1, 6)
badge.Size = UDim2.fromOffset(34, 22)
badge.BackgroundColor3 = Color3.fromRGB(40, 36, 60)
badge.Font = Enum.Font.FredokaOne
badge.TextSize = 15
badge.TextColor3 = Color3.new(1, 1, 1)
badge.Text = "" -- v335
badge.ZIndex = 16
badge.Visible = false
badge.Parent = btn
local bc = Instance.new("UICorner") bc.CornerRadius = UDim.new(0, 8) bc.Parent = badge
local bs = Instance.new("UIStroke") bs.Thickness = 2 bs.Color = Color3.fromRGB(21, 19, 31) bs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border bs.Parent = badge
-- Nov 10 2026 TUNE (TuneNov10b, the owner 4:44 PM: "Necromancer ability gui has a green x1 thing and a white one"): ONE charge badge on
-- every device. This badge already follows whichever blessing button is on screen (PC/console square, phone/tablet BLESSING button),
-- so it is the one kept, in the house style of the blessing buttons (white pill, navy number, gold ring; grey number at x0), and
-- SOPNecroV2FX no longer adds its own. TuneNov10b = false -> the old green badge (+ SOPNecroV2FX's phone badge) as in v1001.
local RSb = game:GetService("ReplicatedStorage")
local function tunedB() local b = RSb:FindFirstChild("TuneNov10b") return b ~= nil and b:IsA("BoolValue") and b.Value == true end
local function styleBadge(on)
	if on then
		badge.AnchorPoint = Vector2.new(1, 1)
		badge.Position = UDim2.fromScale(1.08, 1.08)
		badge.Size = UDim2.fromScale(0.46, 0.3)
		badge.TextScaled = true
		badge.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		bs.Color = Color3.fromRGB(245, 183, 59)
		badge.ZIndex = 30
		local pad = badge:FindFirstChild("TunePad") or Instance.new("UIPadding")
		pad.Name = "TunePad" pad.PaddingTop = UDim.new(0.12, 0) pad.PaddingBottom = UDim.new(0.12, 0) pad.Parent = badge
		bc.CornerRadius = UDim.new(0.5, 0)
	else
		badge.AnchorPoint = Vector2.new(0, 1)
		badge.Position = UDim2.new(0, -6, 1, 6)
		badge.Size = UDim2.fromOffset(34, 22)
		badge.TextScaled = false
		badge.TextSize = 15
		badge.TextColor3 = Color3.new(1, 1, 1)
		bs.Color = Color3.fromRGB(21, 19, 31)
		badge.ZIndex = 16
		local pad = badge:FindFirstChild("TunePad") if pad then pad:Destroy() end
		bc.CornerRadius = UDim.new(0, 8)
	end
end
local styledB = nil
local function refreshBadge()
	local n = player:GetAttribute("SkeletonCharges")
	local isNecro = player:GetAttribute("CurrentKit") == "Necromancer"
	local tb = tunedB()
	if styledB ~= tb then styledB = tb styleBadge(tb) end
	badge.Visible = isNecro and type(n) == "number"
	if badge.Visible then
		badge.Text = "x" .. tostring(n)
		if tb then
			badge.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			badge.TextColor3 = n > 0 and Color3.fromRGB(30, 42, 74) or Color3.fromRGB(90, 103, 133)
		else
			badge.BackgroundColor3 = n > 0 and Color3.fromRGB(60, 170, 90) or Color3.fromRGB(90, 90, 100)
		end
	end
end
task.spawn(function()
	local b = RSb:FindFirstChild("TuneNov10b") or RSb:WaitForChild("TuneNov10b", 30)
	if b then b:GetPropertyChangedSignal("Value"):Connect(refreshBadge) refreshBadge() end
end)
player:GetAttributeChangedSignal("SkeletonCharges"):Connect(refreshBadge)
player:GetAttributeChangedSignal("CurrentKit"):Connect(refreshBadge)
refreshBadge()

-- v57: Phantom sees that they're invisible (a soft purple screen edge + "INVISIBLE" over the button while Phased)
local phase = Instance.new("TextLabel")
phase.Name = "FeelPhased"
phase.AnchorPoint = Vector2.new(0.5, 1)
phase.Position = UDim2.new(0.5, 0, 0, -36)
phase.Size = UDim2.fromOffset(150, 26)
phase.BackgroundTransparency = 1
phase.Font = Enum.Font.FredokaOne
phase.TextSize = 18
phase.Text = "     INVISIBLE" -- v237: room for our ghost glyph (SOPIcons emo_ghost) instead of the Roblox emoji
phase.TextColor3 = Color3.fromRGB(200, 170, 255)
phase.TextStrokeColor3 = Color3.fromRGB(21, 19, 31)
phase.TextStrokeTransparency = 0
phase.ZIndex = 17
phase.Visible = false
phase.Parent = btn
do
	local okI, Icons = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("SOPIcons", 5)) end)
	local g = Instance.new("ImageLabel")
	g.Name = "Ghost"
	g.BackgroundTransparency = 1
	g.AnchorPoint = Vector2.new(0, 0.5)
	g.Position = UDim2.new(0, 2, 0.5, 0)
	g.Size = UDim2.fromOffset(24, 24)
	g.ScaleType = Enum.ScaleType.Fit
	g.Image = (okI and Icons) and Icons.get("emo_ghost") or ""
	g.ZIndex = 18
	g.Parent = phase
end
local edge = Instance.new("Frame")
edge.Name = "FeelPhaseEdge"
edge.Size = UDim2.fromScale(1, 1)
edge.BackgroundTransparency = 1
edge.Visible = false
edge.Active = false
edge.Parent = gui
local es = Instance.new("UIStroke") es.Thickness = 18 es.Color = Color3.fromRGB(150, 110, 255) es.Transparency = 0.55 es.Parent = edge
local charConn
local function bindChar(char)
	if charConn then charConn:Disconnect() charConn = nil end
	phase.Visible = false edge.Visible = false
	if not char then return end
	charConn = char:GetAttributeChangedSignal("Phased"):Connect(function()
		local on = char:GetAttribute("Phased") == true
		phase.Visible = on
		edge.Visible = false -- Nov 9 2026 (task 62f92cb9): no purple screen edge any more; Phantom is invisibility only (his see-through body shows it)
	end)
end
player.CharacterAdded:Connect(bindChar)
if player.Character then bindChar(player.Character) end
-- v295 (bug lab): on phones / tablets KitAbilityUI hides this square (the action HUD's BLESSING button replaces it), so
-- Necromancer's "x3" skeleton charges and Phantom's "INVISIBLE" label sat on a hidden button and never showed.
-- They now sit on whichever blessing button is on screen.
local function homeLabels()
	local hud = pg:FindFirstChild("SOPActionHUD")
	local bb = hud and hud:IsA("ScreenGui") and hud.Enabled and hud:FindFirstChild("BlessingButton")
	local home = (bb and not btn.Visible) and bb or btn
	if badge.Parent ~= home then badge.Parent = home end
	if phase.Parent ~= home then phase.Parent = home end
end
btn:GetPropertyChangedSignal("Visible"):Connect(homeLabels)
pg.ChildAdded:Connect(function(c) if c.Name == "SOPActionHUD" then task.defer(homeLabels) end end)
task.defer(homeLabels)

-- v292 (bug lab): Phantom Phase hides the body on the server (parts, decals, name tags) but not particles, trails, beams or
-- lights on the body / held item (lab weapon auras, item glows, ItemJuice), so a sparkle cloud showed where the "invisible"
-- Phantom was, and a tool equipped during the 3 s showed in full. On every OTHER client those are switched off locally
-- while the character is Phased (new ones too) and put back after. Look only: the server's Phase itself is unchanged.
do
	local PH_FX = { ParticleEmitter = true, Trail = true, Beam = true, PointLight = true, SpotLight = true, SurfaceLight = true,
		Fire = true, Smoke = true, Sparkles = true } -- (Highlights left alone: hit blinks toggle their own)
	local phasedChars = {} -- [character] = { saved = { [instance] = "E" | "T" }, conn }
	local function phHide(st, d)
		if st.saved[d] then return end
		if PH_FX[d.ClassName] then
			if d.Enabled then st.saved[d] = "E" d.Enabled = false end
		elseif d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and d.Transparency < 1 and d.LocalTransparencyModifier < 1 then
			st.saved[d] = "T" d.LocalTransparencyModifier = 1 -- a part the server didn't hide (a tool equipped mid-phase)
		end
	end
	local function phaseOff(char)
		local st = phasedChars[char]
		if not st then return end
		phasedChars[char] = nil
		if st.conn then st.conn:Disconnect() end
		for d, how in pairs(st.saved) do
			if d.Parent then
				if how == "E" then d.Enabled = true else d.LocalTransparencyModifier = 0 end
			end
		end
	end
	local function phaseOn(char)
		if phasedChars[char] then return end
		local st = { saved = {} }
		phasedChars[char] = st
		for _, d in ipairs(char:GetDescendants()) do phHide(st, d) end
		st.conn = char.DescendantAdded:Connect(function(d) if phasedChars[char] == st then phHide(st, d) end end)
		task.delay(6, function() if phasedChars[char] == st then phaseOff(char) end end) -- safety net (Phase is 3 s)
	end
	local function phWatch(char)
		if not char then return end
		local function upd() if char:GetAttribute("Phased") == true then phaseOn(char) else phaseOff(char) end end
		char:GetAttributeChangedSignal("Phased"):Connect(upd)
		char.AncestryChanged:Connect(function(_, parent) if not parent then phaseOff(char) end end)
		upd()
	end
	local function phPlayer(p)
		if p == player then return end -- your own view is left alone (first-person camera owns your parts' local transparency)
		if p.Character then task.spawn(phWatch, p.Character) end
		p.CharacterAdded:Connect(phWatch)
	end
	for _, p in ipairs(Players:GetPlayers()) do phPlayer(p) end
	Players.PlayerAdded:Connect(phPlayer)
end
