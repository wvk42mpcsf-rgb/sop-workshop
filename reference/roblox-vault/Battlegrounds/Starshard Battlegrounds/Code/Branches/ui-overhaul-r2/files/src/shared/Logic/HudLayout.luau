--!strict
-- Compact HUD and picker layout (codex/ui-polish: TikTok triage "compact bottom-centre HUD", UI Polish Spec
-- phone checks, Phone HUD Audit). Pure: every rect is in pixels inside the ScreenGui, whose ScreenInsets keep it
-- inside the device safe area (notch, home bar, Roblox top bar), so (0, 0, width, height) IS the safe area.
--
-- Rules the specs test: every touch target is at least Config.Ui.MinTouch (44 px); targets inside a panel that
-- pops open (Polish.menu, 0.96) are at least MenuTargetMin (46 px); the bars, the touch cluster, the top row,
-- the picker reminder and the KO feed never overlap; nothing leaves the safe area. Sizes on small phones shrink
-- the bars (a UIScale, not a touch target), never a button below 44 px.
export type Rect = { x: number, y: number, w: number, h: number }
export type Button = { action: string, text: string, x: number, y: number, size: number } -- centre + diameter

export type Hud = {
	touch: boolean,
	scale: number,
	topRow: Rect,
	heroes: Rect,
	shards: Rect,
	shop: Rect,
	settings: Rect, -- codex/ui-overhaul-r1: the gear that opens the Settings panel
	hint: Rect,
	feed: Rect,
	toast: Rect,
	bars: Rect, -- r2: the whole bottom-centre stack (name / HP / Surge / hotbar), UIScale'd by barsScale
	barsScale: number,
	barsDesign: Vector2Like,
	skills: boolean, -- the numbered hotbar shows (r2: on every device; touch taps its boxes)
	cluster: Rect, -- touch only (zero size otherwise)
	buttons: { Button },
	combo: Rect, -- r2: the screen-space combo counter (right of centre, above the stack)
	thumb: Rect, -- r2 touch: kept clear for the Roblox thumbstick (zero size otherwise)
	jump: Rect, -- r2 touch: where the Roblox jump button sits (TouchJump geometry; zero size otherwise)
}

export type Vector2Like = { x: number, y: number }

export type Picker = {
	portrait: boolean,
	title: Rect,
	titleSize: number,
	hint: Rect,
	back: Rect,
	list: Rect,
	cell: Vector2Like,
	columns: number,
	details: Rect,
	showMoves: boolean,
	play: Rect, -- relative to details
	confirm: Rect, -- relative to details: "SELECTED: NAME" line right above PLAY
}

