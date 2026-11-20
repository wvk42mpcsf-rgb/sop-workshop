# v1275 source pack 46

Dated Nov 19, 2026 reference, exported Nov 20. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0480-part-1

Path: `StarterPlayer/StarterPlayerScripts/PassTrackView.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `535b08f7113168173a3f25d46eedabd94ac4658cbebd4ab544a2389b3430c6a3`.

````lua
-- v799 (Nov 8): popup glow as rings outside the edge (no tint), shadow off, status right under the description.
-- v793 (Nov 8): popup glow in the rarity colour, description no longer repeats the name.
-- v792 (Nov 8): inspect popup bigger with readable text, < > on its own edges, stronger scrim; potion cards framed like blessings; taller map hit areas.
-- PassTrackView (Tab, Nov 7 2026, SOP Test v779; v783 "1,000,000x better" pass): the Battle Pass panel, WHITE redesign.
-- v787 "10,000x better" (Nov 7 night): REWARD INSPECT popup (tap a card; CLAIM pill still claims directly), rarity-scaled claim FX
--   (pooled: pop / ring / sparkles / edge glow + rays + big confetti / celestial flash + beam), CLAIM ALL chained cascade + summary
--   toast (one server call, cards animate afterwards), living GUI (premium twinkles, pulsing claimable rings, Seraph bob, GET PREMIUM
--   shimmer, turning tier ring), SEASON ENDS IN pill (display-only Dec 13 2026 until BattlePassData.SeasonEndsUtc is set),
--   PREVIEW PREMIUM (veils off ~4 s), mini progress map (25 dots, tap to jump). Same remote calls and arguments.
-- v783: hero banner (sky gradient, drifting code-built clouds, the real Seraph rig turning in a ViewportFrame from RS.BPPreview,
--   SEASON REWARD + UNLOCK SERAPH), 8 cards across, rarity glow + rarity word + shine on Legendary+, frosted premium with gold locks,
--   YOU ARE HERE flag, next reward in X XP, animated XP fill, open scale/fade, card cascade, claim confetti + fly-up, button lift/squish,
--   PC mouse drag + wheel on the track. Remote calls unchanged.
-- Owner, Nov 7 6:41 PM, on the v778 navy panel: "It looks dumb disorganized and overall ugly with no good variety of colors as well
-- as no color scheme and no visual harmony AND I want a white background".
-- LOOK: a white panel (soft #F3F6FB track area, thin light-grey stroke, soft shadow) with ONE colour scheme:
--   text deep navy #1E2A4A / slate #5A6785; FREE track sky blue #4DA3FF (tint #E6F2FF); PREMIUM track gold #F5B73B (tint #FFF4DC,
--   gold-to-orange tag with a shimmer); reward cards are white with a coloured top stripe, a tinted icon disc, a big amount and a
--   small label, coloured by what they are: Cash teal #20C997, Rolls blue #3D8BFF, potions purple/pink or their rarity colour,
--   blessings their rarity colour (Common #9AA8BF, Rare #3D8BFF, Epic #A259FF, Legendary #FFB300, Mythical #FF4D6D, Celestial #36D6E7).
--   States: claimable = glowing outline + CLAIM pill; claimed = faded + teal check; locked = grey veil + small lock.
-- LAYOUT: header (title, season, tier badge, thick XP bar, X) / track (tier circles on a progress line, FREE row above, PREMIUM
--   row below, slim tags, 6 whole cards per view, soft edge fades, snaps to whole cards) / footer (CLAIM ALL, GET PREMIUM, the
--   Shop's cash box) + the season-reward showcase on the right. Toasts sit ABOVE the panel.
-- ART: the Shop's own ids (ShopConfig.Art cash1..4, bal_cash, the Shop roll balance icon bal_roll for rolls), the game's approved
--   potion icons, the blessing portraits the old view used, the SopUI lock / check icons. No uploads.
-- LOGIC: identical calls to the old StarterGui.BattlePassUI.BattlePassView (byte-identical, only Disabled):
--   BattlePassClaim:FireServer(track, tier), BattlePassClaimAll:FireServer(), BattlePassClaimed list -> celebration,
--   BattlePassPurchase:FireServer() (only when PremiumGamePassId > 0 and not premium), SelectKit:FireServer(kit) in the lobby.
--   It draws into PlayerGui.BattlePassUI, so every opener works unchanged; SopUI's panel hides the HUD via PanelHud while open.
-- ROLLBACK: set StarterGui.BattlePassUI.BattlePassView.Disabled = false and delete this script.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local MPS = game:GetService("MarketplaceService")
local UIS = game:GetService("UserInputService")

local K = require(RS:WaitForChild("SopUI"))
local HouseStyle = require(RS:WaitForChild("ShopStyle"))
-- v(Nov 9, blur fix, same as the Blessings panel): Roblox picks mesh / texture detail by distance from YOUR camera, and the
-- Seraph preview + the inspect preview sat at the world origin, far below the lobby. While they spin, the stage and its camera
-- move to where your camera is; the picture is the same.
local function nearO()
	local c = workspace.CurrentCamera
	-- v(Nov 10 avatar pass): 10 studs IN FRONT of your camera (inside its view), not at its position: texture/mesh detail is picked by
	-- distance AND camera view. The picture in the panel is the same (the preview camera moves with the stage).
	return c and CFrame.new(c.CFrame.Position + c.CFrame.LookVector * 10) or CFrame.new()
end
local BP = require(RS:WaitForChild("BattlePassData"))
local DP = require(RS:WaitForChild("DeviceProfile"))
local okShop, Shop = pcall(function() return require(RS:WaitForChild("ShopService", 10)) end)
if not okShop then Shop = nil end
local okCfg, ShopConfig = pcall(function() return require(RS:WaitForChild("ShopConfig", 10)) end)
local SART = (okCfg and ShopConfig and ShopConfig.Art) or {}
local pl = Players.LocalPlayer
local pg = pl:WaitForChild("PlayerGui")

local hex, WHITE = K.hex, K.WHITE
local frame, corner, img, hit, new, tween = K.frame, K.corner, K.img, K.hit, K.new, K.tween
local ART = K.Art
local TIERS = BP.TIERS
local FONT = K.FONT

-- ===== the colour scheme =====
local C = {
	navy = hex("1E2A4A"), slate = hex("5A6785"), faint = hex("9AA6BF"), line = hex("DCE2EC"), area = hex("F3F6FB"), white = WHITE,
	sky = hex("4DA3FF"), skyL = hex("8CC4FF"), skyD = hex("2F86E6"), skyT = hex("E6F2FF"),
	gold = hex("F5B73B"), goldL = hex("FFD67A"), orange = hex("F08A24"), goldD = hex("C98A12"), goldT = hex("FFF4DC"),
	teal = hex("20C997"), tealD = hex("13A57B"), badge = hex("FF4D6D"),
}
local RAR = { COMMON = hex("9AA8BF"), RARE = hex("3D8BFF"), EPIC = hex("A259FF"), LEGENDARY = hex("FFB300"), MYTHICAL = hex("FF4D6D"),
	CELESTIAL = hex("36D6E7"), SECRET = hex("7A72B8") }
local CASH, ROLL, PINK = hex("20C997"), hex("3D8BFF"), hex("F062B4")

local function fmt(n) if Shop and Shop.format then return Shop.format(n) end return K.format(n) end
local function lerp(a, b, t) return a:Lerp(b, t) end
local function grad(o, a, b, rot) return new("UIGradient", { Rotation = rot or 90, Color = ColorSequence.new(a, b) }, o) end
local function grad3(o, a, b, c, rot) return new("UIGradient", { Rotation = rot or 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, a),
	ColorSequenceKeypoint.new(0.5, b), ColorSequenceKeypoint.new(1, c) }) }, o) end
local function stroke(p, t, col, tr)
	local s = new("UIStroke", { Thickness = t, Color = col or C.line, LineJoinMode = Enum.LineJoinMode.Round, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, p)
	if tr then s.Transparency = tr end
	return s
end
local function text(parent, p)
	local l = new("TextLabel", { Name = p.name or "Text", BackgroundTransparency = 1, Font = FONT, Text = p.text or "", TextSize = p.size or 22,
		TextColor3 = p.color or C.navy, Size = UDim2.fromOffset(p.w, p.h), Position = UDim2.fromOffset(p.x or 0, p.y or 0), AnchorPoint = p.anchor or Vector2.zero,
		TextXAlignment = p.alignX or Enum.TextXAlignment.Center, TextYAlignment = p.alignY or Enum.TextYAlignment.Center,
		TextWrapped = p.wrap or false, ZIndex = p.z or 10, Rotation = p.rot or 0 }, parent)
	if p.outline then stroke(l, p.outlineW or 2, p.outline).ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual end
	return l
end
local function fitText(l, maxSize, minSize, maxW)
	local s = maxSize
	while s > minSize and K.textW(l.Text, s) > maxW do s -= 1 end
	l.TextSize = s
end

-- ===== reward looks =====
local POTION_ICON = { -- owner-approved potion icons (Nov 4 2026), same ids as ItemsView / PotionManager / the Daily Spin
	CashPotion = "rbxassetid://80807937457663", XPPotion = "rbxassetid://97666597491841", LuckPotion = "rbxassetid://122243150407940",
	LegendaryLuckPotion = "rbxassetid://121257714311068", MythicLuckPotion = "rbxassetid://137969808774172",
	CelestialLuckPotion = "rbxassetid://112330622088522", CelestialPotion = "rbxassetid://112330622088522",
}
local POTION_NAME = { CashPotion = "Cash", XPPotion = "XP", LuckPotion = "Luck", LegendaryLuckPotion = "Legendary",
	MythicLuckPotion = "Mythic", CelestialLuckPotion = "Celestial", CelestialPotion = "Celestial" }
local POTION_COL = { CashPotion = PINK, XPPotion = RAR.EPIC, LuckPotion = RAR.EPIC, LegendaryLuckPotion = RAR.LEGENDARY,
	MythicLuckPotion = RAR.MYTHICAL, CelestialLuckPotion = RAR.CELESTIAL, CelestialPotion = RAR.CELESTIAL }
local POTION_DESC = {
	CashPotion = "Drink it for +500 Cash.", XPPotion = "Drink it for +300 Battle Pass XP.", LuckPotion = "Your next roll is EPIC.",
	LegendaryLuckPotion = "Your next roll is LEGENDARY.", MythicLuckPotion = "Your next roll is MYTHICAL.",
	CelestialLuckPotion = "Your next roll is CELESTIAL.", CelestialPotion = "Your next roll is CELESTIAL.",
}
local PORTRAIT = {
 Tank = "rbxassetid://138243221736016", Swimmer = "rbxassetid://97772569775814", ["Web Shooter"] = "rbxassetid://71891550094851",
	Phantom = "rbxassetid://91381023193869", Judas = "rbxassetid://135712896651908",
	Necromancer = "rbxassetid://93440338143132", Seraph = "rbxassetid://73056765683371",
}
local KITDESC = {
 Tank = "Belly flop across the gap and knock players back.", Swimmer = "Survive in water and dash out to a pillar.", ["Web Shooter"] = "Swing across gaps on webs.",
	Phantom = "Vanish for 6 s with 1.5x speed, jump and push.", Judas = "Blink straight behind the player you aim at.", -- Nov 10 (task 97204762): was "Phase through danger. Go invisible for a moment."
	Necromancer = "Raise skeletons that fight beside you.", Seraph = "Angelic wings: soar up, fly free, float down.",
}
local function title(s) s = string.lower(tostring(s or "")) return (s:gsub("^%l", string.upper)) end
local function cashArt(n) return (n <= 500 and SART.cash1) or (n <= 1250 and SART.cash2) or (n <= 2000 and SART.cash3) or SART.cash4 or SART.cash1 or "" end
-- rolls: the Shop's roll art (ShopConfig.Art.roll1..4 = dice), picked by amount like the Shop does
local function rollArt(n) n = n or 1 return (n <= 2 and SART.roll1) or (n <= 5 and SART.roll2) or (n <= 10 and SART.roll3) or SART.roll4 or SART.roll1 or "" end
-- icon, big line, small line, accent colour
local function look(r)
	if r.type == "cash" then return cashArt(r.amt or 0), "+" .. fmt(r.amt or 0), "Cash", CASH end
	if r.type == "rolls" then local n = r.amt or 0 return rollArt(n), "+" .. fmt(n), n == 1 and "Roll" or "Rolls", ROLL end
	if r.type == "potion" then
		local n = r.amount or 1
		return POTION_ICON[r.id] or "", POTION_NAME[r.id] or "Potion", n > 1 and ("Potion x" .. n) or "Potion", POTION_COL[r.id] or RAR.EPIC
	end
	if r.type == "kit" then
		local rar = r.rarity or "EPIC"
		return PORTRAIT[r.kit] or "", string.upper(r.kit or r.name or ""), title(rar) .. " Blessing", RAR[rar] or C.gold
	end
	return "", r.name or "Reward", "", C.gold
end
local function desc(r)
	if r.type == "cash" then return "+" .. fmt(r.amt) .. " Cash to spend in the Shop." end
	if r.type == "rolls" then return "+" .. fmt(r.amt) .. (r.amt == 1 and " Roll" or " Rolls") .. " for the blessing machine." end
	if r.type == "potion" then return (POTION_NAME[r.id] or "") .. " Potion" .. ((r.amount or 1) > 1 and (" x" .. r.amount) or "") .. ": " .. (POTION_DESC[r.id] or "") end
	if r.type == "kit" then
		local d = BP.DupeCash and BP.DupeCash[r.rarity or "EPIC"]
		return string.upper(r.kit or "") .. ": " .. (KITDESC[r.kit] or "A new blessing.") .. (d and (" Own it? You get " .. fmt(d) .. " Cash instead.") or "")
	end
	return r.name or ""
end

-- ===== state helpers (the same reads as the old view) =====
local function premium() return pl:GetAttribute("BattlePassPremium") == true end
local function xpNow() return tonumber(pl:GetAttribute("BattlePassXP")) or 0 end
local function tierNow() return BP:levelFromXP(xpNow()) end
local function claimed(track, t) return pl:GetAttribute(BP:flag(track, t)) == true end
local function claimState(track, t)
	if not BP:getReward(track, t) then return "empty" end
	if claimed(track, t) then return "claimed" end
	if track == "Premium" and not premium() then return (tierNow() >= t) and "premium_ready" or "premium" end
	if tierNow() >= t then return "claimable" end
	return "locked"
end
local GPID = tonumber(BP.PremiumGamePassId) or 0


-- ===== display rarity (presentation only: the colour and word on the card; rewards, odds and data are unchanged) =====
local RNAME = { COMMON = "Common", RARE = "Rare", EPIC = "Epic", LEGENDARY = "Legendary", MYTHICAL = "Mythical", CELESTIAL = "Celestial" }
local POTION_RAR = { CashPotion = "RARE", XPPotion = "RARE", LuckPotion = "EPIC", LegendaryLuckPotion = "LEGENDARY", MythicLuckPotion = "MYTHICAL",
	CelestialLuckPotion = "CELESTIAL", CelestialPotion = "CELESTIAL" }
local function rarityOf(r)
	if r.type == "kit" then return r.rarity or "EPIC" end
	if r.type == "potion" then return POTION_RAR[r.id] or "EPIC" end
	if r.type == "cash" then local n = r.amt or 0
		return (n <= 250 and "COMMON") or (n <= 750 and "RARE") or (n <= 1250 and "EPIC") or (n <= 2000 and "LEGENDARY") or "MYTHICAL" end
	if r.type == "rolls" then local n = r.amt or 0
		return (n <= 2 and "COMMON") or (n <= 4 and "RARE") or (n <= 6 and "EPIC") or (n <= 10 and "LEGENDARY") or "MYTHICAL" end
	return "COMMON"
end
local POTION_SHORT = { CashPotion = "Cash", XPPotion = "XP", LuckPotion = "Luck", LegendaryLuckPotion = "Luck", MythicLuckPotion = "Luck",
	CelestialLuckPotion = "Luck", CelestialPotion = "Luck" }
local TYPEWORD = { cash = "CASH", rolls = "ROLLS", potion = "POTION", kit = "BLESSING" }
local SHINY = { LEGENDARY = true, MYTHICAL = true, CELESTIAL = true }
local RLEVEL = { COMMON = 1, RARE = 2, EPIC = 3, LEGENDARY = 4, MYTHICAL = 5, CELESTIAL = 6, SECRET = 6 }
local SPARK = SART.fx_sparkle or SART.sparkle or ""
local RAYS = SART.rays_card or ""

local function build(gui)
	if not gui:IsA("ScreenGui") then return end
	gui.Enabled = false
	gui.ResetOnSpawn = false
	for _, c in ipairs(gui:GetChildren()) do
		if not c:IsA("LuaSourceContainer") then c:Destroy() end
	end
	local RunService = game:GetService("RunService")
	local touchOnly = UIS.TouchEnabled and not UIS.MouseEnabled
	-- design px; one UIScale fits the whole panel to the screen
	local L = {
		W = 1200, H = 780, heroH = 194, areaY = 210, cw = 154, ch = 160, gap = 20, pad = 14, cols = 6,
		tagW = 42, tagX = 10, scX = 58, freeY = 72, premY = 252, bandH = 168, badge = 40, lineY = 52,
	}
	L.pitch = L.cw + L.gap
	L.scW = L.pad * 2 + L.cols * L.cw + (L.cols - 1) * L.gap -- exactly 6 whole cards
	L.areaW = L.scX + L.scW + 46 -- right gutter for the > arrow
	L.areaH = 424
	local IW, IH = L.W - 10, L.H - 10
	-- v(Nov 9 phone pass 2): on a phone the panel is shorter (fills the screen height at the width-bound scale) and its
	-- content scrolls up/down (see PHONE LAYOUT below). Nothing sits above the panel on a phone (toasts go inside), so the
	-- top overhang is small there. PC / tablet / TV: unchanged.
	local ctx = K.panel(gui, { W = L.W, H = L.H, phoneH = L.H, title = "", OV = (DP.IsPhone == true) and { L = 14, R = 14, T = 8, B = 10 } or { L = 14, R = 14, T = 74, B = 10 }, displayOrder = 193, name = "PassMain" })
	local panel, pop = ctx.panel, ctx.pop
	local Z = 6
	local function k() return (ctx.fitScale and ctx.fitScale.Scale) or 1 end

	-- ===== white panel: thin light stroke, soft shadow =====
	panel.BackgroundColor3 = C.white
	for _, c in ipairs(panel:GetChildren()) do if c:IsA("UIStroke") then c.Thickness = 4 c.Color = HouseStyle.INK end end
	local closeX
	do
		local d = pop:FindFirstChild("PanelDrop")
		if d then d.BackgroundColor3 = C.navy d.BackgroundTransparency = 0.86 d.Position = UDim2.fromOffset(0, 10) end
		local soft = frame(pop, { Name = "SoftShadow", Position = UDim2.fromOffset(-6, 2), Size = UDim2.new(1, 12, 1, 18), BackgroundColor3 = C.navy, BackgroundTransparency = 0.93, ZIndex = 2 })
		corner(soft, 40)
		if ctx.title then ctx.title.Visible = false local td = ctx.title.Parent:FindFirstChild("TitleDrop") if td then td.Visible = false end end
		-- the X: inside the top-right corner of the banner, one ring
		closeX = pop:FindFirstChild("CloseX")
		if closeX then closeX.Size = UDim2.fromOffset(62, 62) closeX.Position = UDim2.fromOffset(5 + IW - 50, 5 + 46) end
		-- toasts ABOVE the panel, never over the rows
		local tst = pop:FindFirstChild("Toast")
		if tst then tst.AnchorPoint = Vector2.new(0.5, 1) tst.Position = UDim2.new(0.5, 0, 0, -8) end
	end
	-- open: a white veil that fades off as the panel scales in (0.25 s, Back)
	local fader = frame(pop, { Name = "OpenFade", Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), BackgroundColor3 = WHITE, BackgroundTransparency = 1, Visible = false, ZIndex = 40 })
	corner(fader, 29)

	-- ===== builders =====
	local function shine(parent, z, per, delay, rot, r, alpha)
		local f = frame(parent, { Name = "Shine", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z })
		corner(f, r or 999)
		local g = new("UIGradient", { Rotation = rot or 25, Offset = Vector2.new(-1.2, 0), Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 1), NumberSequenceKeypoint.new(0.5, alpha or 0.55),
			NumberSequenceKeypoint.new(0.6, 1), NumberSequenceKeypoint.new(1, 1) }) }, f)
		if not K.reduced() then
			tween(g, per or 1.4, { Offset = Vector2.new(1.2, 0) }, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1, false, delay or 1.6)
		end
		return f, g
	end
	-- pill button: colour gradient, white text with a darker outline; hover = lift, press = squish
	local function button(parent, name, x, y, w, h, label, size, z, kind)
		local wrap = frame(parent, { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + w / 2, y + h / 2), Size = UDim2.fromOffset(w, h), ZIndex = z })
		local sc = new("UIScale", { Scale = 1 }, wrap)
		local d = frame(wrap, { Name = "Drop", Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.skyD, ZIndex = z })
		corner(d, math.floor(h / 2))
		local face = frame(wrap, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z + 1 })
		corner(face, math.floor(h / 2))
		local g = grad3(face, C.skyL, C.sky, C.skyD)
		local gl = frame(face, { Name = "Gloss", Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0.4, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.7, ZIndex = z + 2 })
		corner(gl, math.floor(h / 4))
		local t = text(face, { name = "Text", text = label, x = 0, y = -1, w = w, h = h, size = size, color = WHITE, z = z + 4, outline = C.skyD, outlineW = 2.5 })
		local tStroke = t:FindFirstChildOfClass("UIStroke")
		local b = hit(wrap, "Hit", z + 8)
		local api = { wrap = wrap, face = face, grad = g, text = t, btn = b, scale = sc, drop = d }
		function api.set(s) t.Text = s fitText(t, size, 16, w - 28) end
		function api.setLook(kk)
			if kk == "gold" then g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C.goldL), ColorSequenceKeypoint.new(0.5, C.gold), ColorSequenceKeypoint.new(1, C.orange) })
				d.BackgroundColor3 = C.goldD tStroke.Color = hex("B4700E")
			elseif kk == "teal" then g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, hex("5FE0B9")), ColorSequenceKeypoint.new(0.5, C.teal), ColorSequenceKeypoint.new(1, C.tealD) })
				d.BackgroundColor3 = hex("0E8A66") tStroke.Color = hex("0E8A66")
			elseif kk == "epic" then g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, hex("C79BFF")), ColorSequenceKeypoint.new(0.5, RAR.EPIC), ColorSequenceKeypoint.new(1, hex("7B3FD6")) })
				d.BackgroundColor3 = hex("5E2CB0") tStroke.Color = hex("5E2CB0")
			elseif kk == "grey" then g.Color = ColorSequence.new(hex("D5DCE8"), hex("B7C1D3"))
				d.BackgroundColor3 = hex("9AA6BF") tStroke.Color = hex("8D99B3")
			else g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C.skyL), ColorSequenceKeypoint.new(0.5, C.sky), ColorSequenceKeypoint.new(1, C.skyD) })
				d.BackgroundColor3 = hex("2569BF") tStroke.Color = hex("2569BF") end
		end
		api.setLook(kind or "sky")
		local hov = false
		local function lift(on) hov = on tween(face, 0.12, { Position = UDim2.fromOffset(0, on and -3 or 0) }, Enum.EasingStyle.Quad) end
		if not touchOnly then
			b.MouseEnter:Connect(function() lift(true) tween(sc, 0.12, { Scale = 1.04 }, Enum.EasingStyle.Back) end)
		end
		b.MouseLeave:Connect(function() lift(false) tween(sc, 0.1, { Scale = 1 }) tween(wrap, 0.12, { Size = UDim2.fromOffset(w, h) }) end)
		b.MouseButton1Down:Connect(function()
			tween(face, 0.05, { Position = UDim2.fromOffset(0, 3) })
			tween(wrap, 0.06, { Size = UDim2.fromOffset(w * 1.05, h * 0.86) }, Enum.EasingStyle.Quad)
		end)
		b.MouseButton1Up:Connect(function()
			tween(face, 0.12, { Position = UDim2.fromOffset(0, (hov and not touchOnly) and -3 or 0) }, Enum.EasingStyle.Back)
			tween(wrap, 0.22, { Size = UDim2.fromOffset(w, h) }, Enum.EasingStyle.Back)
		end)
		return api
	end

	-- ===== HERO BANNER =====
	local HW, HH = IW - 16, L.heroH
	local hero = frame(panel, { Name = "Hero", Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(HW, HH), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = Z })
	corner(hero, 24) grad3(hero, WHITE, hex("F0E8FF"), hex("E6F2FF"), 90) stroke(hero, 2.5, HouseStyle.INK)
	-- soft sun glow behind the season reward
	local sunG = frame(hero, { Name = "SunGlow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(786, 96), Size = UDim2.fromOffset(300, 300), BackgroundColor3 = hex("FFF1C9"), BackgroundTransparency = 0.35, ZIndex = Z + 1 })
	corner(sunG, 999)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.5, 0.75), NumberSequenceKeypoint.new(1, 1) }) }, sunG)
	-- clouds built from rounded frames, low alpha, slow drift (looping tweens, nothing created per frame)
	local function cloud(x, y, s, alpha, drift, per)
		local c = frame(hero, { Name = "Cloud", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(120 * s, 52 * s), ZIndex = Z + 1 })
		local parts = { { 0, 22, 120, 30, 15 }, { 14, 6, 46, 46, 23 }, { 44, 0, 54, 52, 26 }, { 80, 12, 36, 36, 18 } }
		for _, p in ipairs(parts) do
			local f = frame(c, { Name = "Puff", Position = UDim2.fromOffset(p[1] * s, p[2] * s), Size = UDim2.fromOffset(p[3] * s, p[4] * s), BackgroundColor3 = WHITE, BackgroundTransparency = alpha, ZIndex = Z + 1 })
			corner(f, p[5] * s)
			local ps = stroke(f, 1.5, hex("D3E6FB"), 0.35) ps.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		end
		local sh0 = frame(c, { Name = "Base", Position = UDim2.fromOffset(6 * s, 46 * s), Size = UDim2.fromOffset(110 * s, 9 * s), BackgroundColor3 = hex("B9D7F7"), BackgroundTransparency = 0.45 + alpha * 0.5, ZIndex = Z + 1 })
		corner(sh0, 4 * s)
		if not K.reduced() then tween(c, per, { Position = UDim2.fromOffset(x + drift, y) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true) end
		return c
	end
	cloud(470, 8, 0.8, 0.1, 46, 17)
	cloud(560, 70, 0.7, 0.05, -38, 21)
	cloud(600, 128, 1.1, 0, 30, 19)
	cloud(400, 140, 0.62, 0.1, 34, 15)
	cloud(1000, 132, 0.85, 0.05, -28, 23)
	cloud(-24, 146, 0.8, 0.1, 40, 25)
	cloud(250, 150, 0.5, 0.15, -26, 18)
	-- tier badge
	local tierDisc = frame(hero, { Name = "TierBadge", Position = UDim2.fromOffset(20, 16), Size = UDim2.fromOffset(92, 92), BackgroundColor3 = WHITE, ZIndex = Z + 4 })
	corner(tierDisc, 999) grad3(tierDisc, C.skyL, C.sky, C.skyD, 135) stroke(tierDisc, 5, WHITE)
	local tdShadow = frame(hero, { Name = "TierBadgeShadow", Position = UDim2.fromOffset(20, 22), Size = UDim2.fromOffset(92, 92), BackgroundColor3 = C.skyD, BackgroundTransparency = 0.72, ZIndex = Z + 3 })
	corner(tdShadow, 999)
	shine(tierDisc, Z + 5, 1.1, 3, 30)
	-- v787: an animated ring around the tier badge (a turning gold/white/sky gradient on a stroke)
	local tierRing = frame(hero, { Name = "TierRing", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(66, 62), Size = UDim2.fromOffset(106, 106), ZIndex = Z + 3 })
	corner(tierRing, 999)
	do
		local rs = stroke(tierRing, 5, WHITE)
		local rg = new("UIGradient", { Rotation = 0, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C.goldL), ColorSequenceKeypoint.new(0.25, C.gold),
			ColorSequenceKeypoint.new(0.5, WHITE), ColorSequenceKeypoint.new(0.75, C.sky), ColorSequenceKeypoint.new(1, C.goldL) }) }, rs)
		if not K.reduced() then tween(rg, 4, { Rotation = 360 }, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1) end
	end
	text(tierDisc, { name = "Top", text = "TIER", x = 0, y = 12, w = 92, h = 22, size = 20, color = WHITE, z = Z + 6 })
	local tierNum = text(tierDisc, { name = "Num", text = "1", x = 0, y = 30, w = 92, h = 48, size = 46, color = WHITE, z = Z + 6, outline = hex("2569BF"), outlineW = 2 })
	text(hero, { name = "TitleDrop", text = "BATTLE PASS", x = 126, y = 18, w = 360, h = 52, size = 50, color = hex("B9D7F7"), alignX = Enum.TextXAlignment.Left, z = Z + 3 })
	text(hero, { name = "Title", text = "BATTLE PASS", x = 126, y = 14, w = 360, h = 52, size = 50, color = C.navy, alignX = Enum.TextXAlignment.Left, z = Z + 4 })
	local seasonL = text(hero, { name = "Season", text = "Season " .. tostring(BP.SeasonNumber or 1) .. ": " .. tostring(BP.SeasonName or ""), x = 128, y = 64, w = 340, h = 30,
		size = 25, color = C.slate, alignX = Enum.TextXAlignment.Left, z = Z + 4 })
	fitText(seasonL, 25, 19, 340)
	-- v787: SEASON ENDS IN Xd Xh. BattlePassData.SeasonEndsUtc is nil in the data, so this uses a DISPLAY-ONLY end
	-- (Dec 13 2026, end of day ET); setting SeasonEndsUtc in the data takes over automatically.
	local SEASON_END = tonumber(BP.SeasonEndsUtc) or 1797224399
	local endPill, endT
	do
		local sx = 128 + math.min(K.textW(seasonL.Text, seasonL.TextSize), 340) + 14
		endPill = frame(hero, { Name = "SeasonEnds", Position = UDim2.fromOffset(sx, 65), Size = UDim2.fromOffset(250, 30), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = Z + 4 })
		corner(endPill, 999) stroke(endPill, 2, hex("BFDDFE"))
		local dot = frame(endPill, { Name = "Dot", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(10, 10), BackgroundColor3 = C.badge, ZIndex = Z + 5 })
		corner(dot, 999)
		if not K.reduced() then tween(dot, 0.7, { BackgroundTransparency = 0.6 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true) end
		endT = text(endPill, { name = "T", text = "", x = 27, y = -1, w = 230, h = 30, size = 19, color = C.navy, alignX = Enum.TextXAlignment.Left, z = Z + 6 })
	end
	local function setEnds()
		local left = SEASON_END - os.time()
		local s
		if left <= 0 then s = "SEASON ENDING SOON"
		elseif left >= 86400 then s = string.format("SEASON ENDS IN %dd %dh", math.floor(left / 86400), math.floor((left % 86400) / 3600))
		else s = string.format("SEASON ENDS IN %dh %dm", math.floor(left / 3600), math.floor((left % 3600) / 60)) end
		endT.Text = s
		endPill.Size = UDim2.fromOffset(K.textW(s, 19) + 42, 30)
	end
	setEnds()
	-- XP bar (animated gradient fill) + "next reward" beside it
	local barX, barW, barY, barH = 20, 450, 122, 40
	local barBg = frame(hero, { Name = "XPBar", Position = UDim2.fromOffset(barX, barY), Size = UDim2.fromOffset(barW, barH), BackgroundColor3 = WHITE, ZIndex = Z + 4 })
	corner(barBg, barH / 2) stroke(barBg, 2, hex("CFE0F5"))
	local barFill = frame(barBg, { Name = "Fill", Size = UDim2.fromScale(0.1, 1), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = Z + 5 })
	corner(barFill, barH / 2)
	local fillG = new("UIGradient", { Rotation = 0, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C.skyL), ColorSequenceKeypoint.new(0.35, C.sky),
		ColorSequenceKeypoint.new(0.6, hex("7CC0FF")), ColorSequenceKeypoint.new(1, C.skyD) }), Offset = Vector2.new(-0.25, 0) }, barFill)
	if not K.reduced() then tween(fillG, 2.2, { Offset = Vector2.new(0.25, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true) end
	local bgl = frame(barFill, { Name = "Gloss", Position = UDim2.fromOffset(8, 4), Size = UDim2.new(1, -16, 0.36, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.62, ZIndex = Z + 6 })
	corner(bgl, 8)
	shine(barFill, Z + 6, 1.3, 1.2, 20, nil, 0.45)
	local barText = text(barBg, { name = "XPText", text = "", x = 0, y = 0, w = barW, h = barH, size = 25, color = C.navy, z = Z + 8 })
	local barTextS = stroke(barText, 2.5, WHITE) barTextS.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	local barLeft = text(hero, { name = "BarLeft", text = "", x = barX + 8, y = barY + barH + 1, w = 300, h = 22, size = 20, color = C.slate, alignX = Enum.TextXAlignment.Left, z = Z + 4 })
	local nextTop = text(hero, { name = "NextTop", text = "NEXT REWARD", x = barX + barW + 16, y = barY - 6, w = 190, h = 22, size = 18, color = C.slate, alignX = Enum.TextXAlignment.Left, z = Z + 4 })
	local nextNum = text(hero, { name = "NextNum", text = "", x = barX + barW + 16, y = barY + 14, w = 200, h = 34, size = 30, color = C.navy, alignX = Enum.TextXAlignment.Left, z = Z + 4 })
	-- the season showcase: the real Seraph rig, slowly turning
	local SV = { x = 690, w = 200 }
	local rays = img(hero, SART.rays_card or "", { Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(SV.x + SV.w / 2, 98), Size = UDim2.fromOffset(300, 300),
		ImageColor3 = RAR.CELESTIAL, ImageTransparency = 0.72, ZIndex = Z + 2 })
	if not K.reduced() then tween(rays, 30, { Rotation = 360 }, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1) end
	local ped = frame(hero, { Name = "Pedestal", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(SV.x + SV.w / 2, HH - 14), Size = UDim2.fromOffset(170, 34), BackgroundColor3 = RAR.CELESTIAL, BackgroundTransparency = 0.7, ZIndex = Z + 2 })
	corner(ped, 999)
	local seraHolder = frame(hero, { Name = "SeraphView", Position = UDim2.fromOffset(SV.x, 0), Size = UDim2.fromOffset(SV.w, HH), ZIndex = Z + 3 })
	local fallback = img(seraHolder, PORTRAIT.Seraph, { Name = "Portrait", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(150, 150), ZIndex = Z + 4 })
	local sv = { ang = 0 }
	local function buildRig(srcM)
		if sv.vf or not srcM then return end
		local ok = pcall(function()
			local vf = new("ViewportFrame", { Name = "VF", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(200, 212, 232),
				LightColor = WHITE, LightDirection = Vector3.new(-1, -1.2, -0.6), ZIndex = Z + 4 }, seraHolder)
			local wm = new("WorldModel", {}, vf)
			local m = srcM:Clone()
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BaseScript") or d:IsA("ModuleScript") then d:Destroy()
				elseif d:IsA("BasePart") then d.Anchored = true end
			end
			local hum = m:FindFirstChildOfClass("Humanoid")
			if hum then hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff end
			m.Parent = wm
			local root = m.PrimaryPart or m:FindFirstChild("HumanoidRootPart")
			local rot = root and (root.CFrame - root.CFrame.Position) or CFrame.new()
			m:PivotTo(CFrame.new() * rot:Inverse() * (m:GetPivot() - m:GetPivot().Position))
			local bcf, bsize = m:GetBoundingBox()
			sv.base = m:GetPivot() - bcf.Position
			sv.model = m
			local cam = new("Camera", { FieldOfView = 30 }, vf)
			vf.CurrentCamera = cam
			local hgt = math.max(bsize.Y, bsize.X * 0.8, 4)
			local d = (hgt / 2 * 1.2) / math.tan(math.rad(15))
			sv.cam = cam
			sv.camRel = CFrame.lookAt(Vector3.new(0, hgt * 0.03, -d), Vector3.new(0, 0, 0))
			cam.CFrame = sv.camRel
			sv.vf = vf
			m:PivotTo(sv.base)
		end)
		if ok and sv.vf then fallback.Visible = false end
	end
	do
		local f = RS:FindFirstChild("BPPreview")
		local s = f and f:FindFirstChild("Seraph")
		if s then buildRig(s)
		else
			task.spawn(function()
				local ff = f or RS:WaitForChild("BPPreview", 60)
				local ss = ff and ff:WaitForChild("Seraph", 20)
				if ss then buildRig(ss) end
			end)
		end
	end
	local spinConn
	local function spinOn(on)
		if spinConn then spinConn:Disconnect() spinConn = nil end
		if not on or K.reduced() then return end
		local t0 = os.clock()
		spinConn = RunService.Heartbeat:Connect(function(dt)
			if not sv.model or not sv.base then return end
			sv.ang = (sv.ang + dt * math.rad(24)) % (math.pi * 2)
			local bob = 0.22 * math.sin((os.clock() - t0) * 6.28 / 2.8)
			local o = nearO()
			if sv.cam and sv.camRel then sv.cam.CFrame = o * sv.camRel end
			sv.model:PivotTo(o * CFrame.new(0, bob, 0) * CFrame.Angles(0, sv.ang, 0) * sv.base)
		end)
	end
	local feat
	do
		local tx, tw = SV.x + SV.w + 4, 200
		local pill = frame(hero, { Name = "SeasonPill", Position = UDim2.fromOffset(tx + 8, 18), Size = UDim2.fromOffset(tw - 16, 32), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = Z + 4 })
		corner(pill, 999) grad3(pill, C.goldL, C.gold, C.orange, 0)
		shine(pill, Z + 5, 1.2, 2.4, 20)
		text(pill, { name = "T", text = "SEASON REWARD", x = 0, y = -1, w = tw - 16, h = 32, size = 19, color = WHITE, z = Z + 6, outline = hex("B4700E"), outlineW = 1.8 })
		text(hero, { name = "SeraphName", text = "SERAPH", x = tx, y = 52, w = tw, h = 44, size = 42, color = C.navy, z = Z + 4 })
		text(hero, { name = "SeraphRar", text = "Celestial Blessing", x = tx, y = 92, w = tw, h = 24, size = 21, color = lerp(RAR.CELESTIAL, C.navy, 0.3), z = Z + 4 })
		local fb = button(hero, "ShowcaseBtn", tx + 6, 122, tw - 12, 50, "", 22, Z + 5, "gold")
		feat = { btn = fb }
	end

	-- ===== TRACK AREA =====
	local area = frame(panel, { Name = "TrackArea", Position = UDim2.fromOffset(18, L.areaY), Size = UDim2.fromOffset(L.areaW, L.areaH), BackgroundColor3 = C.area, ZIndex = Z })
	corner(area, 22) stroke(area, 1.5, hex("E4E9F1"))
	local function tag(name, y, word, c0, c1, c2, outline)
		local f = frame(area, { Name = name, Position = UDim2.fromOffset(L.tagX, y), Size = UDim2.fromOffset(L.tagW, L.bandH), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = Z + 2 })
		corner(f, 14) grad3(f, c0, c1, c2, 90)
		local t = text(f, { name = "Word", text = word, anchor = Vector2.new(0.5, 0.5), x = L.tagW / 2, y = L.bandH / 2, w = L.bandH - 16, h = L.tagW, size = 24, color = WHITE, rot = -90,
			z = Z + 5, outline = outline, outlineW = 2 })
		return f, t
	end
	local freeTag = tag("FreeTag", L.freeY, "FREE", C.skyL, C.sky, C.skyD, hex("2569BF"))
	local premTag, premTagT = tag("PremiumTag", L.premY, "PREMIUM", C.goldL, C.gold, C.orange, hex("B4700E"))
	shine(premTag, Z + 4, 1.2, 1.8, 90)
	local premLock = img(premTag, ART.ic_lock or "", { Name = "Lock", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(24, 24), ZIndex = Z + 6 })
	local _ = freeTag

	local CANVAS_W = L.pad * 2 + TIERS * L.cw + (TIERS - 1) * L.gap
	local scroll = new("ScrollingFrame", { Name = "Track", Position = UDim2.fromOffset(L.scX, 0), Size = UDim2.fromOffset(L.scW, L.areaH),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 0,
		ScrollBarImageColor3 = hex("B9C4D6"), ScrollBarImageTransparency = 0.2, HorizontalScrollBarInset = Enum.ScrollBarInset.None,
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, CanvasSize = UDim2.fromOffset(CANVAS_W, 0), ZIndex = Z + 1, Selectable = false }, area)
	-- drag and wheel are handled below (mouse and touch), so the frame's own scrolling is off
	scroll.ScrollingEnabled = false
	local function band(name, y, col, edge)
		local b = frame(scroll, { Name = name, Position = UDim2.fromOffset(4, y), Size = UDim2.fromOffset(CANVAS_W - 8, L.bandH), BackgroundColor3 = col, ZIndex = Z + 1 })
		corner(b, 18) stroke(b, 1.5, edge)
		return b
	end
	band("FreeBand", L.freeY, C.skyT, hex("CFE4FB"))
	band("PremiumBand", L.premY, C.goldT, hex("F6E2B5"))
	local cols = frame(scroll, { Name = "Columns", Size = UDim2.fromOffset(CANVAS_W, L.areaH), ZIndex = Z + 4 })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, L.gap), SortOrder = Enum.SortOrder.LayoutOrder }, cols)
	new("UIPadding", { PaddingLeft = UDim.new(0, L.pad), PaddingRight = UDim.new(0, L.pad) }, cols)
	local function colC(t) return L.pad + (t - 1) * L.pitch + L.cw / 2 end
	local lineY, lineH = L.lineY, 10
	local lineBg = frame(scroll, { Name = "LineBg", Position = UDim2.fromOffset(colC(1), lineY - lineH / 2), Size = UDim2.fromOffset(colC(TIERS) - colC(1), lineH), BackgroundColor3 = hex("DCE3EE"), ZIndex = Z + 2 })
	corner(lineBg, lineH)
	local lineFill = frame(lineBg, { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, ZIndex = Z + 3 })
	corner(lineFill, lineH) grad(lineFill, C.skyL, C.sky, 0)
	-- YOU ARE HERE: a gold flag over the current tier (wrapper is placed by refresh; the inner flag bobs)
	local here = frame(scroll, { Name = "YouAreHere", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(colC(1), 0), Size = UDim2.fromOffset(L.cw + 10, 30), ZIndex = Z + 8 })
	local hereIn = frame(here, { Name = "Flag", Size = UDim2.fromScale(1, 1), ZIndex = Z + 8 })
	do
		local pillF = frame(hereIn, { Name = "Pill", Position = UDim2.fromOffset(0, 1), Size = UDim2.new(1, 0, 0, 25), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = Z + 9 })
		corner(pillF, 999) grad3(pillF, C.goldL, C.gold, C.orange, 0) stroke(pillF, 2, WHITE)
		shine(pillF, Z + 10, 1, 1.4, 20)
		text(pillF, { name = "T", text = "YOU ARE HERE", x = 0, y = -1, w = L.cw + 10, h = 25, size = 18, color = WHITE, z = Z + 11, outline = hex("B4700E"), outlineW = 1.5 })
		local tri = frame(hereIn, { Name = "Point", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 26), Size = UDim2.fromOffset(11, 11), Rotation = 45, BackgroundColor3 = C.orange, ZIndex = Z + 8 })
		local _t = tri
		if not K.reduced() then tween(hereIn, 0.8, { Position = UDim2.fromOffset(0, -2) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true) end
	end

	local slots = { Free = {}, Premium = {} }
	local badges = {}
	local colHi = {}
	local function makeBadge(col, t)
		local hi = frame(col, { Name = "HereGlow", Position = UDim2.fromOffset(-4, L.freeY - 4), Size = UDim2.new(1, 8, 0, L.premY + L.bandH - L.freeY + 2), BackgroundColor3 = hex("FFE9B0"),
			BackgroundTransparency = 0.3, Visible = false, ZIndex = Z + 3 })
		corner(hi, 20) stroke(hi, 3, C.gold)
		colHi[t] = hi
		local b = frame(col, { Name = "Tier", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(L.cw / 2, lineY), Size = UDim2.fromOffset(L.badge, L.badge), BackgroundColor3 = WHITE, ZIndex = Z + 4 })
		corner(b, 999)
		local s = stroke(b, 3, hex("CBD4E2"))
		local n = text(b, { name = "Num", text = tostring(t), x = 0, y = -1, w = L.badge, h = L.badge, size = 23, color = C.slate, z = Z + 6 })
		local nS = stroke(n, 2, C.skyD) nS.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual nS.Enabled = false
		local sc = new("UIScale", { Scale = 1 }, b)
		badges[t] = { f = b, s = s, n = n, nS = nS, sc = sc }
	end
	local function dottedRing(parent, cx, cy, r, z)
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			local d = frame(parent, { Name = "Dot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx + math.cos(a) * r, cy + math.sin(a) * r),
				Size = UDim2.fromOffset(6, 6), BackgroundColor3 = hex("B8C3D6"), BackgroundTransparency = 0.25, ZIndex = z })
			corner(d, 3)
		end
	end
	local function tick(parent, d, z)
		local u = d / 46
		local s1 = frame(parent, { Name = "TickS", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(17 * u, 25 * u), Size = UDim2.fromOffset(13 * u, 5.5 * u),
			Rotation = 45, BackgroundColor3 = WHITE, ZIndex = z })
		corner(s1, 3)
		local s2 = frame(parent, { Name = "TickL", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(26 * u, 21.5 * u), Size = UDim2.fromOffset(24 * u, 5.5 * u),
			Rotation = -50, BackgroundColor3 = WHITE, ZIndex = z })
		corner(s2, 3)
	end
	local ICY = 64 -- icon centre on the card
	local function makeSlot(col, track, t)
		local r = BP:getReward(track, t)
		local y = (track == "Free" and L.freeY or L.premY) + math.floor((L.bandH - L.ch) / 2)
		local holder = frame(col, { Name = track, Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(L.cw, L.ch), ZIndex = Z + 4 })
		if not r then
			dottedRing(holder, L.cw / 2, L.ch / 2, 20, Z + 5)
			return
		end
		local icon, big = look(r)
		local rar = rarityOf(r)
		local accent = RAR[rar] or C.gold
		local textCol = lerp(accent, C.navy, 0.28)
		if r.type == "potion" then big = (POTION_SHORT[r.id] or "Potion") .. (((r.amount or 1) > 1) and (" x" .. r.amount) or "") end
		if r.type == "rolls" then big = "+" .. fmt(r.amt or 0) end
		local inner = frame(holder, { Name = "In", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = Z + 4 })
		local sc = new("UIScale", { Scale = 1 }, inner)
		local glow = frame(inner, { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 12, 1, 12), BackgroundColor3 = accent,
			BackgroundTransparency = 0.8, Visible = false, ZIndex = Z + 4 })
		corner(glow, 22)
		local glowS = stroke(glow, 3, accent, 0.1)
		local sh = frame(inner, { Name = "Shadow", Position = UDim2.fromOffset(0, 4), Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.navy, BackgroundTransparency = 0.88, ZIndex = Z + 4 })
		corner(sh, 18)
		local face = frame(inner, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = Z + 5 })
		corner(face, 18)
		local edge = stroke(face, 3, HouseStyle.INK)
		local tint = frame(face, { Name = "Tint", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = Z + 5 })
		corner(tint, 18)
		new("UIGradient", { Rotation = 90, Color = HouseStyle.seq(HouseStyle.PAL[r.type == "cash" and "mint" or r.type == "rolls" and "blue" or (HouseStyle.RARITY_PAL[rar] or "blue")]), Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.75, 0), NumberSequenceKeypoint.new(1, 0) }) }, tint)
		-- the type word on a rarity-coloured band
		local stripe = frame(face, { Name = "Stripe", Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = WHITE, ZIndex = Z + 6 })
		corner(stripe, 18) grad(stripe, lerp(accent, WHITE, 0.15), lerp(accent, C.navy, 0.12), 0)
		local patch = frame(stripe, { Name = "StripeCut", Position = UDim2.fromOffset(0, 12), Size = UDim2.new(1, 0, 0, 12), BackgroundColor3 = WHITE, ZIndex = Z + 6 })
		grad(patch, lerp(accent, WHITE, 0.15), lerp(accent, C.navy, 0.12), 0)
		local typeL = text(stripe, { name = "Type", text = TYPEWORD[r.type] or "REWARD", x = 0, y = 0, w = L.cw, h = 24, size = (DP.IsConsole and 18 or 16), color = WHITE, z = Z + 8,
			outline = lerp(accent, C.navy, 0.45), outlineW = 1.4 })
		local _ty = typeL
		-- soft rarity glow behind the icon (gradient circles)
		if r.type == "potion" and RAYS ~= "" then -- v792: potion cards framed like the blessing cards: rays, a ringed disc, a gloss
			local ry = img(face, RAYS, { Name = "PotionRays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(L.cw / 2, ICY), Size = UDim2.fromOffset(112, 112),
				ImageColor3 = accent, ImageTransparency = SHINY[rar] and 0.35 or 0.6, ZIndex = Z + 6 })
			if SHINY[rar] and not K.reduced() then tween(ry, 14, { Rotation = 360 }, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1) end
		end
		local g1 = frame(face, { Name = "IconGlow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(L.cw / 2, ICY), Size = UDim2.fromOffset(94, 94), BackgroundColor3 = accent, ZIndex = Z + 6 })
		corner(g1, 999)
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.62), NumberSequenceKeypoint.new(0.55, 0.8), NumberSequenceKeypoint.new(1, 1) }) }, g1)
		local g2 = frame(face, { Name = "IconGlowCore", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(L.cw / 2, ICY), Size = UDim2.fromOffset(70, 70), BackgroundColor3 = lerp(accent, WHITE, 0.55), BackgroundTransparency = 0.35, ZIndex = Z + 6 })
		corner(g2, 999)
		local disc = g2
		local ic
		if r.type == "kit" then
			stroke(g2, 3, accent)
			ic = img(face, icon, { Name = "Art", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(L.cw / 2, ICY), Size = UDim2.fromOffset(66, 66), ZIndex = Z + 8 })
		elseif r.type == "potion" then
			g2.Size = UDim2.fromOffset(74, 74) g2.BackgroundColor3 = WHITE g2.BackgroundTransparency = 0.12
			grad(g2, lerp(accent, WHITE, 0.78), lerp(accent, WHITE, 0.42))
			stroke(g2, 3, accent)
			local gl = frame(g2, { Name = "Gloss", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 5), Size = UDim2.new(0.74, 0, 0.42, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.45, ZIndex = Z + 7 })
			corner(gl, 999)
			new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.1, 1) }, gl)
			ic = img(face, icon, { Name = "Art", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(L.cw / 2, ICY), Size = UDim2.fromOffset(68, 68), ZIndex = Z + 8 })
		else
			ic = img(face, icon, { Name = "Art", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(L.cw / 2, ICY), Size = UDim2.fromOffset(70, 70), ZIndex = Z + 8 })
		end
		if icon == "" then
			text(face, { name = "Letter", text = string.sub(big, 1, 1), x = L.cw / 2 - 30, y = ICY - 30, w = 60, h = 60, size = 34, color = accent, z = Z + 9 })
		end
		local bigL = text(face, { name = "Big", text = big, x = 6, y = 102, w = L.cw - 12, h = 25, size = 26, color = WHITE, z = Z + 8, outline = HouseStyle.INK, outlineW = 1.5 })
		fitText(bigL, 26, 17, L.cw - 12)
		local smallL = text(face, { name = "Small", text = RNAME[rar] or "", x = 4, y = 130, w = L.cw - 8, h = 20, size = 18, color = WHITE, z = Z + 8, outline = HouseStyle.INK, outlineW = 1.2 })
		fitText(smallL, 19, 14, L.cw - 10)
		-- Legendary / Mythical / Celestial: a shine sweep across the card
		if SHINY[rar] then
			local sf = frame(face, { Name = "RareShine", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = Z + 9 })
			corner(sf, 18)
			local sg = new("UIGradient", { Rotation = 30, Offset = Vector2.new(-1.3, 0), Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 1), NumberSequenceKeypoint.new(0.5, 0.45),
				NumberSequenceKeypoint.new(0.6, 1), NumberSequenceKeypoint.new(1, 1) }) }, sf)
			if not K.reduced() then
				tween(sg, 0.9, { Offset = Vector2.new(1.3, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, false, 1.6 + (t % 5) * 0.35)
			end
		end
		-- state layers
		local veil = frame(face, { Name = "Veil", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = Z + 10 })
		corner(veil, 18)
		local lock = frame(inner, { Name = "Lock", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(L.cw / 2 + 34, ICY - 17), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = WHITE, Visible = false, ZIndex = Z + 11 })
		corner(lock, 999)
		local lockG = grad3(lock, C.goldL, C.gold, C.orange, 90)
		local lockS = stroke(lock, 2.5, WHITE)
		local lockI = img(lock, ART.ic_lock or "", { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(20, 20), ImageColor3 = WHITE, ZIndex = Z + 12 })
		local check = frame(inner, { Name = "Check", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(L.cw / 2, ICY), Size = UDim2.fromOffset(48, 48), BackgroundColor3 = C.teal, Visible = false, ZIndex = Z + 11 })
		corner(check, 999) stroke(check, 3, WHITE)
		tick(check, 48, Z + 13)
		local pill = frame(inner, { Name = "ClaimPill", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 144), Size = UDim2.fromOffset(116, 26), BackgroundColor3 = WHITE, Visible = false, ZIndex = Z + 11 })
		corner(pill, 999) grad3(pill, hex("D8FF6A"), hex("8EE83A"), hex("4DC22B")) stroke(pill, 2, HouseStyle.INK)
		local pillT = text(pill, { name = "T", text = "CLAIM", x = 0, y = -1, w = 116, h = 26, size = 19, color = WHITE, z = Z + 12, outline = lerp(accent, C.navy, 0.4), outlineW = 1.5 })
		-- v787 living GUI: a ring that pulses outward while the card is claimable, and twinkles on premium cards
		local pring = frame(inner, { Name = "PulseRing", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = Z + 4 })
		corner(pring, 22)
		local pringS = stroke(pring, 3, accent, 0.2)
		if track == "Premium" and SPARK ~= "" and not K.reduced() then
			for i, sp in ipairs({ { 0.13, 0.24, 24 }, { 0.87, 0.6, 18 }, { 0.18, 0.74, 15 } }) do
				local s = img(inner, SPARK, { Name = "Twinkle", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(sp[1], sp[2]), Size = UDim2.fromOffset(sp[3], sp[3]),
					ImageColor3 = C.goldL, ImageTransparency = 1, ZIndex = Z + 13 })
				tween(s, 0.9 + (t % 4) * 0.15 + i * 0.1, { ImageTransparency = 0, Size = UDim2.fromOffset(sp[3] + 10, sp[3] + 10), Rotation = 90 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true,
					0.4 + ((t * 7 + i * 5) % 11) * 0.22)
			end
		end
		local b = hit(inner, "Tap", Z + 14)
		local pillHit = hit(inner, "PillHit", Z + 15)
		pillHit.Size = UDim2.new(1, 0, 0, 46) pillHit.Position = UDim2.new(0, 0, 1, -46) pillHit.Visible = false
		local e = { track = track, t = t, r = r, inner = inner, sc = sc, face = face, edge = edge, ic = ic, veil = veil, glow = glow, glowS = glowS,
			lock = lock, lockI = lockI, lockG = lockG, lockS = lockS, check = check, pill = pill, pillT = pillT, btn = b, pillHit = pillHit, pring = pring, pringS = pringS, accent = accent, bigL = bigL, smallL = smallL, disc = disc, stripe = stripe, rar = rar }
		if not touchOnly then
			b.MouseEnter:Connect(function() tween(sc, 0.1, { Scale = 1.05 }, Enum.EasingStyle.Back) end)
			b.MouseLeave:Connect(function() tween(sc, 0.1, { Scale = 1 }) end)
			pillHit.MouseEnter:Connect(function() tween(sc, 0.1, { Scale = 1.05 }, Enum.EasingStyle.Back) end)
			pillHit.MouseLeave:Connect(function() tween(sc, 0.1, { Scale = 1 }) end)
		end
		slots[track][t] = e
		return e
	end
	for t = 1, TIERS do
		local col = frame(cols, { Name = string.format("T%02d", t), LayoutOrder = t, Size = UDim2.fromOffset(L.cw, L.areaH), ZIndex = Z + 3 })
		makeBadge(col, t)
		makeSlot(col, "Free", t)
		makeSlot(col, "Premium", t)
	end
	for side = 0, 1 do
		local f = frame(area, { Name = side == 0 and "FadeL" or "FadeR", Position = UDim2.fromOffset(side == 0 and L.scX or (L.scX + L.scW - 16), 0), Size = UDim2.fromOffset(16, L.areaH - 8),
			BackgroundColor3 = C.area, ZIndex = Z + 30 })
		new("UIGradient", { Rotation = side == 0 and 0 or 180, Transparency = NumberSequence.new(0, 1) }, f)
		f.Active = false
	end

	-- ===== FOOTER =====
	local mapY = L.areaY + L.areaH + 15 -- centre line of the mini progress map (v787)
	local fy = L.areaY + L.areaH + 50 -- v792: 4 px lower so the taller map hit areas do not reach the buttons
	local ca = button(panel, "ClaimAll", 18, fy, 250, 60, "CLAIM ALL", 28, Z + 2, "sky")
	ca.text.Size = UDim2.fromOffset(210, 60)
	local caBadge = frame(ca.wrap, { Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -22, 0, 18), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = C.badge, ZIndex = Z + 14 })
	corner(caBadge, 999) stroke(caBadge, 3, WHITE)
	local caBadgeT = text(caBadge, { name = "N", text = "0", x = 0, y = 0, w = 32, h = 32, size = 19, color = WHITE, z = Z + 15 })
	local pb = button(panel, "GetPremium", 18 + 250 + 16, fy, 300, 60, "GET PREMIUM", 28, Z + 2, "gold")
	shine(pb.face, Z + 3, 1.2, 2.2, 20)
	do -- v787: a bright, wide shimmer sweep across GET PREMIUM
		local f = frame(pb.face, { Name = "Shimmer", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = Z + 3 })
		corner(f, 30)
		local g = new("UIGradient", { Rotation = 20, Offset = Vector2.new(-1.3, 0), Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.36, 1), NumberSequenceKeypoint.new(0.47, 0.35), NumberSequenceKeypoint.new(0.5, 0.05),
			NumberSequenceKeypoint.new(0.53, 0.35), NumberSequenceKeypoint.new(0.64, 1), NumberSequenceKeypoint.new(1, 1) }) }, f)
		if not K.reduced() then tween(g, 0.85, { Offset = Vector2.new(1.3, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, false, 1.5) end
	end
	local hintL = text(panel, { name = "Hint", text = "Play rounds to earn XP", x = 600, y = fy, w = 330, h = 60, size = 21, color = C.faint, z = Z + 2 })
	-- v787: PREVIEW PREMIUM lifts the frosted veils for about 4 s so every premium reward shows in full colour
	local pv = button(panel, "PreviewPremium", 600, fy, 300, 60, "PREVIEW PREMIUM", 25, Z + 2, "epic")

	-- ===== v787: mini progress map (25 dots under the track; tap one to jump there) =====
	local MAPP = 36
	local mapW = (TIERS - 1) * MAPP
	local mapX0 = 18 + math.floor((L.areaW - mapW) / 2)
	local mapLine = frame(panel, { Name = "MapLine", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(mapX0, mapY), Size = UDim2.fromOffset(mapW, 6), BackgroundColor3 = hex("DCE3EE"), ZIndex = Z + 1 })
	corner(mapLine, 2)
	local mapFill = frame(mapLine, { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.sky, ZIndex = Z + 2 })
	corner(mapFill, 2)
	local mapView = frame(panel, { Name = "MapView", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(mapX0 - 14, mapY), Size = UDim2.fromOffset((L.cols - 1) * MAPP + 28, 28), BackgroundColor3 = C.sky,
		BackgroundTransparency = 0.78, ZIndex = Z + 1 })
	corner(mapView, 999) stroke(mapView, 2, hex("8CC4FF"))
	local mapDots = {}
	for t = 1, TIERS do
		local cx = mapX0 + (t - 1) * MAPP
		local holder = frame(panel, { Name = "MapDot" .. t, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, mapY), Size = UDim2.fromOffset(MAPP, 30), ZIndex = Z + 3 })
		local halo = frame(holder, { Name = "Halo", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(22, 22), BackgroundColor3 = C.sky,
			BackgroundTransparency = 0.6, Visible = false, ZIndex = Z + 3 })
		corner(halo, 999)
		local d = frame(holder, { Name = "Dot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(15, 15), BackgroundColor3 = hex("D5DCE8"), ZIndex = Z + 4 })
		corner(d, 999)
		local ds = stroke(d, 2, WHITE)
		local b = hit(holder, "Hit", Z + 6)
		b.Size = UDim2.new(1, 0, 0, 38) b.Position = UDim2.fromOffset(0, -4) -- v792: a taller hit area (the dot looks the same)
		mapDots[t] = { holder = holder, dot = d, ds = ds, halo = halo, btn = b }
	end
	local balW = 220
	local bal = frame(panel, { Name = "BalBox", Position = UDim2.fromOffset(18 + L.areaW - balW, fy + 2), Size = UDim2.fromOffset(balW, 56), ZIndex = Z + 2 })
	local balSc = new("UIScale", { Scale = 1 }, bal)
	do
		local s = frame(bal, { Name = "Shadow", Position = UDim2.fromOffset(0, 4), Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.navy, BackgroundTransparency = 0.9, ZIndex = Z + 2 })
		corner(s, 18)
		local box = frame(bal, { Name = "Box", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = Z + 3 })
		corner(box, 18) stroke(box, 2, C.line)
	end
	local balIcon = img(bal, SART.bal_cash or "", { Name = "BalIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(34, 28), Size = UDim2.fromOffset(50, 50), ZIndex = Z + 5 })
	local balNum = new("TextLabel", { Name = "BalNum", BackgroundTransparency = 1, Font = FONT, TextSize = 30, TextColor3 = C.navy, Text = "0",
		TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(62, 0), Size = UDim2.new(1, -78, 1, 0), ZIndex = Z + 5 }, bal)
	local function setBal()
		local v = (Shop and Shop.cash and Shop.cash()) or tonumber(pl:GetAttribute("Cash")) or 0
		balNum.Text = fmt(v)
		fitText(balNum, 30, 20, balW - 86)
	end
	setBal()
	if Shop and Shop.BalanceChanged then Shop.BalanceChanged:Connect(function() setBal() end) end
	local priceTxt = ""
	if GPID > 0 then
		task.spawn(function()
			local ok, info = pcall(function() return MPS:GetProductInfo(GPID, Enum.InfoType.GamePass) end)
			if ok and info and info.PriceInRobux then priceTxt = fmt(info.PriceInRobux) end
		end)
	end

-- ===== blessing reveal (a claimed blessing pops up big) =====
	local rev = frame(pop, { Name = "Reveal", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.navy, BackgroundTransparency = 0.45, Visible = false, ZIndex = 70 })
	corner(rev, 30)
	local revHit = hit(rev, "RevBack", 70)
	local revCard = frame(rev, { Name = "Card", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(420, 440), BackgroundColor3 = WHITE, ZIndex = 72 })
	corner(revCard, 26) local revEdge = stroke(revCard, 3, C.gold)
	local revScale = new("UIScale", { Scale = 1 }, revCard)
	text(revCard, { name = "Top", text = "NEW BLESSING!", x = 0, y = 16, w = 420, h = 34, size = 30, color = C.navy, z = 74 })
	local revRing = frame(revCard, { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(210, 58), Size = UDim2.fromOffset(180, 180), BackgroundColor3 = C.area, ZIndex = 73 })
	corner(revRing, 999) local revRingS = stroke(revRing, 5, C.gold)
	local revImg = img(revRing, "", { Name = "Portrait", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.92, 0.92), ZIndex = 74 })
	local revName = text(revCard, { name = "Name", text = "", x = 0, y = 250, w = 420, h = 48, size = 42, color = C.navy, z = 74 })
	local revRar = text(revCard, { name = "Rar", text = "", x = 0, y = 298, w = 420, h = 28, size = 24, color = C.slate, z = 74 })
	local revEquip = button(revCard, "Equip", 40, 352, 340, 62, "EQUIP NOW", 28, 75, "sky")
	local revKit
	local function closeReveal() rev.Visible = false revKit = nil end
	local function reveal(kit, rarity)
		revKit = kit
		local col = RAR[rarity or "EPIC"] or C.gold
		revImg.Image = PORTRAIT[kit] or ""
		revName.Text = string.upper(kit or "")
		revName.TextColor3 = lerp(col, C.navy, 0.25)
		revRar.Text = title(rarity or "EPIC") .. " Blessing"
		revRingS.Color = col revEdge.Color = col
		rev.Visible = true
		K.sfx("Claim", 0.8)
		if not K.reduced() then revScale.Scale = 0.4 tween(revScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back) else revScale.Scale = 1 end
	end
	revHit.Activated:Connect(closeReveal)
	revEquip.btn.Activated:Connect(function()
		local ev = RS:FindFirstChild("SelectKit")
		if ev and revKit then
			if pl:GetAttribute("InRound") == true then ctx.toast("Equip " .. tostring(revKit) .. " in the lobby!")
			else ev:FireServer(revKit) K.sfx("Equip", 0.6) end
		end
		closeReveal()
	end)

	
	-- ===== state paint =====
	local pulseOn, ringOn = {}, {}
	local previewUntil = 0
	local function previewing() return os.clock() < previewUntil end
	local LOCKGOLD = ColorSequence.new({ ColorSequenceKeypoint.new(0, C.goldL), ColorSequenceKeypoint.new(0.5, C.gold), ColorSequenceKeypoint.new(1, C.orange) })
	local LOCKGREY = ColorSequence.new(hex("B9C3D5"), hex("8D99B3"))
	local onInspectChanged -- set by the inspect popup (v787)
	local hold = {} -- claim-all cascade: cards claimed on the server but not popped yet keep their claimable look
	local function paint(e)
		local s = claimState(e.track, e.t)
		if hold[e] then s = "claimable" end
		e.state = s
		local ready = (s == "claimable")
		e.check.Visible = (s == "claimed")
		local prem = (s == "premium" or s == "premium_ready")
		e.lock.Visible = (s == "locked" or prem)
		e.lockG.Color = prem and LOCKGOLD or LOCKGREY
		-- claimed: faded to ~55 %; not reached yet: a light white veil; premium (not owned): a light frosted veil so the colours still pull
		if s == "claimed" then e.veil.BackgroundColor3 = WHITE e.veil.BackgroundTransparency = 0.42
		elseif s == "locked" then e.veil.BackgroundColor3 = hex("EEF2F8") e.veil.BackgroundTransparency = 0.82
		elseif prem and previewing() then e.veil.BackgroundTransparency = 1 e.lock.Visible = false
		elseif prem then e.veil.BackgroundColor3 = hex("FFFDF6") e.veil.BackgroundTransparency = 0.74
		else e.veil.BackgroundTransparency = 1 end
		e.glow.Visible = ready
		e.pill.Visible = ready
		e.pillHit.Visible = ready
		e.smallL.Visible = not ready
		e.pillT.Text = "CLAIM"
		e.edge.Thickness = ready and 3 or 2
		e.edge.Color = ready and C.gold or HouseStyle.INK
		local want = ready and not K.reduced()
		if want and not pulseOn[e] then
			pulseOn[e] = tween(e.glowS, 0.75, { Transparency = 0.7 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
			e.pring.Visible = true e.pring.Size = UDim2.fromScale(1, 1) e.pringS.Transparency = 0.15
			ringOn[e] = { tween(e.pring, 1.3, { Size = UDim2.new(1, 22, 1, 22) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1),
				tween(e.pringS, 1.3, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1) }
		elseif not want and pulseOn[e] then
			pcall(function() pulseOn[e]:Cancel() end) pulseOn[e] = nil e.glowS.Transparency = 0.1
			if ringOn[e] then for _, tw in ipairs(ringOn[e]) do pcall(function() tw:Cancel() end) end ringOn[e] = nil end
			e.pring.Visible = false
		end
	end
	local function readyCount() return #BP:claimable(function(n) return pl:GetAttribute(n) end) end
	local function nextRewardTier(tier)
		for t = tier + 1, TIERS do
			if BP:getReward("Free", t) or (premium() and BP:getReward("Premium", t)) then return t end
		end
		return nil
	end
	local function refresh()
		local xp = xpNow()
		local tier, into, need = BP:progress(xp)
		tierNum.Text = tostring(tier)
		if need > 0 then
			barFill.Size = UDim2.fromScale(math.clamp(into / need, 0.07, 1), 1)
			barText.Text = "XP " .. fmt(into) .. " / " .. fmt(need)
			barLeft.Text = "Tier " .. tier .. " of " .. TIERS
		else
			barFill.Size = UDim2.fromScale(1, 1)
			barText.Text = "MAX TIER"
			barLeft.Text = "Tier " .. TIERS .. " of " .. TIERS .. ". Season complete!"
		end
		local nt = nextRewardTier(tier)
		if nt and need > 0 then
			nextTop.Text = "NEXT REWARD"
			nextNum.Text = "in " .. fmt(math.max(0, BP:xpToReach(nt) - xp)) .. " XP"
			nextNum.TextColor3 = C.navy
		else
			nextTop.Text = "ALL " .. TIERS .. " TIERS"
			nextNum.Text = "COMPLETE!"
			nextNum.TextColor3 = C.tealD
		end
		fitText(nextNum, 30, 20, 200)
		local frac = (need > 0) and (into / need) or 0
		local span = colC(TIERS) - colC(1)
		local px = (colC(tier) - colC(1)) + (tier < TIERS and frac * L.pitch or 0)
		lineFill.Size = UDim2.fromScale(math.clamp(px / span, 0, 1), 1)
		here.Position = UDim2.fromOffset(colC(tier), 0)
		for t = 1, TIERS do
			local b = badges[t]
			local reached = tier >= t
			b.n.TextColor3 = reached and WHITE or C.slate
			b.nS.Enabled = reached
			b.f.BackgroundColor3 = (t == tier) and C.gold or (reached and C.sky or WHITE)
			b.nS.Color = (t == tier) and hex("B4700E") or C.skyD
			b.s.Color = (t == tier) and WHITE or (reached and hex("CFE6FF") or hex("CBD4E2"))
			b.s.Thickness = (t == tier) and 4 or 3
			b.sc.Scale = (t == tier) and 1.15 or 1
			colHi[t].Visible = (t == tier)
		end
		for _, track in ipairs({ "Free", "Premium" }) do for t = 1, TIERS do local e = slots[track][t] if e then paint(e) end end end
		-- v787 mini map: reached = sky, current = big gold, a reward waiting = a glowing halo, ahead = grey
		mapFill.Size = UDim2.fromScale(math.clamp((tier - 1 + ((tier < TIERS) and frac or 0)) / (TIERS - 1), 0, 1), 1)
		for t = 1, TIERS do
			local m = mapDots[t]
			local waiting = false
			for _, track in ipairs({ "Free", "Premium" }) do local e = slots[track][t] if e and e.state == "claimable" then waiting = true end end
			local cur = (t == tier)
			m.dot.BackgroundColor3 = cur and C.gold or (tier >= t and C.sky or hex("D5DCE8"))
			m.dot.Size = cur and UDim2.fromOffset(24, 24) or UDim2.fromOffset(15, 15)
			m.ds.Thickness = cur and 3 or 2
			m.halo.Visible = waiting and not cur
			if waiting and not cur and not m.tw and not K.reduced() then
				m.halo.Size = UDim2.fromOffset(16, 16) m.halo.BackgroundTransparency = 0.3
				m.tw = { tween(m.halo, 1.1, { Size = UDim2.fromOffset(34, 34) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1),
					tween(m.halo, 1.1, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1) }
			elseif not (waiting and not cur) and m.tw then
				for _, tw in ipairs(m.tw) do pcall(function() tw:Cancel() end) end m.tw = nil
			end
		end
		pv.wrap.Visible = not premium()
		hintL.Visible = premium()
		setEnds()
		if onInspectChanged then onInspectChanged() end
		local n = readyCount()
		caBadge.Visible = n > 0
		caBadgeT.Text = tostring(n)
		ca.setLook(n > 0 and "sky" or "grey")
		ca.set(n > 0 and "CLAIM ALL" or "ALL CLAIMED")
		if n == 0 then
			for t = tier + 1, TIERS do if BP:getReward("Free", t) or (premium() and BP:getReward("Premium", t)) then ca.set("CLAIM ALL") break end end
		end
		if premium() then pb.set("PREMIUM ACTIVE") pb.setLook("teal")
		else pb.set(GPID > 0 and (priceTxt ~= "" and ("GET PREMIUM  " .. priceTxt .. " R$") or "GET PREMIUM") or "PREMIUM SOON") pb.setLook("gold") end
		premLock.Visible = not premium()
		premTagT.Position = premium() and UDim2.fromOffset(L.tagW / 2, L.bandH / 2) or UDim2.fromOffset(L.tagW / 2, L.bandH / 2 + 12)
		if feat then
			local s = claimState("Premium", TIERS)
			if not premium() then feat.btn.set(GPID > 0 and "UNLOCK SERAPH" or "PREMIUM SOON") feat.btn.setLook("gold")
			elseif s == "claimable" then feat.btn.set("CLAIM") feat.btn.setLook("sky")
			elseif s == "claimed" then
				if pl:GetAttribute("CurrentKit") == "Seraph" then feat.btn.set("EQUIPPED") feat.btn.setLook("teal") else feat.btn.set("EQUIP") feat.btn.setLook("sky") end
			else feat.btn.set("REACH TIER " .. TIERS) feat.btn.setLook("grey") end
		end
	end

	local function shake(e)
		if K.reduced() then return end
		local p0 = UDim2.fromScale(0.5, 0.5)
		for i, dx in ipairs({ -8, 8, -5, 5, 0 }) do task.delay(i * 0.04, function() e.inner.Position = p0 + UDim2.fromOffset(dx, 0) end) end
	end
	-- claim FX (v787): everything below is POOLED. Frames are made on first use up to a cap and then reused, so a claim makes
	-- no new Instances once the pools are warm, and nothing is created per frame.
	local ov, mkPool, confetti, ringAt, sparkles, edgeGlow, rays, celestialFx
	do
		ov = ctx.overlay
		function mkPool(cap, make)
			local free, n = {}, 0
			local p = {}
			function p.get() local f = table.remove(free) if f then return f end if n >= cap then return nil end n += 1 return make() end
			function p.put(f) f.Visible = false table.insert(free, f) end
			return p
		end
		local CONF = { C.sky, C.gold, PINK, RAR.EPIC, C.teal, RAR.CELESTIAL, C.orange }
		local confPool = mkPool(140, function()
			local f = frame(ov, { Name = "Confetti", AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, ZIndex = 55 })
			corner(f, 2)
			return f
		end)
		function confetti(p, s, n, accent, spread)
			spread = spread or 1
			for i = 1, n do
				local f = confPool.get()
				if not f then break end
				local col = (i % 3 == 0) and accent or CONF[math.random(1, #CONF)]
				local w, h = math.random(6, 9) * s, math.random(10, 15) * s
				f.BackgroundColor3 = col f.BackgroundTransparency = 0 f.Size = UDim2.fromOffset(w, h) f.Rotation = math.random(0, 180)
				f.Position = UDim2.fromOffset(p.X, p.Y) f.Visible = true
				local a = math.rad(math.random(0, 359))
				local dist = math.random(50, 120) * s * spread
				local p1 = p + Vector2.new(math.cos(a) * dist, math.sin(a) * dist * 0.7 - 50 * s * spread)
				tween(f, 0.32, { Position = UDim2.fromOffset(p1.X, p1.Y), Rotation = f.Rotation + math.random(-200, 200) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
				task.delay(0.32, function()
					tween(f, 0.6 + spread * 0.15, { Position = UDim2.fromOffset(p1.X + math.random(-20, 20) * s, p1.Y + math.random(70, 120) * s * spread), BackgroundTransparency = 1, Rotation = f.Rotation + 160 },
						Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				end)
				task.delay(1.0 + spread * 0.15, function() confPool.put(f) end)
			end
		end
		-- Rare+: an expanding ring
		local ringPool = mkPool(14, function()
			local f = frame(ov, { Name = "ClaimRing", AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, ZIndex = 54 })
			corner(f, 999)
			stroke(f, 6, WHITE)
			return f
		end)
		function ringAt(p, s, col, size, dur, thick)
			local f = ringPool.get()
			if not f then return end
			local st = f:FindFirstChildOfClass("UIStroke")
			st.Color = col st.Transparency = 0 st.Thickness = (thick or 6) * s
			f.Position = UDim2.fromOffset(p.X, p.Y) f.Size = UDim2.fromOffset(36 * s, 36 * s) f.Visible = true
			tween(f, dur or 0.45, { Size = UDim2.fromOffset(size * s, size * s) }, Enum.EasingStyle.Quad)
			tween(st, dur or 0.45, { Transparency = 1 }, Enum.EasingStyle.Quad)
			task.delay((dur or 0.45) + 0.05, function() ringPool.put(f) end)
		end
		-- Epic+: sparkles that burst out from the card and twinkle off
		local sparkPool = mkPool(36, function()
			local f
			if SPARK ~= "" then f = img(ov, SPARK, { Name = "Spark", AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, ZIndex = 56 })
			else f = frame(ov, { Name = "Spark", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, Visible = false, ZIndex = 56 }) corner(f, 2) end
			return f
		end)
		function sparkles(p, s, col, n, radius)
			for i = 1, n do
				local f = sparkPool.get()
				if not f then break end
				local a = (i / n) * math.pi * 2 + math.random() * 0.5
				local r = (radius or 70) * s * (0.7 + math.random() * 0.5)
				local sz = math.random(16, 26) * s
				if f:IsA("ImageLabel") then f.ImageColor3 = lerp(col, WHITE, 0.35) f.ImageTransparency = 0 else f.BackgroundColor3 = lerp(col, WHITE, 0.35) f.BackgroundTransparency = 0 end
				f.Position = UDim2.fromOffset(p.X, p.Y) f.Size = UDim2.fromOffset(4 * s, 4 * s) f.Rotation = 0 f.Visible = true
				local p1 = p + Vector2.new(math.cos(a) * r, math.sin(a) * r)
				tween(f, 0.35, { Position = UDim2.fromOffset(p1.X, p1.Y), Size = UDim2.fromOffset(sz, sz), Rotation = 90 }, Enum.EasingStyle.Back)
				task.delay(0.35 + i * 0.03, function()
					if f:IsA("ImageLabel") then tween(f, 0.45, { ImageTransparency = 1, Size = UDim2.fromOffset(2, 2), Rotation = 200 }, Enum.EasingStyle.Quad)
					else tween(f, 0.45, { BackgroundTransparency = 1, Size = UDim2.fromOffset(2, 2), Rotation = 200 }, Enum.EasingStyle.Quad) end
				end)
				task.delay(0.9 + i * 0.03, function() sparkPool.put(f) end)
			end
		end
		-- Legendary+: a glow around the screen edge in the rarity colour, and light rays behind the card
		local edges = {}
		for i, spec in ipairs({ { UDim2.fromScale(0, 0), UDim2.new(1, 0, 0, 90), 90 }, { UDim2.new(0, 0, 1, -90), UDim2.new(1, 0, 0, 90), 270 },
			{ UDim2.fromScale(0, 0), UDim2.new(0, 100, 1, 0), 0 }, { UDim2.new(1, -100, 0, 0), UDim2.new(0, 100, 1, 0), 180 } }) do
			local f = frame(ov, { Name = "EdgeGlow" .. i, Position = spec[1], Size = spec[2], BackgroundColor3 = WHITE, BackgroundTransparency = 1, Visible = false, ZIndex = 52 })
			new("UIGradient", { Rotation = spec[3], Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.4, 0.75), NumberSequenceKeypoint.new(1, 1) }) }, f)
			edges[i] = f
		end
		local edgeToken = 0
		function edgeGlow(col, dur)
			edgeToken += 1
			local my = edgeToken
			for _, f in ipairs(edges) do
				f.BackgroundColor3 = col f.BackgroundTransparency = 1 f.Visible = true
				tween(f, 0.14, { BackgroundTransparency = 0.3 }, Enum.EasingStyle.Quad)
				task.delay(0.16, function() if my == edgeToken then tween(f, dur or 1.0, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end end)
			end
			task.delay((dur or 1.0) + 0.2, function() if my == edgeToken then for _, f in ipairs(edges) do f.Visible = false end end end)
		end
		local rayPool = mkPool(3, function()
			return img(ov, RAYS, { Name = "ClaimRays", AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, ZIndex = 53 })
		end)
		function rays(p, s, col, size)
			if RAYS == "" then return end
			local f = rayPool.get()
			if not f then return end
			f.ImageColor3 = col f.ImageTransparency = 1 f.Rotation = math.random(0, 60)
			f.Position = UDim2.fromOffset(p.X, p.Y) f.Size = UDim2.fromOffset(size * 0.6 * s, size * 0.6 * s) f.Visible = true
			tween(f, 0.25, { ImageTransparency = 0.15, Size = UDim2.fromOffset(size * s, size * s) }, Enum.EasingStyle.Back)
			tween(f, 1.4, { Rotation = f.Rotation + 70 }, Enum.EasingStyle.Linear)
			task.delay(0.55, function() tween(f, 0.8, { ImageTransparency = 1 }, Enum.EasingStyle.Quad) end)
			task.delay(1.45, function() rayPool.put(f) end)
		end
		-- Celestial: a full-panel white-cyan flash and a beam of light down through the card
		local cflash = frame(panel, { Name = "CelestialFlash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, Visible = false, ZIndex = Z + 60 })
		corner(cflash, 29)
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.6, hex("D6FAFF")), ColorSequenceKeypoint.new(1, RAR.CELESTIAL) }) }, cflash)
		cflash.Active = false
		local beam = frame(ov, { Name = "Beam", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0, 40, 1, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 1, Visible = false, ZIndex = 53 })
		new("UIGradient", { Rotation = 0, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, RAR.CELESTIAL), ColorSequenceKeypoint.new(0.5, WHITE), ColorSequenceKeypoint.new(1, RAR.CELESTIAL) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.5), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(0.7, 0.5), NumberSequenceKeypoint.new(1, 1) }) }, beam)
		local beamCore = frame(beam, { Name = "Core", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0.25, 0, 1, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 54 })
		function celestialFx(p, s)
			cflash.Visible = true cflash.BackgroundTransparency = 0.05
			tween(cflash, 0.7, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(0.72, function() cflash.Visible = false end)
			beam.Position = UDim2.fromOffset(p.X, 0) beam.Size = UDim2.new(0, 20 * s, 1, 0) beam.BackgroundTransparency = 0 beamCore.BackgroundTransparency = 0.1 beam.Visible = true
			tween(beam, 0.25, { Size = UDim2.new(0, 150 * s, 1, 0) }, Enum.EasingStyle.Quad)
			task.delay(0.3, function()
				tween(beam, 0.9, { BackgroundTransparency = 1, Size = UDim2.new(0, 60 * s, 1, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				tween(beamCore, 0.9, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end)
			task.delay(1.25, function() beam.Visible = false end)
		end
	end
	local cardFlashes = {}
	local flyPool = mkPool(10, function()
		local l = new("TextLabel", { Name = "FlyUp", BackgroundTransparency = 1, Font = FONT, Text = "", AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, ZIndex = 58 }, ov)
		new("UIStroke", { Thickness = 3, Color = WHITE, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, l)
		return l
	end)
	local function flyUp(e, p, s)
		local r = e.r
		local word
		if r.type == "cash" then word = "+" .. fmt(r.amt or 0)
		elseif r.type == "rolls" then word = "+" .. fmt(r.amt or 0) .. ((r.amt or 0) == 1 and " Roll" or " Rolls")
		elseif r.type == "potion" then word = "+" .. (POTION_NAME[r.id] or "") .. " Potion"
		else word = string.upper(r.kit or "") end
		local l = flyPool.get()
		if not l then return end
		local st = l:FindFirstChildOfClass("UIStroke")
		l.Text = word l.TextSize = math.floor(30 * s + 0.5) l.TextColor3 = (r.type == "cash") and C.teal or e.accent l.TextTransparency = 0
		l.Position = UDim2.fromOffset(p.X, p.Y) l.Size = UDim2.fromOffset(240 * s, 44 * s) l.Visible = true
		st.Thickness = 3 * s st.Transparency = 0
		local up = p - Vector2.new(0, 46 * s)
		tween(l, 0.25, { Position = UDim2.fromOffset(up.X, up.Y) }, Enum.EasingStyle.Back)
		if r.type == "cash" then
			local target = bal.AbsolutePosition + bal.AbsoluteSize / 2
			task.delay(0.35, function()
				tween(l, 0.45, { Position = UDim2.fromOffset(target.X, target.Y), TextSize = math.floor(18 * s + 0.5) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				tween(st, 0.45, { Transparency = 0.6 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end)
			task.delay(0.8, function()
				flyPool.put(l)
				balSc.Scale = 1.12
				tween(balSc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
				setBal()
			end)
		else
			task.delay(0.35, function()
				tween(l, 0.6, { Position = UDim2.fromOffset(up.X, up.Y - 50 * s), TextTransparency = 1 }, Enum.EasingStyle.Quad)
				tween(st, 0.6, { Transparency = 1 }, Enum.EasingStyle.Quad)
			end)
			task.delay(1, function() flyPool.put(l) end)
		end
	end
	local celebrated = 0
	-- one claim: the card pops; Rare+ adds a ring, Epic+ sparkles, Legendary+ the screen-edge glow + rays + a bigger confetti
	-- burst, Celestial a full-panel flash + a beam. screen = false (claim-all cascade) keeps the screen-wide effects for one card.
	local function celebrate(e, screen)
		if not e then return end
		paint(e)
		if K.reduced() then return end
		local lv = RLEVEL[e.rar] or 1
		e.sc.Scale = 1.1 + lv * 0.02
		tween(e.sc, 0.32, { Scale = 1 }, Enum.EasingStyle.Back)
		local fl = cardFlashes[e]
		if not fl then
			fl = frame(e.face, { Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = e.accent, BackgroundTransparency = 1, ZIndex = Z + 12 })
			corner(fl, 18)
			cardFlashes[e] = fl
		end
		fl.BackgroundTransparency = 0.5
		tween(fl, 0.4, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
		e.check.Size = UDim2.fromOffset(10, 10)
		tween(e.check, 0.3, { Size = UDim2.fromOffset(48, 48) }, Enum.EasingStyle.Back)
		pcall(function()
			local p = e.inner.AbsolutePosition + e.inner.AbsoluteSize / 2
			local s = k()
			celebrated += 1
			local my = celebrated
			task.delay(1.2, function() if celebrated == my then celebrated = 0 end end)
			local big = (screen ~= false) and lv >= 4
			confetti(p, s, big and 44 or (celebrated <= 1 and (12 + lv * 3) or 8), e.accent, big and 1.6 or 1)
			if lv >= 2 then ringAt(p, s, e.accent, L.cw * (1.3 + lv * 0.1), 0.45) end
			if lv >= 3 then sparkles(p, s, e.accent, 6 + lv, 64 + lv * 6) end
			if big then
				edgeGlow(e.accent, 1.1)
				rays(p, s, lerp(e.accent, WHITE, 0.25), 300 + lv * 30)
				ringAt(p, s, WHITE, L.cw * 2.4, 0.7, 4)
				K.sfx(lv >= 5 and "Rare" or "Success", 0.5)
			end
			if (screen ~= false) and lv >= 6 then celestialFx(p, s) end
			flyUp(e, p, s)
		end)
	end

	-- a mouse drag on the track must not also count as a tap on the card under it
	local dragEndAt, dragMoved = 0, false
	local dragHeld = false
	local function dragJustEnded() return dragMoved and (dragHeld or (os.clock() - dragEndAt) < 0.25) end
-- ===== remotes (the same calls as the old view) =====
	local buyEv = RS:FindFirstChild("BattlePassPurchase")
	local function tryBuy()
		if premium() then ctx.toast("Your Premium pass is active!") return end
		if GPID <= 0 then ctx.toast("Premium unlocks soon!") return end
		buyEv = buyEv or RS:FindFirstChild("BattlePassPurchase")
		if buyEv then buyEv:FireServer() end
	end
	local goFirst, curFirst -- the track scroller (defined with the scrolling code below)
	local claimEv = RS:FindFirstChild("BattlePassClaim")
	local claimAllEv = RS:FindFirstChild("BattlePassClaimAll")
	local claimedEv = RS:FindFirstChild("BattlePassClaimed")
	local pending = {}
	local function claimOne(e)
		claimEv = claimEv or RS:FindFirstChild("BattlePassClaim")
		if not claimEv then ctx.toast("Try again in a moment!") shake(e) return end
		claimEv:FireServer(e.track, e.t)
		K.sfx("Claim", 0.5)
		tween(e.sc, 0.07, { Scale = 0.92 })
		task.delay(0.08, function() tween(e.sc, 0.14, { Scale = 1 }, Enum.EasingStyle.Back) end)
		e.pillT.Text = "..."
		local key = e.track .. e.t
		pending[key] = os.clock()
		task.delay(2, function()
			if pending[key] and not claimed(e.track, e.t) then pending[key] = nil shake(e) paint(e) ctx.toast("Try again!") end
		end)
		if not (claimedEv or RS:FindFirstChild("BattlePassClaimed")) then
			local _, big, small = look(e.r)
			celebrate(e) ctx.toast(big .. " " .. small)
		end
	end
	-- ===== v787 REWARD INSPECT: a tap (not a drag) on a card opens a big popup above the panel =====
	local openInspect, closeInspect
	do
		local IW2, IH2 = 700, 448 -- v792: bigger, readable on a phone
		local insp = frame(pop, { Name = "Inspect", Position = UDim2.fromOffset(-1600, -1600), Size = UDim2.new(1, 3200, 1, 3200), BackgroundColor3 = C.navy, BackgroundTransparency = 1, Visible = false, ZIndex = 80 })
		local inspBack = hit(insp, "InspBack", 80)
		local iCard = frame(insp, { Name = "Card", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(IW2, IH2), BackgroundColor3 = WHITE, ZIndex = 82 })
		corner(iCard, 30)
		local iEdge = stroke(iCard, 4, C.gold)
		local iScale = new("UIScale", { Scale = 1 }, iCard)
		local iCatch = hit(iCard, "CardCatch", 82) -- a tap on the card itself does not close it
		-- v799: the rarity glow is two soft rings OUTSIDE the edge (a filled child frame tinted the whole card in v797)
		local iHalo = frame(iCard, { Name = "Halo", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 14, 1, 14), BackgroundTransparency = 1, ZIndex = 81 })
		corner(iHalo, 37)
		local iHaloS = stroke(iHalo, 7, C.gold, 0.45)
		local iHalo2 = frame(iCard, { Name = "Halo2", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 30, 1, 30), BackgroundTransparency = 1, ZIndex = 81 })
		corner(iHalo2, 45)
		local iHaloS2 = stroke(iHalo2, 8, C.gold, 0.78)
		local iShadow = frame(iCard, { Name = "Shadow", Position = UDim2.fromOffset(0, 10), Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.navy, BackgroundTransparency = 0.8, ZIndex = 81 })
		corner(iShadow, 30)
		iShadow.Visible = false -- v799: a child frame draws OVER the card (it tinted the popup navy)
		local iBand = frame(iCard, { Name = "Band", Size = UDim2.new(1, 0, 0, 64), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = 83 })
		corner(iBand, 30)
		local iBandG = grad(iBand, C.sky, C.skyD, 0)
		local iBandCut = frame(iBand, { Name = "Cut", Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = WHITE, ZIndex = 83 })
		local iBandCutG = grad(iBandCut, C.sky, C.skyD, 0)
		shine(iBand, 84, 1.3, 2.2, 20)
		local iTop = text(iBand, { name = "Top", text = "", x = 30, y = 0, w = 560, h = 64, size = 28, color = WHITE, alignX = Enum.TextXAlignment.Left, z = 86, outline = C.skyD, outlineW = 2 })
		local iTopS = iTop:FindFirstChildOfClass("UIStroke")
		local iX = frame(iCard, { Name = "X", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(IW2 - 36, 32), Size = UDim2.fromOffset(44, 44), BackgroundColor3 = WHITE, ZIndex = 88 })
		corner(iX, 999) stroke(iX, 2.5, hex("E1E7F0"))
		local iXSc = new("UIScale", { Scale = 1 }, iX)
		text(iX, { name = "T", text = "X", x = 0, y = -1, w = 44, h = 44, size = 26, color = C.slate, z = 89 })
		local iXHit = hit(iX, "Hit", 90)
		-- the icon stage (left)
		local stage = frame(iCard, { Name = "Stage", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(176, 252), Size = UDim2.fromOffset(260, 260), ZIndex = 83 })
		local iRays = img(stage, RAYS, { Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(330, 330), ImageTransparency = 0.5, ZIndex = 83 })
		local iGlow = frame(stage, { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(250, 250), BackgroundColor3 = C.gold, ZIndex = 84 })
		corner(iGlow, 999)
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.6, 0.78), NumberSequenceKeypoint.new(1, 1) }) }, iGlow)
		local iDisc = frame(stage, { Name = "Disc", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(186, 186), BackgroundColor3 = WHITE, ZIndex = 85 })
		corner(iDisc, 999)
		local iDiscS = stroke(iDisc, 5, C.gold)
		local iBob = frame(stage, { Name = "Bob", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 86 })
		local iIcon = img(iBob, "", { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(160, 160), ZIndex = 87 })
		local iVPHold = frame(iBob, { Name = "Seraph3D", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromOffset(250, 270), Visible = false, ZIndex = 87 })
		local iLetter = text(iBob, { name = "Letter", text = "", x = 80, y = 80, w = 100, h = 100, size = 60, color = C.gold, z = 88 })
		-- the words (right)
		local RX, RW = 334, IW2 - 334 - 40
		local iName = text(iCard, { name = "Name", text = "", x = RX, y = 84, w = RW, h = 52, size = 44, color = C.navy, alignX = Enum.TextXAlignment.Left, z = 86 })
		local iRar = text(iCard, { name = "Rarity", text = "", x = RX, y = 136, w = RW, h = 32, size = 30, color = C.gold, alignX = Enum.TextXAlignment.Left, z = 86 })
		local iDesc = text(iCard, { name = "Desc", text = "", x = RX, y = 174, w = RW, h = 100, size = 25, color = C.slate, alignX = Enum.TextXAlignment.Left, alignY = Enum.TextYAlignment.Top, wrap = true, z = 86 })
		local iStat = frame(iCard, { Name = "Status", Position = UDim2.fromOffset(RX, 282), Size = UDim2.fromOffset(200, 46), BackgroundColor3 = C.teal, ZIndex = 86 })
		corner(iStat, 999)
		local iStatT = text(iStat, { name = "T", text = "", x = 0, y = -1, w = 200, h = 46, size = 26, color = WHITE, z = 87 })
		local iStatS = stroke(iStatT, 1.6, C.tealD) iStatS.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		local iSub = text(iCard, { name = "Sub", text = "", x = RX, y = 332, w = RW, h = 30, size = 24, color = C.navy, alignX = Enum.TextXAlignment.Left, z = 86 })
		-- v788: browse rewards without closing: < > step through this track's rewards
	local navTint = {}
	local function navBtn(side)
		-- v792: the arrows straddle the popup's own edge, filled in its accent colour, so they read as part of it
		local a = frame(iCard, { Name = side < 0 and "Prev" or "Next", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(side < 0 and 0 or IW2, IH2 / 2 + 20), Size = UDim2.fromOffset(62, 62),
			BackgroundColor3 = WHITE, ZIndex = 88 })
		corner(a, 999) stroke(a, 4, WHITE)
		local g = grad(a, C.sky, C.skyD, 90)
		local sc = new("UIScale", { Scale = 1 }, a)
		local ch = text(a, { name = "Chev", text = side < 0 and "<" or ">", x = side < 0 and -2 or 2, y = -3, w = 62, h = 62, size = 38, color = WHITE, z = 89, outline = C.skyD, outlineW = 2 })
		table.insert(navTint, { g = g, s = ch:FindFirstChildOfClass("UIStroke") })
		local b = hit(a, "Hit", 90)
		b.Size = UDim2.new(1, 16, 1, 16) b.Position = UDim2.fromOffset(-8, -8)
		if not touchOnly then
			b.MouseEnter:Connect(function() tween(sc, 0.1, { Scale = 1.12 }, Enum.EasingStyle.Back) end)
			b.MouseLeave:Connect(function() tween(sc, 0.1, { Scale = 1 }) end)
		end
		return b, sc
	end
	local iPrev, iPrevSc = navBtn(-1)
	local iNext, iNextSc = navBtn(1)
	local iClaim = button(iCard, "InspectClaim", RX, IH2 - 84, RW, 62, "CLAIM", 30, 88, "sky")
		local iBuy = button(iCard, "InspectPremium", RX, IH2 - 84, RW, 62, "GET PREMIUM", 26, 88, "gold")
		local inspE, iSpin
		local iVP = {}
		local function buildInspectRig()
			if iVP.vf then return true end
			local f = RS:FindFirstChild("BPPreview")
			local srcM = f and f:FindFirstChild("Seraph")
			if not srcM then return false end
			local ok = pcall(function()
				local vf = new("ViewportFrame", { Name = "VF", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(205, 215, 235),
					LightColor = WHITE, LightDirection = Vector3.new(-1, -1.2, -0.6), ZIndex = 87 }, iVPHold)
				local wm = new("WorldModel", {}, vf)
				local m = srcM:Clone()
				for _, d in ipairs(m:GetDescendants()) do
					if d:IsA("BaseScript") or d:IsA("ModuleScript") then d:Destroy() elseif d:IsA("BasePart") then d.Anchored = true end
				end
				m.Parent = wm
				local root = m.PrimaryPart or m:FindFirstChild("HumanoidRootPart")
				local rot = root and (root.CFrame - root.CFrame.Position) or CFrame.new()
				m:PivotTo(CFrame.new() * rot:Inverse() * (m:GetPivot() - m:GetPivot().Position))
				local bcf, bsize = m:GetBoundingBox()
				iVP.base = m:GetPivot() - bcf.Position
				iVP.model = m
				local cam = new("Camera", { FieldOfView = 30 }, vf)
				vf.CurrentCamera = cam
				local hgt = math.max(bsize.Y, bsize.X * 0.8, 4)
				local dd = (hgt / 2 * 1.12) / math.tan(math.rad(15))
				iVP.cam = cam
				iVP.camRel = CFrame.lookAt(Vector3.new(0, hgt * 0.02, -dd), Vector3.new(0, -hgt * 0.02, 0))
				cam.CFrame = iVP.camRel
				m:PivotTo(iVP.base)
				iVP.vf = vf
			end)
			return ok and iVP.vf ~= nil
		end
		local function statusOf(e)
			local s = (hold[e] and "claimable") or claimState(e.track, e.t)
			if s == "claimable" then return "Claimable!", C.sky, hex("2569BF"), "Tap CLAIM to collect it now." end
			if s == "claimed" then return "Claimed", C.teal, C.tealD, "Already in your inventory." end
			if s == "premium" or s == "premium_ready" then
				local sub = (s == "premium_ready") and "You reached this tier. Premium claims it." or (fmt(math.max(0, BP:xpToReach(e.t) - xpNow())) .. " XP to Tier " .. e.t .. ", plus Premium.")
				return "Locked: needs Premium", C.gold, hex("B4700E"), sub
			end
			return "Reach Tier " .. e.t, hex("9AA6BF"), hex("6F7C97"), fmt(math.max(0, BP:xpToReach(e.t) - xpNow())) .. " XP to go."
		end
		local function fillInspect(e)
			local r = e.r
			local col = e.accent
			local rar = e.rar
			iEdge.Color = col
			iHaloS.Color = col iHaloS2.Color = col
			local c0, c1 = lerp(col, WHITE, 0.12), lerp(col, C.navy, 0.15)
			iBandG.Color = ColorSequence.new(c0, c1) iBandCutG.Color = ColorSequence.new(c0, c1)
			for _, n in ipairs(navTint) do n.g.Color = ColorSequence.new(c0, c1) if n.s then n.s.Color = lerp(col, C.navy, 0.45) end end
			iTopS.Color = lerp(col, C.navy, 0.45)
			iTop.Text = "TIER " .. e.t .. "  " .. (e.track == "Free" and "FREE" or "PREMIUM") .. " REWARD"
			iRays.ImageColor3 = col
			iGlow.BackgroundColor3 = col
			iDisc.BackgroundColor3 = lerp(col, WHITE, 0.82) iDiscS.Color = col
			local name
			if r.type == "cash" then name = "+" .. fmt(r.amt or 0) .. " Cash"
			elseif r.type == "rolls" then name = "+" .. fmt(r.amt or 0) .. ((r.amt or 0) == 1 and " Roll" or " Rolls")
			elseif r.type == "potion" then name = (POTION_NAME[r.id] or "") .. " Potion" .. (((r.amount or 1) > 1) and (" x" .. r.amount) or "")
			elseif r.type == "kit" then name = string.upper(r.kit or r.name or "")
			else name = r.name or "Reward" end
			iName.Text = name fitText(iName, 44, 26, RW)
			iRar.Text = (RNAME[rar] or "") .. ((r.type == "kit") and " Blessing" or "")
			iRar.TextColor3 = lerp(col, C.navy, 0.18)
			local d = desc(r)
			if r.type == "kit" then d = (KITDESC[r.kit] or "A new blessing.") end
			-- v793: the name is already in big letters above, so the description does not repeat it
			if r.type == "potion" then d = POTION_DESC[r.id] or d
			elseif r.type == "cash" then d = "Cash to spend in the Shop."
			elseif r.type == "rolls" then d = ((r.amt or 0) == 1 and "A roll" or "Rolls") .. " for the blessing machine." end
			iDesc.Text = d
			do -- v792: biggest size (25..18) whose wrapped text fits the box
				local TS = game:GetService("TextService")
				local s, h = 25, 100
				while true do
					local ok, v = pcall(function() return TS:GetTextSize(d, s, FONT, Vector2.new(RW, 1000)) end)
					if not ok then h = 100 break end
					h = v.Y
					if h <= 100 or s <= 18 then break end
					s -= 1
				end
				iDesc.TextSize = s
				-- v799: the status pill and sub line sit right under the description (no big empty gap)
				local sy = math.clamp(174 + math.min(h, 100) + 16, 226, 282)
				iStat.Position = UDim2.fromOffset(RX, sy)
				iSub.Position = UDim2.fromOffset(RX, sy + 52)
			end
			local icon = look(r)
			local seraph = (r.type == "kit" and r.kit == "Seraph") and buildInspectRig()
			iVPHold.Visible = seraph and true or false
			iIcon.Visible = not seraph
			iIcon.Image = icon or ""
			iIcon.Size = (r.type == "kit") and UDim2.fromOffset(170, 170) or UDim2.fromOffset(160, 160)
			iLetter.Visible = (not seraph) and (icon == nil or icon == "")
			iLetter.Text = string.sub(name, 1, 1) iLetter.TextColor3 = col
			local st, sc0, sc1, sub = statusOf(e)
			iStatT.Text = st
			iStat.BackgroundColor3 = sc0 iStatS.Color = sc1
			local w = math.min(K.textW(st, 26) + 44, RW)
			iStat.Size = UDim2.fromOffset(w, 46) iStatT.Size = UDim2.fromOffset(w, 46)
			iSub.Text = sub fitText(iSub, 24, 16, RW)
			local s = (hold[e] and "claimable") or claimState(e.track, e.t)
			iClaim.wrap.Visible = (s == "claimable")
			iBuy.wrap.Visible = (s == "premium" or s == "premium_ready") and GPID > 0
			if iBuy.wrap.Visible then iBuy.set(priceTxt ~= "" and ("GET PREMIUM  " .. priceTxt .. " R$") or "GET PREMIUM") end
		end
		local function iSpinOn(on)
			if iSpin then iSpin:Disconnect() iSpin = nil end
			if not on or K.reduced() then return end
			local t0, ang = os.clock(), 0
			iSpin = RunService.Heartbeat:Connect(function(dt)
				iRays.Rotation = (iRays.Rotation + dt * 14) % 360
				local bob = math.sin((os.clock() - t0) * 6.28 / 2.4)
				iBob.Position = UDim2.new(0.5, 0, 0.5, bob * 5)
				if iVPHold.Visible and iVP.model and iVP.base then
					ang = (ang + dt * math.rad(40)) % (math.pi * 2)
					local o = nearO()
					if iVP.cam and iVP.camRel then iVP.cam.CFrame = o * iVP.camRel end
					iVP.model:PivotTo(o * CFrame.new(0, bob * 0.15, 0) * CFrame.Angles(0, ang, 0) * iVP.base)
				end
			end)
		end
		function closeInspect()
			if not insp.Visible then return end
			inspE = nil
			iSpinOn(false)
			if K.reduced() then insp.Visible = false return end
			tween(iScale, 0.12, { Scale = 0.88 }, Enum.EasingStyle.Quad)
			tween(insp, 0.12, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
			task.delay(0.13, function() if not inspE then insp.Visible = false end end)
		end
		function openInspect(e)
			inspE = e
			fillInspect(e)
			insp.Visible = true
			K.sfx("PanelOpen", 0.35)
			if K.reduced() then insp.BackgroundTransparency = 0.32 iScale.Scale = 1
			else
				insp.BackgroundTransparency = 1 tween(insp, 0.18, { BackgroundTransparency = 0.32 }, Enum.EasingStyle.Quad)
				iScale.Scale = 0.6 tween(iScale, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
			end
			iSpinOn(true)
		end
		onInspectChanged = function() if insp.Visible and inspE then fillInspect(inspE) end end
		inspBack.Activated:Connect(function() K.sfx("Click", 0.3) closeInspect() end)
		iXHit.Activated:Connect(function() K.sfx("Click", 0.3) closeInspect() end)
		if not touchOnly then
			iXHit.MouseEnter:Connect(function() tween(iXSc, 0.1, { Scale = 1.12 }, Enum.EasingStyle.Back) end)
			iXHit.MouseLeave:Connect(function() tween(iXSc, 0.1, { Scale = 1 }) end)
		end
		iClaim.btn.Activated:Connect(function()
			local e = inspE
			if not e then return end
			if claimState(e.track, e.t) ~= "claimable" then fillInspect(e) return end
			closeInspect()
			task.delay(0.1, function() claimOne(e) end)
		end)
		iBuy.btn.Activated:Connect(function() K.sfx("Click", 0.4) tryBuy() end)
	local function step(dir, sc)
		local e = inspE
		if not e then return end
		local t = e.t
		for _ = 1, TIERS do
			t = ((t - 1 + dir) % TIERS) + 1
			local n = slots[e.track][t]
			if n then
				inspE = n
				fillInspect(n)
				K.sfx("Click", 0.3)
				if not K.reduced() then
					iScale.Scale = 0.94 tween(iScale, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
					sc.Scale = 0.85 tween(sc, 0.16, { Scale = 1 }, Enum.EasingStyle.Back)
				end
				if t < curFirst() or t > curFirst() + L.cols - 1 then goFirst(t - 2, true) end
				return
			end
		end
	end
	iPrev.Activated:Connect(function() step(-1, iPrevSc) end)
	iNext.Activated:Connect(function() step(1, iNextSc) end)
		local _ = iCatch
	end

	local function tapSlot(e)
		K.sfx("Click", 0.4)
		openInspect(e)
	end
	local function tapPill(e)
		if claimState(e.track, e.t) == "claimable" then claimOne(e) else tapSlot(e) end
	end
	for _, track in ipairs({ "Free", "Premium" }) do
		for t = 1, TIERS do
			local e = slots[track][t]
			if e then
				e.btn.Activated:Connect(function() if dragJustEnded() then return end tapSlot(e) end)
				e.pillHit.Activated:Connect(function() if dragJustEnded() then return end tapPill(e) end)
			end
		end
	end
	local function summary(list)
		local cash, rolls, pots, items = 0, 0, 0, {}
		local potIds, potKinds, potOne = {}, 0, nil
		for _, it in ipairs(list) do
			local r = it.reward or BP:getReward(it.track, it.tier) or {}
			if it.dupe and it.dupe.cash then cash += it.dupe.cash
			elseif r.type == "cash" then cash += r.amt or 0
			elseif r.type == "rolls" then rolls += r.amt or 0
			elseif r.type == "potion" then pots += (r.amount or 1)
				if r.id and not potIds[r.id] then potIds[r.id] = true potKinds += 1 potOne = r.id end
			elseif r.type == "kit" then table.insert(items, string.upper(r.kit or "")) end
		end
		local parts = {}
		if cash > 0 then table.insert(parts, "+" .. fmt(cash) .. " Cash") end
		if rolls > 0 then table.insert(parts, "+" .. fmt(rolls) .. (rolls == 1 and " Roll" or " Rolls")) end
		if pots > 0 then
			local nm = (potKinds == 1 and potOne and POTION_NAME[potOne]) or nil
			if nm and nm ~= "" then table.insert(parts, (pots == 1 and "" or (pots .. " ")) .. nm .. (pots == 1 and " Potion" or " Potions"))
			else table.insert(parts, pots .. (pots == 1 and " Potion" or " Potions")) end
		end
		for _, s in ipairs(items) do table.insert(parts, s) end
		return table.concat(parts, ", ")
	end
	local holdToken = 0
	local function releaseHolds() holdToken += 1 for e in pairs(hold) do hold[e] = nil end end
	local STEP = 0.17
	local function onClaimed(list)
		if type(list) ~= "table" or #list == 0 then return end
		table.sort(list, function(a, b) if a.tier ~= b.tier then return (a.tier or 0) < (b.tier or 0) end return a.track == "Free" end)
		local kitReveal
		local order = {}
		for _, it in ipairs(list) do
			pending[(it.track or "") .. tostring(it.tier)] = nil
			local e = slots[it.track] and slots[it.track][it.tier]
			if e then table.insert(order, e) end
			local r = it.reward or (e and e.r)
			if r and r.type == "kit" and not it.dupe then
				if not kitReveal or it.featured then kitReveal = { kit = r.kit, rarity = r.rarity } end
			end
		end
		local msg
		if #list > 1 then
			-- CLAIM ALL: one server call already claimed everything; now the cards pop one after another (chained cascade),
			-- the track follows along, the rarest card gets the screen-wide effect, then one summary toast.
			local top, topLv = nil, 0
			for _, e in ipairs(order) do local lv = RLEVEL[e.rar] or 1 if lv > topLv then top, topLv = e, lv end end
			holdToken += 1
			local myTok = holdToken
			for _, e in ipairs(order) do hold[e] = true end
			if gui.Enabled and order[1] then goFirst(order[1].t - 1, true) end
			for i, e in ipairs(order) do
				task.delay((i - 1) * STEP, function()
					if myTok ~= holdToken then return end
					hold[e] = nil
					if not gui.Enabled then return end
					local lastVis = curFirst() + L.cols - 1
					if e.t > lastVis then goFirst(e.t - L.cols + 2, true) end
					celebrate(e, e == top)
					K.sfx("Click", 0.25 + math.min(i, 12) * 0.02)
				end)
			end
			local total = #order * STEP
			task.delay(total + 0.25, function()
				if myTok == holdToken then releaseHolds() end
				ctx.toast("Claimed " .. #list .. " rewards: " .. summary(list))
				K.sfx("Claim", 0.6)
				refresh()
			end)
			if kitReveal and gui.Enabled then task.delay(total + 0.9, function() reveal(kitReveal.kit, kitReveal.rarity) end) end
		else
			msg = "Claimed: " .. summary(list)
			for _, it in ipairs(list) do if it.dupe and it.dupe.kit then msg ..= " (you own " .. it.dupe.kit .. ")" break end end
			if order[1] then hold[order[1]] = nil end
			if order[1] and gui.Enabled then celebrate(order[1]) end
			ctx.toast(msg)
			K.sfx("Claim", 0.6)
			if kitReveal and gui.Enabled then task.delay(0.6, function() reveal(kitReveal.kit, kitReveal.rarity) end) end
		end
		task.defer(refresh)
		if onInspectChanged then task.defer(onInspectChanged) end
	end
	local function bindClaimed(ev) if ev and ev:IsA("RemoteEvent") then claimedEv = ev ev.OnClientEvent:Connect(onClaimed) end end
	if claimedEv then bindClaimed(claimedEv) else task.spawn(function() bindClaimed(RS:WaitForChild("BattlePassClaimed", 30)) end) end
	local caBusy = 0
	ca.btn.Activated:Connect(function()
		if os.clock() < caBusy then return end
		local ready = BP:claimable(function(n) return pl:GetAttribute(n) end)
		if #ready == 0 then ctx.toast("Nothing to claim yet. Play rounds to earn XP!") K.sfx("Click", 0.4) return end
		caBusy = os.clock() + 2.1
		claimAllEv = claimAllEv or RS:FindFirstChild("BattlePassClaimAll")
		if claimAllEv then
			holdToken += 1
			local myTok = holdToken
			for _, it in ipairs(ready) do local e = slots[it.track] and slots[it.track][it.tier] if e then hold[e] = true end end
			task.delay(3, function() if myTok == holdToken then releaseHolds() refresh() end end)
			K.sfx("Whoosh", 0.4)
			claimAllEv:FireServer()
		else
			claimEv = claimEv or RS:FindFirstChild("BattlePassClaim")
			for i, it in ipairs(ready) do task.delay(0.3 * (i - 1), function() if claimEv then claimEv:FireServer(it.track, it.tier) end end) end
			caBusy = os.clock() + 0.3 * #ready + 0.2
		end
	end)
	pb.btn.Activated:Connect(function() K.sfx("Click", 0.4) tryBuy() end)
	if feat then
		feat.btn.btn.Activated:Connect(function()
			local s = claimState("Premium", TIERS)
			if not premium() then tryBuy() return end
			if s == "claimable" then claimOne(slots.Premium[TIERS]) return end
			if s == "claimed" then
				if pl:GetAttribute("CurrentKit") == "Seraph" then ctx.toast("Seraph is equipped!") return end
				if pl:GetAttribute("InRound") == true then ctx.toast("Equip Seraph in the lobby!") return end
				local ev = RS:FindFirstChild("SelectKit")
				if ev then ev:FireServer("Seraph") K.sfx("Equip", 0.6) ctx.toast("Seraph equipped!") end
				return
			end
			ctx.toast("Reach Tier " .. TIERS .. " to claim SERAPH!")
		end)
	end

	
	-- ===== scrolling: whole cards, snaps to a column; PC = mouse drag + wheel, touch = native swipe =====
	-- CanvasPosition is in on-screen pixels (it ignores the panel's UIScale), so design offsets are converted with k
	local function maxCanvas() return math.max(0, (CANVAS_W - L.scW) * k()) end
	local maxFirst = TIERS - L.cols + 1
	local function colPos(first) return math.clamp((math.clamp(first, 1, maxFirst) - 1) * L.pitch * k(), 0, maxCanvas()) end
	local snapping = false
	local snapTw
	function goFirst(first, animate)
		local x = colPos(first)
		if snapTw then pcall(function() snapTw:Cancel() end) snapTw = nil end
		if animate and not K.reduced() then
			snapping = true
			snapTw = tween(scroll, 0.3, { CanvasPosition = Vector2.new(x, 0) }, Enum.EasingStyle.Quad)
			task.delay(0.32, function() snapping = false end)
		else scroll.CanvasPosition = Vector2.new(x, 0) end
	end
	function curFirst() return math.floor(scroll.CanvasPosition.X / (L.pitch * k()) + 0.5) + 1 end
	local function firstReady()
		local ready = BP:claimable(function(n) return pl:GetAttribute(n) end)
		local best
		for _, it in ipairs(ready) do if not best or it.tier < best then best = it.tier end end
		return best
	end
	local function arrow(side)
		local size = 40
		local ax = side < 0 and (L.tagX + (L.tagW - size) / 2) or (L.scX + L.scW + (46 - size) / 2)
		local a = frame(area, { Name = side < 0 and "ArrowL" or "ArrowR", Position = UDim2.fromOffset(ax, lineY - size / 2), Size = UDim2.fromOffset(size, size), BackgroundColor3 = WHITE, ZIndex = Z + 34 })
		corner(a, 999) stroke(a, 2, C.line)
		local sc = new("UIScale", { Scale = 1 }, a)
		text(a, { name = "Chev", text = side < 0 and "<" or ">", x = 0, y = -2, w = size, h = size, size = 27, color = C.sky, z = Z + 35 })
		local b = hit(a, "Hit", Z + 36)
		if not touchOnly then
			b.MouseEnter:Connect(function() tween(sc, 0.1, { Scale = 1.12 }, Enum.EasingStyle.Back) end)
			b.MouseLeave:Connect(function() tween(sc, 0.1, { Scale = 1 }) end)
		end
		b.MouseButton1Down:Connect(function() tween(sc, 0.06, { Scale = 0.88 }) end)
		b.Activated:Connect(function()
			K.sfx("Click", 0.35)
			tween(sc, 0.14, { Scale = 1 }, Enum.EasingStyle.Back)
			goFirst(curFirst() + side * 4, true)
		end)
		return a
	end
	local arL, arR = arrow(-1), arrow(1)
	local function arrows()
		arL.Visible = scroll.CanvasPosition.X > 3
		arR.Visible = scroll.CanvasPosition.X < maxCanvas() - 3
		-- v787 mini map: the highlight shows which 8 tiers are on screen
		local f = scroll.CanvasPosition.X / (L.pitch * k())
		mapView.Position = UDim2.fromOffset(mapX0 - 14 + f * MAPP, mapY)
	end
	-- v787 mini map: tap a dot to scroll the track there (that tier lands third from the left)
	for t = 1, TIERS do
		local m = mapDots[t]
		m.btn.Activated:Connect(function()
			K.sfx("Click", 0.35)
			goFirst(t - 2, true)
			local b = badges[t]
			if b and not K.reduced() then
				local base = b.sc.Scale
				b.sc.Scale = base * 1.35
				task.delay(0.33, function() tween(b.sc, 0.25, { Scale = (t == tierNow()) and 1.15 or 1 }, Enum.EasingStyle.Back) end)
			end
			if not K.reduced() then m.dot.Size = UDim2.fromOffset(22, 22) task.delay(0.05, function() refresh() end) end
		end)
		if not touchOnly then
			m.btn.MouseEnter:Connect(function() m.ds.Thickness = 4 end)
			m.btn.MouseLeave:Connect(function() m.ds.Thickness = (t == tierNow()) and 3 or 2 end)
		end
	end
	-- v787 PREVIEW PREMIUM: the veils and locks lift for ~4 s, a gold sweep runs along the premium row, then it all comes back
	local pvSweep = frame(scroll, { Name = "PreviewSweep", Position = UDim2.fromOffset(4, L.premY), Size = UDim2.fromOffset(CANVAS_W - 8, L.bandH), BackgroundColor3 = C.goldL, Visible = false, ZIndex = Z + 30 })
	corner(pvSweep, 18)
	local pvG = new("UIGradient", { Rotation = 0, Offset = Vector2.new(-1, 0), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1),
		NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1) }) }, pvSweep)
	pvSweep.Active = false
	local pvToken = 0
	pv.btn.Activated:Connect(function()
		if premium() then return end
		pvToken += 1
		local my = pvToken
		previewUntil = os.clock() + 4
		K.sfx("Rare", 0.35)
		refresh()
		if not K.reduced() then
			pvSweep.Visible = true pvG.Offset = Vector2.new(-1, 0)
			tween(pvG, 1.1, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
			task.delay(1.15, function() if my == pvToken then pvSweep.Visible = false end end)
			for t = 1, TIERS do
				local e = slots.Premium[t]
				if e then e.sc.Scale = 0.94 task.delay(0.02 * ((t - curFirst()) % TIERS), function() tween(e.sc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back) end) end
			end
		end
		for i = 4, 1, -1 do
			task.delay(4 - i, function() if my == pvToken then pv.set("PREVIEWING  " .. i) end end)
		end
		task.delay(4.05, function()
			if my ~= pvToken then return end
			previewUntil = 0
			pv.set("PREVIEW PREMIUM")
			if gui.Enabled then refresh() end
		end)
	end)
	local lastMove, dragging = 0, false
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		arrows()
		if snapping then return end
		lastMove = os.clock()
		local my = lastMove
		task.delay(0.3, function()
			if my ~= lastMove or snapping or dragging or not gui.Enabled then return end
			local want = colPos(curFirst())
			if math.abs(scroll.CanvasPosition.X - want) > 2 then goFirst(curFirst(), true) end
		end)
	end)
	-- drag (mouse or finger) anywhere on the track + mouse wheel; the frame's own scrolling is off so the two never fight
	local mDown, mStartX, mStartCanvas, mInput = false, 0, 0, nil
	local logged = false
	-- a press on the track itself or on any card starts a drag (GuiObject events, so no screen-space maths is needed)
	local function beginDrag(io)
		if not gui.Enabled then return end
		local ut = io.UserInputType
		if ut ~= Enum.UserInputType.MouseButton1 and ut ~= Enum.UserInputType.Touch then return end
		mDown, dragMoved, mInput = true, false, io
		mStartX, mStartCanvas = io.Position.X, scroll.CanvasPosition.X
		if not logged then logged = true print("[PassTrackView] drag ready (" .. ut.Name .. ")") end
		if snapTw then pcall(function() snapTw:Cancel() end) snapTw = nil snapping = false end
	end
	-- mouse wheel over the track or a card: two columns per notch
	local wheelAt = 0
	local function wheel(io)
		if not gui.Enabled or io.UserInputType ~= Enum.UserInputType.MouseWheel then return end
		if os.clock() - wheelAt < 0.05 then return end
		wheelAt = os.clock()
		local dir = (io.Position.Z > 0) and -1 or 1
		goFirst(curFirst() + dir * 2, true)
	end
	scroll.InputBegan:Connect(beginDrag)
	scroll.InputChanged:Connect(wheel)
	for _, track in ipairs({ "Free", "Premium" }) do
		for t = 1, TIERS do local e = slots[track][t] if e then e.btn.InputBegan:Connect(beginDrag) e.btn.InputChanged:Connect(wheel)
			e.pillHit.InputBegan:Connect(beginDrag) e.pillHit.InputChanged:Connect(wheel) end end
	end
	UIS.InputChanged:Connect(function(io)
		if not gui.Enabled then return end
		local ut = io.UserInputType
		if mDown and (ut == Enum.UserInputType.MouseMovement or (ut == Enum.UserInputType.Touch and io == mInput)) then
			local dx = io.Position.X - mStartX
			if math.abs(dx) > 6 then dragMoved = true dragging = true dragHeld = true end
			if dragMoved then scroll.CanvasPosition = Vector2.new(math.clamp(mStartCanvas - dx, 0, maxCanvas()), 0) end
		end
	end)
	UIS.InputEnded:Connect(function(io)
		local ut = io.UserInputType
		if not mDown or (ut ~= Enum.UserInputType.MouseButton1 and ut ~= Enum.UserInputType.Touch) then return end
		mDown = false
		dragHeld = false
		if dragMoved then
			dragEndAt = os.clock()
			dragging = false
			goFirst(curFirst(), true)
		end
	end)

	-- ===== open: scale + fade in (0.25 s, Back), cards cascade in, Seraph turns =====
	local function cascade()
		if K.reduced() then return end
		local first = math.clamp(curFirst(), 1, maxFirst)
		local n = 0
		for t = first, math.min(TIERS, first + L.cols - 1) do
			for _, track in ipairs({ "Free", "Premium" }) do
				local e = slots[track][t]
				if e then
					local d = 0.06 + n * 0.028
					n += 1
					e.sc.Scale = 0.6
					e.inner.Position = UDim2.new(0.5, 0, 0.5, 22)
					task.delay(d, function()
						tween(e.sc, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
						tween(e.inner, 0.28, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Back)
					end)
				end
			end
		end
	end
	local openTok = 0
	ctx.opts.onOpen = function()
		refresh()
		setBal()
		closeReveal()
		goFirst((firstReady() or tierNow()) - 1, false)
		task.defer(function()
			arrows()
			if K.reduced() then return end
			ctx.popScale.Scale = 0.82
			tween(ctx.popScale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
			fader.Visible = true
			fader.BackgroundTransparency = 0
			tween(fader, 0.25, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
			task.delay(0.27, function() fader.Visible = false end)
			cascade()
		end)
		spinOn(true)
		openTok += 1
		local my = openTok
		task.spawn(function() while my == openTok and gui.Enabled do task.wait(20) if my == openTok and gui.Enabled then setEnds() end end end)
	end
	ctx.opts.onClose = function() spinOn(false) mDown = false closeInspect() releaseHolds() openTok += 1 previewUntil = 0 pv.set("PREVIEW PREMIUM") end
	-- ===== PHONE LAYOUT (v Nov 9 phone pass 2; only when DeviceProfile says Phone) =====
	-- Before (844x390): the 1200x680 panel was height-bound at ~42 %: text 6 px, buttons 15 px, X 24 px.
	-- Now: the panel takes the full width (~68 %), is as tall as the screen allows, and the same content (same art, rows,
	-- positions) scrolls up/down inside it; text under 18 design px is raised to 18 (~12 px on screen); the tier-map dots and
	-- the inspect X get taller invisible tap areas. Remotes, claim / purchase code and data: untouched.
	if DP.IsPhone == true then (function() -- own function: this build function is near Luau's 200-register limit
		local CONTENT_H = IH
		local ps = new("ScrollingFrame", { Name = "PhoneScroll", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(1, 0, 0, CONTENT_H), ScrollBarThickness = 8,
			ScrollBarImageColor3 = C.faint, ScrollBarImageTransparency = 0.25, VerticalScrollBarInset = Enum.ScrollBarInset.None,
			ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, Selectable = false, ZIndex = 2 }, panel)
		for _, c in ipairs(panel:GetChildren()) do
			if c ~= ps and c:IsA("GuiObject") and c.Name ~= "ClickCatcher" then c.Parent = ps end
		end
		local function bump(d)
			if (d:IsA("TextLabel") or d:IsA("TextButton")) and not d.TextScaled and d.TextSize < 18 then d.TextSize = 18 end
		end
		for _, d in ipairs(ps:GetDescendants()) do bump(d) end
		ps.DescendantAdded:Connect(function(d) task.defer(bump, d) end)
		for _, m in pairs(mapDots) do if m.btn then m.btn.Size = UDim2.new(1, 0, 0, 64) m.btn.Position = UDim2.fromOffset(0, -17) end end
		for _, nm in ipairs({ "ArrowL", "ArrowR" }) do -- the track < > arrows: taller invisible tap area (40 -> 64 design px)
			local a = ps:FindFirstChild(nm, true)
			local hb = a and a:FindFirstChild("Hit")
			if hb then hb.AnchorPoint = Vector2.new(0.5, 0.5) hb.Position = UDim2.fromScale(0.5, 0.5) hb.Size = UDim2.fromScale(1.6, 1.6) end
		end
		pcall(function()
			local ix = pop.Inspect.Card.X.Hit
			ix.AnchorPoint = Vector2.new(0.5, 0.5) ix.Position = UDim2.fromScale(0.5, 0.5) ix.Size = UDim2.fromScale(1.6, 1.6)
		end)
		local tst = pop:FindFirstChild("Toast")
		if tst then tst.AnchorPoint = Vector2.new(0.5, 0) tst.Position = UDim2.new(0.5, 0, 0, 14) end
		local function phoneFill()
			local nh = ctx.fillHeight(400, L.H)
			ps.CanvasSize = UDim2.new(1, 0, 0, CONTENT_H)
			return nh
		end
		phoneFill()
		local prevOpen = ctx.opts.onOpen
		ctx.opts.onOpen = function(...)
			phoneFill()
			ps.CanvasPosition = Vector2.new(0, 0)
			if prevOpen then prevOpen(...) end
		end
	end)() end
	local lastTier = tierNow()
	pl:GetAttributeChangedSignal("BattlePassXP"):Connect(function()
		local before = lastTier
		lastTier = tierNow()
		if gui.Enabled then
			refresh()
			if lastTier > before then
				ctx.toast("TIER " .. lastTier .. " reached!") K.sfx("Success", 0.5)
				-- v790: tier-up burst on the badge (pooled FX)
				pcall(function()
					if K.reduced() then return end
					local p = tierDisc.AbsolutePosition + tierDisc.AbsoluteSize / 2
					local s = k()
					ringAt(p, s, C.gold, 220, 0.6, 6) ringAt(p, s, C.sky, 300, 0.8, 4)
					sparkles(p, s, C.gold, 10, 80)
					confetti(p, s, 26, C.gold, 1.2)
					local m = mapDots[lastTier]
					if m then ringAt(m.dot.AbsolutePosition + m.dot.AbsoluteSize / 2, s, C.gold, 70, 0.6, 4) end
					goFirst(lastTier - 2, true)
				end)
			end
		end
	end)
	pl:GetAttributeChangedSignal("BattlePassPremium"):Connect(function() if gui.Enabled then refresh() end end)
	pl:GetAttributeChangedSignal("CurrentKit"):Connect(function() if gui.Enabled then refresh() end end)
	pl.AttributeChanged:Connect(function(name)
		if type(name) == "string" and string.sub(name, 1, 3) == "BP_" and gui.Enabled then refresh() end
	end)
	refresh()
	ctx.ready()
end

local current
local function hook(g)
	if g and g.Name == "BattlePassUI" and g:IsA("ScreenGui") and g ~= current then
		current = g
		local ok, err = pcall(build, g)
		if not ok then warn("[PassTrackView] build failed: " .. tostring(err)) end
	end
end
hook(pg:FindFirstChild("BattlePassUI") or pg:WaitForChild("BattlePassUI", 60))
pg.ChildAdded:Connect(hook)
````

## s0481-part-1

Path: `StarterPlayer/StarterPlayerScripts/PhantomClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `a12ff7ad9e93d1db3a0bfcc04570d3b84047e36a8a9566872c36a0a1d32ab885`.

