-- ItemsV2Client (StarterPlayer.StarterPlayerScripts LocalScript) — assistant, lane C2, Oct 14 2026.
-- The feedback layer of the 14-item rebuild (night/ITEMS-REBUILD.md, rule 2 "the feedback contract"). ItemClient keeps
-- input, aiming, projectiles and its effects; MeterItemClient keeps the % pill. This adds what makes every item READ:
--   * RECEIVE CARD: slides up above the hotbar for 2.5 s: the item's own icon + NAME + one verb line; "+REFILL" chip
--   * CHARGE PIPS: gold dots above the hotbar for items with uses (Longbow 5, Fireball 2 ...)
--   * USED-UP: the item breaks in the hand (shards + poof + pop) and a toast "LONGBOW used up". Nothing just vanishes.
--   * SHIELD: light-blue rim glow while raised, "BLOCK!" pop + sparks + clang per blocked hit, shards on BROKEN, shine at full
--   * PHOENIX FEATHER: ember trail while gliding, a wing burst on every flap · GUST FAN: the cone outline while blowing
--   * SLAM HAMMER: a floor ring at the real 8-stud reach during the wind-up (everyone sees it: dodge it)
--   * SWAP BLASTER / FREEZE RAY: whoever you'd hit is outlined (purple / ice blue) before you fire
--   * LAUNCH PAD / BANANA PEEL: a ghost where it will land · TURBO SODA: a buff chip with the seconds left
-- Look: the Shop family (GUI-SYSTEM.md): white, INK (#15131F) strokes, hard drops, FredokaOne, custom icons only.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local Defs = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemDefs"))
local Icons = nil
pcall(function() Icons = require(RS:WaitForChild("SOPIcons", 5)) end)
local ev = RS:WaitForChild("ItemsV2Event", 30)
local remotes = RS:WaitForChild("ItemRemotes", 30)
local fx = remotes and remotes:WaitForChild("ItemFX", 30)

local INK = Color3.fromRGB(21, 19, 31)
local NAVY = Color3.fromRGB(27, 31, 59)
local GOLD = Color3.fromRGB(255, 190, 30)
local WHITE = Color3.new(1, 1, 1)
local FONT = Enum.Font.FredokaOne
local C = {} -- what the tests read

local function icon(name) return Icons and Icons.get(name) or "" end
local function corner(p, r) local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, r) c.Parent = p return c end
local function stroke(p, t, col) local s = Instance.new("UIStroke") s.Thickness = t s.Color = col or INK s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border s.Parent = p return s end
local function label(parent, text, size, color)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1 l.Font = FONT l.Text = text l.TextSize = size l.TextColor3 = color or INK
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = parent
	return l
end
local function drop(parent, r, off)
	local d = Instance.new("Frame") d.Name = "Drop" d.BackgroundColor3 = INK d.BackgroundTransparency = 0.45
	d.Size = UDim2.fromScale(1, 1) d.Position = UDim2.fromOffset(0, off or 4) d.ZIndex = 0 d.Parent = parent corner(d, r)
end
local function sound(name, parent, vol)
	local s = Defs.Sounds and Defs.Sounds[name]
	if not s then return end
	local snd = Instance.new("Sound")
	snd.SoundId = s.id snd.Volume = (vol or 1) * (s.vol or 0.5) snd.PlaybackSpeed = s.speed or 1
	snd.Parent = parent or Workspace
	pcall(function() snd:Play() end)
	Debris:AddItem(snd, 3)
end
local function nameOf(id) local d = Defs.Items[id] return d and string.upper(d.tool) or string.upper(tostring(id)) end

-- ===================== screen GUI =====================
for _, g in ipairs(pg:GetChildren()) do if g.Name == "SOPItemsV2" then g:Destroy() end end
local gui = Instance.new("ScreenGui")
gui.Name = "SOPItemsV2"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 214
gui.Parent = pg
C.gui = gui

