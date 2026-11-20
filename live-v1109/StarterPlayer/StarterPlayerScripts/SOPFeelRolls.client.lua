-- SOPFeelRolls (StarterPlayerScripts, LocalScript) - assistant, v944 "juice everything" pass, Nov 9 2026. CLIENT LOOK ONLY.
-- The Roll screen (RollUI.RollView, locked) already does a lot on a reveal (reel tick, tile slam, rings, reel flash, sparks,
-- panel glow, Legendary+ banner, SOPAudio.reveal sounds) and the Daily Spin already has ticks, confetti, a flash on the
-- jackpot and its result card. This ADDS the screen-wide layer on top, without editing either script (it only watches
-- their UI: the ReelTick sounds, the "ResultName" label, the "RarityTag" chip, the Daily Spin "Result" card):
--  * BUILD-UP: every reel tick pulses a soft gold edge glow that grows as the reel runs.
--  * REVEAL: a full-screen flash tinted to the rarity colour + rarity confetti bursting out of the result, bigger for rarer:
--    Common = a tiny white blink; Rare = small burst; Epic = medium burst + edge glow; Legendary+ = big burst + a confetti
--    rain + a held edge glow + a short camera shake (Mythical / Celestial shake harder; Celestial rains rainbow confetti).
--  * DAILY SPIN: the jackpot card (Legendary / Mythical) adds a rarity edge glow, a tinted flash and a camera shake; a normal
--    prize card adds a soft gold edge glow.
-- Odds, rolls, the reel, prices, the remote and every purchase line are untouched (nothing is read but on-screen text).
-- Settings: Reduced Motion / Camera Shake off = no shake; Disable Visual Effects = none of it. ROLLBACK: delete (place v943).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
if not player then return end
local F = require(RS:WaitForChild("SOPFeelCore", 20))
local pg = player:WaitForChild("PlayerGui")

local BY_NAME = { -- RollView's own blessing list (display only; used when the rarity chip can't be read)
	Kangaroo = "COMMON", Flash = "COMMON", Tank = "COMMON", Swimmer = "RARE", ["Hot Potato"] = "RARE", Sloth = "RARE",
	Phantom = "EPIC", ["Web Shooter"] = "EPIC", Builderman = "EPIC", ["Keyboard Warrior"] = "LEGENDARY", Phoenix = "LEGENDARY",
	Judas = "LEGENDARY", Berserker = "MYTHICAL", Infinity = "MYTHICAL", Necromancer = "MYTHICAL", Seraph = "CELESTIAL", Chronos = "CELESTIAL",
}
local RAINBOW = { F.RARITY.CELESTIAL, F.RARITY.MYTHICAL, F.RARITY.LEGENDARY, F.RARITY.EPIC, F.RARITY.RARE, F.WHITE }

local function centerOf(o)
	if not (o and o:IsA("GuiObject")) then return nil end
	local p, s = o.AbsolutePosition, o.AbsoluteSize
	-- IgnoreGuiInset of the owner decides the offset; our layer ignores the inset, so add it back when the owner doesn't
	local sg = o:FindFirstAncestorOfClass("ScreenGui")
	local inset = 0
	if sg and not sg.IgnoreGuiInset then
		local ok, v = pcall(function() return game:GetService("GuiService"):GetGuiInset() end)
		if ok and v then inset = v.Y end
	end
	return Vector2.new(p.X + s.X / 2, p.Y + s.Y / 2 + inset)
end