````lua
-- PhantomClient (Tab, SOP Test, Oct 23 2026, task 4bf8c332; Nov 9 2026 task 62f92cb9): PHANTOM's invisibility, his own view only.
-- PhantomServer hides him from everyone else; on HIS screen he stays a see-through ghost (60% see-through) so he knows he is invisible.
-- (Nov 9: the camera kick on start and the BOO shake + violet flash were removed with the rest of the old Phase Walk.)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local ev = RS:WaitForChild("PhantomEvent", 60)
if not ev then return end
local GHOST = 0.6 -- how see-through he looks to himself (0 = solid, 1 = gone)
local ghostConn, ghostChar = nil, nil
local function apply(char, d)
	if not (d:IsA("BasePart") or d:IsA("Decal") or d:IsA("Texture")) or d.Name == "HumanoidRootPart" then return end
	local orig = d:GetAttribute("SOPPhantomT") -- the server keeps each part's real transparency here while he is hidden
	if type(orig) ~= "number" then return end
	if d.Transparency >= 0.99 then d.Transparency = 1 - (1 - orig) * (1 - GHOST) end -- a part that is see-through by design stays so
end
local function ghostOn(char)
	ghostChar = char
	task.defer(function()
		if ghostChar ~= char then return end
		for _, d in ipairs(char:GetDescendants()) do apply(char, d) end
		if ghostConn then ghostConn:Disconnect() end
		ghostConn = char.DescendantAdded:Connect(function(d) task.delay(0.1, function() if ghostChar == char and char:GetAttribute("Phased") then apply(char, d) end end) end)
	end)
