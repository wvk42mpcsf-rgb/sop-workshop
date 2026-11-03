-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v635, 2026-11-02.
-- Instance: StarterPlayer.StarterPlayerScripts.SOPDarkPlates (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- SOPDarkPlates (Tab, SOP Test v452, Oct 23 2026, task 4bf8c332): LOOK ONLY. the owner 1:59 PM "visually improve UIs".
-- Nov 2 2026 (overnight job B, lane gui2b; the owner Nov 1 10:56 PM: every GUI gets "the same design color scheme and methods from
-- Shop GUI"): the dark-plate look is retired. This script now puts the round's kill-feed toasts and the lobby "ROUND LIVE" strip in
-- the SHOP look instead: the Shop's white face (a soft tint of the toast's own badge colour: red knock-off, blue water, gold gift),
-- the Shop's thick ink outline, navy FredokaOne text and a top gloss; the strip becomes a gold candy pill with white ink-outlined
-- text like the Shop's cards. (The script keeps its old name so nothing that refers to it breaks.)
-- RoundUILocalScript is not edited and still decides every text, colour state and timing; this only re-skins each one once, by name.
-- ROLLBACK: StarterPlayer.StarterPlayerScripts.SOPDarkPlates.Disabled = true (next join) - the RoundUI's own white look stays.
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local WHITE = Color3.new(1, 1, 1)
local INK = Color3.fromRGB(21, 19, 31)     -- the Shop's outline ink (#15131F)
local NAVY = Color3.fromRGB(27, 31, 59)    -- the Shop's number navy on white (#1B1F3B)
local BOX_B = Color3.fromRGB(243, 245, 250)
local function hex(s) return Color3.fromHex(s) end
local GOLD3 = { hex("FFD43B"), hex("FFAE1F"), hex("FF8A0A") } -- ShopView PASS_LOOK gold

local function firstOf(o, cls) for _, c in ipairs(o:GetChildren()) do if c:IsA(cls) then return c end end return nil end
local function seq3(t) return ColorSequence.new({ ColorSequenceKeypoint.new(0, t[1]), ColorSequenceKeypoint.new(0.55, t[2]), ColorSequenceKeypoint.new(1, t[3]) }) end
local function borders(f, thick)
	for _, c in ipairs(f:GetChildren()) do
		if c:IsA("UIStroke") and c.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then c.Color = INK c.Transparency = 0 c.Thickness = math.max(c.Thickness, thick) end
	end
end
local function gloss(f, z)
	if f:FindFirstChild("SopGloss") then return end
	local g = Instance.new("Frame") g.Name = "SopGloss" g.BorderSizePixel = 0 g.BackgroundColor3 = WHITE g.BackgroundTransparency = 0
	g.Size = UDim2.new(1, 0, 0.5, 0) g.ZIndex = z g.Active = false
	local cr = Instance.new("UICorner") cr.CornerRadius = UDim.new(0, 12) cr.Parent = g
	local gr = Instance.new("UIGradient") gr.Rotation = 90
	gr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) }) gr.Parent = g
	g.Parent = f
end
local function shopFace(f, tint)
	f.BackgroundColor3 = WHITE
	local g = firstOf(f, "UIGradient")
	if not g then g = Instance.new("UIGradient") g.Parent = f end
	g.Rotation = 90
	g.Color = ColorSequence.new(WHITE, tint and WHITE:Lerp(tint, 0.2) or BOX_B)
end
local function navyText(l)
	l.Font = Enum.Font.FredokaOne
	if l.TextColor3.R + l.TextColor3.G + l.TextColor3.B > 2.4 or l.TextColor3.R + l.TextColor3.G + l.TextColor3.B < 0.6 then l.TextColor3 = NAVY end
	for _, c in ipairs(l:GetChildren()) do if c:IsA("UIStroke") then c.Color = WHITE c.Transparency = 0 end end
end
local function skinToast(t)
	if t:GetAttribute("SopShop") then return end
	t:SetAttribute("SopShop", true)
	local badge
	for _, c in ipairs(t:GetChildren()) do if c:IsA("Frame") and c.Name ~= "Slash" and c.Size.X.Offset == 34 then badge = c end end
	local col = badge and badge.BackgroundColor3 or Color3.fromRGB(255, 55, 80)
	shopFace(t, col)
	borders(t, 3.5)
	gloss(t, 31)
	for _, c in ipairs(t:GetChildren()) do if c:IsA("TextLabel") then navyText(c) end end
	if badge then borders(badge, 2.5) end
	local old = t:FindFirstChild("SopAccent") if old then old:Destroy() end -- the dark look's accent bar
end
local function skinStrip(s)
	if s:GetAttribute("SopShop") then return end
	s:SetAttribute("SopShop", true)
	s.BackgroundColor3 = WHITE
	local g = firstOf(s, "UIGradient")
	if not g then g = Instance.new("UIGradient") g.Parent = s end
	g.Rotation = 90
	g.Color = seq3(GOLD3)
	borders(s, 3)
	gloss(s, s.ZIndex)
	for _, c in ipairs(s:GetChildren()) do
		if c:IsA("TextLabel") then
			c.Font = Enum.Font.FredokaOne
			c.TextColor3 = WHITE
			c.ZIndex = math.max(c.ZIndex, s.ZIndex + 1)
			local st = firstOf(c, "UIStroke")
			if not st then st = Instance.new("UIStroke") st.Parent = c end
			st.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual st.Color = INK st.Thickness = 2.2 st.Transparency = 0
		end
	end
end
local function consider(d)
	if not d:IsA("Frame") then return end
	if d.Name == "KillToast" then task.defer(function() task.defer(function() if d.Parent then pcall(skinToast, d) end end) end)
	elseif d.Name == "V300RoundStrip" then task.defer(function() if d.Parent then pcall(skinStrip, d) end end) end
end
local function hookGui(g)
	if g.Name ~= "RoundUI" then return end
	for _, d in ipairs(g:GetDescendants()) do consider(d) end
	g.DescendantAdded:Connect(consider)
end
for _, g in ipairs(pg:GetChildren()) do hookGui(g) end
pg.ChildAdded:Connect(hookGui)