local function celebrate(rar, origin, opts)
	opts = opts or {}
	local rk = F.RANK[rar] or 1
	local col = F.RARITY[rar] or F.WHITE
	local cols = { col, col, F.WHITE, col:Lerp(F.WHITE, 0.4) }
	if rk <= 1 then
		F.flash(F.WHITE, 0.08, 0.15)
		return
	end
	if rk == 2 then
		F.flash(col, 0.14, 0.3)
		F.confetti(16, origin, cols, { spread = 150, life = 1.0 })
	elseif rk == 3 then
		F.flash(col, 0.2, 0.35)
		F.edge(col, 0.4, 0.6)
		F.confetti(36, origin, cols, { spread = 220, life = 1.2 })
	else
		F.flash(col, rk >= 5 and 0.36 or 0.3, 0.5)
		F.edge(col, 0.55, 0.9, 0.3)
		F.confetti(60, origin, cols, { spread = 300, life = 1.4 })
		task.delay(0.25, function() F.confetti(rk >= 6 and 45 or 30, nil, rk >= 6 and RAINBOW or cols, { life = 1.4 }) end)
		F.shake(rk >= 5 and 1.2 or 0.9, rk >= 5 and 0.55 or 0.4)
		if rk >= 6 then task.delay(0.5, function() F.edge(F.RARITY.CELESTIAL, 0.45, 0.9) end) end
	end
end

-- ===== Roll screen =====
local lastTick, ticks = 0, 0
local function onTick()
	local now = os.clock()
	if now - lastTick > 1.2 then ticks = 0 end
	lastTick = now
	ticks += 1
	F.edge(F.GOLD, math.min(0.05 + ticks * 0.007, 0.2), 0.16)
end
local function rarityFromChip(root)
	local tag = root:FindFirstChild("RarityTag", true)
	if tag then
		for _, d in ipairs(tag:GetDescendants()) do
			if d:IsA("TextLabel") then local r = F.rarityOf(d.Text) if r then return r end end
		end
	end
	return nil
end
local hookedRoll = setmetatable({}, { __mode = "k" })
local function hookRoll(gui)
	if hookedRoll[gui] then return end
	hookedRoll[gui] = true
	local function hookSound(s)
		if s:IsA("Sound") and s.Name == "ReelTick" then s.Played:Connect(onTick) end
	end
	local function hookName(l)
		if not (l:IsA("TextLabel") and l.Name == "ResultName") then return end
		local last = ""
		l:GetPropertyChangedSignal("Text"):Connect(function()
			local t = l.Text
			if t == last then return end
			last = t
			if not gui.Enabled or os.clock() - lastTick > 2.5 then return end -- only right after a real reel spin
			local name = string.match(t, "^(.-)!")
			if not name then return end
			task.defer(function() -- the chip text is set in the same frame as the name
				local rar = rarityFromChip(gui) or BY_NAME[name] or "COMMON"
				celebrate(rar, centerOf(l))
			end)
		end)
	end
	for _, d in ipairs(gui:GetDescendants()) do hookSound(d) hookName(d) end
	gui.DescendantAdded:Connect(function(d) hookSound(d) hookName(d) end)
end

-- ===== Daily Spin result card =====
local hookedSpin = setmetatable({}, { __mode = "k" })
local function hookSpin(gui)
	if hookedSpin[gui] then return end
	hookedSpin[gui] = true
	local function hookResult(f)
		if not (f:IsA("Frame") and f.Name == "Result") then return end
		f:GetPropertyChangedSignal("Visible"):Connect(function()
			if not f.Visible then return end
			task.defer(function()
				local rar = nil
				for _, d in ipairs(f:GetDescendants()) do
					if d:IsA("TextLabel") and string.sub(d.Text, -2) == "!!" then rar = F.rarityOf(d.Text) break end
				end
				if rar and (F.RANK[rar] or 1) >= 4 then
					local col = F.RARITY[rar]
					F.edge(col, 0.5, 0.9, 0.25)
					F.flash(col, 0.18, 0.4)
					F.shake((F.RANK[rar] or 4) >= 5 and 1.1 or 0.85, 0.45)
				else
					F.edge(F.GOLD, 0.3, 0.5)
				end
			end)
		end)
	end
	for _, d in ipairs(gui:GetDescendants()) do hookResult(d) end
	gui.DescendantAdded:Connect(hookResult)
end

local function onGui(c)
	if not c:IsA("ScreenGui") then return end
	if c.Name == "RollUI" then hookRoll(c) elseif c.Name == "DailySpinPanel" then hookSpin(c) end
end
for _, c in ipairs(pg:GetChildren()) do onGui(c) end
pg.ChildAdded:Connect(onGui)