end
local function ghostOff()
	ghostChar = nil
	if ghostConn then ghostConn:Disconnect() ghostConn = nil end
end
ev.OnClientEvent:Connect(function(what, who)
	if who ~= player then return end
	if what == "on" and player.Character then
		ghostOn(player.Character)
		task.delay(0.12, function()
			local char = player.Character
			if char and char:GetAttribute("Phased") then for _, d in ipairs(char:GetDescendants()) do apply(char, d) end end
		end)
	elseif what == "off" then
		ghostOff()
	end
end)
````

## s0482-part-1

Path: `StarterPlayer/StarterPlayerScripts/PhoenixClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `45c066ab87e6e3607a90a868db9a7f13cee4e1c3a75103081774cc1ff22ea372`.

````lua
-- PhoenixClient (Tab, SOP Test, Oct 23 2026): the Phoenix's own side of "Phoenix Dive" (PhoenixServer).
-- * Sends where his camera looks while he is the Phoenix in a round (the dive goes to the pillar he's looking at; the server only
--   trusts it as a direction).
-- * Camera feel: an FOV kick on take-off and on the dive, a shake on every fire blast near you (anyone's, scaled by distance), and a
--   warm flash when you rise from the ashes. Looks only; KitAbilityUI / SOPActionHUD (the button + cooldown) are untouched.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local ev = RS:WaitForChild("PhoenixEvent", 30)
if not ev then return end
local cam = workspace.CurrentCamera

local aimSenderActive = true
script.Destroying:Connect(function() aimSenderActive = false end)
local function mine()
	return aimSenderActive and player:GetAttribute("CurrentKit") == "Phoenix" and player:GetAttribute("InRound") == true
end
task.spawn(function()
	local last, lastSentAt = nil, -math.huge
	while true do
		task.wait(0.12)
		if not aimSenderActive then return end
		if mine() then
			cam = workspace.CurrentCamera
			local v = cam and cam.CFrame.LookVector
			if v and (not last or (v - last).Magnitude > 0.02 or os.clock() - lastSentAt >= 0.3) then
				last = v
				lastSentAt = os.clock()
				pcall(function() ev:FireServer("aim", v) end)
			end
		else
			last = nil
		end
	end
end)

local baseFov
local fovTween
local function __sopMotionOff() -- v97x (Tab bug hunt, Nov 10): Settings > Camera Shake off / Reduced Motion = no camera shake or FOV kick here
	local p = game:GetService("Players").LocalPlayer
	return p ~= nil and (p:GetAttribute("ReducedMotion") == true or p:GetAttribute("CameraShake") == false)
end
local function kick(to, back, t)
	if __sopMotionOff() then return end
	cam = workspace.CurrentCamera
	if not cam then return end
	baseFov = baseFov or cam.FieldOfView
	if fovTween then fovTween:Cancel() end
	cam.FieldOfView = baseFov
	fovTween = TweenService:Create(cam, TweenInfo.new(t or 0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = baseFov + to })
	fovTween:Play()
	task.delay((t or 0.18) + (back or 0.25), function()
		if not cam then return end
		fovTween = TweenService:Create(cam, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { FieldOfView = baseFov })
		fovTween:Play()
		task.delay(0.5, function() baseFov = nil end)
	end)
end
local shaking = 0
local function shake(mag, dur)
	if __sopMotionOff() then return end
	shaking += 1
	local id = shaking
	local t0 = os.clock()
	local name = "PhoenixShake" .. id
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 3, function()
		local u = (os.clock() - t0) / dur
		if u >= 1 or id ~= shaking then RunService:UnbindFromRenderStep(name) return end
		local m = mag * (1 - u) ^ 2
		cam = workspace.CurrentCamera
		if cam then cam.CFrame = cam.CFrame * CFrame.Angles(math.rad((math.random() - 0.5) * m), math.rad((math.random() - 0.5) * m), 0) end
	end)
end
local function glow()
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	local g = Instance.new("ScreenGui") g.Name = "PhoenixRebirthFlash" g.IgnoreGuiInset = true g.ResetOnSpawn = false g.DisplayOrder = 20
	local f = Instance.new("Frame") f.Size = UDim2.fromScale(1, 1) f.BackgroundColor3 = Color3.fromRGB(255, 150, 50) f.BackgroundTransparency = (player:GetAttribute("ScreenFlash") == false) and 1 or 0.35 f.BorderSizePixel = 0 f.Parent = g -- v97x: Screen Flash off = no orange flash (REBORN! stays)
	local t = Instance.new("TextLabel") t.BackgroundTransparency = 1 t.Size = UDim2.fromScale(1, 0.2) t.Position = UDim2.fromScale(0, 0.3) t.Font = Enum.Font.FredokaOne
	t.Text = "REBORN!" t.TextScaled = true t.TextColor3 = Color3.fromRGB(255, 240, 200) t.Parent = g
	local s = Instance.new("UIStroke") s.Thickness = 3 s.Color = Color3.fromRGB(150, 40, 10) s.Parent = t
	g.Parent = pg
	TweenService:Create(f, TweenInfo.new(0.7, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 }):Play()
	TweenService:Create(t, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 }):Play()
	TweenService:Create(s, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	game:GetService("Debris"):AddItem(g, 1.4)
end
ev.OnClientEvent:Connect(function(what, a, b)
	if what == "cast" and a == player then kick(10, 0.15, 0.2) shake(0.6, 0.25)
	elseif what == "dive" and a == player then kick(16, 0.35, 0.25)
	elseif what == "rebirth" and a == player then glow() kick(12, 0.3, 0.2) shake(1.2, 0.5)
	elseif what == "blast" and typeof(a) == "Vector3" then
		local char = player.Character
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			local d = (r.Position - a).Magnitude
			if d < 70 then shake(2.2 * (1 - d / 70) + 0.3, 0.45) end
		end
	end
end)

-- v529 the EGG rebirth (PhoenixServer): every client wobbles the egg (harder and harder over its 4 s, rocking on its base), his own
-- screen gets a warm vignette pulse; on the pop a big kick; while he glides as the true phoenix a slow wide FOV. When his body turns
-- into the bird (character attribute PhoenixForm = "bird") his own client stops the schoolboy's playing animation tracks so the
-- bird's Animate takes over cleanly.
local RunService2 = game:GetService("RunService")
local function wobbleEgg(model, hold)
	if typeof(model) ~= "Instance" then return end
	local egg = model:WaitForChild("Egg", 2)
	if not egg then return end
	local base = egg.CFrame
	local bottom = base * CFrame.new(0, -egg.Size.Y * 0.5, 0)
	local rel = bottom:ToObjectSpace(base)
	local subs = {}
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") and p ~= egg and p:GetAttribute("Off") then subs[p] = base:ToObjectSpace(p.CFrame) end
	end
	local t0 = os.clock()
	local lift0 = tonumber(model:GetAttribute("Lift")) or 0 -- (Tab, Oct 31 sweep) the server lifts the egg with the rising sea
	local conn
	conn = RunService2.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > (hold or 4) + 0.1 or not egg.Parent or egg.Transparency >= 1 then conn:Disconnect() return end
		local u = math.clamp(t / (hold or 4), 0, 1)
		local amp = math.rad(4 + 22 * u * u)
		local f = 3 + 9 * u
		local rx = math.sin(t * f * 2 * math.pi) * amp
		local rz = math.sin(t * f * 2 * math.pi * 0.77 + 1.3) * amp * 0.8
		local hop = (u > 0.6) and math.max(0, math.sin(t * 13)) * 0.9 * (u - 0.6) / 0.4 or 0
		local lift = (tonumber(model:GetAttribute("Lift")) or 0) - lift0
		local cf = (bottom + Vector3.new(0, lift, 0)) * CFrame.new(0, hop, 0) * CFrame.Angles(rx, 0, rz) * rel
		egg.CFrame = cf
		for p, off in pairs(subs) do if p.Parent then p.CFrame = cf * off end end
	end)
end
local function stopTracks()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local an = hum and hum:FindFirstChildOfClass("Animator")
	if not an then return end
	for _, tr in ipairs(an:GetPlayingAnimationTracks()) do pcall(function() tr:Stop(0.2) end) end
end
local function watchForm(char)
	if not char then return end
	char:GetAttributeChangedSignal("PhoenixForm"):Connect(function()
		if char:GetAttribute("PhoenixForm") == "bird" then stopTracks() end
	end)
end
player.CharacterAdded:Connect(watchForm)
if player.Character then watchForm(player.Character) end
ev.OnClientEvent:Connect(function(what, a, b, c)
	if what == "egg" then
		task.spawn(wobbleEgg, b, c)
		if a == player then glow() shake(0.5, 0.3) end
	elseif what == "eggpop" and a == player then
		kick(18, 0.25, 0.4) shake(1.6, 0.4)
	elseif what == "glide" and a == player then
		kick(10, 0.5, math.max(1, (type(c) == "number" and c or 4) - 0.5))
	end
end)
````

## s0483-part-1

Path: `StarterPlayer/StarterPlayerScripts/PillarExtrasClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `a6c7c1b62fc320f22f835b63b8a57cf1be7acf472bc4fcdfb2cb06f5f3465615`.