-- codex/ui-overhaul-r1: the bars block in its design space (BARS_TOUCH / BARS_DESKTOP, UIScale'd by barsScale).
export type BarsBlock = {
	name: Rect,
	hpText: Rect,
	hp: Rect,
	guard: Rect,
	evasive: Rect,
	surge: Rect,
	surgeHit: Rect, -- r2: the Surge band (a tap target >= 64 design px tall on touch; tapping it is Surge)
	slots: { Rect }, -- r2: four numbered square skill boxes along the bottom (every device)
	labels: boolean, -- guard / evasive bars are tall enough to carry text
}

export type SettingsPanel = {
	panel: Rect, -- inside the safe area, centred
	header: number, -- title band height (close button lives here)
	close: Rect, -- relative to the panel
	scroll: Rect, -- relative to the panel: rows scroll here when they don't fit
	rowH: number,
	stacked: boolean, -- narrow: label on top, controls on a second line
	canvas: number, -- total row height (the scroll canvas)
	controlsW: number, -- width the controls need (toggle 96 or - value +)
}

local HudLayout = {}

HudLayout.MIN_TOUCH = 44
HudLayout.MENU_TARGET = 46
local GAP = 8

-- codex/ui-overhaul-r2 (TSB / JJS layout): the four skills left the thumb cluster for the numbered hotbar along
-- the bottom centre, and Surge is the ult bar itself (tap it, like JJS's Awakening bar). The cluster keeps the
-- action buttons around the Roblox jump button (bottom-right), and the bottom-left stays clear for the thumbstick.
-- Sizes are design pixels (scaled per screen, never below MinTouch).
HudLayout.TOUCH_BUTTONS = table.freeze({
	table.freeze({ action = "M1", text = "HIT", size = 96 }),
	table.freeze({ action = "Block", text = "BLOCK", size = 70 }),
	table.freeze({ action = "Dash", text = "DASH", size = 62 }),
	table.freeze({ action = "BreakFree", text = "FREE", size = 56 }),
})

-- Bars + hotbar stack design sizes (UIScale'd). Touch: 64 px boxes and a 64 px Surge tap band, so the smallest
-- allowed stack scale (SLOT_MIN_SCALE) still leaves 44 px targets. Desktop: 80 px boxes.
HudLayout.BARS_TOUCH = table.freeze({ x = 300, y = 184 })
HudLayout.BARS_DESKTOP = table.freeze({ x = 440, y = 184 })
HudLayout.TOUCH_SLOT = 64
HudLayout.SLOT_MIN_SCALE = 44 / 64
HudLayout.COMBO = table.freeze({ x = 160, y = 46 })

local function rect(x: number, y: number, w: number, h: number): Rect
	return { x = x, y = y, w = w, h = h }
end

function HudLayout.overlaps(a: Rect, b: Rect): boolean
	if a.w <= 0 or a.h <= 0 or b.w <= 0 or b.h <= 0 then
		return false
	end
	return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

function HudLayout.inside(r: Rect, width: number, height: number): boolean
	local eps = 1e-6
	return r.x >= -eps and r.y >= -eps and r.x + r.w <= width + eps and r.y + r.h <= height + eps
end

function HudLayout.buttonRect(b: Button): Rect
	return rect(b.x - b.size / 2, b.y - b.size / 2, b.size, b.size)
end

local function horizontal(a: Rect, b: Rect): boolean
	return a.x < b.x + b.w and b.x < a.x + a.w
end

-- Where Roblox's own jump button sits inside the safe area (PlayerScripts TouchJump: 70 px when the short side is
-- <= 500 px, else 120 px, inset from the bottom-right). Approximate: TouchGui measures the full screen.
function HudLayout.jumpRect(width: number, height: number): Rect
	local small = math.min(width, height) <= 500
	local size = if small then 70 else 120
	local y = if small then height - size - 20 else height - size * 1.75
	return rect(width - (size * 1.5 - 10), y, size, size)
end

-- The resting thumb area for the Roblox thumbstick, bottom-left. Nothing interactive goes here.
function HudLayout.thumbRect(width: number, height: number): Rect
	local portrait = height > width
	local w = math.min(width * 0.3, 260)
	local h = math.min(height * 0.55, 220, if portrait then height * 0.3 else math.huge)
	return rect(0, height - h, w, h)
end

local function bounds(buttons: { Button }): Rect
	local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
	for _, b in buttons do
		x0 = math.min(x0, b.x - b.size / 2)
		y0 = math.min(y0, b.y - b.size / 2)
		x1 = math.max(x1, b.x + b.size / 2)
		y1 = math.max(y1, b.y + b.size / 2)
	end
	return rect(x0, y0, x1 - x0, y1 - y0)
end

-- Top row: HEROES, Shards, SHOP, gear. R264 MUST FIX 2: on narrow phones the non-interactive Shards chip gives
-- way first, then HEROES / SHOP narrow, so the row (with full-height 44 px buttons) fits a 320 px safe area.
local function topRowWidths(width: number, margin: number, touch: boolean, rowH: number)
	local rowGap = if touch then 8 else 10
	local wideRow = 140 + 140 + 100 + 48 + 3 * rowGap
	local wide = width >= 600 and (not touch or width - 2 * margin - 300 - GAP >= wideRow)
	local heroesW, shardsW, shopW = if wide then 140 else 104, if wide then 140 else 92, if wide then 100 else 80
	local gearW = if wide then math.max(48, rowH) else rowH
	local available = width - 2 * margin
	local function total(): number
		return heroesW + shardsW + shopW + gearW + 3 * rowGap
	end
	if total() > available then
		shardsW = math.max(56, available - (heroesW + shopW + gearW + 3 * rowGap))
	end
	if total() > available then
		local spare = available - (shardsW + gearW + 3 * rowGap)
		heroesW = math.max(rowH, math.floor(spare * 0.56))
		shopW = math.max(rowH, spare - heroesW)
	end
	return rowGap, heroesW, shardsW, shopW, gearW
end

function HudLayout.hud(width: number, height: number, touch: boolean, minTouch: number?): Hud
	local min = minTouch or HudLayout.MIN_TOUCH
	local margin = if touch then 10 else 12
	local scale = if touch
		then math.clamp(math.min(width / 900, height / 420), 0.7, 1)
		else math.clamp(math.min(width / 1100, height / 640), 0.75, 1)

	local rowH = math.max(44, min)
	local rowGap, heroesW, shardsW, shopW, gearW = topRowWidths(width, margin, touch, rowH)
	local heroes = rect(margin, margin, heroesW, rowH)
	local shards = rect(heroes.x + heroesW + rowGap, margin + 2, shardsW, rowH - 4)
	local shop = rect(shards.x + shardsW + rowGap, margin, shopW, rowH)
	local settings = rect(shop.x + shopW + rowGap, margin, gearW, rowH)
	local topRow = rect(margin, margin, settings.x + gearW - margin, rowH)
	local hint = rect(margin, topRow.y + rowH + 6, math.min(300, width - 2 * margin), 46)
	local toast = rect((width - math.min(420, width - 2 * margin)) / 2, hint.y, math.min(420, width - 2 * margin), 40)

	-- Touch: action buttons hug the Roblox jump button; the thumbstick corner stays empty.
	local none = rect(width, height, 0, 0)
	local cluster, thumb, jump = none, none, none
	local buttons: { Button } = {}
	if touch then
		jump = HudLayout.jumpRect(width, height)
		thumb = HudLayout.thumbRect(width, height)
		local jx, jy, r = jump.x + jump.w / 2, jump.y + jump.h / 2, jump.w / 2
		local g = 12 * scale
		local size: { [string]: number } = {}
		for _, b in HudLayout.TOUCH_BUTTONS do
			size[b.action] = math.max(min, math.floor(b.size * scale + 0.5))
		end
		local m1x, m1y = jx - (r + g + size.M1 / 2), jy - 10 * scale
		m1y = math.min(m1y, height - size.M1 / 2)
		local dashY = jy - (r + g + size.Dash / 2)
		local centres: { [string]: { number } } = {
			M1 = { m1x, m1y },
			Block = { m1x, m1y - (size.M1 / 2 + g + size.Block / 2) },
			Dash = { jx, dashY },
			BreakFree = { jx, dashY - (size.Dash / 2 + g + size.BreakFree / 2) },
		}
		for _, b in HudLayout.TOUCH_BUTTONS do
			local c = centres[b.action]
			table.insert(buttons, { action = b.action, text = b.text, x = c[1], y = c[2], size = size[b.action] })
		end
		cluster = bounds(buttons)
	end

	-- The stack (name + HP, Surge, numbered hotbar): bottom-centre. Touch: between the thumbstick corner and the
	-- cluster when it fits (shrinking no further than SLOT_MIN_SCALE), otherwise stacked above both (portrait).
	local design = if touch then HudLayout.BARS_TOUCH else HudLayout.BARS_DESKTOP
	local barsScale = math.min(scale, (width - 2 * margin) / design.x)
	if touch then
		barsScale = math.max(barsScale, HudLayout.SLOT_MIN_SCALE)
	end
	local bw, bh = design.x * barsScale, design.y * barsScale
	local bars = rect((width - bw) / 2, height - margin - bh, bw, bh)
	if touch then
		local left, right = thumb.x + thumb.w + GAP, cluster.x - GAP
		local available = right - left
		if available >= bw then
			bars.x = math.clamp((width - bw) / 2, left, right - bw)
		elseif available >= design.x * HudLayout.SLOT_MIN_SCALE then
			barsScale = available / design.x
			bw, bh = design.x * barsScale, design.y * barsScale
			bars = rect(left, height - margin - bh, bw, bh)
		else
			bars.y = math.min(thumb.y, cluster.y) - GAP - bh
		end
	end

	-- Combo counter: centred just above the stack (where the eye already is during a fight).
	local combo =
		rect((width - HudLayout.COMBO.x) / 2, bars.y - 6 - HudLayout.COMBO.y, HudLayout.COMBO.x, HudLayout.COMBO.y)

	-- KO feed, top-right: below the top row and reminder when they share its columns; never into the bottom HUD.
	local feedW = math.min(300, width - 2 * margin)
	local beside = width - 2 * margin - topRow.w - GAP
	if touch and beside >= 220 then
		feedW = math.min(feedW, beside)
	end
	local feed = rect(width - margin - feedW, margin, feedW, 0)
	if horizontal(feed, rect(topRow.x, 0, topRow.w + GAP, 1)) or horizontal(feed, rect(hint.x, 0, hint.w + GAP, 1)) then
		feed.y = hint.y + hint.h + GAP
	end
	local floor = height - margin
	if touch and horizontal(feed, cluster) then
		floor = math.min(floor, cluster.y - GAP)
	end
	if horizontal(feed, bars) then
		floor = math.min(floor, bars.y - GAP)
	end
	if horizontal(feed, combo) then
		floor = math.min(floor, combo.y - GAP)
	end
	feed.h = math.max(0, math.min(200, floor - feed.y))

	return {
		touch = touch,
		scale = scale,
		topRow = topRow,
		heroes = heroes,
		shards = shards,
		shop = shop,
		settings = settings,
		hint = hint,
		feed = feed,
		toast = toast,
		bars = bars,
		barsScale = barsScale,
		barsDesign = { x = design.x, y = design.y },
		skills = true,
		cluster = cluster,
		buttons = buttons,
		combo = combo,
		thumb = thumb,
		jump = jump,
	}
end

-- R264 MUST FIX 1: the Settings panel reflows to the actual safe area. Width min(520, safe - 20); narrow panels
-- stack each row (label, then controls) instead of shrinking targets; rows scroll when the panel is short; the
-- close button stays in the header, inside the panel, in both orientations.
function HudLayout.settingsPanel(width: number, height: number, rows: number): SettingsPanel
	local margin = 10
	local target = HudLayout.MENU_TARGET
	local controlsW = 9 + target + 78 + target
	local pw = math.max(0, math.min(520, width - 2 * margin))
	local stacked = pw < 440
	local rowH = if stacked then 64 + target + 4 else 64
	local header = 64
	local canvas = rows * (rowH + 8) + 8
	local ph = math.max(0, math.min(header + canvas + 12, height - 2 * margin))
	return {
		panel = rect((width - pw) / 2, (height - ph) / 2, pw, ph),
		header = header,
		close = rect(pw - 12 - target, 9, target, target),
		scroll = rect(12, header, math.max(0, pw - 24), math.max(0, ph - header - 12)),
		rowH = rowH,
		stacked = stacked,
		canvas = canvas,
		controlsW = controlsW,
	}
end

-- Character select. Landscape: scrolling flat cards on the left, details on the right, the world showcase stage
-- in between (the one preview). Portrait: cards above, details along the bottom.
-- codex/ui-overhaul-r1: 160 x 112 so a card carries name, role, a two-line tagline and difficulty.
-- r2 (TSB / JJS picker): compact portrait tiles (big monogram + name band) in a grid on the left, the hero's
-- 3D preview fills the open middle of the screen, name / role / SELECT on the right.
HudLayout.CARD = table.freeze({ x = 104, y = 120 })

function HudLayout.picker(width: number, height: number): Picker
	local margin = 10
	local short = height < 500
	local portrait = height > width
	local back = rect(width - margin - 110, margin, 110, HudLayout.MENU_TARGET)
	local titleH = if short then 40 else 60
	local titleW = math.max(0, width - 2 * (margin + back.w + GAP))
	local title = rect((width - titleW) / 2, margin, titleW, titleH)
	local hint = rect(margin, title.y + titleH + 2, width - 2 * margin, 24)
	local top = hint.y + hint.h + 6
	local cardW = HudLayout.CARD.x
	local details: Rect
	local list: Rect
	local columns: number
	if portrait then
		local dh = math.min(300, math.floor((height - top - margin) * 0.45))
		details = rect(margin, height - margin - dh, width - 2 * margin, dh)
		columns = math.max(1, math.floor((width - 2 * margin + 10) / (cardW + 10)))
		-- At most two card rows tall so the world stage stays visible between the cards and the details.
		local twoRows = 2 * HudLayout.CARD.y + 10 + 8
		list = rect(margin, top, width - 2 * margin, math.min(twoRows, details.y - GAP - top))
	else
		local dw = math.min(330, math.floor(width * 0.42))
		details = rect(width - margin - dw, top, dw, math.min(420, height - top - margin))
		local room = details.x - GAP - margin - 8 -- 8 = scroll bar
		columns = math.clamp(math.floor((room + 10) / (cardW + 10)), 1, 3)
		list = rect(margin, top, columns * cardW + (columns - 1) * 10 + 8, height - top - margin)
	end
	local playH = 52
	local play = rect(12, details.h - 12 - playH, details.w - 24, playH)
	return {
		portrait = portrait,
		title = title,
		titleSize = if short then 32 else 48,
		hint = hint,
		back = back,
		list = list,
		cell = { x = cardW, y = HudLayout.CARD.y },
		columns = columns,
		details = details,
		showMoves = details.h >= 340, -- codex/ui-overhaul-r1: room for five move rows under stats + confirm
		play = play,
		confirm = rect(12, play.y - 4 - 22, details.w - 24, 22),
	}
end

-- r2 (TSB / JJS): the stack inside its design frame, top to bottom: name + HP number, the HP bar, guard | evasive,
-- the Surge (ult) bar right above the hotbar, then four numbered square skill boxes along the bottom (square so
-- the radial sweep is round). Touch: the Surge bar sits in a 64 px tap band and the boxes are 64 px buttons.
function HudLayout.barsBlock(touch: boolean): BarsBlock
	if touch then
		local d = HudLayout.BARS_TOUCH
		local slot = HudLayout.TOUCH_SLOT
		local gap = (d.x - 4 * slot) / 3
		local slots = {}
		for i = 1, 4 do
			table.insert(slots, rect((i - 1) * (slot + gap), d.y - slot, slot, slot))
		end
		return {
			name = rect(0, 0, 190, 18),
			hpText = rect(196, 0, d.x - 196, 18),
			hp = rect(0, 20, d.x, 20),
			guard = rect(0, 43, (d.x - 8) / 2, 6),
			evasive = rect((d.x + 8) / 2, 43, (d.x - 8) / 2, 6),
			surge = rect(0, 74, d.x, 20),
			surgeHit = rect(0, 52, d.x, 64),
			slots = slots,
			labels = false,
		}
	end
	local d = HudLayout.BARS_DESKTOP
	local slot, gap = 80, 12
	local x0 = (d.x - (4 * slot + 3 * gap)) / 2
	local slots = {}
	for i = 1, 4 do
		table.insert(slots, rect(x0 + (i - 1) * (slot + gap), d.y - slot, slot, slot))
	end
	return {
		name = rect(0, 0, 280, 22),
		hpText = rect(290, 0, d.x - 290, 22),
		hp = rect(0, 24, d.x, 28),
		guard = rect(0, 56, (d.x - 8) / 2, 14),
		evasive = rect((d.x + 8) / 2, 56, (d.x - 8) / 2, 14),
		surge = rect(0, 76, d.x, 18),
		surgeHit = rect(0, 74, d.x, 22),
		slots = slots,
		labels = true,
	}
end

-- Rows the card grid needs and the canvas height that holds them (the ScrollingFrame reaches every hero).
function HudLayout.canvasHeight(count: number, columns: number, cellH: number): number
	local rows = math.ceil(count / math.max(1, columns))
	return rows * cellH + math.max(0, rows - 1) * 10
end

return table.freeze(HudLayout)
