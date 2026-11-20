-- SOPWhiteSkin (assistant, Nov 10 2026 overnight, GUI part 2, SOP Test): puts a SopUI-built view (the Shop-kit cards, outlined
-- text, lime pills) into the ONE white look the Daily / Settings / How to Play panels use (SOPWhiteKit): white and soft-tinted
-- cards with a thin #DCE2EC line, navy #1E2A4A FredokaOne text with no ink outline, gold #F5B73B for the active tab / main
-- button / progress fill, rarity tints for rarity cards. Owner, Nov 9 10:57 PM: "all the mostly GUIS so they all have the same
-- vibe and look like they were all from the same person".
-- LOOK ONLY: it re-colours instances a view already built. It never reads or writes a remote, a value or a button's wiring.
-- Use (inside a view, right after K.panel):  local WS = require(RS.SOPWhiteSkin); WS.wrap(ctx)   then at the end: WS.skin(ctx.panel)
-- ROLLBACK: remove the two WS lines from the view (its own Shop-kit look comes back).
local RS = game:GetService("ReplicatedStorage")
local K = require(RS:WaitForChild("SopUI"))
local WK = require(RS:WaitForChild("SOPWhiteKit"))
local C = WK.C
local hex, WHITE = K.hex, K.WHITE
local WS = {}
local tint = WK.tint
local function near(a, b, e) return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < (e or 0.08) end
local INK = K.INK
local DARKS = { INK, hex("0A0A19"), Color3.fromRGB(10, 10, 25), hex("33304A"), Color3.new(0, 0, 0) }
local function isDark(c) for _, d in ipairs(DARKS) do if near(c, d, 0.1) then return true end end return false end
local RARMAP = { blue = WK.RAR.RARE, purple = WK.RAR.EPIC, pink = WK.RAR.MYTHICAL, teal = WK.RAR.CELESTIAL, mint = WK.RAR.COMMON,
	red = C.red, sky = C.sky, orange = C.orange }
WS.ACCENT = {}
-- 3 colours (top, 55 %, bottom) for a SopUI palette name, in the white look
function WS.cols(pal)
	if pal == "green" or pal == "lime" then return { hex("FFDB7E"), C.gold, hex("F5A524") }, C.goldD end -- active / main button = gold
	if pal == "grey" then return { WHITE, hex("F7F9FC"), hex("EEF2F8") }, C.line end
	if pal == "dark" then return { hex("EEF1F6"), hex("E2E7EF"), hex("D5DCE8") }, C.off end
	if pal == "gold" then return { hex("FFF7E3"), hex("FFEBC0"), hex("FFDC8A") }, tint(C.gold, 0.25) end
	local mid
	if type(pal) == "table" then mid = hex(pal[2]) elseif RARMAP[pal] then mid = RARMAP[pal] else mid = K.cols3(pal)[2] end
	return { tint(mid, 0.9), tint(mid, 0.8), tint(mid, 0.68) }, tint(mid, 0.35)
end
function WS.seq(pal) local c = WS.cols(pal) return K.seq(c, { 0, 0.55, 1 }) end
local function mark(o) pcall(function() o:SetAttribute("WS", true) end) end
-- wrap the ctx builders so every card / pill / bar / setPal of this view is drawn white from the start
function WS.wrap(ctx)
	local card0, setPal0, bar0 = ctx.card, ctx.setPal, ctx.bar
	function ctx.card(parent, x, y, w, h, pal, o)
		local c = card0(parent, x, y, w, h, pal, o)
		local real = c.stroke
		real.Thickness = 2
		local _, line = WS.cols(pal)
		real.Color = line
		mark(real)
		c.stroke = Instance.new("UIStroke") -- the hover tween's ink colour lands on this spare, the real line stays light
		c.wsStroke = real
		c.grad.Color = WS.seq(pal)
		for _, d in ipairs(c.face:GetChildren()) do
			if d.Name == "Shade" and d:IsA("Frame") then d.Visible = false end
		end
		local drop = c.slot:FindFirstChild("Drop", true)
		if drop and drop:IsA("Frame") then drop.BackgroundColor3 = C.navy drop.BackgroundTransparency = 0.9 mark(drop) end
		return c
	end
	function ctx.setPal(c, pal)
		if c.wsStroke then c.grad.Color = WS.seq(pal) local _, line = WS.cols(pal) c.wsStroke.Color = line else setPal0(c, pal) end
	end
	function ctx.bar(parent, x, y, w, h, o)
		local b = bar0(parent, x, y, w, h, o)
		b.track.BackgroundColor3 = C.line2
		mark(b.track)
		for _, s in ipairs(b.track:GetChildren()) do if s:IsA("UIStroke") then s.Thickness = 2 s.Color = C.line mark(s) end end
		local g = b.fill:FindFirstChildOfClass("UIGradient")
		if g then g.Color = K.seq({ C.goldL, C.gold, hex("F5A524") }, { 0, 0.55, 1 }) end
		return b
	end
end
-- one instance into the white look (text without ink outline + navy, thin light lines, soft drops)
local function one(d)
	if d:GetAttribute("WS") then return end
	if d:IsA("TextLabel") or d:IsA("TextButton") then
		if d.Name:sub(-4) == "Drop" and isDark(d.TextColor3) then
			d.TextTransparency = 1
			for _, s in ipairs(d:GetChildren()) do if s:IsA("UIStroke") then s.Enabled = false end end
			return
		end
		local outlined = false
		for _, s in ipairs(d:GetChildren()) do if s:IsA("UIStroke") and isDark(s.Color) then s.Enabled = false outlined = true end end
		local last = nil
		local function recol()
			local c = d.TextColor3
			if last and c == last then return end
			if near(c, WHITE, 0.1) then d.TextColor3 = C.navy
			elseif near(c, hex("6E6A8F"), 0.1) then d.TextColor3 = C.slate
			elseif near(c, K.NAVY, 0.1) then d.TextColor3 = C.navy
			elseif outlined and not near(c, C.navy, 0.1) and not near(c, C.slate, 0.1) then d.TextColor3 = c:Lerp(C.navy, 0.3) end -- coloured words lost their ink outline: a touch darker so they read on white
			last = d.TextColor3
		end
		recol()
		d:GetPropertyChangedSignal("TextColor3"):Connect(recol)
	elseif d:IsA("UIStroke") then
		local p = d.Parent
		if p and (p:IsA("Frame") or p:IsA("ImageLabel") or p:IsA("ScrollingFrame")) and isDark(d.Color) then
			d.Color = C.line
			d.Thickness = math.min(d.Thickness, 2)
		end
	elseif d:IsA("Frame") then
		if (d.Name == "Drop" or d.Name == "PanelDrop") and isDark(d.BackgroundColor3) then d.BackgroundColor3 = C.navy d.BackgroundTransparency = math.max(d.BackgroundTransparency, 0.9) end
		if near(d.BackgroundColor3, Color3.fromRGB(42, 39, 71), 0.05) then d.BackgroundColor3 = C.line2 end
	end
end
WS.one = one
function WS.skin(root)
	for _, d in ipairs(root:GetDescendants()) do one(d) end
	root.DescendantAdded:Connect(function(d) task.defer(function() if d.Parent then one(d) end end) end)
end
return WS