````lua
-- PillarExtrasClient (Tab, Nov 7 2026 afternoon, SOP Test). The client side of the two Nov 7 movement items
-- (ReplicatedStorage.ItemSystem.ExtraDefs_Nov7; server ServerScriptService.PillarExtrasServer):
--  * LILY PAD: a soft green ring on the water shows where the pad will land while you hold it; a splash + ripple when it
--    lands, a blink in its last 2 s, a splash when it sinks.
--  * PAPER GLIDER: when the server says go, YOUR body hops and glides where the camera looks (a client owns its body);
--    landing, a knock or the 4 s ending stops it. Everyone sees a pearl + gold paper glider over the glider's head.
-- Input comes from LabItemsClient (Lab.ext hooks), the same as every movement item. Sounds = ItemDefs.Sounds (in the game).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer

local IS = RS:WaitForChild("ItemSystem")
local Defs = require(IS:WaitForChild("ItemDefs"))
local FX = require(IS:WaitForChild("LabFX"))

local Lab
for _ = 1, 600 do
	Lab = _G.SOPLabClient
	if Lab and Lab.H and Lab.api and Lab.api.send and Lab.ext then break end
	task.wait(0.1)
end
if not (Lab and Lab.H and Lab.api and Lab.api.send and Lab.ext) then warn("[PillarExtrasClient] LabItemsClient is not running") return nil end
local api, H = Lab.api, Lab.H
local moveEv = RS:WaitForChild("PillarExtrasMove", 30)

