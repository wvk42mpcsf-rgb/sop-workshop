-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v635, 2026-11-02.
-- Instance: StarterPlayer.StarterPlayerScripts.SOPRoundPlates (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- SOPRoundPlates (task d4ad5080, Oct 23 2026; the owner 3:46 PM (C): "general UI polish, non-locked UI"). LOOK ONLY.
-- Nov 2 2026 (overnight job B, lane gui2b; the owner Nov 1 10:56 PM: every GUI gets "the same design color scheme and methods from
-- Shop GUI"): the Oct 23 dark plates are retired. The round HUD now wears the SHOP look on every RoundUI build: the timer and
-- players-left pills, the intermission / round-starting banner and the winner card get the Shop's white face (a soft tint of each
-- one's own colour), the Shop's thick ink outline (#15131F) and a top gloss; dark text is the Shop's navy with a white outline,
-- the coloured icon plates / header / warning colours (orange, red, water blue) stay exactly as RoundUILocalScript sets them.
-- The Shop's tiled icon pattern stays Shop-only (owner rule, Oct 14 2026), so it is kept hidden on the winner card.
-- RoundUILocalScript (builds PlayerGui.RoundUI, owns every text and state) and RoundUISkin (icons) are untouched; this runs after
-- them on each RoundUI, once, by name. (The script keeps its old name so nothing that refers to it breaks.)
-- ROLLBACK: StarterPlayerScripts.SOPRoundPlates.Disabled = true (next join / respawn) - the RoundUI's own white look stays.
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local WHITE = Color3.new(1, 1, 1)
local INK = Color3.fromRGB(21, 19, 31)
local NAVY = Color3.fromRGB(27, 31, 59)
local BOX_B = Color3.fromRGB(243, 245, 250)

local function lum(c) return 0.299 * c.R + 0.587 * c.G + 0.114 * c.B end
local function child(o, cls) return o and o:FindFirstChildOfClass(cls) end
local function gloss(f, z, r)
	if f:FindFirstChild("SopGloss") then return end
	local g = Instance.new("Frame") g.Name = "SopGloss" g.BorderSizePixel = 0 g.BackgroundColor3 = WHITE
	g.Size = UDim2.new(1, 0, 0.5, 0) g.ZIndex = z g.Active = false
	local cr = Instance.new("UICorner") cr.CornerRadius = UDim.new(0, r or 16) cr.Parent = g
	local gr = Instance.new("UIGradient") gr.Rotation = 90
	gr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) }) gr.Parent = g
	g.Parent = f
end
-- the Shop's white "balance box" face + ink outline (tint = a soft wash of the plate's own colour at the bottom)
local function shopPlate(f, thick, tint)
	if not f then return end
	f.BackgroundColor3 = WHITE
	local g = child(f, "UIGradient")
	if g then g.Color = ColorSequence.new(WHITE, tint and WHITE:Lerp(tint, 0.14) or BOX_B) g.Rotation = 90 end
	for _, s in ipairs(f:GetChildren()) do
		if s:IsA("UIStroke") and s.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then s.Color = INK s.Transparency = 0 s.Thickness = math.max(s.Thickness, thick or 4) end
	end
	for _, im in ipairs(f:GetChildren()) do
		if im:IsA("ImageLabel") and im.Name == "Pattern" then im.ImageTransparency = 1 end -- Shop-only pattern (owner rule)
	end
end
-- dark text -> the Shop's navy with a white outline; coloured (warning / water) text stays as RoundUI sets it
local function shopText(t)
	if not t or not t:IsA("TextLabel") then return end
	local function fix()
		local c = t.TextColor3
		if lum(c) < 0.3 then t.TextColor3 = NAVY end
	end
	fix()
	t:GetPropertyChangedSignal("TextColor3"):Connect(fix)
	if lum(t.TextColor3) < 0.5 or t.TextColor3 == NAVY then
		for _, s in ipairs(t:GetChildren()) do
			if s:IsA("UIStroke") and s.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual then s.Color = WHITE end
		end
	end
	t.Font = Enum.Font.FredokaOne
end

local function polish(ui)
	if ui:GetAttribute("SopPlates") then return end
	ui:SetAttribute("SopPlates", true)
	task.wait(0.4) -- after RoundUISkin's pass on the same RoundUI
	local ms = ui:WaitForChild("MatchStatusContainer", 5)
	if ms then
		for n, tint in pairs({ TimerCard = Color3.fromRGB(79, 170, 248), AliveCard = Color3.fromRGB(95, 210, 58) }) do
			local card = ms:FindFirstChild(n)
			if card then
				shopPlate(card, 4.5, tint)
				gloss(card, card.ZIndex, 18)
				for _, c in ipairs(card:GetChildren()) do -- the gloss sits under the icon plate and the numbers
					if c:IsA("GuiObject") and c.Name ~= "SopGloss" and c.ZIndex <= card.ZIndex then c.ZIndex = card.ZIndex + 1 end
				end
				shopText(card:FindFirstChild("TimerText"))
				shopText(card:FindFirstChild("AliveText"))
			end
		end
	end
	local bar = ui:FindFirstChild("IntermissionBar")
	if bar then
		shopPlate(bar, 5)
		shopText(bar:FindFirstChild("MsgText"))
	end
	local pop = ui:FindFirstChild("CenterPopup")
	if pop then
		for _, d in ipairs(pop:GetDescendants()) do
			if d:IsA("TextLabel") then
				for _, s in ipairs(d:GetChildren()) do if s:IsA("UIStroke") then s.Color = INK end end
			end
		end
	end
	local wm = ui:FindFirstChild("WinnerModal", true)
	if wm and wm:IsA("GuiObject") then
		if wm.BackgroundTransparency < 0.9 then shopPlate(wm, 5) end
		for _, d in ipairs(wm:GetDescendants()) do
			if d:IsA("ImageLabel") and d.Name == "Pattern" then d.ImageTransparency = 1 end
			if d:IsA("TextLabel") and d.TextTransparency < 1 then shopText(d) end
			if d:IsA("Frame") and d.Name ~= "Sunburst" and d.BackgroundTransparency < 0.5 and lum(d.BackgroundColor3) > 0.85 then shopPlate(d, 3) end
		end
	end
end

local function try(c) if c.Name == "RoundUI" and c:IsA("ScreenGui") then task.spawn(function() pcall(polish, c) end) end end
pg.ChildAdded:Connect(try)
for _, c in ipairs(pg:GetChildren()) do try(c) end