-- receive card
local card = Instance.new("Frame")
card.Name = "Card"
card.AnchorPoint = Vector2.new(0.5, 1)
card.Position = UDim2.new(0.5, 0, 1, -164)
card.Size = UDim2.fromOffset(320, 66)
card.BackgroundColor3 = Color3.new(0, 0, 0) -- v253: jump-button look (see-through dark, thin white ring, no drop)
card.BackgroundTransparency = 0.5
card.Visible = false
card.Parent = gui
corner(card, 16) do local cs = stroke(card, 2, WHITE) cs.Transparency = 0.3 end
Instance.new("UIScale").Parent = card
local stripe = Instance.new("Frame") stripe.Name = "Rarity" stripe.Size = UDim2.new(0, 10, 1, -14) stripe.Position = UDim2.fromOffset(7, 7)
stripe.BorderSizePixel = 0 stripe.ZIndex = 2 stripe.Parent = card corner(stripe, 5)
local cIcon = Instance.new("ImageLabel") cIcon.Name = "Icon" cIcon.BackgroundTransparency = 1 cIcon.Size = UDim2.fromOffset(48, 48)
cIcon.Position = UDim2.fromOffset(24, 9) cIcon.ZIndex = 2 cIcon.Parent = card
local cName = label(card, "", 22) cName.TextColor3 = WHITE cName.Name = "ItemName" cName.Position = UDim2.fromOffset(80, 8) cName.Size = UDim2.new(1, -90, 0, 26) cName.ZIndex = 2
local cVerb = label(card, "", 15, Color3.fromRGB(215, 220, 235)) cVerb.Name = "Verb" cVerb.Position = UDim2.fromOffset(80, 35) cVerb.Size = UDim2.new(1, -90, 0, 20) cVerb.ZIndex = 2
cVerb.TextTruncate = Enum.TextTruncate.AtEnd
-- Nov 8 (assistant, counter lines; owner: "do all of them"): a third line on the card says what the item beats or is good for
-- (ReplicatedStorage.ItemSystem.ItemCounters, one line per item from its own def). A late-round item says so in mint while
-- the water is high. The card grows to fit; without the module it is the old two-line card.
local Counters = nil
pcall(function() Counters = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemCounters", 5)) end)
local okTS, TextService = pcall(function() return game:GetService("TextService") end)
if not okTS then TextService = nil end
local COUNTER_GOLD = Color3.fromRGB(245, 183, 59)
local COUNTER_LATE = Color3.fromRGB(32, 201, 151)
local cCounter = label(card, "", 14, COUNTER_GOLD) cCounter.Name = "Counter" cCounter.Position = UDim2.fromOffset(80, 57)
cCounter.Size = UDim2.new(1, -90, 0, 18) cCounter.ZIndex = 2 cCounter.TextWrapped = true cCounter.TextYAlignment = Enum.TextYAlignment.Top
cCounter.Visible = false
C.counter = cCounter
local function sizeCard(line)
	if not line or line == "" then card.Size = UDim2.fromOffset(320, 66) return end
	local w = 344
	local lines = 1
	pcall(function()
		if TextService then
			local tw = TextService:GetTextSize(line, 14, FONT, Vector2.new(2000, 100)).X
			if tw > w - 92 then lines = 2 end
		elseif #line > 34 then lines = 2 end
	end)
	cCounter.Size = UDim2.new(1, -90, 0, 17 * lines)
	card.Size = UDim2.fromOffset(w, 66 + 17 * lines + 2)
end
local chip = Instance.new("TextLabel") chip.Name = "Refill" chip.Font = FONT chip.Text = "+REFILL" chip.TextSize = 14 chip.TextColor3 = INK
chip.BackgroundColor3 = GOLD chip.AnchorPoint = Vector2.new(1, 0.5) chip.Position = UDim2.new(1, -6, 0, 0) chip.Size = UDim2.fromOffset(78, 24)
chip.ZIndex = 3 chip.Visible = false chip.Parent = card corner(chip, 12) stroke(chip, 2)
C.card = card
local cardTok = 0
-- v254 (the owner 5:21 PM Oct 14: "it shouldn't say a description and name of the item, it should only show that part if a
-- player hovers over it on pc or like a mobile player clicks and holds on it"): the card NEVER pops up on pickup or equip
-- any more. Getting an item just plays its little sound; the card is shown only while a mouse hovers a hotbar slot / the
-- ITEM button, or while a finger press-and-holds a hotbar slot (BackpackUI), through _G.SOPItemCard.show / hide.
local function fillCard(id, refill)
	local d = Defs.Items[id]
	if not d then return false end
	-- ovnB qa2: the item's own picture, the same one its hotbar slot shows (BackpackUI shares them; the items added since v597
	-- also carry def.icon); the action glyph only if neither is there
	local pic = nil
	pcall(function() local P = type(shared) == "table" and shared.SOPItemPics if type(P) == "table" and type(P[id]) == "string" and P[id] ~= "" then pic = P[id] end end)
	if not pic and type(d.icon) == "string" and string.match(d.icon, "^rbxassetid://%d+$") then pic = d.icon end
	cIcon.Image = pic or icon(d.action)
	cName.Text = nameOf(id)
	cVerb.Text = (d.ui and d.ui.verb) or ""
	-- Nov 8: the counter line (what it beats / is good for); mint "water's high" while a late-round item is boosted
	local line, late = nil, false
	if Counters and Counters.lineFor then pcall(function() line, late = Counters.lineFor(id) end) end
	cCounter.Text = line or ""
	cCounter.TextColor3 = late and COUNTER_LATE or COUNTER_GOLD
	cCounter.Visible = line ~= nil and line ~= ""
	sizeCard(line)
	-- v370 (the owner 10:13 AM Oct 20: "No rarity for the items. Only blessings have rarities."): the item's own colour, no rarity
	stripe.BackgroundColor3 = d.color or WHITE
	chip.Visible = refill == true
	return true
end
C.lastPickup = nil
function C.showCard(id, refill) -- the server's "card" event (an item landed / was topped up): sound only, no card
	if not Defs.Items[id] then return end
	cardTok += 1
	C.lastPickup = { id = id, refill = refill == true, t = os.clock() }
	sound(refill and "PowerUp" or "Equip", nil, 0.8)
end
local peekOwner = nil
function C.peek(what, owner)
	local id = what
	if typeof(what) == "Instance" then
		local ok, v = pcall(function() return what:GetAttribute("ItemId") end)
		id = ok and v or nil
	end
	if not id or not fillCard(id, false) then return false end
	cardTok += 1
	peekOwner = owner or true
	local was = card.Visible
	card.Visible = true
	if not was then
		card.Position = UDim2.new(0.5, 0, 1, -152)
		pcall(function() TweenService:Create(card, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 1, -164) }):Play() end)
	end
	return true
end
function C.hidePeek(owner)
	if owner ~= nil and peekOwner ~= nil and peekOwner ~= true and owner ~= peekOwner then return end
	peekOwner = nil
	card.Visible = false
end
_G.SOPItemCard = { show = C.peek, hide = C.hidePeek, card = card }
player.CharacterAdded:Connect(function() C.hidePeek() end)

-- toast ("SHIELD used up")
local toast = Instance.new("Frame")
toast.Name = "Toast" toast.AnchorPoint = Vector2.new(0.5, 0.5) toast.Position = UDim2.fromScale(0.5, 0.3)
toast.Size = UDim2.fromOffset(250, 40) toast.BackgroundColor3 = WHITE toast.Visible = false toast.Parent = gui
corner(toast, 20) stroke(toast, 3) drop(toast, 20, 3)
local tIcon = Instance.new("ImageLabel") tIcon.Name = "Icon" tIcon.BackgroundTransparency = 1 tIcon.Size = UDim2.fromOffset(28, 28) tIcon.Position = UDim2.fromOffset(10, 6) tIcon.ZIndex = 2 tIcon.Parent = toast
local tText = label(toast, "", 18) tText.Name = "Text" tText.Position = UDim2.fromOffset(44, 0) tText.Size = UDim2.new(1, -52, 1, 0) tText.ZIndex = 2
C.toast = toast
local toastTok = 0
function C.showToast(text, ic)
	toastTok += 1
	local tok = toastTok
	tText.Text = text
	tIcon.Image = icon(ic or "fx_burst")
	toast.Visible = true
	task.delay(1.6, function() if toastTok == tok then toast.Visible = false end end)
end