local PC = { stats = { sent = 0, pads = 0, glides = 0, glideEnds = {} } }
_G.SOPPillarExtrasClient = PC -- (test handle)
local WHITE = Color3.new(1, 1, 1)
local GOLD = Color3.fromRGB(255, 214, 90)
local NAVY = Color3.fromRGB(24, 38, 74)
local PEARL = Color3.fromRGB(240, 236, 226)
local GREEN = Color3.fromRGB(76, 160, 104)
local WATER = Color3.fromRGB(200, 240, 255)
local function now() return os.clock() end
local function lowFx() return FX.lowFx and FX.lowFx() or false end
local function rootOf(m) return m and m:FindFirstChild("HumanoidRootPart") end
local function myRoot() return rootOf(player.Character) end
for _, id in ipairs({ "LilyPad", "PaperGlider" }) do
	local d = Defs.Items[id]
	if d and FX.COL then FX.COL[id] = FX.COL[id] or { main = d.color, hot = WHITE, edge = d.color } end
end
local function sound(name, at, vol, pitch) pcall(FX.sound, name, at, vol, pitch) end
local function word(at, text, col, big) pcall(FX.word, at, text, col, big) end
local function burst(pos, col, n, speed, size)
	pcall(FX.burst, pos, { color = col, color2 = WHITE, n = n or 14, speed = speed or 26, size = size or 0.7, tex = "glow", life = 0.45, accel = Vector3.new(0, -40, 0) })
end
local function splash(pos, big)
	burst(pos + Vector3.new(0, 0.6, 0), WATER, big and 22 or 12, big and 34 or 24, big and 0.9 or 0.6)
	pcall(FX.ring, pos + Vector3.new(0, 0.15, 0), WATER, 1.5, big and 9 or 6, 0.55)
end
local function aimRay()
	local MC = _G.SOPMovementClient
	if MC and MC.aimRay then
		local ok, o, d = pcall(MC.aimRay)
		if ok and typeof(o) == "Vector3" and typeof(d) == "Vector3" then return o, d end
	end
	local cam = Workspace.CurrentCamera
	return cam.CFrame.Position, cam.CFrame.LookVector
end
local function send(c, extra)
	local origin, dir = aimRay()
	local root = myRoot()
	local a = { phase = "release", dir = dir, origin = origin, pos = root and root.Position or nil }
	if extra then for k, v in pairs(extra) do a[k] = v end end
	PC.stats.sent += 1
	api.send(c.id, a)
