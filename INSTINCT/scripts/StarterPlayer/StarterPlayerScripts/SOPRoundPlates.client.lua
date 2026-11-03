-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: StarterPlayer.StarterPlayerScripts.SOPRoundPlates (LocalScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- SOPRoundPlates (task d4ad5080, Oct 23 2026; the owner 3:46 PM (C): "general UI polish, non-locked UI"). LOOK ONLY.
-- Puts the round HUD in the same dark-plate look as the kill feed / blessing cards (FredokaOne, #1B2232 -> #12161E plates,
-- steel outline, white text with a dark outline), so the white glossy timer / players-left pills, the white intermission
-- banner, the centre pop-ups and the winner card stop clashing with everything else on screen.
-- RoundUILocalScript (builds PlayerGui.RoundUI, owns every text and state) and RoundUISkin (icons) are untouched; this runs
-- after them on each RoundUI, once, by name, and only remaps colours that would be unreadable on a dark plate (the dark navy
-- text -> white, the water-% blue -> sky blue); the orange / red warning colours of the timer stay as they are.
-- ROLLBACK: StarterPlayerScripts.SOPRoundPlates.Disabled = true (next join / respawn).
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local PLATE, PLATE2 = Color3.fromRGB(27, 34, 50), Color3.fromRGB(18, 22, 30)
local STEEL, INKD, WHITE = Color3.fromRGB(70, 80, 100), Color3.fromRGB(10, 12, 18), Color3.fromRGB(255, 255, 255)
local SKY = Color3.fromRGB(120, 200, 255)

local function lum(c) return 0.299 * c.R + 0.587 * c.G + 0.114 * c.B end
local function isBlueish(c) return c.B > 0.7 and c.R < 0.25 and c.G < 0.6 end
local function child(o, cls) return o and o:FindFirstChildOfClass(cls) end
local function darkPlate(f, steelThick)
	if not f then return end
	f.BackgroundColor3 = PLATE
	local g = child(f, "UIGradient")
	if g then g.Color = ColorSequence.new(PLATE, PLATE2) g.Rotation = 90 end
	for _, s in ipairs(f:GetChildren()) do
		if s:IsA("UIStroke") and s.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then s.Color = STEEL s.Thickness = steelThick or 2.5 end
	end
	-- the white gloss sheen reads as a grey smear on a dark plate
	for _, im in ipairs(f:GetChildren()) do
		if im:IsA("ImageLabel") and (im.Name:lower():find("gloss") or im.Name == "Pattern") then im.ImageTransparency = 1 end
	end
end
-- dark text -> white (keeps warning colours); its outline goes dark
local function lightText(t, blueTo)
	if not t or not t:IsA("TextLabel") then return end
	local function fix()
		local c = t.TextColor3
		if lum(c) < 0.3 then t.TextColor3 = WHITE elseif blueTo and isBlueish(c) then t.TextColor3 = blueTo end
	end
	fix()
	t:GetPropertyChangedSignal("TextColor3"):Connect(fix)
	for _, s in ipairs(t:GetChildren()) do
		if s:IsA("UIStroke") and s.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual then s.Color = INKD end
	end
	t.Font = Enum.Font.FredokaOne
end

local function polish(ui)
	if ui:GetAttribute("SopPlates") then return end
	ui:SetAttribute("SopPlates", true)
	task.wait(0.4) -- after RoundUISkin's pass on the same RoundUI
	local ms = ui:WaitForChild("MatchStatusContainer", 5)
	if ms then
		for _, n in ipairs({ "TimerCard", "AliveCard" }) do
			local card = ms:FindFirstChild(n)
			if card then
				darkPlate(card, 2.5)
				lightText(card:FindFirstChild("TimerText"), SKY)
				lightText(card:FindFirstChild("AliveText"))
			end
		end
	end
	local bar = ui:FindFirstChild("IntermissionBar")
	if bar then
		darkPlate(bar, 3)
		lightText(bar:FindFirstChild("MsgText"))
	end
	local pop = ui:FindFirstChild("CenterPopup")
	if pop then
		for _, d in ipairs(pop:GetDescendants()) do
			if d:IsA("TextLabel") then
				for _, s in ipairs(d:GetChildren()) do if s:IsA("UIStroke") then s.Color = INKD end end
			end
		end
	end
	local wm = ui:FindFirstChild("WinnerModal", true)
	if wm and wm:IsA("GuiObject") then
		if wm.BackgroundTransparency < 0.9 then darkPlate(wm, 3) end
		for _, d in ipairs(wm:GetDescendants()) do
			if d:IsA("TextLabel") and d.TextTransparency < 1 then lightText(d) end
			if d:IsA("Frame") and d.Name ~= "Sunburst" and d.BackgroundTransparency < 0.5 and lum(d.BackgroundColor3) > 0.85 then darkPlate(d, 2.5) end
		end
	end
end

local function try(c) if c.Name == "RoundUI" and c:IsA("ScreenGui") then task.spawn(function() pcall(polish, c) end) end end
pg.ChildAdded:Connect(try)
for _, c in ipairs(pg:GetChildren()) do try(c) end
