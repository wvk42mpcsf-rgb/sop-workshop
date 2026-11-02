-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterPlayer.StarterPlayerScripts.SOPDarkPlates (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- SOPDarkPlates (Tab, SOP Test v452, Oct 23 2026, task 4bf8c332): LOOK ONLY. the owner 1:59 PM "visually improve UIs".
-- The round's kill feed toasts and the "ROUND LIVE" strip were white pills with dark text, the only white plates left next to the
-- dark menus. This skins them (once each, by name, the RoundUISkin way) to the dark plate look: a #1B2232 -> #12161E plate,
-- a soft steel outline, white FredokaOne text with a dark stroke, and a thin coloured accent bar on the left (the toast's own
-- badge colour: red knock-off, blue water, gold gift). RoundUILocalScript is not edited and still decides every text and timing.
-- ROLLBACK: StarterPlayerScripts.SOPDarkPlates.Disabled = true (next join).
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local PLATE_A, PLATE_B = Color3.fromRGB(0x1B, 0x22, 0x32), Color3.fromRGB(0x12, 0x16, 0x1E)
local EDGE = Color3.fromRGB(58, 70, 94)
local INK = Color3.fromRGB(10, 12, 18)
local WHITE = Color3.fromRGB(245, 247, 255)

local function firstOf(o, cls) for _, c in ipairs(o:GetChildren()) do if c:IsA(cls) then return c end end return nil end
local function plate(f, tint)
	f.BackgroundColor3 = PLATE_A
	local g = firstOf(f, "UIGradient")
	if g then
		g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, PLATE_A), ColorSequenceKeypoint.new(1, tint and PLATE_B:Lerp(tint, 0.18) or PLATE_B) })
		g.Rotation = 90
	end
	for _, c in ipairs(f:GetChildren()) do
		if c:IsA("UIStroke") and c.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then c.Color = EDGE c.Thickness = math.min(c.Thickness, 2.5) end
	end
end
local function whiteText(l)
	l.TextColor3 = WHITE
	l.Font = Enum.Font.FredokaOne
	for _, c in ipairs(l:GetChildren()) do if c:IsA("UIStroke") then c.Color = INK c.Transparency = 0.2 end end
end
local function skinToast(t)
	if t:GetAttribute("SopDark") then return end
	t:SetAttribute("SopDark", true)
	local badge
	for _, c in ipairs(t:GetChildren()) do if c:IsA("Frame") and c.Name ~= "Slash" and c.Size.X.Offset == 34 then badge = c end end
	local col = badge and badge.BackgroundColor3 or Color3.fromRGB(255, 55, 80)
	plate(t, col)
	for _, c in ipairs(t:GetChildren()) do if c:IsA("TextLabel") then whiteText(c) end end
	if not t:FindFirstChild("SopAccent") then
		local a = Instance.new("Frame") a.Name = "SopAccent" a.BorderSizePixel = 0 a.BackgroundColor3 = col
		a.Size = UDim2.new(0, 3, 1, -12) a.Position = UDim2.fromOffset(42, 6) a.ZIndex = 32 a.Parent = t
		local cr = Instance.new("UICorner") cr.CornerRadius = UDim.new(1, 0) cr.Parent = a
	end
end
local function skinStrip(s)
	if s:GetAttribute("SopDark") then return end
	s:SetAttribute("SopDark", true)
	plate(s)
	for _, c in ipairs(s:GetChildren()) do if c:IsA("TextLabel") then whiteText(c) end end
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