end
local function noGo(c, text)
	print("[PillarExtras] not used: " .. tostring(text))
	Lab.readyAt[c.id] = 0
	local root = myRoot()
	if root then word(root, text, Color3.fromRGB(255, 120, 120), false) end
	sound("Squeak", root, 0.4, 0.8)
end

-- ===================== where the pad will land (the same rule the server uses) =====================
local SEA_Y = 0
local killPlane
local function waterY()
	if Workspace:GetAttribute("SOPWaterPct") == nil then return SEA_Y, false end
	if not (killPlane and killPlane.Parent) then
		local wc = Workspace:FindFirstChild("WaterController", true)
		killPlane = wc and wc:FindFirstChild("KillPlane", true) or Workspace:FindFirstChild("KillPlane", true)
	end
	if killPlane then return math.max(SEA_Y, killPlane.Position.Y - 1), true end
	return SEA_Y, false
end
local function padTopY() local y, r = waterY() return y + (r and 2.0 or 0.7) end
local castP = RaycastParams.new()
castP.FilterType = Enum.RaycastFilterType.Exclude
castP.IgnoreWater = true
local function solidAbove(x, z, fromY, toY)
	local ex = {}
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(ex, pl.Character) end end
	for _, n in ipairs({ "Bots", "MovementItems", "LabFX", "PillarExtrasAim" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	castP.FilterDescendantsInstances = ex
	local r = Workspace:Raycast(Vector3.new(x, fromY, z), Vector3.new(0, toY - fromY, 0), castP)
	if r and r.Instance and r.Instance ~= Workspace.Terrain and r.Instance.CanCollide then return r end
	return nil
end
local function lilySpot(T)
	local root = myRoot()
	if not root then return nil end
	local base = root.Position
	local top = padTopY()
	local vel = root.AssemblyLinearVelocity
	-- v770: "under me" only when really airborne (standing on a round pillar's rim used to count) - same rule as the server
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local air = vel.Y < 3 and not (hum and hum.FloorMaterial ~= Enum.Material.Air)
	if air then
		local d = base.Y - (T.fallUnder or 12)
		for _, o in ipairs({ Vector3.zero, Vector3.new(2.2, 0, 0), Vector3.new(-2.2, 0, 0), Vector3.new(0, 0, 2.2), Vector3.new(0, 0, -2.2) }) do
			if solidAbove(base.X + o.X, base.Z + o.Z, base.Y, d) then air = false break end
		end
	end
	if air and base.Y - top > 5 then
		if not solidAbove(base.X, base.Z, base.Y - 4, top - 1) then return Vector3.new(base.X, top, base.Z), true end
	end
	local origin, dir = aimRay()
	if not (origin and dir) then return nil end
	if dir.Y < -0.03 then
		local t = (top - origin.Y) / dir.Y
		if t > 0 and t < 600 then
			local hit = origin + dir * t
			local fl = Vector3.new(hit.X - base.X, 0, hit.Z - base.Z)
			if fl.Magnitude > T.range then fl = fl.Unit * T.range end
			local s = Vector3.new(base.X + fl.X, top, base.Z + fl.Z)
			if not solidAbove(s.X, s.Z, top + 150, top - 1) then return s, false end
		end
	end
	-- not aiming at open water: toss it ahead, onto the first open water past the pillar's edge
	local look = Vector3.new(dir.X, 0, dir.Z)
	if look.Magnitude < 0.05 then return nil end
	look = look.Unit
	for d = 14, T.range, 5 do
		local s = Vector3.new(base.X + look.X * d, top, base.Z + look.Z * d)
		if not solidAbove(s.X, s.Z, top + 150, top - 1) then return s, false end
	end
	return nil, false, "pillar"
end
PC.lilySpot = lilySpot

-- the aim ring on the water (only you see it)
local aimFolder
local ring = {}
local function aimParent()
	if aimFolder and aimFolder.Parent then return aimFolder end
	aimFolder = Instance.new("Folder")
	aimFolder.Name = "PillarExtrasAim"
	aimFolder.Parent = Workspace
	return aimFolder
end
local function hideRing() for _, p in ipairs(ring) do p.Transparency = 1 end end
local function showRing(pos, radius, ok)
	local n = 24
	if #ring == 0 then
		for i = 1, n do
			local p = Instance.new("Part")
			p.Name = "LilyAim" .. i
			p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
			p.Material = Enum.Material.Neon
			p.Size = Vector3.new(0.35, 0.12, 1)
			p.Parent = aimParent()
			ring[i] = p
		end
	end
	local seg = 2 * math.pi * radius / n
	for i = 1, n do
		local p = ring[i]
		local a = (i - 0.5) / n * math.pi * 2
		local q = pos + Vector3.new(math.cos(a) * radius, 0.12, math.sin(a) * radius)
		p.Size = Vector3.new(0.35, 0.12, seg * 0.6)
		p.CFrame = CFrame.lookAt(q, q + Vector3.new(-math.sin(a), 0, math.cos(a)))
		p.Color = ok and GREEN or Color3.fromRGB(160, 160, 160)
		p.Transparency = ok and 0.25 or 0.6
	end
end

Lab.ext.nw_lily = {
	fire = function(c)
		local root = myRoot()
		if not root then return end
		local s, under, why = lilySpot(c.def.lab)
		if not s then return noGo(c, why == "pillar" and "No open water ahead!" or "Face the water!") end
		api.playSwing(c)
		sound("Throw", api.handleOf(c.tool), 0.6, 1.1)
		send(c)
	end,
	aim = function(c, root, ok)
		local s = lilySpot(c.def.lab)
		if not s then hideRing() return end
		showRing(s, c.def.lab.size / 2, ok)
	end,
	equip = function() end,
	unequip = function() hideRing() end,
}

Lab.ext.nw_glide = {
	fire = function(c)
		local root = myRoot()
		if not root then return end
		api.playSwing(c)
		sound("Whoosh", api.handleOf(c.tool), 0.6, 1.0)
		send(c)
	end,
	equip = function() end,
	unequip = function() end,
}

-- ===================== effects everyone sees =====================
H.nwLily = function(id, char, model, spot, size, life, warn, under)
	if typeof(spot) ~= "Vector3" then return end
	PC.stats.pads += 1
	if char == player.Character then print(string.format("[PillarExtras] lily pad landed at %.0f,%.0f,%.0f under=%s", spot.X, spot.Y, spot.Z, tostring(under))) end
	splash(spot, true)
	sound("BubblePop", spot, 1.0, 0.55)
	sound("Bubbles", spot, 0.6, 1.0)
	if under and char == player.Character then word(myRoot() or spot, "SAVED!", GREEN, true) end
	-- v771 (real client: a pad dropped under a long fall was fallen straight through and you drowned): your own client
	-- catches you on it - over the pad and about to pass its top while falling fast, the fall is stopped on the pad
	if under and char == player.Character and typeof(spot) == "Vector3" then
		local r0 = (type(size) == "number" and size or 10) / 2 + 1
		local t0 = now()
		local cc
		cc = RunService.Heartbeat:Connect(function()
			local root = myRoot()
			if not root or (typeof(model) == "Instance" and not model.Parent and now() - t0 > 1) or now() - t0 > 8 then cc:Disconnect() return end
			local p, v = root.Position, root.AssemblyLinearVelocity
			local topY = spot.Y
			if typeof(model) == "Instance" then
				for _, b in ipairs(model:GetDescendants()) do
					if b:IsA("BasePart") then topY = math.max(topY, b.Position.Y + b.Size.Y / 2) break end
				end
			end
			local flat = Vector2.new(p.X - spot.X, p.Z - spot.Z).Magnitude
			if flat > r0 then return end
			local nextY = p.Y + math.min(v.Y, 0) * 1 / 20 - 6 -- where the feet will be ~1 frame ahead (generous)
			if v.Y < -25 and p.Y > topY and nextY < topY + 3 then
				root.AssemblyLinearVelocity = Vector3.new(v.X * 0.3, 0, v.Z * 0.3)
				root.CFrame = CFrame.new(p.X, topY + 3.2, p.Z) * (root.CFrame - root.CFrame.Position)
				print("[PillarExtras] lily pad caught your fall")
				cc:Disconnect()
			elseif p.Y < topY - 2 then
				cc:Disconnect()
			end
		end)
	end
	-- blink in its last moments so nobody is surprised when it sinks
	if typeof(model) == "Instance" and type(life) == "number" and type(warn) == "number" then
		task.delay(math.max(0, life - warn), function()
			if not model.Parent then return end
			local t1 = now()
			local c2
			c2 = RunService.Heartbeat:Connect(function()
				if not model.Parent or now() - t1 > warn + 0.2 then c2:Disconnect() return end
				local on = (math.floor((now() - t1) * 6) % 2 == 0)
				for _, p in ipairs(model:GetChildren()) do
					if p:IsA("BasePart") then p.LocalTransparencyModifier = on and 0.45 or 0 end
				end
			end)
		end)
	end
end
H.nwLilyEnd = function(id, model, pos)
	if typeof(pos) == "Vector3" then print(string.format("[PillarExtras] lily pad sank at y %.0f", pos.Y)) end
	if typeof(pos) == "Vector3" then splash(pos, false) sound("BubblePop", pos, 0.7, 1.2) end
end

-- ===================== PAPER GLIDER =====================
local gliders = {} -- [char] = model
local function buildGlider()
	local m = Instance.new("Model")
	m.Name = "NwPaperGlider"
	local function bit(name, size, col)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = col
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = m
		return p
	end
	bit("WingL", Vector3.new(2.8, 0.1, 5.0), PEARL)
	bit("WingR", Vector3.new(2.8, 0.1, 5.0), PEARL)
	bit("StripeL", Vector3.new(0.45, 0.12, 4.4), GOLD)
	bit("StripeR", Vector3.new(0.45, 0.12, 4.4), GOLD)
	bit("Keel", Vector3.new(0.3, 0.7, 5.2), NAVY)
	m.Parent = Workspace
	return m
end
-- a paper plane over the head: two pearl wings swept back in a V (nose forward), a gold stripe on each, a navy keel
local SWEEP = math.rad(24)
local function placeGlider(m, root, t)
	local cf = root.CFrame * CFrame.new(0, 3.6 + math.sin(t * 5) * 0.12, 0)
	local bank = math.sin(t * 2.3) * math.rad(4)
	cf = cf * CFrame.Angles(0, 0, bank)
	local nose = cf * CFrame.new(0, 0, -2.4)
	local function wing(name, side, out, w)
		local p = m:FindFirstChild(name)
		if not p then return end
		p.CFrame = nose * CFrame.Angles(0, side * SWEEP, 0) * CFrame.new(side * out, 0.0, 2.4) * CFrame.Angles(0, 0, side * math.rad(-6))
	end
	wing("WingL", -1, 1.35)
	wing("WingR", 1, 1.35)
	local sL, sR = m:FindFirstChild("StripeL"), m:FindFirstChild("StripeR")
	if sL then sL.CFrame = nose * CFrame.Angles(0, -SWEEP, 0) * CFrame.new(-2.1, 0.05, 2.6) * CFrame.Angles(0, 0, math.rad(6)) end
	if sR then sR.CFrame = nose * CFrame.Angles(0, SWEEP, 0) * CFrame.new(2.1, 0.05, 2.6) * CFrame.Angles(0, 0, math.rad(-6)) end
	local k = m:FindFirstChild("Keel")
	if k then k.CFrame = cf * CFrame.new(0, -0.35, 0.2) end
end
local function foldGlider(char)
	local m = gliders[char]
	gliders[char] = nil
	if m and m.Parent then
		local p = m:FindFirstChild("Keel")
		if p then burst(p.Position, PEARL, 10, 18, 0.6) end
		m:Destroy()
	end
end
H.nwGlide = function(id, char, dur)
	local root = rootOf(char)
	if not root then return end
	foldGlider(char)
	local m = buildGlider()
	gliders[char] = m
	sound("Whoosh", root, 0.9, 0.8)
	sound("Flap", root, 0.7, 1.2)
	burst(root.Position + Vector3.new(0, 3, 0), PEARL, 12, 22, 0.6)
	local t0 = now()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = now() - t0
		if gliders[char] ~= m or not m.Parent or not root.Parent or t > (dur or 4) + 0.3 then
			conn:Disconnect()
			if gliders[char] == m then foldGlider(char) end
			return
		end
		placeGlider(m, root, t)
	end)
end
H.nwGlideEnd = function(id, char)
	if char ~= player.Character then foldGlider(char) end
end

-- MY glide: the server said go
local glideConn, glideBV, glideFrom
local function endGlide(why)
	if glideConn then glideConn:Disconnect() glideConn = nil end
	if glideBV then glideBV:Destroy() glideBV = nil end
	if glideFrom then
		local from = glideFrom
		glideFrom = nil
		PC.stats.glideEnds[why or "?"] = (PC.stats.glideEnds[why or "?"] or 0) + 1
		local r = myRoot()
		if r then print(string.format("[PillarExtras] glide ended (%s) after %.0f studs", tostring(why), (Vector3.new(r.Position.X, 0, r.Position.Z) - Vector3.new(from.X, 0, from.Z)).Magnitude)) end
		pcall(function() moveEv:FireServer({ k = "glideEnd", why = why }) end)
		foldGlider(player.Character)
	end
end
PC.endGlide = endGlide
local function grounded(root)
	local ex = { player.Character }
	local f = Workspace:FindFirstChild("PillarExtrasAim") if f then table.insert(ex, f) end
	castP.FilterDescendantsInstances = ex
	local r = Workspace:Raycast(root.Position, Vector3.new(0, -3.7, 0), castP)
	if r ~= nil then return true end
	-- v774 (real client v773, shot rc/d29-d31: I stood on the red pillar while the log still said the glide ran out on
	-- 'time'): a taller avatar's root rides higher than the 3.7 stud ray, so also trust the humanoid's own floor
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local okF, fm = pcall(function() return hum and hum.FloorMaterial end)
	return okF and fm ~= nil and fm ~= Enum.Material.Air
end
if moveEv then moveEv.OnClientEvent:Connect(function(plan)
	if type(plan) ~= "table" or plan.k ~= "glide" then return end
	local char = player.Character
	local root = myRoot()
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (root and hum) then return end
	endGlide("replaced")
	PC.stats.glides += 1
	glideFrom = root.Position
	print("[PillarExtras] glide started")
	local bv = Instance.new("BodyVelocity")
	bv.Name = "NwGlideBV"
	bv.MaxForce = Vector3.new(4e4, 4e4, 4e4)
	bv.P = 6000
	bv.Velocity = Vector3.new(0, plan.hop or 26, 0)
	bv.Parent = root
	glideBV = bv
	local t0 = now()
	local dur = tonumber(plan.time) or 4
	local speed = tonumber(plan.speed) or 32
	local sink = tonumber(plan.sink) or 7
	local hopT = tonumber(plan.hopTime) or 0.28
	glideConn = RunService.Heartbeat:Connect(function()
		local t = now() - t0
		if not root.Parent or hum.Health <= 0 then return endGlide("died") end
		if t > dur then return endGlide("time") end
		if root:FindFirstChild("SOPItemKnock") or root:FindFirstChild("LabLeapBV") then return endGlide("hit") end
		if t > hopT + 0.25 and grounded(root) then
			-- land softly: keep the fall, drop the glide speed so you stop on the pillar instead of sliding off its edge
			pcall(function() local v = root.AssemblyLinearVelocity root.AssemblyLinearVelocity = Vector3.new(v.X * 0.1, math.min(v.Y, 0), v.Z * 0.1) end)
			return endGlide("landed")
		end
		local cam = Workspace.CurrentCamera
		local look = cam and cam.CFrame.LookVector or root.CFrame.LookVector
		local fl = Vector3.new(look.X, 0, look.Z)
		fl = fl.Magnitude > 0.05 and fl.Unit or Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
		if t < hopT then
			bv.Velocity = Vector3.new(0, plan.hop or 26, 0) + fl * (speed * 0.4)
		else
			local ramp = math.clamp((t - hopT) / 0.35, 0, 1)
			bv.Velocity = fl * (speed * (0.4 + 0.6 * ramp)) + Vector3.new(0, -sink, 0)
		end
		-- face where you glide
		pcall(function() root.CFrame = CFrame.lookAt(root.Position, root.Position + fl) end)
	end)
end) end
player.CharacterAdded:Connect(function() endGlide("respawn") end)
-- ===================== v772: BUBBLE SHIELD + SHORT DASH =====================
local FXF
local function fxFolder()
	if FXF and FXF.Parent then return FXF end
	FXF = Instance.new("Folder")
	FXF.Name = "PillarExtrasFX"
	FXF.Parent = Workspace
	return FXF
end
local function fxPart(name, shape, size, color, mat, transp)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.Color = color
	p.Material = mat
	p.Transparency = transp
	p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end
local bubbleFx = setmetatable({}, { __mode = "k" }) -- [char] = { model, conn }
local function popBubble(char, quiet)
	local b = bubbleFx[char]
	bubbleFx[char] = nil
	if not b then return end
	if b.conn then b.conn:Disconnect() end
	if b.model and b.model.Parent then
		local s = b.model:FindFirstChild("Shell")
		if s and not quiet then
			burst(s.Position, PEARL, 18, 26, 0.7)
			burst(s.Position, GOLD, 8, 20, 0.5)
			sound("BubblePop", s.Position, 0.9, 1.0)
		end
		b.model:Destroy()
	end
	if char == player.Character and not quiet then print("[PillarExtras] bubble shield ended") end
end
H.nwBubble = function(id, char, dur)
	local root = rootOf(char)
	if not root then return end
	popBubble(char, true)
	dur = tonumber(dur) or 5
	local m = Instance.new("Model")
	m.Name = "BubbleShieldFx"
	local D = 8.6
	local shell = fxPart("Shell", Enum.PartType.Ball, Vector3.new(D, D, D), Color3.fromRGB(250, 244, 230), Enum.Material.Glass, 0.78)
	shell.Parent = m
	local inner = fxPart("Inner", Enum.PartType.Ball, Vector3.new(D - 0.5, D - 0.5, D - 0.5), Color3.fromRGB(255, 236, 196), Enum.Material.SmoothPlastic, 0.9)
	inner.Parent = m
	local ring = fxPart("Ring", Enum.PartType.Cylinder, Vector3.new(0.22, D + 0.5, D + 0.5), GOLD, Enum.Material.Neon, 0.45)
	ring.Parent = m
	local ring2 = fxPart("Ring2", Enum.PartType.Cylinder, Vector3.new(0.16, D + 0.3, D + 0.3), GOLD, Enum.Material.Neon, 0.6)
	ring2.Parent = m
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 232, 170) light.Range = 10 light.Brightness = 0.8
	light.Parent = shell
	m.Parent = fxFolder()
	local b = { model = m }
	bubbleFx[char] = b
	sound("Bubbles", root, 0.8, 0.9)
	sound("Equip", root, 0.5, 1.4)
	burst(root.Position, PEARL, 16, 22, 0.6)
	if char == player.Character then
		print(string.format("[PillarExtras] bubble shield up for %.0f s", dur))
		word(root, "BUBBLE!", GOLD, true)
	end
	local t0 = now()
	b.conn = RunService.RenderStepped:Connect(function()
		local t = now() - t0
		if bubbleFx[char] ~= b or not root.Parent or not m.Parent or t > dur + 0.4 then
			if bubbleFx[char] == b then popBubble(char) end
			return
		end
		local grow = math.min(1, t / 0.18)
		local wob = 1 + 0.03 * math.sin(t * 9)
		local sc = (0.4 + 0.6 * grow) * wob
		local c = root.CFrame.Position + Vector3.new(0, 0.6, 0)
		shell.Size = Vector3.new(D, D, D) * sc
		inner.Size = Vector3.new(D - 0.5, D - 0.5, D - 0.5) * sc
		shell.CFrame = CFrame.new(c)
		inner.CFrame = CFrame.new(c)
		ring.Size = Vector3.new(0.22, (D + 0.5) * sc, (D + 0.5) * sc)
		ring2.Size = Vector3.new(0.16, (D + 0.3) * sc, (D + 0.3) * sc)
		ring.CFrame = CFrame.new(c) * CFrame.Angles(0, t * 1.6, 0) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(math.rad(12), 0, 0)
		ring2.CFrame = CFrame.new(c) * CFrame.Angles(0, -t * 1.2, 0) * CFrame.Angles(math.rad(70), 0, 0) * CFrame.Angles(0, 0, math.rad(90))
		-- last second: blink so you know it is about to pop
		local left = dur - t
		local blink = (left < 1.2 and math.floor(t * 8) % 2 == 0) and 0.12 or 0
		shell.Transparency = 0.78 + blink
		ring.Transparency = 0.45 + blink * 2
	end)
end
H.nwBubbleEnd = function(id, char) popBubble(char) end
H.nwBubbleBlock = function(id, char)
	local root = rootOf(char)
	if not root then return end
	local b = bubbleFx[char]
	local s = b and b.model and b.model:FindFirstChild("Shell")
	local at = s and s.Position or root.Position
	word(root, "BLOCKED!", GOLD, true)
	burst(at, GOLD, 12, 26, 0.6)
	pcall(FX.ring, at, GOLD, 2, 7, 0.35)
	sound("BubblePop", at, 0.6, 1.5)
	if char == player.Character then print("[PillarExtras] bubble blocked a hit") end
end

-- v773 (real client v772: the Dash Boots trail on a Short Dash was too thin to see in play): a wide gold + pearl streak
-- behind the dasher that everyone sees, a gold puff where it starts.
H.nwDash = function(id, char, dur, dir)
	local root = rootOf(char)
	if not root then return end
	dur = tonumber(dur) or 0.36
	burst(root.Position, GOLD, 14, 24, 0.6)
	if lowFx() then return end
	local a0 = Instance.new("Attachment") a0.Name = "NwDashA0" a0.Position = Vector3.new(0, 1.1, 0) a0.Parent = root
	local a1 = Instance.new("Attachment") a1.Name = "NwDashA1" a1.Position = Vector3.new(0, -1.6, 0) a1.Parent = root
	local tr = Instance.new("Trail")
	tr.Name = "NwDashTrail"
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Color = ColorSequence.new(GOLD, PEARL)
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	tr.Lifetime = 0.5
	tr.LightEmission = 0.6
	tr.MinLength = 0.05
	tr.Parent = root
	task.delay(dur + 0.05, function() if tr.Parent then tr.Enabled = false end end)
	Debris:AddItem(tr, dur + 0.7) Debris:AddItem(a0, dur + 0.7) Debris:AddItem(a1, dur + 0.7)
end
Lab.ext.nw_bubble = {
	fire = function(c)
		local root = myRoot()
		if not root then return end
		api.playSwing(c)
		send(c)
	end,
	equip = function() end,
	unequip = function() end,
}
-- SHORT DASH: your move direction rides along (stick / WASD); the flight itself is MovementItemsClient's dash
local dashT = 0
Lab.ext.nw_dash = {
	fire = function(c)
		local root = myRoot()
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if not (root and hum) then return end
		api.playSwing(c)
		local md = hum.MoveDirection
		send(c, { move = md })
		local from = root.Position
		local my = {}
		dashT = my
		task.delay(0.75, function()
			if dashT ~= my then return end
			local r = myRoot()
			if r then print(string.format("[PillarExtras] short dash moved %.0f studs (%s)", (Vector3.new(r.Position.X, 0, r.Position.Z) - Vector3.new(from.X, 0, from.Z)).Magnitude, md.Magnitude > 0.2 and "move dir" or "look dir")) end
		end)
	end,
	equip = function() end,
	unequip = function() end,
}
for _, id in ipairs({ "BubbleShield", "ShortDash" }) do
	local d = Defs.Items[id]
	if d and FX.COL then FX.COL[id] = FX.COL[id] or { main = d.color, hot = WHITE, edge = d.color } end
end
player.CharacterAdded:Connect(function() for ch in pairs(bubbleFx) do if not ch.Parent then popBubble(ch, true) end end end)
-- the server's "no" for these two items (it rides MovementItemsServer's refusal event, which shows the words)
pcall(function()
	local mv = RS:WaitForChild("MovementItemsMove", 30)
	if mv then mv.OnClientEvent:Connect(function(plan)
		if type(plan) == "table" and plan.k == "refused" and (plan.id == "LilyPad" or plan.id == "PaperGlider" or plan.id == "BubbleShield" or plan.id == "ShortDash") then
			print("[PillarExtras] server refused " .. tostring(plan.id) .. ": " .. tostring(plan.text))
		end
	end) end
end)
return nil
````

## s0484-part-1