-- AMMO BAR (v286, ammo lab; was round gold "charge pips"). One chunky white box with a black outline, docked just above
-- the hotbar (it follows the hotbar's DeviceScale on phones, never below 0.82), BackpackUI's NEXT ITEM pill docks above it:
--   [ 3 /5 ][■■■□□]  big number + small max, one segment per shot in the item's own rev3 colour (SOPAmmoCore.Colors)
--   * a shot: the spent segment flashes white and snaps out, the number punches (no rebuild, so nothing jumps)
--   * the last shot: the number goes red, the last segment pulses, a "LAST" tag + one soft tick
--   * empty (0 left, the item is about to break): every socket empty, red "0" + "EMPTY" tag, a shake + a dry double click
--   * a refill: segments fill back left to right with a pop
-- Low Detail / Visual Effects Off / Reduced Motion: no shake, punch, pulse or stagger (the states still show).
-- Presentation only: it reads the Tool's "Uses" / "MaxUses" (set by the server) and changes nothing.
-- Kept for the tests and anything else that reads it: gui.Pips (the bar), its Frame children Pip1..PipN with the
-- "Filled" attribute, C.setPips(left, max[, id]), C.pips.
local Ammo = nil -- ReplicatedStorage.SOPAmmoCore (the shared rules + colours), loaded below; until then a minimal fallback
local AmmoFallback = {
	Config = { INK = INK, WHITE = WHITE, SOCKET = Color3.fromRGB(226, 229, 236), LOW = Color3.fromRGB(242, 66, 60), FALLBACK = GOLD,
		H = 36, Pad = 7, CountW = 30, MaxW = 22, Gap = 4, SegMax = 22, SegMin = 7, SegH = 16, SegRun = 132, DockGap = 8,
		MinScale = 0.82, MaxScale = 1.25, Fallback = { 0.5, -122 }, PulseHz = 2.2 },
	colorFor = function(id, def) return (def and typeof(def.color) == "Color3") and def.color or GOLD end,
	state = function(l, m) if type(m) ~= "number" or m <= 0 or type(l) ~= "number" then return "hidden" end if l <= 0 then return "empty" end
		if l == 1 and m >= 2 then return "low" end return l >= m and "full" or "ok" end,
	shake = function(t) if t < 0 or t >= 0.32 then return 0 end return math.sin(t * 60) * 7 * (1 - t / 0.32) end,
	pulse = function(t) return 0.5 + 0.5 * math.sin(t * 2.2 * 2 * math.pi) end,
	tagFor = function(s) return (s == "empty" and "EMPTY") or (s == "low" and "LAST") or nil end,
	countColor = function(s) return (s == "empty" or s == "low") and Color3.fromRGB(242, 66, 60) or INK end,
	scaleFor = function(d) return math.clamp(type(d) == "number" and d or 1, 0.82, 1.25) end,
	dockBottom = function(top, s) return top - 8 * (s or 1) end,
}
function AmmoFallback.layout(max)
	local K = AmmoFallback.Config
	max = math.max(1, math.floor(max or 1))
	local seg = math.clamp(math.floor((K.SegRun - K.Gap * (max - 1)) / max), K.SegMin, K.SegMax)
	local x0 = K.Pad + K.CountW + K.MaxW + 6
	local xs = {} for i = 1, max do xs[i] = x0 + (i - 1) * (seg + K.Gap) end
	return { seg = seg, segH = K.SegH, xs = xs, w = x0 + max * seg + (max - 1) * K.Gap + K.Pad + 2, h = K.H, countX = K.Pad, maxX = K.Pad + K.CountW }
end
local function A() return Ammo or AmmoFallback end
do
	local m = RS:FindFirstChild("SOPAmmoCore")
	if m then local ok, v = pcall(require, m) if ok then Ammo = v end end
	if not Ammo then task.spawn(function()
		local mm = RS:WaitForChild("SOPAmmoCore", 20)
		if mm then local ok, v = pcall(require, mm) if ok then Ammo = v end end
	end) end
end
local function calmFx()
	return player:GetAttribute("LowDetailMode") == true or player:GetAttribute("DisableVisualEffects") == true
		or player:GetAttribute("ReducedMotion") == true
end
local function soundAt(name, vol, speed)
	local s = Defs.Sounds and Defs.Sounds[name]
	if not s then return end
	local snd = Instance.new("Sound")
	snd.SoundId = s.id snd.Volume = (vol or 1) * (s.vol or 0.5) snd.PlaybackSpeed = speed or s.speed or 1
	snd.Parent = gui -- (a 2D UI sound: only you hear it)
	pcall(function() snd:Play() end)
	Debris:AddItem(snd, 2)
end

local pips = Instance.new("Frame")
pips.Name = "Pips" pips.AnchorPoint = Vector2.new(0.5, 1) pips.Position = UDim2.new(0.5, 0, 1, -122)
pips.Size = UDim2.fromOffset(96, 36) pips.BackgroundColor3 = WHITE pips.BorderSizePixel = 0 pips.Visible = false
pips.ZIndex = 5 pips.Parent = gui
corner(pips, 7)
local pipStroke = stroke(pips, 3)
pipStroke.LineJoinMode = Enum.LineJoinMode.Miter
local pipScale = Instance.new("UIScale") pipScale.Name = "DeviceScale" pipScale.Scale = 1 pipScale.Parent = pips
local pipDrop = Instance.new("ImageLabel") -- the hard drop (an ImageLabel, so the bar's Frame children stay its segments)
pipDrop.Name = "Drop" pipDrop.BackgroundColor3 = INK pipDrop.BackgroundTransparency = 0.5 pipDrop.Image = "" pipDrop.BorderSizePixel = 0
pipDrop.Size = UDim2.fromScale(1, 1) pipDrop.Position = UDim2.fromOffset(0, 4) pipDrop.ZIndex = 4 pipDrop.Parent = pips corner(pipDrop, 7)
local countLbl = Instance.new("TextLabel")
countLbl.Name = "Count" countLbl.BackgroundTransparency = 1 countLbl.Font = FONT countLbl.TextSize = 26 countLbl.TextColor3 = INK
countLbl.TextXAlignment = Enum.TextXAlignment.Right countLbl.Text = "0" countLbl.ZIndex = 7 countLbl.Parent = pips
countLbl.Size = UDim2.new(0, 30, 1, 0) countLbl.Position = UDim2.fromOffset(7, 0)
local countPop = Instance.new("UIScale") countPop.Name = "Pop" countPop.Scale = 1 countPop.Parent = countLbl
local maxLbl = Instance.new("TextLabel")
maxLbl.Name = "Max" maxLbl.BackgroundTransparency = 1 maxLbl.Font = FONT maxLbl.TextSize = 15 maxLbl.TextColor3 = Color3.fromRGB(120, 124, 138)
maxLbl.TextXAlignment = Enum.TextXAlignment.Left maxLbl.Text = "/0" maxLbl.ZIndex = 7 maxLbl.Parent = pips
maxLbl.Size = UDim2.new(0, 22, 0, 16) maxLbl.Position = UDim2.new(0, 38, 0.5, -3)
local tagLbl = Instance.new("TextLabel") -- "LAST" / "EMPTY", sits on the bar's top-right corner
tagLbl.Name = "Tag" tagLbl.AnchorPoint = Vector2.new(1, 0.5) tagLbl.Position = UDim2.new(1, 6, 0, -1) tagLbl.Size = UDim2.fromOffset(52, 18)
tagLbl.BackgroundColor3 = WHITE tagLbl.Font = FONT tagLbl.TextSize = 13 tagLbl.TextColor3 = Color3.fromRGB(242, 66, 60) tagLbl.Text = ""
tagLbl.Visible = false tagLbl.ZIndex = 9 tagLbl.Parent = pips corner(tagLbl, 5)
local tagStroke = stroke(tagLbl, 2.5, Color3.fromRGB(242, 66, 60))
C.pips = pips
-- v306 (the owner, Oct 17: "too much layers of the ammo and next item ... the ammo thing needs to be less visible and take up
-- less space ... like Bedwars, x19"): the separate ammo / cooldown bar over the hotbar is OFF. The count is the "x19" in the
-- hotbar slot's corner (BackpackUI) and melee cooldown is the slot's own sweep. The bar's bookkeeping, LOW / EMPTY sounds and
-- events still run; only its frame stays hidden.
local SHOW_AMMO_BAR = false
C.SHOW_AMMO_BAR = SHOW_AMMO_BAR
C.ammo = { left = nil, max = nil, id = nil, state = "hidden", shakeAt = -10, lowAt = -10, cue = nil } -- (what the tests read)
local segs = {} -- [i] = { frame, fill }
local ammoPeak = setmetatable({}, { __mode = "k" }) -- [tool] = the biggest max this tool has shown
local function buildSegs(max, id, def)
	for _, c in ipairs(pips:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
	table.clear(segs)
	local L = A().layout(max)
	local col = A().colorFor(id, def)
	pips.Size = UDim2.fromOffset(L.w, L.h)
	for i = 1, max do
		local f = Instance.new("Frame") f.Name = "Pip" .. i
		f.AnchorPoint = Vector2.new(0, 0.5) f.Position = UDim2.new(0, L.xs[i], 0.5, 0) f.Size = UDim2.fromOffset(L.seg, L.segH)
		f.BackgroundColor3 = A().Config.SOCKET f.BorderSizePixel = 0 f.ZIndex = 6
		f:SetAttribute("Filled", false)
		corner(f, 3)
		local st = stroke(f, 2) st.LineJoinMode = Enum.LineJoinMode.Miter
		local fill = Instance.new("Frame") fill.Name = "Fill" fill.AnchorPoint = Vector2.new(0, 0.5) fill.Position = UDim2.fromScale(0, 0.5)
		fill.Size = UDim2.fromScale(0, 1) fill.BackgroundColor3 = col fill.BorderSizePixel = 0 fill.ZIndex = 7 fill.Parent = f corner(fill, 2)
		local bevel = Instance.new("Frame") bevel.Name = "Bevel" -- the lit top edge (hard, chunky look)
		bevel.Size = UDim2.new(1, 0, 0.36, 0) bevel.BackgroundColor3 = WHITE bevel.BackgroundTransparency = 0.55 bevel.BorderSizePixel = 0
		bevel.ZIndex = 8 bevel.Parent = fill corner(bevel, 2)
		f.Parent = pips
		segs[i] = { frame = f, fill = fill, col = col }
	end
	countLbl.Size = UDim2.new(0, L.maxX - L.countX, 1, 0) countLbl.Position = UDim2.fromOffset(L.countX, 0)
end
local function tween(obj, t, props, style)
	if calmFx() then for k, v in pairs(props) do obj[k] = v end return end
	pcall(function() TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play() end)
end
local function paintSeg(i, on, how, delay)
	local s = segs[i]
	if not s then return end
	s.frame:SetAttribute("Filled", on)
	local function go()
		if on then
			s.fill.BackgroundColor3 = s.col
			if how == "refill" then s.fill.Size = UDim2.fromScale(0, 1) tween(s.fill, 0.16, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Back)
			else s.fill.Size = UDim2.fromScale(1, 1) end
		else
			if how == "spend" and not calmFx() then
				s.fill.BackgroundColor3 = WHITE -- the spent shot flashes white, then snaps out
				tween(s.fill, 0.14, { Size = UDim2.fromScale(0, 1) })
			else s.fill.Size = UDim2.fromScale(0, 1) end
		end
	end
	if delay and delay > 0 and not calmFx() then task.delay(delay, function() if segs[i] == s then go() end end) else go() end
end
local function punch()
	if calmFx() then countPop.Scale = 1 return end
	countPop.Scale = 1.3
	tween(countPop, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
end
local function setState(st)
	local a = C.ammo
	a.state = st
	countLbl.TextColor3 = A().countColor(st)
	local tag = A().tagFor(st)
	tagLbl.Visible = tag ~= nil
	tagLbl.Text = tag or ""
	if st == "empty" then
		tagLbl.BackgroundColor3 = Color3.fromRGB(242, 66, 60) tagLbl.TextColor3 = WHITE tagStroke.Color = INK
		pipStroke.Color = Color3.fromRGB(242, 66, 60)
	else
		tagLbl.BackgroundColor3 = WHITE tagLbl.TextColor3 = Color3.fromRGB(242, 66, 60) tagStroke.Color = Color3.fromRGB(242, 66, 60)
		pipStroke.Color = INK
	end
end
local cdParts = nil -- { bar, fill, pop, ready }  (v498, Oct-24 C1: declared before C.setPips, which resets it; was declared below it, so the reset made a stray global)
function C.setPips(left, max, id)
	local a = C.ammo
	if a.mode == "cooldown" then a.mode, a.id, a.cdFrac = "ammo", nil, nil cdParts = nil end -- v286: leaving the cooldown bar rebuilds the segments
	if not max or max <= 0 then
		pips.Visible = false
		a.barOn = false
		a.left, a.max, a.id, a.state = nil, nil, nil, "hidden"
		return
	end
	left = math.clamp(math.floor(left or 0), 0, max)
	local def = id and Defs.Items[id]
	local fresh = (a.id ~= id) or (a.max ~= max) or not a.barOn -- v306: the frame stays hidden, so remember "built" separately
	local prev = a.left
	if fresh then
		buildSegs(max, id, def)
		for i = 1, max do paintSeg(i, i <= left, nil) end
		prev = nil
	else
		local dir = (prev ~= nil and prev ~= left) and (left < prev and "down" or "up") or nil
		if dir == "down" then
			for i = left + 1, prev do paintSeg(i, false, "spend") end
			punch()
		elseif dir == "up" then
			local n = 0
			for i = prev + 1, left do paintSeg(i, true, "refill", n * 0.05) n += 1 end
			punch()
			a.cue = "refill"
		end
	end
	a.left, a.max, a.id = left, max, id
	countLbl.Text = tostring(left)
	maxLbl.Text = "/" .. tostring(max)
	local old = a.state
	local st = A().state(left, max)
	setState(st)
	a.barOn = true
	pips.Visible = SHOW_AMMO_BAR -- v306: off
	if st ~= old and prev ~= nil then
		if st == "empty" then
			a.shakeAt = os.clock() a.cue = "empty"
			soundAt("HitMarker", 1.6, 0.5)
			task.delay(0.09, function() if C.ammo.state == "empty" then soundAt("HitMarker", 1.4, 0.42) end end)
		elseif st == "low" then
			a.lowAt = os.clock() a.cue = "low"
			soundAt("HitMarker", 1.1, 0.8)
		end
	elseif st == "low" and fresh then a.lowAt = os.clock() end
end
-- v286 MELEE RULE (the owner 4:05 PM Oct 15: "some melee stuff should just have a cooldown not ammo ... unless it's a crazy
-- melee"): a swing weapon with NO ammo (ItemDefs uses = 0: Sword, Wind Sword, Cyclone Machete, Spring Glove) shows the same
-- white box with a drawn infinity mark (two chunky rings, so it never depends on a font glyph) and ONE long bar in the
-- item's colour that drains on a swing and refills over the item's cooldown (the server's ItemCooldown event, the same one
-- the hotbar slot's sweep uses). Never a number, never LAST / EMPTY. Meter items (Shield, Phoenix, Gust Fan) keep their pill.
local CD_RUN, CD_INF = 96, 34
local function cooldownOnly(d) return type(d) == "table" and (d.uses or 0) <= 0 and (d.kind == "melee" or d.kind == "lab") end
C.cooldownOnly = cooldownOnly
local cdOf = {} -- [itemId] = { t0 = os.clock(), dur = s }
C.cdOf = cdOf
task.spawn(function()
	pcall(function()
		local ev = RS:FindFirstChild("ItemCooldown") or RS:WaitForChild("ItemCooldown", 10)
		if ev and ev:IsA("RemoteEvent") then
			ev.OnClientEvent:Connect(function(id, dur)
				if type(id) == "string" then cdOf[id] = { t0 = os.clock(), dur = tonumber(dur) or 0 } end
			end)
		end
	end)
end)
cdParts = nil -- (v498: declared above C.setPips)
function C.setCooldownBar(id)
	local a = C.ammo
	for _, c in ipairs(pips:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
	table.clear(segs)
	local K = A().Config
	local def = Defs.Items[id]
	local col = A().colorFor(id, def)
	local pad, segH = K.Pad or 7, K.SegH or 16
	local x0 = pad + CD_INF + 6
	pips.Size = UDim2.fromOffset(x0 + CD_RUN + pad + 2, K.H or 36)
	local inf = Instance.new("Frame") inf.Name = "Infinity" inf.BackgroundTransparency = 1 inf.AnchorPoint = Vector2.new(0, 0.5)
	inf.Position = UDim2.new(0, pad, 0.5, 0) inf.Size = UDim2.fromOffset(CD_INF, 18) inf.ZIndex = 7 inf.Parent = pips
	for i = 0, 1 do
		local r = Instance.new("Frame") r.Name = "Ring" .. (i + 1) r.BackgroundTransparency = 1 r.BorderSizePixel = 0
		r.Position = UDim2.fromOffset(i * 15, 1) r.Size = UDim2.fromOffset(18, 16) r.ZIndex = 7 r.Parent = inf
		corner(r, 8) stroke(r, 3.5)
	end
	local pop = Instance.new("UIScale") pop.Name = "Pop" pop.Scale = 1 pop.Parent = inf
	local bar = Instance.new("Frame") bar.Name = "CooldownBar" bar.AnchorPoint = Vector2.new(0, 0.5) bar.Position = UDim2.new(0, x0, 0.5, 0)
	bar.Size = UDim2.fromOffset(CD_RUN, segH) bar.BackgroundColor3 = K.SOCKET bar.BorderSizePixel = 0 bar.ZIndex = 6 bar.Parent = pips
	corner(bar, 3)
	local bs = stroke(bar, 2) bs.LineJoinMode = Enum.LineJoinMode.Miter
	local fill = Instance.new("Frame") fill.Name = "Fill" fill.AnchorPoint = Vector2.new(0, 0.5) fill.Position = UDim2.fromScale(0, 0.5)
	fill.Size = UDim2.fromScale(1, 1) fill.BackgroundColor3 = col fill.BorderSizePixel = 0 fill.ZIndex = 7 fill.Parent = bar corner(fill, 2)
	local bevel = Instance.new("Frame") bevel.Name = "Bevel"
	bevel.Size = UDim2.new(1, 0, 0.36, 0) bevel.BackgroundColor3 = WHITE bevel.BackgroundTransparency = 0.55 bevel.BorderSizePixel = 0
	bevel.ZIndex = 8 bevel.Parent = fill corner(bevel, 2)
	cdParts = { bar = bar, fill = fill, pop = pop, ready = true }
	countLbl.Text = "" maxLbl.Text = ""
	tagLbl.Visible = false tagLbl.Text = ""
	pipStroke.Color = INK
	a.left, a.max, a.id, a.mode, a.state, a.cdFrac = nil, nil, id, "cooldown", "ready", 1
	a.barOn = true
	pips.Visible = SHOW_AMMO_BAR -- v306: off
end
local function cooldownFrame(a)
	if a.mode ~= "cooldown" or not cdParts then return end
	local c = cdOf[a.id or ""]
	local f = 1
	if c and c.dur > 0 then f = math.clamp((os.clock() - c.t0) / c.dur, 0, 1) end
	a.cdFrac = f
	cdParts.fill.Size = UDim2.fromScale(f, 1)
	local ready = f >= 1
	if ready ~= cdParts.ready then
		cdParts.ready = ready
		a.state = ready and "ready" or "cooldown"
		cdParts.fill.BackgroundTransparency = ready and 0 or 0.3
		if ready then
			a.cue = "ready"
			if not calmFx() then cdParts.pop.Scale = 1.25 tween(cdParts.pop, 0.18, { Scale = 1 }, Enum.EasingStyle.Back) end
		end
	end
end
-- every frame: dock above the hotbar (and follow its device scale), the low pulse and the empty shake
local function ammoFrame()
	if not pips.Visible then return end
	local a = C.ammo
	local K = A().Config
	local placed = false
	local bp = pg:FindFirstChild("BackpackHUD")
	local hot = bp and bp:FindFirstChild("Hotbar")
	if hot and hot.Visible then
		local ok, hp, hs = pcall(function() return hot.AbsolutePosition, hot.AbsoluteSize end)
		if ok and typeof(hp) == "Vector2" and typeof(hs) == "Vector2" and hs.Y > 0 then
			local sc = hot:FindFirstChild("DeviceScale")
			local s = A().scaleFor(sc and sc:IsA("UIScale") and sc.Scale or 1)
			pipScale.Scale = s
			local gp = gui.AbsolutePosition or Vector2.zero
			local gs = gui.AbsoluteSize or Vector2.zero
			local cx = (gs.X > 0) and (gs.X * 0.5) or (hp.X + hs.X * 0.5 - gp.X)
			local w, h = pips.Size.X.Offset * s, pips.Size.Y.Offset * s
			local bottom = A().dockBottom(hp.Y, s)
			-- glide above whatever else lives in the hotbar's centre column (the inventory arrow, the kit water / air meter)
			local blockers = { bp:FindFirstChild("Toggle") }
			local ka = pg:FindFirstChild("KitAbilityUI")
			if ka and ka.Enabled ~= false then
				for _, n in ipairs({ "WaterMeter", "AirMeter" }) do local m = ka:FindFirstChild(n) if m then table.insert(blockers, m) end end
			end
			local acx = gp.X + cx
			for _ = 1, 4 do
				local moved = false
				for _, b in ipairs(blockers) do
					local okb, p2, s2 = pcall(function() return b.AbsolutePosition, b.AbsoluteSize end)
					if okb and b.Visible and typeof(p2) == "Vector2" and typeof(s2) == "Vector2" and s2.Y > 0
						and p2.X < acx + w * 0.5 + 4 and p2.X + s2.X > acx - w * 0.5 - 4 and p2.Y < bottom and p2.Y + s2.Y > bottom - h then
						bottom = p2.Y - K.DockGap * s * 0.75
						moved = true
					end
				end
				if not moved then break end
			end
			bottom -= gp.Y
			local dx = calmFx() and 0 or A().shake(os.clock() - a.shakeAt)
			pips.Position = UDim2.fromOffset(math.floor(cx + dx + 0.5), math.floor(bottom + 0.5))
			placed = true
		end
	end
	if not placed then
		local dx = calmFx() and 0 or A().shake(os.clock() - a.shakeAt)
		pips.Position = UDim2.new(K.Fallback[1], math.floor(dx + 0.5), 1, K.Fallback[2])
	end
	-- the last shot pulses (its fill breathes between its colour and white)
	if a.state == "low" and segs[1] and segs[1].frame:GetAttribute("Filled") then
		local p = calmFx() and 1 or A().pulse(os.clock() - a.lowAt)
		segs[1].fill.BackgroundTransparency = 0.55 * (1 - p)
		tagLbl.Rotation = calmFx() and 0 or (p - 0.5) * 6
	else
		if segs[1] then segs[1].fill.BackgroundTransparency = 0 end
		tagLbl.Rotation = 0
	end
	cooldownFrame(a) -- v286: the cooldown-only weapons' refilling bar
end
C.ammoFrame = ammoFrame

-- buff chip (Turbo Soda)
local buff = Instance.new("Frame")
buff.Name = "Buff" buff.AnchorPoint = Vector2.new(0.5, 0) buff.Position = UDim2.new(0.5, 0, 0, 74)
buff.Size = UDim2.fromOffset(132, 40) buff.BackgroundColor3 = WHITE buff.Visible = false buff.Parent = gui
corner(buff, 20) stroke(buff, 3) drop(buff, 20, 3)
local bIcon = Instance.new("ImageLabel") bIcon.Name = "Icon" bIcon.BackgroundTransparency = 1 bIcon.Size = UDim2.fromOffset(28, 28) bIcon.Position = UDim2.fromOffset(8, 6) bIcon.ZIndex = 2 bIcon.Parent = buff
bIcon.Image = icon("act_drink")
local bText = label(buff, "", 18) bText.Name = "Text" bText.Position = UDim2.fromOffset(42, 0) bText.Size = UDim2.new(1, -48, 1, -8) bText.ZIndex = 2
local bBar = Instance.new("Frame") bBar.Name = "Bar" bBar.BackgroundColor3 = Color3.fromRGB(140, 235, 70) bBar.BorderSizePixel = 0
bBar.Position = UDim2.new(0, 42, 1, -10) bBar.Size = UDim2.new(1, -52, 0, 5) bBar.ZIndex = 2 bBar.Parent = buff corner(bBar, 3)
C.buff = buff
local buffUntil, buffDur = 0, 8
-- v268 (bug sweep): a new life starts clean. The Turbo chip kept counting down after you were knocked off (the new body
-- has no buff), and a Gust Fan that was blowing when you died left C.coneOn stuck on: the server's "gustEnd" names the
-- old body, which is no longer player.Character, so the next fan you held showed its cone while it was not blowing.
player.CharacterAdded:Connect(function()
	C.coneOn = false
	buffUntil = 0
	buff.Visible = false
end)

-- ===================== world effects =====================
local function burst(pos, color, n, speed)
	for i = 1, n do
		local p = Instance.new("Part")
		p.Name = "SOPShard" p.Size = Vector3.new(0.28, 0.28, 0.28) p.Color = color p.Material = Enum.Material.SmoothPlastic
		p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Anchored = false
		p.CFrame = CFrame.new(pos)
		local a = (i / n) * math.pi * 2
		p.AssemblyLinearVelocity = Vector3.new(math.cos(a) * speed, speed * 0.9, math.sin(a) * speed)
		p.Parent = Workspace
		Debris:AddItem(p, 0.8)
	end
end
local function poof(pos, color, size)
	local s = Instance.new("Part")
	s.Name = "SOPPoof" s.Shape = Enum.PartType.Ball s.Anchored = true s.CanCollide = false s.CanQuery = false s.CanTouch = false
	s.Material = Enum.Material.Neon s.Color = color or WHITE s.Size = Vector3.new(0.6, 0.6, 0.6) s.CFrame = CFrame.new(pos) s.Transparency = 0.2
	s.Parent = Workspace
	pcall(function() TweenService:Create(s, TweenInfo.new(0.35), { Size = Vector3.new(size, size, size), Transparency = 1 }):Play() end)
	Debris:AddItem(s, 0.4)
	return s
end
local function ring(pos, radius, color, dur)
	local r = Instance.new("Part")
	r.Name = "SOPRing" r.Shape = Enum.PartType.Cylinder r.Anchored = true r.CanCollide = false r.CanQuery = false r.CanTouch = false
	r.Material = Enum.Material.Neon r.Color = color or WHITE r.Transparency = 0.45
	r.Size = Vector3.new(0.12, radius * 2, radius * 2)
	r.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2)
	r.Parent = Workspace
	Debris:AddItem(r, dur or 0.5)
	return r
end
C.hitWords = false -- v329 (the owner: "I don't like the text whenever you hit someone with an item"): floating hit words are off; the hit, its sounds and its non-text effects stay
local function pop(adornee, text, color)
	if not C.hitWords then return end -- v329
	if not adornee then return end
	local bb = Instance.new("BillboardGui")
	bb.Name = "SOPPop" bb.Size = UDim2.fromOffset(120, 40) bb.StudsOffset = Vector3.new(0, 2.5, 0) bb.AlwaysOnTop = true bb.Adornee = adornee
	local l = Instance.new("TextLabel") l.BackgroundTransparency = 1 l.Size = UDim2.fromScale(1, 1) l.Font = FONT l.TextScaled = true
	l.Text = text l.TextColor3 = color or WHITE l.TextStrokeColor3 = INK l.TextStrokeTransparency = 0 l.Parent = bb
	bb.Parent = adornee
	Debris:AddItem(bb, 0.6)
	return bb
end
C.burst, C.poof, C.ring, C.pop = burst, poof, ring, pop

local function handleOf(tool) local h = tool and tool:FindFirstChild("Handle") return (h and h:IsA("BasePart")) and h or nil end

-- the used-up moment: the model breaks in the hand, then a toast for its owner
function C.usedUp(id, model, pos, why)
	local d = Defs.Items[id]
	local color = d and d.color or WHITE
	local tool = nil
	if model then for _, t in ipairs(model:GetChildren()) do if t:IsA("Tool") and t:GetAttribute("ItemId") == id then tool = t end end end
	local h = handleOf(tool)
	local at = (h and h.Position) or (typeof(pos) == "Vector3" and pos) or Vector3.zero
	if tool then
		for _, p in ipairs(tool:GetDescendants()) do
			if p:IsA("BasePart") and p.Name ~= "Handle" then
				pcall(function() TweenService:Create(p, TweenInfo.new(0.35), { LocalTransparencyModifier = 1 }):Play() end)
			end
		end
	end
	burst(at, color, 8, 14)
	poof(at, (id == "PhoenixFeather" or id == "Fireball") and Color3.fromRGB(255, 154, 46) or WHITE, 3.2)
	sound("Pow", h, 0.5)
	if model and model == player.Character then
		C.showToast(nameOf(id) .. " used up", d and d.action)
	end
end

-- ===================== events =====================
if ev then ev.OnClientEvent:Connect(function(kind, a, b, c, dd)
	if kind == "card" then C.showCard(a, b)
	elseif kind == "usedUp" then C.usedUp(a, b, c, dd)
	elseif kind == "flap" then
		local r = a and a:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position - Vector3.new(0, 0.5, 0), Color3.fromRGB(255, 154, 46), 10, 10) poof(r.Position, Color3.fromRGB(255, 200, 90), 4) sound("Flap", r, 0.9) end
	elseif kind == "glide" then
		local r = a and a:FindFirstChild("HumanoidRootPart")
		if r then
			local e = r:FindFirstChild("SOPEmbers")
			if b and not e then
				e = Instance.new("ParticleEmitter") e.Name = "SOPEmbers" e.Rate = 40
				e.Color = ColorSequence.new(Color3.fromRGB(255, 154, 46), Color3.fromRGB(255, 220, 120))
				e.Lifetime = NumberRange.new(0.4, 0.8) e.Speed = NumberRange.new(1, 3) e.LightEmission = 0.8
				e.Size = NumberSequence.new(0.35, 0) e.Parent = r
			elseif not b and e then e:Destroy() end
		end
	end
end) end

local mySlamRing = nil
if fx then fx.OnClientEvent:Connect(function(kind, a, b, c, d)
	if kind == "swing" then -- a = id, b = char: the Slam Hammer's reach shows during its wind-up
		local def = Defs.Items[a]
		local r = b and b:FindFirstChild("HumanoidRootPart")
		if def and def.slam and r then
			ring(r.Position - Vector3.new(0, 2.8, 0), def.range, WHITE, def.windup or 0.45)
			sound("Whoosh", r, 0.6)
		end
	elseif kind == "energy" then -- a = char, b = duration (Turbo Soda)
		if a == player.Character then buffDur = b or 8 buffUntil = os.clock() + buffDur buff.Visible = true end
	elseif kind == "gust" then
		if b == player.Character then C.coneOn = true end
	elseif kind == "gustEnd" then
		if b == player.Character then C.coneOn = false end
	elseif kind == "miss" then -- a = id (the engine only sends its owner a text note): a miss still SHOWS and SOUNDS
		C.missFx(a)
	end
end) end

-- a miss: target items fire a short fizzling beam along the aim; anything else puffs grey at the hand
function C.missFx(id)
	local d = Defs.Items[id]
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if not (d and root) then return end
	local head = ch:FindFirstChild("Head") or root
	local cam = Workspace.CurrentCamera
	local dir = (cam and cam.CFrame.LookVector) or root.CFrame.LookVector
	local from = head.Position + dir * 1.5
	if d.kind == "target" then
		local len = math.min(d.range or 30, 30)
		local b = Instance.new("Part")
		b.Name = "SOPMissBeam" b.Anchored = true b.CanCollide = false b.CanQuery = false b.CanTouch = false
		b.Material = Enum.Material.Neon b.Transparency = 0.25
		b.Color = (d.effect == "freeze") and Color3.fromRGB(150, 225, 255) or Color3.fromRGB(175, 120, 255)
		b.Size = Vector3.new(0.18, 0.18, len)
		b.CFrame = CFrame.lookAt(from + dir * (len / 2), from + dir * len)
		b.Parent = Workspace
		pcall(function() TweenService:Create(b, TweenInfo.new(0.3), { Transparency = 1, Size = Vector3.new(0.02, 0.02, len) }):Play() end)
		Debris:AddItem(b, 0.35)
		poof(from + dir * len, Color3.fromRGB(200, 205, 215), 1.6)
		sound("Zap", root, 0.5)
	else
		poof(root.Position + Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z) * 2.5, Color3.fromRGB(200, 205, 215), 1.8)
		sound("Squeak", root, 0.5)
	end
	C.lastMiss = id
end

-- ===================== the shield / meter watcher (every fighter, 10 Hz) =====================
local seen = setmetatable({}, { __mode = "k" }) -- [tool] = { seq, state }
local function fighters()
	local out = {}
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(out, p.Character) end end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, m in ipairs(bots:GetChildren()) do table.insert(out, m) end end
	return out
end
local barrierSw12 = game:GetService("ReplicatedStorage"):FindFirstChild("ShieldBarrierNov12") -- Nov 12: ShieldBarrierClient draws the barrier's feedback
function C.scanMeters()
	if barrierSw12 and barrierSw12.Value then return end
	for _, ch in ipairs(fighters()) do
		for _, t in ipairs(ch:GetChildren()) do
			if t:IsA("Tool") and t:GetAttribute("ItemId") == "Shield" then
				local s = seen[t]
				local seq, st = t:GetAttribute("MeterBlockSeq") or 0, t:GetAttribute("MeterState")
				if not s then s = { seq = seq, st = st } seen[t] = s end
				local h = handleOf(t)
				if seq ~= s.seq then
					s.seq = seq
					if h then burst(h.Position, WHITE, 12, 12) pop(h, "BLOCK!", WHITE) sound("ShieldBlock", h, 1) end
				end
				if st ~= s.st then
					local was = s.st
					s.st = st
					local glow = h and h:FindFirstChild("SOPRimGlow")
					if st == "active" then
						if h and not glow then glow = Instance.new("PointLight") glow.Name = "SOPRimGlow" glow.Color = Color3.fromRGB(140, 210, 255) glow.Range = 8 glow.Brightness = 2 glow.Parent = h end
						sound("ShieldUp", h, 0.8)
					elseif glow then glow:Destroy() end
					if st == "broken" and h then burst(h.Position, Color3.fromRGB(200, 205, 215), 8, 16) pop(h, "BROKEN", Color3.fromRGB(242, 66, 60)) sound("Pow", h, 0.8) end
					if st == "ready" and (was == "recharging" or was == "broken") and h then poof(h.Position, Color3.fromRGB(190, 230, 255), 2.4) end
				end
			end
		end
	end
end

-- ===================== my equipped item: pips, target outline, place ghost, fan cone =====================
local outline = nil
local ghost = nil
local cone = nil
local function myTool()
	local ch = player.Character
	return ch and ch:FindFirstChildOfClass("Tool"), ch
end
local function clearOutline() if outline then outline:Destroy() outline = nil end C.outlined = nil end
local function clearGhost() if ghost then ghost:Destroy() ghost = nil end end
local outlineFor, ghostFor = nil, nil -- v278: which item the outline / ghost was made for (a direct switch rebuilds them)
-- the same cone the server's pickTarget uses: nearest fighter within range whose direction is inside coneDeg of the aim
function C.pickTarget(origin, dir, range, coneDeg)
	local best, bestD = nil, math.huge
	local cosMax = math.cos(math.rad(coneDeg))
	for _, ch in ipairs(fighters()) do
		if ch ~= player.Character then
			local r = ch:FindFirstChild("HumanoidRootPart")
			local hum = ch:FindFirstChildOfClass("Humanoid")
			if r and hum and hum.Health > 0 then
				local to = r.Position - origin
				local dist = to.Magnitude
				if dist <= range and dist > 0.1 and to.Unit:Dot(dir) >= cosMax and dist < bestD then best, bestD = ch, dist end
			end
		end
	end
	return best
end
local lastPipKey = nil
function C.update()
	local tool, ch = myTool()
	local id = tool and tool:GetAttribute("ItemId")
	local d = id and Defs.Items[id]
	-- ammo bar (v286): (left, max) from the tool's Uses / MaxUses, ItemDefs uses as the fallback; a refill past max grows it
	local key = nil
	if d and (d.uses or 0) > 0 then
		local u, mx = tool:GetAttribute("Uses"), tool:GetAttribute("MaxUses")
		if type(mx) ~= "number" or mx <= 0 then mx = d.uses end
		if type(u) ~= "number" then u = d.uses end
		mx = math.max(math.floor(mx), math.floor(u), ammoPeak[tool] or 0) -- (a grown bar stays grown for this tool: no jump back)
		ammoPeak[tool] = mx
		key = id .. ":" .. tostring(u) .. ":" .. tostring(mx)
		if key ~= lastPipKey then lastPipKey = key C.setPips(u, mx, id) end
	elseif cooldownOnly(d) then
		-- v286 melee rule: no ammo, just a cooldown -> the infinity mark + the refilling cooldown bar
		if lastPipKey ~= "cd:" .. id then lastPipKey = "cd:" .. id C.setCooldownBar(id) end
	elseif lastPipKey ~= nil then
		lastPipKey = nil
		C.setPips(0, 0)
	end
	pcall(ammoFrame)
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	local head = ch and ch:FindFirstChild("Head") or root
	local cam = Workspace.CurrentCamera
	-- target outline (Swap Blaster / Freeze Ray)
	-- Nov 2 2026 (the owner: "doesn't lock in on players"): no "who it would pick" outline any more (it read as a lock-on);
	-- the shared crosshair is the aim and the server only takes who the aim ray really hits
	if false and d and d.kind == "target" and head and not tool:GetAttribute("UsedUp") then
		local dir = (cam and cam.CFrame.LookVector) or root.CFrame.LookVector
		local tgt = C.pickTarget(head.Position, dir, d.range or 45, d.coneDeg or 10)
		if tgt ~= C.outlined or (tgt and outlineFor ~= id) then
			clearOutline()
			if tgt then
				outline = Instance.new("Highlight")
				outline.Name = "SOPTargetOutline"
				outline.FillTransparency = 0.85
				outline.OutlineColor = (d.effect == "freeze") and Color3.fromRGB(150, 225, 255) or Color3.fromRGB(175, 120, 255)
				outline.FillColor = outline.OutlineColor
				outline.Adornee = tgt
				outline.Parent = gui
				C.outlined = tgt
				outlineFor = id
			end
		end
	else
		clearOutline()
	end
	-- place ghost (Launch Pad / Banana Peel)
	if d and d.kind == "place" and root and not tool:GetAttribute("UsedUp") then
		local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
		local from = root.Position + look * ((d.place and d.place.ahead) or 3)
		local hit = Workspace:Raycast(from, Vector3.new(0, -12, 0))
		if hit then
			if ghost and ghostFor ~= id then clearGhost() end
			if not ghost then
				ghost = Instance.new("Part")
				ghost.Name = "SOPPlaceGhost" ghost.Anchored = true ghost.CanCollide = false ghost.CanQuery = false ghost.CanTouch = false
				ghost.Material = Enum.Material.ForceField ghost.Color = d.color or WHITE ghost.Transparency = 0.4
				ghost.Shape = Enum.PartType.Cylinder
				local w = (d.place and d.place.kind == "pad") and 4 or 1.8
				ghost.Size = Vector3.new(0.2, w, w)
				ghost.Parent = Workspace
				ghostFor = id
			end
			ghost.CFrame = CFrame.new(hit.Position + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		else
			clearGhost()
		end
	else
		clearGhost()
	end
	-- fan cone outline on the floor while I'm blowing
	if C.coneOn and d and d.coneDot and root then
		if not cone then
			cone = Instance.new("Model") cone.Name = "SOPFanCone"
			for i = 1, 2 do
				local b = Instance.new("Part") b.Name = "Edge" .. i b.Anchored = true b.CanCollide = false b.CanQuery = false b.CanTouch = false
				b.Material = Enum.Material.Neon b.Color = Color3.fromRGB(143, 211, 255) b.Transparency = 0.5 b.Size = Vector3.new(0.15, 0.08, d.range)
				b.Parent = cone
			end
			cone.Parent = Workspace
		end
		local half = math.acos(math.clamp(d.coneDot, -1, 1))
		local base = CFrame.new(root.Position - Vector3.new(0, 2.9, 0)) * CFrame.Angles(0, math.atan2(-root.CFrame.LookVector.X, -root.CFrame.LookVector.Z), 0)
		for i, b in ipairs({ cone:FindFirstChild("Edge1"), cone:FindFirstChild("Edge2") }) do
			if b then b.CFrame = base * CFrame.Angles(0, (i == 1 and 1 or -1) * half, 0) * CFrame.new(0, 0, -d.range / 2) end
		end
	elseif cone then
		cone:Destroy() cone = nil
	end
	-- buff chip
	if buff.Visible then
		local left = buffUntil - os.clock()
		if left <= 0 then buff.Visible = false
		else
			bText.Text = string.format("TURBO %ds", math.ceil(left))
			bBar.Size = UDim2.new((1 - 52 / 132) * left / buffDur, 0, 0, 5)
		end
	end
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	C.update()
	acc += dt or 0
	if acc >= 0.1 then acc = 0 C.scanMeters() end
end)

_G.SOPItemsV2Client = C
