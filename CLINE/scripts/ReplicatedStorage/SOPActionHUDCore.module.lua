-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: ReplicatedStorage.SOPActionHUDCore (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- SOPActionHUDCore (ReplicatedStorage ModuleScript) - Tab, lane C, Oct 14 2026.
-- The pure rules of the mobile action HUD (no Instances here, so every rule is unit-tested in Lune):
--   * which ICON the context item button shows for the held Tool (data-driven, see actionFor)
--   * where the buttons go around Roblox's jump button on any phone / tablet (layout)
--   * the two-half radial wipe used for the blessing cooldown and the sprint stamina arc (radial)
-- Geometry follows night/GUI-SYSTEM.md 6.13 (BedWars-mobile cluster around the jump button).
local Core = {}

Core.Config = {
	INK = Color3.fromRGB(21, 19, 31),
	DISC = Color3.fromRGB(255, 255, 255),
	PRESS = Color3.fromRGB(255, 243, 176),   -- disc tint while pressed
	SPRINT_ON = Color3.fromRGB(22, 212, 138), -- mint disc while sprint is on
	DISABLED = Color3.fromRGB(220, 225, 236),
	GOLD = Color3.fromRGB(255, 212, 59),
	Stroke = 4, Drop = 4, GlyphScale = 0.62,
	MinGap = 8,           -- px between any two buttons (and the jump button)
	MaxLeftFrac = 0.5,    -- the cluster never reaches into the left half (thumbstick side)
	MinButton = 46,       -- never draw a tap target smaller than this (px; Apple's 44 pt minimum + margin)
	PortraitLeftFrac = 0.3, -- portrait phones: the thumbstick sits low-left, so the cluster may reach further left
	-- centre offsets and sizes in units of the jump button's size j, from the jump button's centre (GUI-SYSTEM 6.13)
	Slots = {
		item     = { dx = -1.15, dy = -0.15, size = 1.00 },
		blessing = { dx = -0.45, dy = -1.15, size = 0.80 },
		sprint   = { dx = -2.05, dy = 0.25, size = 0.66 },
	},
	-- v235: when the main cluster would cover the hotbar (phones with 4+ items), SPRINT moves up beside ITEM instead
	AltSlots = {
		item     = { dx = -1.15, dy = -0.15, size = 1.00 },
		blessing = { dx = -0.45, dy = -1.15, size = 0.80 },
		sprint   = { dx = -1.90, dy = -0.95, size = 0.66 },
	},
	-- v235: smallest phones (iPhone SE) with a full hotbar: the whole cluster lifts above the hotbar line
	TightSlots = {
		item     = { dx = -1.20, dy = -0.85, size = 1.00 },
		blessing = { dx = 0.00, dy = -1.25, size = 0.80 },
		sprint   = { dx = -2.20, dy = -0.90, size = 0.66 },
	},
	-- v254: the arc (see Core.arc). Sizes in units of j; Gap = GapFrac * j clamped to GapMin..GapMax px between neighbours.
	Sizes = { item = 1.00, blessing = 0.80, shiftlock = 0.62, sprint = 0.66 },
	GapFrac = 0.2, GapMin = 12, GapMax = 18, -- (v254 values; v257 uses GapTablet / GapPhone below)
	-- v257 (the owner 9:06 PM Oct 14, 2nd time: "the UIs still are too close together bro reorganize it"): v254 kept 12-18 px
	-- between the button CIRCLES, but the gold rarity ring, the stamina arc and the item's "2" badge stick out past the
	-- circle, so on his iPad the real gaps were 0-6 px. Now every gap is measured edge to edge INCLUDING those (Core.shape)
	-- and is a fixed size that never shrinks: 26 px on tablets, 20 px on phones (min 24 / 18 in the tests).
	GapTablet = 26, GapPhone = 20, TabletMinSide = 500,
	Extra = { item = 2, blessing = 6.5, shiftlock = 3, sprint = 5.5 }, -- px past the circle: disc stroke / rarity ring / stamina arc
	Badge = { x = 0.80, y = 0.20, size = 0.32, stroke = 2.5 }, -- the item's uses badge (scale of the item button)
	-- { ITEM's angle round the jump button (deg, 180 = straight left), SHIFT LOCK on the outer row? }; tried in order
	Variants = { { 182, false }, { 165, false }, { 182, true }, { 165, true }, { 150, true }, { 132, true }, { 150, false }, { 132, false } },
	BaseMin = 64, BaseMax = 104, -- j is clamped to this (Roblox's jump is 70 on phones, 120 on tablets)
}

-- ===== context item icon =====
-- Explicit data wins:  ItemDefs.Items[id].action  >  ItemDefs.Items[id].ui.action  >  Tool attribute "ActionIcon".
-- Then the item's name (a Shield is kind "self" but must show a shield), then its kind, then the generic use glyph.
Core.KindIcon = {
	charge = "act_aim", target = "act_aim", throw = "act_throw", melee = "act_sword", place = "act_place",
	tramp = "act_place", trap = "act_place", tnt = "act_place", pad = "act_place", gust = "act_wind",
	tornado = "act_wind", windsock = "act_wind", windmill = "act_wind", dash = "act_dash", meter = "act_shield",
}
Core.NameIcon = { -- lower-case substrings of the tool / item name, checked in this order
	{ "shield", "act_shield" }, { "hammer", "act_slam" }, { "mallet", "act_slam" }, { "slam", "act_slam" },
	{ "sword", "act_sword" }, { "blade", "act_sword" }, { "katana", "act_sword" }, { "bat", "act_sword" },
	{ "bow", "act_aim" }, { "sling", "act_aim" }, { "blaster", "act_aim" }, { "gun", "act_aim" },
	{ "grapple", "act_grapple" }, { "hook", "act_grapple" }, { "drink", "act_drink" }, { "potion", "act_drink" },
	{ "soda", "act_drink" }, { "blower", "act_wind" }, { "fan", "act_wind" }, { "dash", "act_dash" },
}
Core.Labels = { -- what the icon means, for the PC/console caption and the text fallback (never emoji)
	act_sword = "SWING", act_aim = "AIM", act_shield = "BLOCK", act_throw = "THROW", act_place = "PLACE",
	act_drink = "DRINK", act_dash = "DASH", act_grapple = "HOOK", act_wind = "BLOW", act_slam = "SLAM",
	act_use = "USE", act_blessing = "ABILITY", act_sprint_on = "RUN", act_sprint_off = "RUN",
}

local function attr(tool, k)
	local ok, v = pcall(function() return tool:GetAttribute(k) end)
	return ok and v or nil
end

function Core.defFor(tool, defs)
	if not tool then return nil end
	local id = attr(tool, "ItemId")
	local items = defs and (defs.Items or defs)
	return (id and items and items[id]) or nil, id
end

function Core.actionFor(tool, defs): string?
	if not tool then return nil end
	local def, id = Core.defFor(tool, defs)
	if def then
		if type(def.action) == "string" then return def.action end
		if type(def.ui) == "table" and type(def.ui.action) == "string" then return def.ui.action end
	end
	local a = attr(tool, "ActionIcon")
	if type(a) == "string" and a ~= "" then return a end
	local names = string.lower(tostring(tool.Name or "") .. " " .. tostring(id or "") .. " " .. tostring(def and def.tool or ""))
	for _, pair in ipairs(Core.NameIcon) do
		if string.find(names, pair[1], 1, true) then return pair[2] end
	end
	if def then
		if def.kind == "self" and type(def.anims) == "table" and def.anims.use == "Drink" then return "act_drink" end
		local k = Core.KindIcon[def.kind]
		if k then return k end
	end
	return "act_use"
end

function Core.label(icon) return Core.Labels[icon or ""] or "USE" end

-- remaining uses for the gold badge (nil = unlimited / unknown -> no badge)
function Core.usesFor(tool, defs)
	if not tool then return nil end
	local u = attr(tool, "Uses")
	if type(u) ~= "number" then return nil end
	local def = Core.defFor(tool, defs)
	if def and (def.uses or 0) <= 0 then return nil end -- v286: no-ammo items (uses = 0) never badge, even with a stray Uses attribute
	local max = attr(tool, "MaxUses") or (def and def.uses)
	if type(max) == "number" and max <= 0 then return nil end
	return math.max(0, math.floor(u))
end

-- ===== layout =====
-- vp: Vector2 screen size (local px), safe: {Left,Top,Right,Bottom}, jumpPos/jumpSize: the jump button's rect in the
-- same local space. Returns { item = {x,y,s}, blessing = ..., sprint = ..., k = scale used } where x,y = CENTRE.
local function rect(c) return c.x - c.s / 2, c.y - c.s / 2, c.x + c.s / 2, c.y + c.s / 2 end
Core.rect = rect
local function gapBetween(a, b) -- edge gap between two circles (negative = overlap)
	local dx, dy = a.x - b.x, a.y - b.y
	return math.sqrt(dx * dx + dy * dy) - (a.s + b.s) / 2
end
Core.gap = gapBetween

-- circle vs rect: edge gap in px (negative = overlap)
local function gapRect(c, r)
	local px = math.clamp(c.x, r[1], r[3])
	local py = math.clamp(c.y, r[2], r[4])
	return math.sqrt((c.x - px) ^ 2 + (c.y - py) ^ 2) - c.s / 2
end
Core.gapRect = gapRect

-- avoid (v235, optional): list of rects { x0, y0, x1, y1 } in the same local space (the hotbar) that no button may cover
-- v254 (the owner: "organize all the control UIs together so they don't take up too much space ... BUT they also have space
-- away from each other"): one compact ARC around the jump button, built so every neighbour gap is the SAME (Gap px, 12-18
-- scaled): ITEM left of jump, BLESSING up-left, SHIFT LOCK on top, SPRINT tucked in the notch outside ITEM + BLESSING.
-- If the arc would cover the hotbar / NEXT ITEM pill / water meter or leave the screen, it rotates upward (Variants), then
-- shrinks (k), so it is never worse than before.
local function deg(a) return math.rad(a) end
-- v257: a button's footprint = its disc + whatever is drawn past it (ring / arc / stroke) + the item's badge, as circles
-- relative to the button centre. gapShapes = the smallest edge-to-edge gap between two footprints (negative = overlap).
function Core.shape(name, c)
	local C = Core.Config
	local list = { { dx = 0, dy = 0, r = c.s / 2 + ((C.Extra and C.Extra[name]) or 0) } }
	if name == "item" and C.Badge then
		local B = C.Badge
		table.insert(list, { dx = (B.x - 0.5) * c.s, dy = (B.y - 0.5) * c.s, r = B.size * c.s / 2 + B.stroke })
	end
	return list
end
local function circles(name, c)
	local out = {}
	for _, p in ipairs(Core.shape(name, c)) do table.insert(out, { x = c.x + p.dx, y = c.y + p.dy, r = p.r }) end
	return out
end
Core.circles = circles
local function gapShapes(na, a, nb, b)
	local best = math.huge
	for _, p in ipairs(circles(na, a)) do
		for _, q in ipairs(circles(nb, b)) do
			best = math.min(best, math.sqrt((p.x - q.x) ^ 2 + (p.y - q.y) ^ 2) - p.r - q.r)
		end
	end
	return best
end
Core.gapShapes = gapShapes
local function gapShapeRect(name, c, r)
	local best = math.huge
	for _, p in ipairs(circles(name, c)) do
		local px, py = math.clamp(p.x, r[1], r[3]), math.clamp(p.y, r[2], r[4])
		best = math.min(best, math.sqrt((p.x - px) ^ 2 + (p.y - py) ^ 2) - p.r)
	end
	return best
end
Core.gapShapeRect = gapShapeRect
function Core.gapFor(vp)
	local C = Core.Config
	return (math.min(vp.X, vp.Y) > C.TabletMinSide) and C.GapTablet or C.GapPhone
end
-- v257 arc: ITEM left of the jump button, BLESSING up-left, SHIFT LOCK on top, SPRINT in the notch outside ITEM +
-- BLESSING (or, lockOuter, SHIFT LOCK on the outer row too). Every footprint keeps at least G from every other one.
function Core.arc(jump, j, itemAng, sizes, lockOuter, G)
	local C = Core.Config
	G = G or C.GapTablet
	local rj = jump.s / 2
	local function sz(n) return math.max(C.MinButton, sizes[n] * j) end
	local function at(a, d, s) return { x = jump.x + d * math.cos(deg(a)), y = jump.y - d * math.sin(deg(a)), s = s } end
	local o = { gapPx = G }
	local placed = { { "jump", jump } }
	local function clear(name, c)
		for _, pr in ipairs(placed) do
			if gapShapes(name, c, pr[1], pr[2]) < G - 0.01 then return false end
		end
		return true
	end
	local si, sb, ss, sp = sz("item"), sz("blessing"), sz("shiftlock"), sz("sprint")
	-- ITEM: as close to the jump button as its footprint (badge included) allows
	local d = rj + si / 2
	local c = at(itemAng, d, si)
	for _ = 1, 400 do
		if clear("item", c) then break end
		d += 0.5
		c = at(itemAng, d, si)
	end
	o.item = c
	table.insert(placed, { "item", c })
	-- walk round the ring (upward) until the next button clears everything placed so far by G; the ring radius is the
	-- smallest that clears the jump button
	local a = itemAng
	local function nextOnRing(name, s)
		local dd = rj + s / 2
		while gapShapes(name, at(a, dd, s), "jump", jump) < G do dd += 0.5 end
		for _ = 1, 720 do
			a -= 0.5
			local cc = at(a, dd, s)
			if clear(name, cc) then return cc end
		end
		return at(a, dd, s)
	end
	-- the spot outside two placed buttons A, B (away from the jump button), as close to the jump button as allowed
	local function notch(name, s, A, B, nA, nB)
		local ex = (C.Extra and C.Extra[name]) or 0
		local ra = A.s / 2 + ((C.Extra and C.Extra[nA]) or 0) + s / 2 + ex + G
		local rb = B.s / 2 + ((C.Extra and C.Extra[nB]) or 0) + s / 2 + ex + G
		local dx, dy = B.x - A.x, B.y - A.y
		local dd = math.max(math.sqrt(dx * dx + dy * dy), 1e-3)
		local m = (ra * ra - rb * rb + dd * dd) / (2 * dd)
		local h = math.sqrt(math.max(ra * ra - m * m, 0))
		local mx, my = A.x + m * dx / dd, A.y + m * dy / dd
		local p1 = { x = mx + h * dy / dd, y = my - h * dx / dd, s = s }
		local p2 = { x = mx - h * dy / dd, y = my + h * dx / dd, s = s }
		local function far(p) return (p.x - jump.x) ^ 2 + (p.y - jump.y) ^ 2 end
		local cc = far(p1) >= far(p2) and p1 or p2
		-- (the badge or a third button can still be too close: step straight away from the jump button until clear)
		local ux, uy = cc.x - jump.x, cc.y - jump.y
		local ul = math.max(math.sqrt(ux * ux + uy * uy), 1e-3)
		ux, uy = ux / ul, uy / ul
		for _ = 1, 300 do
			if clear(name, cc) then break end
			cc = { x = cc.x + ux, y = cc.y + uy, s = s }
		end
		return cc
	end
	o.blessing = nextOnRing("blessing", sb)
	table.insert(placed, { "blessing", o.blessing })
	if lockOuter then
		o.sprint = notch("sprint", sp, o.item, o.blessing, "item", "blessing")
		table.insert(placed, { "sprint", o.sprint })
		o.shiftlock = notch("shiftlock", ss, o.blessing, o.sprint, "blessing", "sprint") -- (tight screens: SHIFT LOCK on the outer row, above SPRINT)
	else
		o.shiftlock = nextOnRing("shiftlock", ss) -- SHIFT LOCK on the ring, on top of the jump button
		table.insert(placed, { "shiftlock", o.shiftlock })
		o.sprint = notch("sprint", sp, o.item, o.blessing, "item", "blessing") -- SPRINT: tucked in outside ITEM + BLESSING
	end
	return o
end
Core.Buttons = { "item", "blessing", "shiftlock", "sprint" }
-- smallest edge gap between any two of jump + the 4 buttons, footprints included (what the tests and mockups check)
function Core.minGap(o)
	local names = { "jump", "item", "blessing", "shiftlock", "sprint" }
	local best, pair = math.huge, ""
	for i = 1, #names do
		for k = i + 1, #names do
			local g = gapShapes(names[i], o[names[i]], names[k], o[names[k]])
			if g < best then best, pair = g, names[i] .. "/" .. names[k] end
		end
	end
	return best, pair
end
-- v266: startK (optional) = the player's Settings "Button Size" (Small 0.86 / Normal 1 / Big 1.14). The search starts there
-- and still steps down until every button fits with the same gaps, so Big never overlaps (nil = 1, the old behaviour).
function Core.layout(vp, safe, jumpPos, jumpSize, avoid, startK)
	local C = Core.Config
	safe = safe or { Left = 0, Top = 0, Right = 0, Bottom = 0 }
	local jx, jy = jumpPos.X + jumpSize.X / 2, jumpPos.Y + jumpSize.Y / 2
	local jump = { x = jx, y = jy, s = math.max(jumpSize.X, jumpSize.Y) }
	local j0 = math.clamp(jump.s, C.BaseMin, C.BaseMax)
	local G = Core.gapFor(vp)
	local leftFrac = (vp.Y > vp.X) and C.PortraitLeftFrac or C.MaxLeftFrac
	local minX = math.max(safe.Left + C.MinGap, vp.X * leftFrac)
	local minY = math.max(safe.Top, 0) + C.MinGap
	local maxX = vp.X - (safe.Right or 0) - C.MinGap
	local maxY = vp.Y - (safe.Bottom or 0) - C.MinGap
	avoid = avoid or {}
	local function place(k, v)
		local j = j0 * k
		local out = Core.arc(jump, j, v[1], C.Sizes, v[2], G)
		out.k, out.j, out.jump, out.ang, out.lockOuter = k, j, jump, v[1], v[2]
		return out
	end
	local function fits(o, useAvoid)
		local need = G - 0.01
		for _, name in ipairs(Core.Buttons) do
			for _, p in ipairs(circles(name, o[name])) do
				if p.x - p.r < minX or p.y - p.r < minY or p.x + p.r > maxX or p.y + p.r > maxY then return false end
			end
			if useAvoid ~= false then for _, r in ipairs(avoid) do if gapShapeRect(name, o[name], r) < C.MinGap then return false end end end
		end
		return Core.minGap(o) >= need
	end
	local function search(useAvoid) -- v257: biggest buttons first (any arc shape), then the next size down
		local k0 = math.clamp(tonumber(startK) or 1, 0.66, 1.2)
		-- v266: Big tries 1.14, 1.12 ... 1.02 and then the Normal steps (1.0, 0.98, ...), so Big is never smaller than Normal (0.02 steps: the arc fit is not monotonic)
		local ks, k = {}, k0
		local step = (k0 == 1) and 0.04 or 0.02 -- Normal keeps the v257 steps exactly (same layouts as before)
		while k > 1.0001 do table.insert(ks, k) k -= step end
		k = math.min(k0, 1)
		while k > 0.62 do table.insert(ks, k) k -= step end
		for _, kk in ipairs(ks) do
			for _, v in ipairs(C.Variants) do
				local o = place(kk, v)
				if fits(o, useAvoid) then return o, true end
			end
		end
		return place(0.62, C.Variants[1]), false
	end
	local o, ok = search(true)
	if ok and (o.ang ~= C.Variants[1][1] or o.lockOuter ~= C.Variants[1][2]) then o.alt = true end
	if not ok and #avoid > 0 then o, ok = search(false) end
	-- last resort (tiny or odd screens): keep the scaled cluster, then push each button inside the screen
	if not ok then
		for _, name in ipairs(Core.Buttons) do
			local b = o[name]
			b.x = math.clamp(b.x, minX + b.s / 2, math.max(minX + b.s / 2, maxX - b.s / 2))
			b.y = math.clamp(b.y, minY + b.s / 2, math.max(minY + b.s / 2, maxY - b.s / 2))
		end
	end
	o.fits = fits(o, true)
	o.fitsScreen = fits(o, false)
	o.minGap = Core.minGap(o)
	return o
end
-- ===== radial wipe =====
-- f in [0,1] = how much of the circle is covered, clockwise from 12 o'clock. Two clipped halves each hold a circle with a
-- UIGradient (Transparency 0 on the gradient's first half, 1 on its second). Returns the two gradients' Rotation and
-- whether each half is shown at all.
function Core.radial(f)
	f = math.clamp(f or 0, 0, 1)
	local a = f * 360
	local right = math.clamp(a, 0, 180)        -- right half: 12 -> 6 o'clock
	local left = 180 + math.clamp(a - 180, 0, 180) -- left half: 6 -> 12 o'clock
	return right, left, a > 0, a > 180
end
Core.RADIAL_TRANSPARENCY = { { 0, 0 }, { 0.5, 0 }, { 0.501, 1 }, { 1, 1 } }

function Core.cooldownText(remain)
	if remain <= 0 then return "" end
	if remain < 1 then return string.format("%.1f", remain) end
	return tostring(math.ceil(remain))
end

return Core