Path: `StarterPlayer/StarterPlayerScripts/PillarItems11AClient.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `a9da66b02ea9f55b0b92c5ef4b69fa36b48fca70b50483d6f1e2aabf440b4bf5`.

````lua
local function aimFeelOn()
 local v=game:GetService("ReplicatedStorage"):FindFirstChild("AimFeelNov12")
 return v and v:IsA("BoolValue") and v.Value==true
end
-- PillarItems11AClient (Tab, Nov 11 2026, SOP Test). The client side of ITEM REHAUL helper A's 16 HIT items
-- (ReplicatedStorage.ItemSystem.ExtraDefs_Nov11A; server SSS.PillarItems11AServer). Fires each item through LabItemsClient's Lab.ext
-- hooks (click / tap / ITEM button / console button: one press = one use; the Foam Bat charges while the press is held and a tap is a
-- quick swing), shows a small aim preview where aiming matters (the Horn's line, the Car's lane, the Bomb's landing ring, the Ball's
-- lane, the Magnet's ring, the Pepper puff, the Blower's lane, the Bee's target), and draws every effect for everyone (R11AFX). On every
-- hit the Nov 9 hit effect already plays (flash, burst, streak, the Pow); this adds the item's own colour + its own sound on top.
-- It also moves YOUR OWN body when the server says so (a Magnet pulling you, Toss Mitts holding you, your Bounce Cap bouncing you):
-- a server-only velocity on a player's character is dropped by their client, so the client does it, like N9.fly.
-- Built from parts, built-in shapes, the place's own particle textures and its own sounds (no uploads). Respects Settings: Camera Shake
-- off / Reduced Motion -> no shake; Low Detail / Visual Effects off -> fewer particles (LabFX.lowFx).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer

local IS = RS:WaitForChild("ItemSystem")
local FX = require(IS:WaitForChild("LabFX"))
local Lab
for _ = 1, 600 do
	Lab = _G.SOPLabClient
	if Lab and Lab.api and Lab.api.send and Lab.ext then break end
	task.wait(0.1)
end
if not (Lab and Lab.api and Lab.api.send and Lab.ext) then warn("[R11AClient] LabItemsClient is not running") return nil end
local api = Lab.api
local fxEv = RS:WaitForChild("R11AFX", 60)
if not fxEv then warn("[R11AClient] no R11AFX") return nil end
local n9Ev = RS:FindFirstChild("Nov9ItemsFX") or RS:WaitForChild("Nov9ItemsFX", 30)

local AC = { stats = { sent = 0, fx = {}, hits = 0, moved = {} } }
_G.SOPItems11AClient = AC
AC.n12fx = function() -- Nov 12 item VFX (RS.ItemFXNov12 = true): ItemSystem.ItemFXNov12; false = this script's own look, unchanged
	local v = RS:FindFirstChild("ItemFXNov12")
	if not (v and v:IsA("BoolValue") and v.Value == true) then return nil end
	local mod = IS:FindFirstChild("ItemFXNov12")
	if not mod then return nil end
	local ok, N = pcall(require, mod)
	if ok and type(N) == "table" and N.ready then return N end
	return nil
end
local C = Color3.fromRGB
local WHITE, GOLD, NAVY, PEARL = Color3.new(1, 1, 1), C(245, 183, 59), C(30, 42, 74), C(243, 246, 251)
local PINK, BLUE, PURPLE, CYAN, SKY = C(255, 77, 109), C(61, 139, 255), C(162, 89, 255), C(54, 214, 231), C(150, 220, 255)
local COL = {
	R11A_FoamBat = BLUE, R11A_LeafBlower = CYAN, R11A_HomingBee = GOLD, R11A_Magnet = PINK, R11A_CreamPie = PEARL, R11A_Dodgeball = PINK,
	R11A_PartyBomb = PURPLE, R11A_ToyCar = BLUE, R11A_UppercutMitt = GOLD, R11A_PartyHorn = PINK, R11A_PepperShaker = SKY, R11A_TossMitts = PURPLE,
	R11A_Pin = PINK, R11A_TickleFeather = PURPLE, R11A_BounceCap = PINK, R11A_MegaBeachBall = GOLD,
}
-- each item's own sound on top of the Pow: { sound, volume x, pitch } (every name is in ItemDefs.Sounds; no uploads)
local SIG = {
	R11A_FoamBat = { "BatHit", 1.3, 1.25 }, R11A_LeafBlower = { "Wind", 0.8, 1.3 }, R11A_HomingBee = { "BubblePop", 1.2, 1.5 },
	R11A_CreamPie = { "Splat", 1.5, 1.0 }, R11A_Dodgeball = { "Boing", 1.4, 1.25 }, R11A_PartyBomb = { "Boom", 0.9, 1.25 },
	R11A_ToyCar = { "Boing", 1.3, 0.8 }, R11A_UppercutMitt = { "Punch", 1.5, 0.85 }, R11A_PartyHorn = { "Squeak", 1.5, 0.7 },
	R11A_PepperShaker = { "Pow", 0.8, 1.4 }, R11A_TossMitts = { "Whip", 1.3, 0.9 }, R11A_Pin = { "BubblePop", 1.5, 1.2 },
	R11A_TickleFeather = { "Squeak", 1.2, 1.7 }, R11A_BounceCap = { "Boing", 1.6, 1.1 }, R11A_MegaBeachBall = { "Boing", 1.6, 0.6 },
}
local TEX = FX.TEX or {}
local function now() return os.clock() end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function unitFlat(v, fb) local f = flat(v) if f.Magnitude > 0.05 then return f.Unit end return fb or Vector3.new(0, 0, -1) end
local function low() return FX.lowFx and FX.lowFx() or false end
local function rootOf(m) return m and m:FindFirstChild("HumanoidRootPart") end
local function myRoot() return rootOf(player.Character) end
local function isMe(m) return m ~= nil and m == player.Character end
local function sound(name, at, vol, pitch, len) pcall(FX.sound, name, at, vol, pitch, len) end
local function tw(o, t, props, style, dir)
	local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	x:Play()
	return x
end
local function fxFolder() -- the shared LabFX folder (one place for every item's local effects)
	local ok, f = pcall(FX.folder)
	if ok and f then return f end
	local g = Workspace:FindFirstChild("R11AFXLocal")
	if not g then g = Instance.new("Folder") g.Name = "R11AFXLocal" g.Parent = Workspace end
	return g
end
local function P(props)
	local p = Instance.new("Part")
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	local sph = props.Sphere
	for k, v in pairs(props) do if k ~= "Parent" and k ~= "Sphere" then p[k] = v end end
	if sph then local sm = Instance.new("SpecialMesh") sm.MeshType = Enum.MeshType.Sphere sm.Parent = p end
	p.Parent = props.Parent or fxFolder()
	return p
end
local function NS(a, b) return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) }) end
local function burst(pos, o)
	o = o or {}
	local n = o.n or 12
	if low() then n = math.max(1, math.ceil(n * 0.35)) end
	local a = Instance.new("Attachment")
	if o.cf then a.CFrame = o.cf else a.Position = pos end
	a.Parent = Workspace.Terrain
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = o.tex or TEX.glow or ""
	pe.Color = o.seq or ColorSequence.new(o.c1 or WHITE, o.c2 or o.c1 or WHITE)
	pe.LightEmission = o.light or 0.6
	pe.LightInfluence = 0
	pe.Size = NS(o.s0 or 1, o.s1 or 0)
	pe.Transparency = NS(o.t0 or 0, 1)
	local life = o.life or 0.5
	pe.Lifetime = NumberRange.new(life * 0.7, life * 1.3)
	local sp = o.speed or 30
	pe.Speed = NumberRange.new(sp * 0.45, sp)
	pe.SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180)
	pe.Acceleration = o.accel or Vector3.zero
	pe.Drag = o.drag or 3
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = NumberRange.new(-200, 200)
	pe.EmissionDirection = o.dir or Enum.NormalId.Top
	pe.Rate = 0
	pe.Enabled = false
	pe.Parent = a
	if n > 0 then pe:Emit(n) end
	Debris:AddItem(a, life * 1.4 + 0.4)
	return a
end
local function ring(pos, color, r0, r1, dur, cf, thick, mat, t0)
	local c = cf or CFrame.new(pos)
	local p = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(thick or 0.3, r0 * 2, r0 * 2), CFrame = c * CFrame.Angles(0, 0, math.rad(90)), Color = color, Transparency = t0 or 0.05, Material = mat or Enum.Material.Neon })
	tw(p, dur, { Size = Vector3.new((thick or 0.3) * 0.4, r1 * 2, r1 * 2), Transparency = 1 })
	Debris:AddItem(p, dur + 0.05)
	return p
end
local function light(pos, color, bright, range, dur)
	local a = Instance.new("Attachment")
	a.Position = pos
	a.Parent = Workspace.Terrain
	local l = Instance.new("PointLight")
	l.Color = color l.Brightness = bright l.Range = range l.Shadows = false
	l.Parent = a
	tw(l, dur, { Brightness = 0 })
	Debris:AddItem(a, dur + 0.05)
end
local function shake(mag, dur) pcall(FX.shake, mag, dur) end
local CONFETTI = ColorSequence.new({ ColorSequenceKeypoint.new(0, GOLD), ColorSequenceKeypoint.new(0.25, PINK), ColorSequenceKeypoint.new(0.5, BLUE),
	ColorSequenceKeypoint.new(0.75, PURPLE), ColorSequenceKeypoint.new(1, WHITE) })
local glows = setmetatable({}, { __mode = "k" })
local function glow(model, kind, fill, outline, dur, pulse)
	if not model then return end
	glows[model] = glows[model] or {}
	local old = glows[model][kind]
	if old and old.Parent then old:Destroy() end
	local h = Instance.new("Highlight")
	h.Name = "R11A" .. kind
	h.FillColor = fill h.OutlineColor = outline
	h.FillTransparency = 0.45 h.OutlineTransparency = 0
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = model
	h.Parent = model
	glows[model][kind] = h
	if pulse then
		task.spawn(function()
			local t0 = now()
			while h.Parent and now() - t0 < dur do
				if not pcall(function() h.FillTransparency = 0.35 + 0.25 * math.sin((now() - t0) * pulse) end) then break end
				task.wait(0.05)
			end
		end)
	end
	task.delay(dur, function()
		for k = 1, 5 do
			if not h.Parent or not pcall(function() h.FillTransparency = 0.45 + 0.11 * k h.OutlineTransparency = 0.2 * k end) then break end
			task.wait(0.05)
		end
		if h.Parent then h:Destroy() end
	end)
	return h
end
local function unglow(model, kind)
	local g = glows[model] and glows[model][kind]
	if g and g.Parent then g:Destroy() end
end
-- things that live a while (loops, follow parts): one list so a new round / r11clear removes them all
local live = {}
local function keep(x) table.insert(live, x) return x end
local function clearLive()
	for _, x in ipairs(live) do
		if typeof(x) == "Instance" then pcall(function() x:Destroy() end)
		elseif typeof(x) == "RBXScriptConnection" then x:Disconnect() end
	end
	table.clear(live)
end
local function every(dur, fn) -- run fn(t, dt) every frame for dur seconds (or until it returns false)
	local t0 = now()
	local cn
	cn = RunService.Heartbeat:Connect(function(dt)
		local t = now() - t0
		local ok, more = pcall(fn, t, dt)
		if not ok or more == false or t >= dur then cn:Disconnect() end
	end)
	keep(cn)
	return cn
end

-- ===================== pillars (same maths as the server) =====================
local function pillars()
	local out = {}
	local arena = Workspace:FindFirstChild("Arena")
	if not arena then return out end
	for _, m in ipairs(arena:GetChildren()) do
		local cap = m:IsA("Model") and (m:FindFirstChild("capital_geom") or m:FindFirstChild("capital_geom", true))
		if cap and cap:IsA("BasePart") then
			local c = cap.Position
			table.insert(out, { model = m, center = Vector3.new(c.X, c.Y + cap.Size.Y / 2, c.Z), r = math.min(cap.Size.X, cap.Size.Z) / 2 })
		end
	end
	return out
end
local function pillarUnder(pos)
	local best, by = nil, -math.huge
	for _, p in ipairs(pillars()) do
		if flat(pos - p.center).Magnitude <= p.r + 1.5 and pos.Y >= p.center.Y - 3 and p.center.Y > by then best, by = p, p.center.Y end
	end
	return best
end
local function pillarOf(model)
	for _, p in ipairs(pillars()) do if p.model == model then return p end end
	return nil
end
local function aimRay()
	local MC = _G.SOPMovementClient
	if MC and MC.aimRay then
		local ok, o, d = pcall(MC.aimRay)
		if ok and typeof(o) == "Vector3" and typeof(d) == "Vector3" then return o, d end
	end
	local cam = Workspace.CurrentCamera
	return cam.CFrame.Position, cam.CFrame.LookVector
end
local function excl()
	local prm = RaycastParams.new()
	prm.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { fxFolder() }
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(ex, pl.Character) end end
	for _, n in ipairs({ "Bots", "LabFX", "MovementItems", "Nov9Items", "B1Items", "B1FX", "R11AItems" }) do local f = Workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	prm.FilterDescendantsInstances = ex
	return prm
end
local function rivals()
	local t = {}
	for _, pl in ipairs(Players:GetPlayers()) do if pl ~= player and pl.Character and rootOf(pl.Character) then table.insert(t, pl.Character) end end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, m in ipairs(bots:GetChildren()) do if m:IsA("Model") and rootOf(m) then local h = m:FindFirstChildOfClass("Humanoid") if h and h.Health > 0 then table.insert(t, m) end end end end
	return t
end

-- ===================== aim previews (only the holder sees them) =====================
local prev = { parts = {}, shownAt = 0 }
local function prevPart(i, props)
	local p = prev.parts[i]
	if not (p and p.Parent) then
		p = P({ Name = "R11APrev", Transparency = 1, Size = Vector3.new(1, 1, 1), Material = Enum.Material.Neon })
		prev.parts[i] = p
	end
	for k, v in pairs(props) do p[k] = v end
	return p
end
local function hidePrev(from)
	for i = from or 1, #prev.parts do local p = prev.parts[i] if p then p.Transparency = 1 end end
end
RunService.Heartbeat:Connect(function() if now() - prev.shownAt > 0.2 then hidePrev(1) end end)
local function circle(startI, center, r, color, segs, transp)
	segs = segs or 24
	local seg = 2 * math.pi * r / segs
	for k = 1, segs do
		local a = (k - 0.5) / segs * math.pi * 2
		local q = center + Vector3.new(math.cos(a) * r, 0.15, math.sin(a) * r)
		prevPart(startI + k - 1, { Shape = Enum.PartType.Block, Size = Vector3.new(0.35, 0.12, seg * 0.62), CFrame = CFrame.lookAt(q, q + Vector3.new(-math.sin(a), 0, math.cos(a))), Color = color, Transparency = transp or 0.25 })
	end
	return startI + segs
end
-- a flat strip on the ground: from `a` along `dir` for `len`, `w` wide (dashes)
local function lane(startI, a, dir, len, w, color, transp, dashes)
	dashes = dashes or 8
	local i = startI
	for k = 0, dashes - 1 do
		local s0 = len * k / dashes
		local q = a + dir * (s0 + len / dashes * 0.35)
		prevPart(i, { Shape = Enum.PartType.Block, Size = Vector3.new(w, 0.1, len / dashes * 0.6), CFrame = CFrame.lookAt(q + Vector3.new(0, 0.12, 0), q + dir + Vector3.new(0, 0.12, 0)), Color = color, Transparency = transp or 0.45 })
		i += 1
	end
	return i
end
local function feetOf(root) return root.Position - Vector3.new(0, 2.85, 0) end
local function lookOf(root) local _, d = aimRay() return unitFlat(d, unitFlat(root.CFrame.LookVector)) end
local AIM = {}
AIM.r11a_horn = function(c, root) hidePrev(lane(1, feetOf(root), lookOf(root), c.def.lab.length, 0.5, PINK, 0.35, 8)) end
AIM.r11a_car = function(c, root) hidePrev(lane(1, feetOf(root), lookOf(root), 30, 1.6, BLUE, 0.5, 10)) end
AIM.r11a_blow = function(c, root) hidePrev(lane(1, feetOf(root), (aimFeelOn() and lookOf(root) or unitFlat(root.CFrame.LookVector)), c.def.lab.length, c.def.lab.half * 2, aimFeelOn() and WHITE or CYAN, 0.6, 8)) end
AIM.r11a_ball = function(c, root)
	local L = c.def.lab
	hidePrev(lane(1, feetOf(root), lookOf(root), L.speed * L.time, L.size, GOLD, 0.7, 10))
end
AIM.r11a_magnet = function(c, root) hidePrev(circle(1, feetOf(root), c.def.lab.radius, PINK, 28, 0.45)) end
AIM.r11a_pepper = function(c, root)
	local L = c.def.lab
	hidePrev(circle(1, feetOf(root) + lookOf(root) * L.ahead, L.radius, SKY, 18, 0.35))
end
-- the bomb: where the throw lands (the same aim ray the server uses), with the blast ring
AIM.r11a_bomb = function(c, root)
	local L = c.def.lab
	local o, d = aimRay()
	local r = Workspace:Raycast(o, d * (L.range + 40), excl())
	local at = r and r.Position or nil
	if at and (at - root.Position).Magnitude > L.range + 6 then at = nil end
	if at then hidePrev(circle(1, at, L.radius, PINK, 28, 0.4)) else hidePrev(1) end
end
-- the bee: a ring under the rival it will chase (the same pick as the server: nearest, a bit in front)
AIM.r11a_bee = function(c, root)
	local L = c.def.lab
	local look = lookOf(root)
	local best, bs = nil, math.huge
	for _, m in ipairs(rivals()) do
		local v = rootOf(m).Position - root.Position
		local d = v.Magnitude
		if d <= L.range then
			local s = d * (1.5 - 0.5 * (d > 0.5 and unitFlat(v):Dot(look) or 1))
			if s < bs then best, bs = m, s end
		end
	end
	if best then hidePrev(circle(1, feetOf(rootOf(best)), 2.6, GOLD, 14, 0.2)) else hidePrev(1) end
end

-- ===================== using the items =====================
local function send(c, extra)
	local origin, dir = aimRay()
	local root = myRoot()
	local a = { phase = "release", dir = dir, origin = origin, pos = root and root.Position or nil }
	if extra then for k, v in pairs(extra) do a[k] = v end end
	AC.stats.sent += 1
	api.send(c.id, a)
end
local function hnd(c) local ok, h = pcall(api.handleOf, c.tool) return ok and h or nil end
local function hook(mech, onFire, custom)
	Lab.ext[mech] = {
		fire = custom or function(c)
			local root = myRoot()
			if not root then return end
			pcall(api.playSwing, c)
			if onFire then pcall(onFire, c, root) end
			send(c)
		end,
		aim = function(c, root, ok)
			local f = AIM[mech]
			if f and ok then prev.shownAt = now() pcall(f, c, root) end
		end,
		equip = function() end,
		unequip = function() hidePrev(1) end,
	}
end
-- FOAM BAT: the press starts the charge (the server times it); letting go (or 1 s, full) swings. A tap = the quick swing.
local batBusy = false
hook("r11a_bat", nil, function(c)
	local root = myRoot()
	if not root or batBusy then return end
	batBusy = true
	send(c, { phase = "start" })
	local h = hnd(c)
	sound("Whoosh", h, 0.4, 0.7)
	local T = c.def.lab.chargeTime
	local t0 = now()
	local a = nil
	if h then
		a = Instance.new("Attachment") a.Name = "R11ACharge" a.Parent = h
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = TEX.glow or "" pe.Color = ColorSequence.new(WHITE, BLUE) pe.LightEmission = 0.8 pe.LightInfluence = 0
		pe.Size = NS(0.6, 0) pe.Transparency = NS(0.1, 1) pe.Lifetime = NumberRange.new(0.2, 0.4) pe.Speed = NumberRange.new(2, 5)
		pe.SpreadAngle = Vector2.new(180, 180) pe.Rate = 10 pe.Parent = a
	end
	task.spawn(function()
		while c.holding and now() - t0 < T + 0.03 and Lab.current and Lab.current() == c do
			local k = math.clamp((now() - t0) / T, 0, 1)
			if a and a:FindFirstChildOfClass("ParticleEmitter") then a:FindFirstChildOfClass("ParticleEmitter").Rate = 10 + 50 * k end
			task.wait()
		end
		if a then a:Destroy() end
		batBusy = false
		if not (Lab.current and Lab.current() == c) then send(c, { phase = "cancel" }) return end
		pcall(api.playSwing, c)
		sound("Whoosh", hnd(c), 0.9, 0.8 + 0.4 * math.clamp((now() - t0) / T, 0, 1))
		send(c)
	end)
end)
hook("r11a_blow", function(c) sound("Wind", hnd(c), 0.6, 1.4) end)
hook("r11a_bee", function(c) sound("Throw", hnd(c), 0.7, 1.3) end)
hook("r11a_magnet", function(c) sound("GravHum", hnd(c), 0.8, 1.2) end)
hook("r11a_pie", function(c) sound("Throw", hnd(c), 0.8, 1.0) end)
hook("r11a_dodge", function(c) sound("Throw", hnd(c), 0.9, 1.25) end)
hook("r11a_bomb", function(c) sound("Throw", hnd(c), 0.8, 0.85) end)
hook("r11a_car", function(c) sound("Reel", hnd(c), 0.7, 1.6) end)
hook("r11a_upper", function(c) sound("Whoosh", hnd(c), 0.8, 0.75) end)
hook("r11a_horn", function(c) sound("Squeak", hnd(c), 1.0, 0.65) end)
hook("r11a_pepper", function(c) sound("Whoosh", hnd(c), 0.6, 1.5) end)
hook("r11a_toss", function(c) sound("Whoosh", hnd(c), 0.7, 0.9) end)
hook("r11a_pin", function(c) sound("Whoosh", hnd(c), 0.6, 1.6) end)
hook("r11a_tickle", function(c) sound("Whoosh", hnd(c), 0.5, 1.7) end)
hook("r11a_cap", function(c) sound("PowerUp", hnd(c), 0.9, 1.3) end)
hook("r11a_ball", function(c) sound("PowerUp", hnd(c), 1.0, 0.8) end)

-- ===================== effects (server -> everyone) =====================
local H = {}
H.r11refuse = function(text)
	AC.lastRefuse = text
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	local g = pg:FindFirstChild("N9Toast") or pg:FindFirstChild("B1Toast") or pg:FindFirstChild("R11AToast")
	if not g then
		g = Instance.new("ScreenGui") g.Name = "R11AToast" g.ResetOnSpawn = false g.DisplayOrder = 60 g.IgnoreGuiInset = true g.Parent = pg
		local f = Instance.new("Frame") f.Name = "Pill" f.AnchorPoint = Vector2.new(0.5, 1) f.Position = UDim2.new(0.5, 0, 0.78, 0) f.Size = UDim2.fromOffset(260, 40)
		f.BackgroundColor3 = WHITE f.Parent = g
		local cr = Instance.new("UICorner") cr.CornerRadius = UDim.new(1, 0) cr.Parent = f
		local st = Instance.new("UIStroke") st.Color = GOLD st.Thickness = 2 st.Parent = f
		local l = Instance.new("TextLabel") l.Name = "T" l.BackgroundTransparency = 1 l.Size = UDim2.fromScale(1, 1) l.Font = Enum.Font.FredokaOne l.TextScaled = true
		l.TextColor3 = NAVY l.Parent = f
		local pd = Instance.new("UIPadding") pd.PaddingTop = UDim.new(0, 7) pd.PaddingBottom = UDim.new(0, 7) pd.PaddingLeft = UDim.new(0, 14) pd.PaddingRight = UDim.new(0, 14) pd.Parent = l
	end
	local f = g:FindFirstChild("Pill")
	if not (f and f:FindFirstChild("T")) then return end
	f.T.Text = tostring(text or "Not now!")
	f.Visible = true
	local tok = {}
	AC.toastTok = tok
	task.delay(1.3, function() if AC.toastTok == tok then f.Visible = false end end)
	sound("Squeak", nil, 0.5, 0.8)
end

-- melee swings: an arc puff in the item's colour in front of the swinger
H.r11swing = function(id, char, look, charge)
	local r = rootOf(char)
	if not r then return end
	look = typeof(look) == "Vector3" and look or unitFlat(r.CFrame.LookVector)
	local p = r.Position + look * 4 + Vector3.new(0, 0.6, 0)
	local col = COL[id] or WHITE
	if id == "R11A_UppercutMitt" then
		task.delay(0.12, function()
			burst(p - Vector3.new(0, 1.5, 0), { tex = TEX.star or TEX.glow, c1 = WHITE, c2 = GOLD, n = 12, speed = 30, life = 0.45, s0 = 0.9, spread = 25, dir = Enum.NormalId.Top })
			ring(p - Vector3.new(0, 3.1, 0), GOLD, 1, 5, 0.25, nil, 0.3)
		end)
	elseif id == "R11A_FoamBat" then
		local k = tonumber(charge) or 0
		burst(p, { tex = TEX.glow, c1 = WHITE, c2 = BLUE, n = math.floor(8 + 12 * k), speed = 20 + 20 * k, life = 0.35, s0 = 0.8 + 0.6 * k, spread = 60 })
		if k >= 0.95 then light(p, BLUE, 4, 14, 0.25) end
	elseif id == "R11A_TickleFeather" then
		burst(p, { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = PURPLE, n = 8, speed = 10, life = 0.6, s0 = 0.4, s1 = 0.2, light = 0.1, accel = Vector3.new(0, -2, 0) })
	elseif id == "R11A_TossMitts" then
		sound("Punch", r, 0.5, 1.4)
		burst(p, { tex = TEX.glow, c1 = WHITE, c2 = PURPLE, n = 8, speed = 14, life = 0.3, s0 = 0.7 })
	else
		burst(p, { tex = TEX.glow, c1 = WHITE, c2 = col, n = 6, speed = 16, life = 0.3, s0 = 0.6 })
	end
end
H.r11whiff = function(id, char, look)
	local r = rootOf(char)
	if r then burst(r.Position + (typeof(look) == "Vector3" and look or Vector3.zero) * 4, { tex = TEX.smoke or TEX.glow, c1 = WHITE, n = 4, speed = 6, life = 0.4, s0 = 0.6, light = 0.05 }) end
end
local charges = setmetatable({}, { __mode = "k" })
H.r11charge = function(char, T)
	local r = rootOf(char)
	if not r then return end
	if charges[char] then charges[char]:Destroy() end
	local p = P({ Name = "R11ACharge", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 3, 3), Color = BLUE, Material = Enum.Material.Neon, Transparency = 0.6 })
	charges[char] = p
	keep(p)
	local t0 = now()
	every(T + 1.5, function(t)
		if not p.Parent or not r.Parent then return false end
		local k = math.clamp(t / T, 0, 1)
		local s = 3 + 4 * k
		p.Size = Vector3.new(0.2, s, s)
		p.Transparency = 0.65 - 0.35 * k + (k >= 1 and 0.15 * math.sin(t * 20) or 0)
		p.CFrame = CFrame.new(r.Position - Vector3.new(0, 2.85, 0)) * CFrame.Angles(0, 0, math.rad(90))
		if k >= 1 and not p:GetAttribute("Full") then p:SetAttribute("Full", true) p.Color = WHITE sound("PowerUp", r, 0.5, 1.6) end
	end)
	task.delay(T + 1.5, function() if p.Parent then p:Destroy() end end)
end
H.r11chargeEnd = function(char) local p = charges[char] if p then charges[char] = nil p:Destroy() end end

-- LEAF BLOWER: a stream of air puffs + flecks out of the nozzle for its time; the wind sound keeps going
H.r11blow = function(char, T, len, look)
	local r = rootOf(char)
	if not r then return end
	look = typeof(look) == "Vector3" and look or unitFlat(r.CFrame.LookVector)
	local a = Instance.new("Attachment") a.Name = "R11ABlow" a.Parent = r
	local function aimA() a.WorldCFrame = CFrame.lookAt(r.Position + Vector3.new(0, 0.3, 0) + look * 2, r.Position + Vector3.new(0, 0.3, 0) + look * 3) end
	aimA()
	keep(a)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = TEX.smoke or TEX.glow or "" pe.Color = ColorSequence.new(WHITE, SKY) pe.LightEmission = 0.2 pe.LightInfluence = 0
	pe.Size = NS(0.8, 2.6) pe.Transparency = NS(0.35, 1) pe.Lifetime = NumberRange.new(len / 45, len / 35) pe.Speed = NumberRange.new(38, 48)
	pe.SpreadAngle = Vector2.new(8, 8) pe.EmissionDirection = Enum.NormalId.Front pe.Rate = low() and 14 or 40 pe.Parent = a
	local pe2 = Instance.new("ParticleEmitter")
	pe2.Texture = TEX.star or TEX.glow or "" pe2.Color = ColorSequence.new(GOLD, PEARL) pe2.LightEmission = 0.4 pe2.LightInfluence = 0
	pe2.Size = NS(0.35, 0.2) pe2.Transparency = NS(0, 1) pe2.Lifetime = NumberRange.new(len / 40, len / 32) pe2.Speed = NumberRange.new(34, 44)
	pe2.SpreadAngle = Vector2.new(12, 12) pe2.EmissionDirection = Enum.NormalId.Front pe2.RotSpeed = NumberRange.new(-300, 300) pe2.Rate = low() and 4 or 12 pe2.Parent = a
	local N12 = AC.n12fx()
	if N12 then
		-- Nov 12: leaves (not gold stars) ride the stream, a swoosh pulses down the real push lane, and the blower stays in the hand
		pcall(N12.blowLeaves, pe2)
		local tool = char:FindFirstChildOfClass("Tool")
		if tool then pcall(N12.keepInHand, char, tool, T + 0.15) end
	end
	every(T, function(t, dt)
		if not a.Parent then return false end
		aimA() -- the wind lane stays where it was aimed (the server pushes along it)
		if N12 and math.floor(t / 0.32) ~= math.floor((t - dt) / 0.32) then pcall(N12.blowPulse, r, look, len) end
		if math.floor(t / 0.7) ~= math.floor((t - dt) / 0.7) then sound("Wind", r, 0.5, 1.35) end
	end)
	sound("Wind", r, 0.6, 1.35)
	a:SetAttribute("Owner", char.Name)
	task.delay(T, function() pe.Enabled = false pe2.Enabled = false Debris:AddItem(a, 1.2) end)
end
H.r11blowEnd = function(char)
	local N12=AC.n12fx()
	if N12 and N12.stopHeld then pcall(N12.stopHeld,char) end
	local r = rootOf(char)
	local a = r and r:FindFirstChild("R11ABlow")
	if a then for _, e in ipairs(a:GetChildren()) do if e:IsA("ParticleEmitter") then e.Enabled = false end end Debris:AddItem(a, 1) end
end

-- HOMING BEE: a sparkle trail + a buzz while it flies; a gold ring under the rival it's after
H.r11bee = function(m, target, life)
	local body = m and m:FindFirstChild("Body")
	if not body then return end
	local a0 = Instance.new("Attachment") a0.Position = Vector3.new(0, 0.3, 0.6) a0.Parent = body
	local a1 = Instance.new("Attachment") a1.Position = Vector3.new(0, -0.3, 0.6) a1.Parent = body
	local tr = Instance.new("Trail") tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Color = ColorSequence.new(WHITE, GOLD) tr.LightEmission = 0.6
	tr.Transparency = NS(0.3, 1) tr.Lifetime = 0.35 tr.FaceCamera = true tr.Parent = body
	local wl, wr = m:FindFirstChild("WingL"), m:FindFirstChild("WingR")
	every(life + 0.2, function(t, dt)
		if not body.Parent then return false end
		if math.floor(t / 0.45) ~= math.floor((t - dt) / 0.45) then sound("GravHum", body, 0.5, 2.6, 0.4) end
		-- wings flutter (local only: the server only moves the whole bee)
		local f = math.sin(t * 60) * 0.5
		if wl and wl.Parent then wl.Transparency = 0.2 + 0.3 * math.abs(f) end
		if wr and wr.Parent then wr.Transparency = 0.2 + 0.3 * math.abs(f) end
	end)
	local tr0 = rootOf(target)
	if tr0 then
		local ringP = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.15, 4.4, 4.4), Color = GOLD, Material = Enum.Material.Neon, Transparency = 0.35 })
		keep(ringP)
		every(life, function()
			if not (ringP.Parent and tr0.Parent and body.Parent) then if ringP.Parent then ringP:Destroy() end return false end
			ringP.CFrame = CFrame.new(tr0.Position - Vector3.new(0, 2.8, 0)) * CFrame.Angles(0, 0, math.rad(90))
		end)
		task.delay(life, function() if ringP.Parent then ringP:Destroy() end end)
		if isMe(target) then sound("GravHum", nil, 0.6, 2.4, 0.5) end
	end
end
H.r11beeEnd = function(m, at, why)
	if typeof(at) ~= "Vector3" then return end
	if why == "bonk" then
		burst(at, { tex = TEX.star or TEX.glow, c1 = WHITE, c2 = GOLD, n = 14, speed = 26, life = 0.4, s0 = 0.8 })
	else
		burst(at, { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = GOLD, n = 8, speed = 8, life = 0.5, s0 = 0.7, light = 0.1 })
		sound("BubblePop", at, 0.6, 1.4)
	end
end

-- MAGNET: the warning ring (pink, pulsing), then pull lines to each rival caught
H.r11magWarn = function(char, R, warn)
	local r = rootOf(char)
	if not r then return end
	sound("GravHum", r, 0.9, 1.0)
	local g = r.Position - Vector3.new(0, 2.85, 0)
	local p = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, R * 2, R * 2), CFrame = CFrame.new(g) * CFrame.Angles(0, 0, math.rad(90)), Color = PINK, Material = Enum.Material.Neon, Transparency = 0.75 })
	keep(p)
	every(warn + 0.1, function(t)
		if not (p.Parent and r.Parent) then return false end
		p.CFrame = CFrame.new(r.Position - Vector3.new(0, 2.85, 0)) * CFrame.Angles(0, 0, math.rad(90))
		local k = math.clamp(t / warn, 0, 1)
		p.Size = Vector3.new(0.2, R * 2 * (1 - 0.15 * k), R * 2 * (1 - 0.15 * k))
		p.Transparency = 0.75 - 0.35 * k
	end)
	task.delay(warn + 0.1, function() if p.Parent then tw(p, 0.2, { Transparency = 1 }) Debris:AddItem(p, 0.25) end end)
end
H.r11magPull = function(char, models, T)
	local r = rootOf(char)
	if not r or type(models) ~= "table" then return end
	if #models > 0 then sound("Reel", r, 0.8, 1.3) end
	for _, m in ipairs(models) do
		local mr = rootOf(m)
		if mr then
			local ln = P({ Size = Vector3.new(0.2, 0.2, 1), Color = PINK, Material = Enum.Material.Neon, Transparency = 0.3 })
			keep(ln)
			glow(m, "Mag", PINK, WHITE, T, 14)
			every(T, function()
				if not (ln.Parent and mr.Parent and r.Parent) then if ln.Parent then ln:Destroy() end return false end
				local a, b = r.Position, mr.Position
				local len = (b - a).Magnitude
				ln.Size = Vector3.new(0.18, 0.18, math.max(len, 0.1))
				ln.CFrame = CFrame.lookAt((a + b) / 2, b)
			end)
			task.delay(T, function() if ln.Parent then ln:Destroy() end end)
		end
	end
end

-- ===================== your own body (only the client can move it) =====================
-- MAGNET on you: pulled toward the magnet for its time; walking away beats it; never off your pillar top; stops 4 studs short
H.r11pull = function(byChar, T, pull, stop, pillarModel)
	local br = rootOf(byChar)
	local me = myRoot()
	if not (br and me) then return end
	AC.stats.moved.pull = (AC.stats.moved.pull or 0) + 1
	every(T, function(t, dt)
		local r = myRoot()
		if not (r and br.Parent) or r:FindFirstChild("SOPItemKnock") then return false end
		local to = flat(br.Position - r.Position)
		if to.Magnitude <= stop then return end
		local np = r.Position + to.Unit * math.min(pull * dt, to.Magnitude - stop)
		local pl = pillarOf(pillarModel)
		if pl and flat(np - pl.center).Magnitude > pl.r - 1.2 then return end
		r.CFrame = r.CFrame + (np - r.Position)
	end)
end
-- TOSS MITTS on you: held in front of the grabber (kept on their pillar top) until the toss
H.r11held = function(byChar, T, ahead, lockLook)
	local br = rootOf(byChar)
	if not br then return end
	AC.stats.moved.held = (AC.stats.moved.held or 0) + 1
	every(T + 0.05, function()
		local r = myRoot()
		if not (r and br.Parent) then return false end
		local look = typeof(lockLook) == "Vector3" and lockLook or unitFlat(br.CFrame.LookVector)
		local p = br.Position + look * ahead
		local pl = pillarUnder(br.Position)
		if pl then
			local off = flat(p - pl.center)
			local lim = math.max(pl.r - 1.8, 0.5)
			if off.Magnitude > lim then p = Vector3.new(pl.center.X, p.Y, pl.center.Z) + off.Unit * lim end
		end
		r.CFrame = CFrame.lookAt(p, p - look)
		r.AssemblyLinearVelocity = Vector3.zero
	end)
end
-- BOUNCE CAP: you landed on a head: boing up
H.r11bounce = function(vy)
	local r = myRoot()
	if not r then return end
	AC.stats.moved.bounce = (AC.stats.moved.bounce or 0) + 1
	local v = r.AssemblyLinearVelocity
	r.AssemblyLinearVelocity = Vector3.new(v.X, tonumber(vy) or 60, v.Z)
	shake(1.5, 0.12)
end

-- ===================== thrown things (Pie, Dodgeball, Party Bomb): the same arc the server flies =====================
local shots = {}
local function shotModel(kind)
	local m = Instance.new("Model")
	m.Name = "R11AShot"
	local parts = {}
	local function add(props, off) local p = P(props) p.Parent = m table.insert(parts, { p = p, off = off or CFrame.new() }) return p end
	if kind == "pie" then
		add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 2.0, 2.0), Color = GOLD }, CFrame.Angles(0, 0, math.rad(90)))
		add({ Size = Vector3.new(1.8, 0.9, 1.8), Color = WHITE, Sphere = true }, CFrame.new(0, 0.3, 0))
		add({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.5, 0.5, 0.5), Color = PINK }, CFrame.new(0, 0.8, 0))
	elseif kind == "dodge" then
		add({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.6, 1.6), Color = PINK })
		add({ Size = Vector3.new(1.66, 1.66, 0.3), Color = WHITE, Sphere = true })
	else
		add({ Shape = Enum.PartType.Ball, Size = Vector3.new(2.0, 2.0, 2.0), Color = PEARL })
		add({ Size = Vector3.new(2.06, 2.06, 0.38), Color = PURPLE, Sphere = true })
		add({ Size = Vector3.new(0.38, 2.06, 2.06), Color = PURPLE, Sphere = true })
		add({ Size = Vector3.new(0.8, 0.45, 0.45), Color = GOLD, Sphere = true }, CFrame.new(0, 1.1, 0))
		add({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.36, 0.36, 0.36), Color = GOLD, Material = Enum.Material.Neon }, CFrame.new(0, 1.6, 0))
	end
	m.Parent = fxFolder()
	return m, parts
end
local function placeShot(parts, cf) for _, x in ipairs(parts) do x.p.CFrame = cf * x.off end end
H.r11shot = function(kind, id, char, start, vel, G, maxT)
	if typeof(start) ~= "Vector3" or typeof(vel) ~= "Vector3" then return end
	local m, parts = shotModel(kind)
	keep(m)
	local s = { m = m, kind = kind }
	shots[id] = s
	local spin = 0
	every(maxT + 0.2, function(t, dt)
		if not m.Parent or shots[id] ~= s then return false end
		local p = start + vel * t - Vector3.new(0, 0.5 * G * t * t, 0)
		local v = vel - Vector3.new(0, G * t, 0)
		spin += dt * (kind == "pie" and 2 or 12)
		local f = unitFlat(v, Vector3.new(0, 0, -1))
		local cf = CFrame.lookAt(p, p + f)
		if kind == "pie" then cf = cf * CFrame.Angles(math.rad(-15), spin, 0) else cf = cf * CFrame.Angles(-spin, 0, 0) end
		placeShot(parts, cf)
	end)
	task.delay(maxT + 0.25, function() if m.Parent then m:Destroy() end shots[id] = nil end)
end
H.r11shotEnd = function(id, pos, model, normal)
	local s = shots[id]
	shots[id] = nil
	if s and s.m.Parent then s.m:Destroy() end
	if typeof(pos) ~= "Vector3" then return end
	local kind = s and s.kind
	if kind == "pie" then
		burst(pos, { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = PEARL, n = 16, speed = 20, life = 0.6, s0 = 1.0, s1 = 0.4, light = 0.05, accel = Vector3.new(0, -25, 0) })
		if not model then sound("Splat", pos, 0.9, 1.1) end
	elseif kind == "dodge" then
		if not model then sound("Boing", pos, 0.6, 1.4) burst(pos, { tex = TEX.glow, c1 = WHITE, c2 = PINK, n = 6, speed = 10, life = 0.3 }) end
	end
end
-- CREAM PIE on someone: a dollop of cream on their head for a while (everyone sees it)
H.r11pieHit = function(model, T)
	local head = model and model:FindFirstChild("Head")
	if not head then return end
	local parts = {}
	for k, o in ipairs({ { 0, 0.5, -0.45, 1.3 }, { 0.45, 0.2, -0.5, 0.8 }, { -0.5, 0.35, -0.42, 0.75 }, { 0.1, 0.85, -0.1, 0.9 } }) do
		local p = P({ Name = "R11ACream", Shape = Enum.PartType.Ball, Size = Vector3.new(o[4], o[4], o[4]), Color = k == 4 and PEARL or WHITE, Anchored = false, Massless = true })
		p.CFrame = head.CFrame * CFrame.new(o[1], o[2], o[3])
		local w = Instance.new("WeldConstraint") w.Part0 = head w.Part1 = p w.Parent = p
		p.Parent = model
		table.insert(parts, p)
		keep(p)
	end
	local cherry = P({ Name = "R11ACream", Shape = Enum.PartType.Ball, Size = Vector3.new(0.4, 0.4, 0.4), Color = PINK, Anchored = false, Massless = true })
	cherry.CFrame = head.CFrame * CFrame.new(0.1, 1.35, -0.1)
	local w = Instance.new("WeldConstraint") w.Part0 = head w.Part1 = cherry w.Parent = cherry
	cherry.Parent = model
	table.insert(parts, cherry) keep(cherry)
	task.delay(T, function() for _, p in ipairs(parts) do if p.Parent then tw(p, 0.3, { Transparency = 1 }) Debris:AddItem(p, 0.35) end end end)
end
-- CREAM PIE on YOU: cream blobs in the four corners of your screen (the middle stays clear, no blur)
H.r11splat = function(T)
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	local old = pg:FindFirstChild("R11ASplat") if old then old:Destroy() end
	local g = Instance.new("ScreenGui") g.Name = "R11ASplat" g.ResetOnSpawn = false g.IgnoreGuiInset = true g.DisplayOrder = 5 g.Parent = pg
	AC.stats.moved.splat = (AC.stats.moved.splat or 0) + 1
	local blobs = {}
	local spots = { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } }
	for i, s in ipairs(spots) do
		for j = 1, 3 do
			local f = Instance.new("Frame")
			local sz = (j == 1) and 0.3 or (j == 2 and 0.17 or 0.12)
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			local ox = (j == 1) and 0 or (j == 2 and 0.16 or 0.06)
			local oy = (j == 1) and 0 or (j == 2 and 0.04 or 0.17)
			f.Position = UDim2.fromScale(s[1] == 0 and ox or 1 - ox, s[2] == 0 and oy or 1 - oy)
			f.Size = UDim2.fromScale(sz, sz)
			local ar = Instance.new("UIAspectRatioConstraint") ar.AspectRatio = 1 ar.DominantAxis = Enum.DominantAxis.Height ar.Parent = f
			f.BackgroundColor3 = (j == 2) and PEARL or WHITE
			f.BackgroundTransparency = 0.05
			f.BorderSizePixel = 0
			local cr = Instance.new("UICorner") cr.CornerRadius = UDim.new(0.5, 0) cr.Parent = f
			f.Parent = g
			table.insert(blobs, f)
		end
	end
	sound("Splat", nil, 0.8, 0.95)
	task.delay(T, function()
		for _, f in ipairs(blobs) do if f.Parent then tw(f, 0.35, { BackgroundTransparency = 1 }) end end
		Debris:AddItem(g, 0.4)
	end)
end
-- DODGEBALL: the bounce on to the next rival
H.r11dodgeBounce = function(from, model, fly)
	local tr = rootOf(model)
	if typeof(from) ~= "Vector3" or not tr then return end
	local m, parts = shotModel("dodge")
	keep(m)
	sound("Boing", from, 1.0, 1.3)
	every(fly, function(t)
		if not (m.Parent and tr.Parent) then return false end
		local k = math.clamp(t / fly, 0, 1)
		local p = from:Lerp(tr.Position, k) + Vector3.new(0, 4 * k * (1 - k) * 3, 0)
		placeShot(parts, CFrame.new(p) * CFrame.Angles(t * 12, 0, 0))
	end)
	task.delay(fly + 0.03, function() if m.Parent then m:Destroy() end end)
end

-- PARTY BOMB: the ring on the ground (rides the bomb), blinks faster and faster, then the POP
H.r11bombSet = function(m, at, R, fuse)
	if not (m and typeof(at) == "Vector3") then return end
	sound("Boing", at, 0.6, 0.9)
	local rp = P({ Name = "R11ABombRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.15, R * 2, R * 2), Color = PINK, Material = Enum.Material.Neon, Transparency = 0.7 })
	local edge = P({ Name = "R11ABombRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.18, R * 2 + 0.6, R * 2 + 0.6), Color = WHITE, Material = Enum.Material.Neon, Transparency = 0.8 })
	keep(rp) keep(edge)
	local spark = m:FindFirstChild("Spark")
	local nextBlink, n = 0, 0
	every(fuse + 0.3, function(t)
		if not (rp.Parent and m.Parent) then if rp.Parent then rp:Destroy() edge:Destroy() end return false end
		local pv = m:GetPivot().Position - Vector3.new(0, 1.05, 0)
		rp.CFrame = CFrame.new(pv + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90))
		edge.CFrame = CFrame.new(pv + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90))
		if t >= nextBlink then
			n += 1
			local gap = math.max(0.1, 0.42 * (1 - t / fuse))
			nextBlink = t + gap
			rp.Transparency = 0.35 edge.Transparency = 0.4
			tw(rp, gap * 0.8, { Transparency = 0.75 }) tw(edge, gap * 0.8, { Transparency = 0.85 })
			sound("Drum", pv, 0.4, 1.6 + math.min(t / fuse, 1) * 0.5, 0.4)
			if spark and spark.Parent then spark.Color = (n % 2 == 0) and GOLD or WHITE end
		end
	end)
end
H.r11bombBoom = function(at, R)
	if typeof(at) ~= "Vector3" then return end
	for _, x in ipairs(fxFolder():GetChildren()) do
		if x.Name == "R11ABombRing" and x:IsA("BasePart") and (x.Position - at).Magnitude < 2.5 then x:Destroy() end
	end
	sound("Boom", at, 0.9, 1.25)
	sound("BubblePop", at, 1.2, 0.7)
	burst(at + Vector3.new(0, 1.5, 0), { tex = TEX.glow, seq = CONFETTI, n = 40, speed = 45, life = 0.8, s0 = 0.8, s1 = 0.4, light = 0.3, accel = Vector3.new(0, -25, 0) })
	burst(at + Vector3.new(0, 1, 0), { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = PEARL, n = 14, speed = 20, life = 0.7, s0 = 2.5, s1 = 1.0, light = 0.05 })
	ring(at + Vector3.new(0, 0.2, 0), PINK, 1.5, R + 1, 0.3, nil, 0.4)
	ring(at + Vector3.new(0, 0.3, 0), WHITE, 1, R, 0.25, nil, 0.25)
	light(at + Vector3.new(0, 2, 0), PINK, 6, R * 2.5, 0.35)
	local me = myRoot()
	if me and (me.Position - at).Magnitude < R * 2.5 then shake(3, 0.25) end
end
H.r11bombFizzle = function(at)
	if typeof(at) ~= "Vector3" then return end
	burst(at, { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = SKY, n = 10, speed = 8, life = 0.7, s0 = 1.2, light = 0.05 })
	sound("Bubbles", at, 0.6, 1.2)
end

-- TOY CAR: a wind-up whirr, a little sparkle trail behind it
H.r11car = function(m, at, look)
	local body = m and m:FindFirstChild("Body")
	if not body then return end
	sound("Reel", body, 0.8, 1.8, 1.5)
	local a0 = Instance.new("Attachment") a0.Position = Vector3.new(0.6, -0.2, 1.3) a0.Parent = body
	local a1 = Instance.new("Attachment") a1.Position = Vector3.new(-0.6, -0.2, 1.3) a1.Parent = body
	local tr = Instance.new("Trail") tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Color = ColorSequence.new(WHITE, SKY) tr.LightEmission = 0.4
	tr.Transparency = NS(0.4, 1) tr.Lifetime = 0.25 tr.Parent = body
	local key = m:FindFirstChild("KeyLoop")
	every(2, function(t, dt)
		if not body.Parent then return false end
		if math.floor(t / 0.5) ~= math.floor((t - dt) / 0.5) then sound("Reel", body, 0.35, 2.2, 0.5) end
		if key and key.Parent then key.Transparency = 0 end
	end)
end
H.r11carEnd = function(m, at, why)
	if typeof(at) ~= "Vector3" then return end
	if why == "bump" then burst(at + Vector3.new(0, 1, 0), { tex = TEX.star or TEX.glow, c1 = WHITE, c2 = BLUE, n = 14, speed = 22, life = 0.4 })
	elseif why == "sea" then burst(at, { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = SKY, n = 10, speed = 10, life = 0.5, s0 = 1 }) sound("Bubbles", at, 0.6, 1.2)
	else burst(at + Vector3.new(0, 0.6, 0), { tex = TEX.glow, c1 = WHITE, c2 = BLUE, n = 8, speed = 10, life = 0.35 }) sound("BubblePop", at, 0.6, 1.3) end
end

-- PARTY HORN: the curl unrolls straight out (pink and white stripes), then rolls back
H.r11horn = function(char, look, len, didHit)
	local r = rootOf(char)
	if not (r and typeof(look) == "Vector3") then return end
	local o = r.Position + Vector3.new(0, 0.6, 0) + look * 1.2
	local segs = {}
	local N = 8
	for k = 1, N do
		local p = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 0.55, 0.55), Color = (k % 2 == 0) and WHITE or PINK, Transparency = 0 })
		table.insert(segs, p)
		keep(p)
	end
	local tip = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.75, 0.75, 0.75), Color = GOLD })
	keep(tip)
	every(0.5, function(t)
		local out = t < 0.15 and t / 0.15 or (t < 0.3 and 1 or math.max(0, 1 - (t - 0.3) / 0.2))
		local L = len * out
		local base = r.Parent and (r.Position + Vector3.new(0, 0.6, 0) + look * 1.2) or o
		for k, p in ipairs(segs) do
			local s0, s1 = L * (k - 1) / N, L * k / N
			local mid = base + look * ((s0 + s1) / 2)
			p.Size = Vector3.new(math.max(s1 - s0, 0.05), 0.55, 0.55)
			p.CFrame = CFrame.lookAt(mid, mid + look) * CFrame.Angles(0, math.rad(90), 0)
		end
		tip.CFrame = CFrame.new(base + look * (L + 0.2))
	end)
	task.delay(0.52, function() for _, p in ipairs(segs) do p:Destroy() end tip:Destroy() end)
	sound("Squeak", r, 0.9, 0.62)
	if didHit then task.delay(0.15, function() burst(o + look * len, { tex = TEX.glow, seq = CONFETTI, n = 12, speed = 22, life = 0.45, s0 = 0.6, light = 0.2 }) end) end
end

-- PEPPER SHAKER: a puff with dark flecks; the sneezers wobble, then ACHOO x3
H.r11pepper = function(char, at, R)
	if typeof(at) ~= "Vector3" then return end
	sound("Whoosh", at, 0.8, 1.5)
	sound("Bubbles", at, 0.5, 1.8)
	burst(at, { tex = TEX.smoke or TEX.glow, c1 = PEARL, c2 = SKY, n = 22, speed = R * 1.6, life = 1.2, s0 = 2.2, s1 = 1.2, light = 0.05, drag = 4, spread = 180 })
	burst(at, { tex = TEX.glow, c1 = NAVY, c2 = NAVY, n = 18, speed = R * 2, life = 0.9, s0 = 0.25, s1 = 0.15, light = 0, drag = 4 })
	local p = P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, R * 2, R * 2), CFrame = CFrame.new(at - Vector3.new(0, 2.8, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = SKY, Material = Enum.Material.Neon, Transparency = 0.6 })
	tw(p, 1.2, { Transparency = 1 })
	Debris:AddItem(p, 1.25)
end
H.r11sniff = function(model, T)
	glow(model, "Sniff", SKY, WHITE, T + 0.1, 18)
end
H.r11sneeze = function(model, k)
	local head = model and model:FindFirstChild("Head")
	if not head then return end
	local f = head.CFrame.LookVector
	sound("Whoosh", head, 0.9, 1.3 + 0.1 * (k or 1))
	sound("Squeak", head, 0.5, 1.9)
	burst(head.Position + f * 0.8, { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = SKY, n = 10, speed = 18, life = 0.5, s0 = 0.9, s1 = 0.4, light = 0.05, spread = 30, cf = CFrame.lookAt(head.Position + f * 0.8, head.Position + f * 3) * CFrame.Angles(math.rad(-90), 0, 0) })
end

-- TOSS MITTS: the grab (purple glow on the held one), the toss
H.r11grab = function(model, byChar, T)
	glow(model, "Grab", PURPLE, WHITE, T + 0.1, 20)
	local r = rootOf(model)
	if r then sound("Punch", r, 0.8, 0.8) burst(r.Position, { tex = TEX.glow, c1 = WHITE, c2 = PURPLE, n = 10, speed = 12, life = 0.3 }) end
end
H.r11release = function(model, byChar, toss)
	unglow(model, "Grab")
	local r = rootOf(model)
	if r and toss then sound("Whoosh", r, 1.0, 0.8) burst(r.Position, { tex = TEX.streak or TEX.glow, c1 = WHITE, c2 = PURPLE, n = 10, speed = 30, life = 0.3 }) end
end

-- PIN: the shield POP
H.r11pop = function(model, pos, n)
	if typeof(pos) ~= "Vector3" then return end
	if (n or 0) > 0 then
		sound("BubblePop", pos, 1.4, 0.9)
		sound("ShieldBlock", pos, 0.8, 1.4)
		ring(pos, PINK, 1, 7, 0.3, CFrame.new(pos), 0.3)
		burst(pos, { tex = TEX.glow, c1 = WHITE, c2 = SKY, n = 22, speed = 30, life = 0.4, s0 = 0.8 })
	else
		burst(pos, { tex = TEX.glow, c1 = WHITE, c2 = PINK, n = 6, speed = 10, life = 0.25, s0 = 0.5 })
	end
end
-- TICKLE FEATHER: purple wobble + giggles for its time
H.r11tickle = function(model, T)
	glow(model, "Tickle", PURPLE, WHITE, T, 24)
	local head = model and model:FindFirstChild("Head")
	if not head then return end
	every(T, function(t, dt)
		if not head.Parent then return false end
		if math.floor(t / 0.4) ~= math.floor((t - dt) / 0.4) then
			sound("Squeak", head, 0.45, 1.8 + math.random() * 0.4, 0.3)
			burst(head.Position + Vector3.new(0, 1.2, 0), { tex = TEX.star or TEX.glow, c1 = WHITE, c2 = PURPLE, n = 3, speed = 6, life = 0.4, s0 = 0.4, accel = Vector3.new(0, 4, 0) })
		end
	end)
end

-- BOUNCE CAP: a springy pink cap on their head while it lasts
local capsOn = setmetatable({}, { __mode = "k" })
H.r11cap = function(char, T)
	local head = char and char:FindFirstChild("Head")
	if not head then return end
	if capsOn[char] then for _, p in ipairs(capsOn[char]) do p:Destroy() end end
	local parts = {}
	local function add(props, off)
		local p = P(props) p.Anchored = false p.Massless = true
		p.CFrame = head.CFrame * off
		local w = Instance.new("WeldConstraint") w.Part0 = head w.Part1 = p w.Parent = p
		p.Name = "R11ACap" p.Parent = char
		table.insert(parts, p) keep(p)
	end
	add({ Size = Vector3.new(1.35, 0.85, 1.35), Color = PINK, Sphere = true }, CFrame.new(0, 0.6, 0))
	add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 1.5, 1.5), Color = WHITE }, CFrame.new(0, 0.45, -0.25) * CFrame.Angles(0, 0, math.rad(90)))
	add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 0.35, 0.35), Color = GOLD }, CFrame.new(0, 1.15, 0) * CFrame.Angles(0, 0, math.rad(90)))
	add({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.45, 0.45, 0.45), Color = WHITE }, CFrame.new(0, 1.45, 0))
	capsOn[char] = parts
	sound("Boing", head, 0.7, 1.3)
	task.delay(T, function() if capsOn[char] == parts then capsOn[char] = nil for _, p in ipairs(parts) do if p.Parent then p:Destroy() end end end end)
end
H.r11capEnd = function(char)
	local parts = capsOn[char]
	if parts then capsOn[char] = nil for _, p in ipairs(parts) do if p.Parent then p:Destroy() end end end
end
H.r11stomp = function(model, pos, by)
	if typeof(pos) ~= "Vector3" then return end
	sound("Boing", pos, 1.4, 1.05)
	ring(pos, PINK, 0.8, 4, 0.25, nil, 0.25)
	burst(pos, { tex = TEX.star or TEX.glow, c1 = WHITE, c2 = GOLD, n = 12, speed = 18, life = 0.4, s0 = 0.7 })
	if isMe(by) or isMe(model) then shake(1.5, 0.15) end
end

-- MEGA BEACH BALL: the ghost ball puffs up where it will start + its lane on the ground (everyone sees it coming), then the roll
H.r11ballWarn = function(char, start, look, size, inflate, dist)
	if typeof(start) ~= "Vector3" or typeof(look) ~= "Vector3" then return end
	sound("PowerUp", start, 1.0, 0.7)
	local g = P({ Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(start), Color = GOLD, Material = Enum.Material.Neon, Transparency = 0.7 })
	tw(g, inflate, { Size = Vector3.new(size, size, size), Transparency = 0.85 })
	Debris:AddItem(g, inflate + 0.05)
	local feet = start - Vector3.new(0, size / 2, 0)
	local strip = P({ Size = Vector3.new(size, 0.1, dist), CFrame = CFrame.lookAt(feet + look * (dist / 2) + Vector3.new(0, 0.12, 0), feet + look * (dist + 1) + Vector3.new(0, 0.12, 0)), Color = GOLD, Material = Enum.Material.Neon, Transparency = 0.75 })
	keep(strip)
	tw(strip, inflate + 3, { Transparency = 1 })
	Debris:AddItem(strip, inflate + 3.05)
end
H.r11ball = function(m, T)
	local b = m and m:FindFirstChild("Ball")
	if not b then return end
	sound("Boing", b, 1.2, 0.55)
	every(T, function(t, dt)
		if not b.Parent then return false end
		if math.floor(t / 0.5) ~= math.floor((t - dt) / 0.5) then sound("Drum", b, 0.6, 0.6, 0.6) end
	end)
end
H.r11ballEnd = function(m, at, why)
	if typeof(at) ~= "Vector3" then return end
	sound("BubblePop", at, 1.4, 0.55)
	burst(at, { tex = TEX.glow, seq = CONFETTI, n = 30, speed = 35, life = 0.7, s0 = 1.0, light = 0.25, accel = Vector3.new(0, -20, 0) })
	burst(at, { tex = TEX.smoke or TEX.glow, c1 = WHITE, n = 10, speed = 18, life = 0.6, s0 = 3, s1 = 1, light = 0.05 })
end
H.r11clear = function()
	clearLive()
	table.clear(shots)
	hidePrev(1)
	local pg = player:FindFirstChildOfClass("PlayerGui")
	local sp = pg and pg:FindFirstChild("R11ASplat") if sp then sp:Destroy() end
end

fxEv.OnClientEvent:Connect(function(kind, ...)
	local f = H[kind]
	if f then
		AC.stats.fx[kind] = (AC.stats.fx[kind] or 0) + 1
		local ok, err = pcall(f, ...)
		if not ok then warn("[R11AClient] " .. tostring(kind) .. ": " .. tostring(err)) end
	end
end)

-- every helper-A hit: the Nov 9 hit effect (flash, burst, streak, Pow) already plays; add the item's colour + its own sound on top
if n9Ev then
	n9Ev.OnClientEvent:Connect(function(kind, id, model, pos, ownerId, dir, power)
		if kind ~= "n9hit" or type(id) ~= "string" or not COL[id] then return end
		AC.stats.hits += 1
		local ok, err = pcall(function()
			local r = rootOf(model)
			local p = r and r.Position or pos
			if typeof(p) ~= "Vector3" then return end
			local sig = SIG[id]
			if sig then sound(sig[1], p, sig[2], sig[3]) end
			if id == "R11A_PartyBomb" or id == "R11A_PartyHorn" then
				burst(p, { tex = TEX.glow, seq = CONFETTI, n = 16, speed = 28, life = 0.55, s0 = 0.6, s1 = 0.4, light = 0.2, accel = Vector3.new(0, -16, 0) })
			elseif id == "R11A_CreamPie" then
				burst(p, { tex = TEX.smoke or TEX.glow, c1 = WHITE, c2 = PEARL, n = 14, speed = 18, life = 0.6, s0 = 0.9, s1 = 0.3, light = 0.05, accel = Vector3.new(0, -20, 0) })
			elseif id == "R11A_UppercutMitt" or id == "R11A_BounceCap" or id == "R11A_HomingBee" then
				burst(p, { tex = TEX.star or TEX.glow, c1 = WHITE, c2 = COL[id], n = 12, speed = 30, life = 0.4, s0 = 0.9 })
			else
				burst(p, { tex = TEX.glow, c1 = WHITE, c2 = COL[id], n = 12, speed = 35, life = 0.35, s0 = 0.9 })
			end
		end)
		if not ok then warn("[R11AClient] hit: " .. tostring(err)) end
	end)
end
return nil
````

