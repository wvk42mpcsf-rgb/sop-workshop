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
	-- graphics-r1 (TSB/JJS UI Study 4.3): the slim HP bar sits top-right; guard (3 px) only while blocking, under it;
	-- the "hp / 100" numbers only with Settings "Show HP numbers", left of the bar.
	hp: Rect,
	hpText: Rect,
	guard: Rect,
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
	detail: PickerDetail, -- r309-polish: the stack inside the details panel's 12 px padding
}

-- codex/r309-polish (R309 MUST FIX, phones): the details panel's inner stack, top to bottom: name, role pill,
-- blurb, tagline, POWER / SPEED / RANGE bars, (moves), the NOW PLAYING / SELECTED line and PLAY. Relative to the
-- padded content box. On short panels (667x375 and 706x339 phones after the 58 px inset) the old fixed offsets put
-- NOW PLAYING and PLAY over the stat bars; here nothing overlaps: the tagline drops first, then the rows tighten,
-- then the confirm line moves up into the blurb's slot (the role pill still says the role). PLAY stays >= 46 px.
export type PickerDetail = {
	compact: boolean,
	title: Rect,
	titleSize: number,
	pill: Rect,
	blurb: Rect?, -- nil = hidden
	blurbRoom: number?, -- codex/release-fixes-r1: px the blurb may grow to when it wraps (pickerBlurb)
	blurbFit: BlurbFit?, -- set by pickerDetailFor: how the current hero's blurb is drawn
	tagline: Rect?, -- nil = hidden
	stats: Rect,
	statRow: number, -- height of one stat row (3 rows), or of the single text line when statLine
	statText: number,
	statLine: boolean?, -- r309-polish-2 tight step: stats are one text line, the pill sits on the name line
	tight: boolean?,
	moves: Rect?, -- nil = hidden
	confirm: Rect,
	play: Rect,
}

-- codex/ui-overhaul-r1: the bars block in its design space (BARS_TOUCH / BARS_DESKTOP, UIScale'd by barsScale).
-- graphics-r1 (TSB/JJS UI Study 4.1 / 4.2): the slim bottom stack. The Surge label and gold pill, the slot numbers
-- (above the boxes on desktop, inside the box top on phones), four square boxes, and the evasive pip left of box 1.
export type BarsBlock = {
	surgeLabel: Rect,
	surge: Rect, -- the gold pill
	surgeHit: Rect, -- touch: the tap band around the pill (>= 44 px after scaling); desktop: inert
	numbers: { Rect },
	slots: { Rect }, -- four numbered square skill boxes along the bottom (every device)
	evasive: Rect, -- the vertical evasive pip, left of box 1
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

export type ShopPanel = {
	panel: Rect, -- inside the safe area, centred
	header: number, -- title band height (close button lives here)
	short: boolean, -- short screens: tighter header, smaller title
	title: Rect, -- relative to the panel
	subtitle: Rect, -- relative to the panel
	close: Rect, -- relative to the panel
	scroll: Rect, -- relative to the panel: the rows scroll here
}

export type PassRow = {
	stacked: boolean, -- narrow rows: name + blurb on top, price + button on their own line below
	h: number, -- row height
	name: Rect, -- all relative to the row
	blurb: Rect,
	price: Rect,
	button: Rect,
}

local HudLayout = {}

HudLayout.MIN_TOUCH = 44
HudLayout.MENU_TARGET = 46
local GAP = 8

-- codex/ui-overhaul-r2 (TSB / JJS layout): the four skills left the thumb cluster for the numbered hotbar along
-- the bottom centre, and Surge is the ult bar itself (tap it, like JJS's Awakening bar). The cluster keeps the
-- action buttons around the Roblox jump button (bottom-right), and the bottom-left stays clear for the thumbstick.
-- Sizes are design pixels (scaled per screen, never below MinTouch).
-- graphics-r1 (UI Study 4.4): 84 / 64 / 60 / 52 design px, icon-only in our own shapes (Hud draws them).
HudLayout.TOUCH_BUTTONS = table.freeze({
	table.freeze({ action = "M1", text = "HIT", size = 84 }),
	table.freeze({ action = "Block", text = "BLOCK", size = 64 }),
	table.freeze({ action = "Dash", text = "DASH", size = 60 }),
	table.freeze({ action = "BreakFree", text = "FREE", size = 52 }),
})

-- Bars + hotbar stack design sizes (UIScale'd). Touch: 64 px boxes and a 64 px Surge tap band, so the smallest
-- allowed stack scale (SLOT_MIN_SCALE) still leaves 44 px targets. Desktop: 80 px boxes.
-- graphics-r1 (UI Study 4.1-4.3, P0 "shrink the phone stack"): HP moved top-right, so the stack is only the Surge
-- pill + four boxes. Touch: 56 px boxes and a 54 px Surge tap band, so the stack never shrinks below 44 / 54
-- (both stay >= 44 px). The stack's top stays in the bottom 28% of a landscape phone.
HudLayout.BARS_TOUCH = table.freeze({ x = 254, y = 110 })
HudLayout.BARS_DESKTOP = table.freeze({ x = 324, y = 120 })
HudLayout.TOUCH_SLOT = 56
HudLayout.TOUCH_BAND = 54
HudLayout.SLOT_MIN_SCALE = 44 / 54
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
-- graphics-r1 (UI Study 4.5): icon-only 44 x 44 chips (Heroes, Shop, Settings) and a small Shards counter.
local function topRowWidths(width: number, margin: number, touch: boolean, rowH: number)
	local rowGap = if touch then 8 else 10
	local heroesW, shardsW, shopW = rowH, 104, rowH
	local gearW = rowH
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
	-- Order (UI Study 4.5): Heroes, Shop, Settings icons, then the small Shards counter (28 px tall, non-interactive).
	local heroes = rect(margin, margin, heroesW, rowH)
	local shop = rect(heroes.x + heroesW + rowGap, margin, shopW, rowH)
	local settings = rect(shop.x + shopW + rowGap, margin, gearW, rowH)
	local shards = rect(settings.x + gearW + rowGap, margin + (rowH - 28) / 2, shardsW, 28)
	local topRow = rect(margin, margin, shards.x + shardsW - margin, rowH)

	-- Slim HP top-right (UI Study 4.3 + Owner's TSB reference): 220 x 6 on phones, 296 x 8 on desktop; guard 3 px
	-- under it; the optional numbers sit left of the bar.
	local hpFull = if touch then 220 else 296
	local hpW = math.min(hpFull, width - 2 * margin - topRow.w - GAP - 72)
	local hpY = margin + 8
	if hpW < 120 then -- narrow portrait: the bar drops under the chips, still right-aligned
		hpW = math.min(hpFull, width - 2 * margin - 72)
		hpY = topRow.y + rowH + 8
	end
	local hp = rect(width - margin - hpW, hpY, hpW, if touch then 6 else 8)
	local guard = rect(hp.x, hp.y + hp.h + 3, hpW, 3)
	local hpText = rect(hp.x - 70, hp.y + hp.h / 2 - 8, 64, 16)
	local hudTop = rect(hpText.x, hp.y - 8, width - margin - hpText.x, guard.y + guard.h - (hp.y - 8))

	-- The "Pick a hero" reminder: top centre, one line (UI Study 4.5), below anything it shares columns with.
	local hintW = math.min(300, width - 2 * margin)
	local hint = rect((width - hintW) / 2, margin, hintW, 30)
	if
		horizontal(hint, rect(topRow.x, 0, topRow.w + GAP, 1)) or horizontal(hint, rect(hudTop.x - GAP, 0, hudTop.w, 1))
	then
		hint.y = math.max(topRow.y + rowH, hudTop.y + hudTop.h) + 6
	end
	local toastW = math.min(420, width - 2 * margin)
	local toast = rect((width - toastW) / 2, hint.y + hint.h + 6, toastW, 40)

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
	-- Phones: a 6 px bottom margin (UI Study 4.1).
	local bottomMargin = if touch then 6 else margin
	local bars = rect((width - bw) / 2, height - bottomMargin - bh, bw, bh)
	if touch then
		local left, right = thumb.x + thumb.w + GAP, cluster.x - GAP
		local available = right - left
		if available >= bw then
			bars.x = math.clamp((width - bw) / 2, left, right - bw)
		elseif available >= design.x * HudLayout.SLOT_MIN_SCALE then
			barsScale = available / design.x
			bw, bh = design.x * barsScale, design.y * barsScale
			bars = rect(left, height - bottomMargin - bh, bw, bh)
		else
			bars.y = math.min(thumb.y, cluster.y) - GAP - bh
		end
	end

	-- Combo counter. Desktop: centred just above the stack (where the eye already is during a fight).
	-- R295 MUST FIX 2 (phones): the centred counter sat in the middle of a 666x374 screen, over the fight. Phones put
	-- it top-left, under the chip row (and the reminder when it shares columns), TSB-style, clear of the
	-- thumbstick corner; HudLayout.comboClearOfCentre is the rule the spec checks.
	local combo =
		rect((width - HudLayout.COMBO.x) / 2, bars.y - 6 - HudLayout.COMBO.y, HudLayout.COMBO.x, HudLayout.COMBO.y)
	if touch then
		combo = rect(margin, topRow.y + rowH + GAP, HudLayout.COMBO.x, HudLayout.COMBO.y)
		if horizontal(combo, rect(hint.x - GAP, 0, hint.w + 2 * GAP, 1)) then
			combo.y = math.max(combo.y, hint.y + hint.h + GAP)
		end
		if horizontal(combo, rect(hudTop.x - GAP, 0, hudTop.w + GAP, 1)) then
			combo.y = math.max(combo.y, hudTop.y + hudTop.h + GAP)
		end
	end

	-- KO feed, top-right under the HP bar (3 rows, UI Study 4.5); below the top row and reminder when they share
	-- its columns; never into the bottom HUD.
	local feedW = math.min(260, width - 2 * margin)
	local beside = width - 2 * margin - topRow.w - GAP
	if touch and beside >= 200 then
		feedW = math.min(feedW, beside)
	end
	local besideHint = width - margin - (hint.x + hint.w) - GAP
	if besideHint >= 160 then
		feedW = math.min(feedW, besideHint)
	end
	-- R295: on phones the feed leaves the combo counter's columns when there is room for a 140 px feed beside it.
	-- ui-roster-combined: on the narrowest phones (320 wide) the counter gives up a few px (never under 120).
	if touch then
		combo.w = math.max(120, math.min(combo.w, width - 2 * margin - GAP - 140))
	end
	local besideCombo = width - margin - (combo.x + combo.w) - GAP
	if touch and besideCombo >= 140 then
		feedW = math.min(feedW, besideCombo)
	end
	local feed = rect(width - margin - feedW, hudTop.y + hudTop.h + GAP, feedW, 0)
	if horizontal(feed, rect(topRow.x, 0, topRow.w + GAP, 1)) then
		feed.y = math.max(feed.y, topRow.y + rowH + GAP)
	end
	if horizontal(feed, rect(hint.x, 0, hint.w + GAP, 1)) then
		feed.y = math.max(feed.y, hint.y + hint.h + GAP)
	end
	local floor = height - margin
	if touch and horizontal(feed, cluster) then
		floor = math.min(floor, cluster.y - GAP)
	end
	if horizontal(feed, bars) then
		floor = math.min(floor, bars.y - GAP)
	end
	if not touch and horizontal(feed, combo) then
		floor = math.min(floor, combo.y - GAP)
	end
	feed.h = math.max(0, math.min(3 * 28 + 2 * 4, floor - feed.y))
	if touch and HudLayout.overlaps(feed, combo) then
		combo.y = feed.y + feed.h + GAP -- no room beside the feed: the counter drops under it
	end
	-- Short landscape phones (844x320): under the reminder would reach the thumbstick, so the counter sits beside
	-- the reminder instead, still in the top band.
	if touch and HudLayout.overlaps(combo, thumb) then
		combo.x, combo.y = hint.x + hint.w + GAP, hint.y
	end

	return {
		touch = touch,
		scale = scale,
		topRow = topRow,
		heroes = heroes,
		shards = shards,
		shop = shop,
		settings = settings,
		hp = hp,
		hpText = hpText,
		guard = guard,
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

-- graphics-r1 MUST FIX (phone Shop): the Shop was a fixed 640 x 500 frame, so on a phone it ran past the safe area
-- (title under the Roblox buttons, rows cut off). Like Settings it now sizes to the safe area; the title band stays
-- inside the panel with the close button in it, and the rows scroll below.
function HudLayout.shopPanel(width: number, height: number): ShopPanel
	local margin = 10
	local target = HudLayout.MENU_TARGET
	local pw = math.max(0, math.min(640, width - 2 * margin))
	local ph = math.max(0, math.min(500, height - 2 * margin))
	local short = ph < 460
	local header = if short then 62 else 80
	local titleH = if short then 30 else 40
	return {
		panel = rect((width - pw) / 2, (height - ph) / 2, pw, ph),
		header = header,
		short = short,
		title = rect(20, if short then 6 else 12, math.max(0, pw - 40 - target), titleH),
		subtitle = rect(20, if short then 38 else 52, math.max(0, pw - 40 - target), 18),
		close = rect(pw - 10 - target, if short then 8 else 10, target, target),
		scroll = rect(14, header, math.max(0, pw - 28), math.max(0, ph - header - 10)),
	}
end

-- Character select. Landscape: scrolling flat cards on the left, details on the right, the world showcase stage
-- in between (the one preview). Portrait: cards above, details along the bottom.
-- codex/ui-overhaul-r1: 160 x 112 so a card carries name, role, a two-line tagline and difficulty.
-- r2 (TSB / JJS picker): compact portrait tiles (big monogram + name band) in a grid on the left, the hero's
-- 3D preview fills the open middle of the screen, name / role / SELECT on the right.
HudLayout.CARD = table.freeze({ x = 104, y = 120 })

-- ui-roster-combined (15 heroes): in landscape the grid keeps 3 columns, and widens to 4 or 5 only when 3 would
-- make the list scroll and the wider grid still leaves at least a quarter of the screen for the 3D preview stage.
-- Phones keep 3 columns and scroll (the stage matters more than seeing every tile at once).
HudLayout.PICKER_STAGE_MIN = 0.25

-- R285 MUST FIX (Codex review of a1a060d): a Shop pass row laid out for its real width. The old fixed
-- `0.36 * width - 100` BUY/status button was 5.84 px at 360 wide and negative at 320. Wide rows (>= 480) keep one line:
-- name/blurb on the left, then the price chip, then the button (120..170 px). Narrower rows stack: name and blurb get
-- the full width, the price chip and the button share a second line, the button is never under MIN_TOUCH (44) and
-- never overlaps the chip. Widths are the row's own width (list width minus its side padding).
HudLayout.PASS_ROW_WIDE = 480

-- R307 (long price): the Shop price chip. "R$ 199" fits the 84 px chip at 18 px, but a long price such as
-- "R$ 1,000,000" (6.5 em) spilled out of it. The chip widens up to maxW, then the text steps down to fit, never
-- below minSize. Widths use a conservative advance per glyph (BuilderSansExtraBold digits are ~0.56 em; 0.62 used).
HudLayout.PRICE_CHIP = table.freeze({ w = 84, maxW = 112, h = 34, pad = 6, size = 18, minSize = 11 })
local NARROW_GLYPHS = table.freeze({ [","] = true, ["."] = true, [" "] = true, ["'"] = true })

-- "R$ 1,000,000": the price exactly as set on Roblox, with thousands separators.
function HudLayout.robuxText(amount: number): string
	local digits = tostring(math.max(0, math.floor(amount)))
	local grouped = digits:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if grouped:sub(1, 1) == "," then
		grouped = grouped:sub(2)
	end
	return `R$ {grouped}`
end

-- Estimated advance of `text` in em (upper bound for the chip font).
function HudLayout.textEm(text: string): number
	local em = 0
	for _, code in utf8.codes(text) do
		em += if NARROW_GLYPHS[utf8.char(code)] then 0.32 else 0.62
	end
	return em
end

export type PriceChip = { w: number, h: number, textSize: number, fits: boolean }
function HudLayout.priceChip(text: string): PriceChip
	local spec = HudLayout.PRICE_CHIP
	local em = HudLayout.textEm(text)
	local w = math.clamp(math.ceil(em * spec.size) + 2 * spec.pad, spec.w, spec.maxW)
	local size = math.min(spec.size, math.floor((w - 2 * spec.pad) / math.max(em, 1e-6)))
	local textSize = math.max(spec.minSize, size)
	return { w = w, h = spec.h, textSize = textSize, fits = em * textSize <= w - 2 * spec.pad }
end

-- codex/r309-polish: the pass blurb (TextSize 14, wrapped). R309 found the Aura Pack blurb cut mid-sentence
-- ("...Surge and") at 360x719: the fixed 28 px box holds two lines, the blurb needs three. Lines are estimated with
-- textEm (an upper bound), so the box is never too short; it is never under the old 28 px either.
-- codex/r309-polish: the Shop style picker chips (Aura / KO effect choices). 50 px tall so the press squash shows
-- inside the 0.96 menu pop (see MotionPolicy.pressScale); 46 px chips were clamped to ~0.996.
HudLayout.SHOP_CHOICE = table.freeze({ auraW = 92, w = 130, h = 50 })
HudLayout.PASS_BLURB = table.freeze({ size = 14, line = 16, minH = 28 })
function HudLayout.blurbLines(text: string, width: number, textSize: number?): number
	local size = textSize or HudLayout.PASS_BLURB.size
	if width <= 0 then
		return 1
	end
	local lines, lineW = 1, 0
	local space = 0.32 * size
	for word in string.gmatch(text, "%S+") do
		local ww = HudLayout.textEm(word) * size
		if lineW > 0 and lineW + space + ww > width then
			lines += 1
			lineW = ww
		else
			lineW += (if lineW > 0 then space else 0) + ww
		end
		while lineW > width do -- a single word longer than the line wraps by characters
			lines += 1
			lineW -= width
		end
	end
	return lines
end

local function blurbHeight(text: string?, width: number): number
	local spec = HudLayout.PASS_BLURB
	if not text then
		return spec.minH
	end
	return math.max(spec.minH, HudLayout.blurbLines(text, width, spec.size) * spec.line)
end

-- `chipWidth` is the price chip width for the row (HudLayout.priceChip; the widest price so the columns line up).
-- `blurb` (optional) is the pass blurb: the blurb box and the row grow to hold all of it (r309-polish).
function HudLayout.shopPassRow(width: number, chipWidth: number?, blurb: string?): PassRow
	local w = math.max(0, width)
	local pad, chipH = 10, HudLayout.PRICE_CHIP.h
	local chipW = chipWidth or HudLayout.PRICE_CHIP.w
	local target = HudLayout.MENU_TARGET
	if w >= HudLayout.PASS_ROW_WIDE then
		local bw = math.floor(math.clamp(w * 0.3, 120, 170))
		local bx = w - pad - bw
		local cx = bx - GAP - chipW
		local textW = math.max(0, cx - GAP - pad)
		local bh = blurbHeight(blurb, textW)
		return {
			stacked = false,
			h = 54 + (bh - HudLayout.PASS_BLURB.minH),
			name = rect(pad, 2, textW, 24),
			blurb = rect(pad, 24, textW, bh),
			price = rect(cx, 10, chipW, chipH),
			button = rect(bx, 4, bw, target),
		}
	end
	local textW = math.max(0, w - 2 * pad)
	local bw = math.floor(math.clamp(w - 2 * pad - chipW - GAP, HudLayout.MIN_TOUCH, 170))
	local bh = blurbHeight(blurb, textW)
	local top = 56 + (bh - HudLayout.PASS_BLURB.minH)
	return {
		stacked = true,
		h = top + target + 6,
		name = rect(pad, 2, textW, 24),
		blurb = rect(pad, 26, textW, bh),
		price = rect(pad, top + (target - chipH) / 2, chipW, chipH),
		button = rect(math.max(pad, w - pad - bw), top, bw, target),
	}
end

function HudLayout.picker(width: number, height: number, count: number?): Picker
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
		local fit = math.floor((room + 10) / (cardW + 10))
		columns = math.clamp(fit, 1, 3)
		local listH = height - top - margin
		local heroes = count or 0
		if columns == 3 and HudLayout.canvasHeight(heroes, 3, HudLayout.CARD.y) > listH then
			for wider = 4, math.min(5, fit) do
				local listW = wider * cardW + (wider - 1) * 10 + 8
				local stage = details.x - GAP - (margin + listW)
				if stage < width * HudLayout.PICKER_STAGE_MIN then
					break
				end
				columns = wider
				if HudLayout.canvasHeight(heroes, wider, HudLayout.CARD.y) <= listH then
					break
				end
			end
		end
		list = rect(margin, top, columns * cardW + (columns - 1) * 10 + 8, listH)
	end
	local detail = HudLayout.pickerDetail(details.w - 24, details.h - 24)
	local play = rect(12 + detail.play.x, 12 + detail.play.y, detail.play.w, detail.play.h)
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
		showMoves = detail.moves ~= nil, -- codex/ui-overhaul-r1: room for five move rows under stats + confirm
		play = play,
		confirm = rect(12 + detail.confirm.x, 12 + detail.confirm.y, detail.confirm.w, detail.confirm.h),
		detail = detail,
	}
end

-- codex/release-fixes-r1 (release test 5.1): the picker's role blurb ("Tough up close. Soaks hits, wins trades.")
-- was cut off in the SE's 214 px details column. Fit it, in order: one line at 15 down to 12 px; wrapped at 14..12 px
-- when the layout has room below (`room`: the tight layout's free space, or the tagline slot, which the blurb then
-- takes); the first sentence on one line ("Tough up close.") with the full text in a tooltip; last, one 12 px line
-- truncated with "..." plus the tooltip. Widths come from blurbLines / textEm (upper bounds), so a fit really fits.
HudLayout.PICKER_BLURB = table.freeze({ size = 15, wrapSize = 14, minSize = 12, lineH = 18, maxH = 40 })
export type BlurbFit = {
	text: string, -- what the label shows
	textSize: number,
	h: number,
	lines: number,
	wrapped: boolean,
	truncated: boolean, -- TextTruncate.AtEnd may cut it: show the tooltip
	tooltip: boolean, -- the label shows less than the full blurb: the full text is in the tooltip
}
local function oneLine(text: string, width: number, spec: typeof(HudLayout.PICKER_BLURB)): number?
	for size = spec.size, spec.minSize, -1 do
		if HudLayout.blurbLines(text, width, size) <= 1 and HudLayout.textEm(text) * size <= width then
			return size
		end
	end
	return nil
end
function HudLayout.pickerBlurb(text: string, width: number, room: number): BlurbFit
	local spec = HudLayout.PICKER_BLURB
	local size = oneLine(text, width, spec)
	if size then
		return {
			text = text,
			textSize = size,
			h = spec.lineH,
			lines = 1,
			wrapped = false,
			truncated = false,
			tooltip = false,
		}
	end
	for wrapSize = spec.wrapSize, spec.minSize, -1 do
		local lines = HudLayout.blurbLines(text, width, wrapSize)
		local h = lines * (wrapSize + 3)
		if h <= room then
			return {
				text = text,
				textSize = wrapSize,
				h = math.max(spec.lineH, h),
				lines = lines,
				wrapped = true,
				truncated = false,
				tooltip = false,
			}
		end
	end
	local first = string.match(text, "^(.-[%.!?])%s")
	local firstSize = if first then oneLine(first, width, spec) else nil
	if first and firstSize then
		return {
			text = first,
			textSize = firstSize,
			h = spec.lineH,
			lines = 1,
			wrapped = false,
			truncated = false,
			tooltip = true,
		}
	end
	return {
		text = text,
		textSize = spec.minSize,
		h = spec.lineH,
		lines = 1,
		wrapped = false,
		truncated = true,
		tooltip = true,
	}
end

-- The details stack for a padded content box `w` x `h` (see PickerDetail). The roomy layout keeps the old
-- offsets exactly (name 0, pill 36, blurb 62, tagline 80, stats 102 + 3 x 18, moves from 162, confirm 22 px
-- 4 px above a 52 px PLAY at the bottom); it is used whenever the stats end above the confirm line.
HudLayout.PICKER_MOVES_MIN = 316 -- content height (details 340 - 2 x 12) with room for five move rows
function HudLayout.pickerDetail(w: number, h: number): PickerDetail
	w, h = math.max(0, w), math.max(0, h)
	local target = HudLayout.MENU_TARGET
	local confirmH = 22
	local roomyPlayH = 52
	local roomyConfirmY = h - roomyPlayH - 4 - confirmH
	if 102 + 3 * 18 + 4 <= roomyConfirmY then
		local showMoves = h >= HudLayout.PICKER_MOVES_MIN
		return {
			compact = false,
			title = rect(0, 0, w, 32),
			titleSize = 30,
			pill = rect(0, 36, w, 22),
			blurb = rect(0, 62, w, 18),
			blurbRoom = 36, -- a wrapped blurb takes the tagline slot (CharacterSelect hides the tagline then)
			tagline = rect(0, 80, w, 18),
			stats = rect(0, 102, w, 54),
			statRow = 18,
			statText = 13,
			moves = if showMoves then rect(0, 162, w, math.max(0, roomyConfirmY - 4 - 162)) else nil,
			confirm = rect(0, roomyConfirmY, w, confirmH),
			play = rect(0, h - roomyPlayH, w, roomyPlayH),
		}
	end
	-- Compact: name 28, pill 20, PLAY 46 at the bottom; fit the rest above it with 4 px gaps.
	local playH = math.max(target, math.min(roomyPlayH, h - 160))
	local play = rect(0, h - playH, w, playH)
	local title = rect(0, 0, w, 28)
	local pill = rect(0, 30, w, 20)
	local y = pill.y + pill.h + 4
	local bottom = play.y - 4 -- everything above PLAY ends here
	local statRow = 18
	-- try: blurb, tagline, stats, confirm (tagline drops first, then rows tighten to 15, then confirm takes the blurb slot)
	local function need(lines: number, row: number, withConfirm: boolean): number
		return lines * 18 + 3 * row + (if withConfirm then 4 + 20 else 0)
	end
	local room = bottom - y
	local lines, confirmInBlurb = 2, false
	if need(2, 18, true) > room then
		lines = 1
		if need(1, 18, true) > room then
			statRow = 15
			if need(1, 15, true) > room then
				confirmInBlurb = true
				-- the last resort: rows shrink (never under 12 px) so the bars still end above PLAY
				statRow = math.clamp(math.floor((room - 4 - 20) / 3), 12, 15)
			end
		end
	end
	if confirmInBlurb and math.floor((room - 4 - 20) / 3) < 15 then
		-- r309-polish-2 tight step (Roblox Dev's 3:08 PM spec, 320-tall phones such as 568x320 / 844x320 after the
		-- top bar): the role pill goes on the name line, the confirm line sits under it, and the stats become one
		-- 18 px text line, because 12 px bars (4 px segments) are too small to read and still hit PLAY.
		local pillW = math.min(110, w)
		local line = rect(0, 56, w, 18)
		local tightBlurb: Rect? = nil
		if line.y + line.h + 4 + 18 <= bottom then
			tightBlurb = rect(0, line.y + line.h + 4, w, 18)
		end
		local tightRoom = if tightBlurb then math.min(HudLayout.PICKER_BLURB.maxH, bottom - tightBlurb.y) else 0
		return {
			compact = true,
			tight = true,
			title = rect(0, 0, math.max(0, w - pillW - 8), 28),
			titleSize = 26,
			pill = rect(math.max(0, w - pillW), 4, pillW, 20),
			blurb = tightBlurb,
			blurbRoom = tightRoom,
			tagline = nil,
			stats = line,
			statRow = 18,
			statText = 13,
			statLine = true,
			moves = nil,
			confirm = rect(0, 32, w, 20),
			play = play,
		}
	end
	local blurb: Rect? = nil
	local tagline: Rect? = nil
	local confirm: Rect
	if confirmInBlurb then
		confirm = rect(0, y, w, 20) -- 20 px: the same readable line as below the stats
		y += 20
	else
		blurb = rect(0, y, w, 18)
		y += 18
		if lines >= 2 then
			tagline = rect(0, y, w, 18)
			y += 18
		end
	end
	local stats = rect(0, y, w, 3 * statRow)
	if not confirmInBlurb then
		confirm = rect(0, math.max(stats.y + stats.h + 4, bottom - 20), w, 20)
	end
	return {
		compact = true,
		title = title,
		titleSize = 26,
		pill = pill,
		blurb = blurb,
		blurbRoom = if blurb then (if tagline then 36 else 18) else 0,
		tagline = tagline,
		stats = stats,
		statRow = statRow,
		statText = if statRow >= 18 then 13 else 12,
		moves = nil,
		confirm = confirm :: Rect,
		play = play,
	}
end

-- codex/release-fixes-r1 (5.1): the details stack for one hero's blurb. A blurb that wraps takes the tagline slot
-- (the tagline hides) or, with no tagline, pushes the stats down and squeezes their rows (never under 15 px, the
-- compact step's own size) so nothing reaches the confirm line or PLAY.
function HudLayout.pickerDetailFor(w: number, h: number, text: string): PickerDetail
	local d = HudLayout.pickerDetail(w, h)
	local b = d.blurb
	if not b then
		return d
	end
	local room = d.blurbRoom or b.h
	local squeezable = d.tagline == nil and d.compact and not d.statLine
	if squeezable then
		room = b.h + math.max(0, d.confirm.y - 4 - (d.stats.y + 3 * 15))
	end
	local fit = HudLayout.pickerBlurb(text, b.w, room)
	local out = table.clone(d)
	out.blurb = rect(b.x, b.y, b.w, fit.h)
	out.blurbFit = fit
	local extra = fit.h - b.h
	if extra > 0 then
		if d.tagline then
			out.tagline = nil
		elseif squeezable then
			local statsY = d.stats.y + extra
			local row = math.min(d.statRow, math.floor((d.confirm.y - 4 - statsY) / 3))
			out.stats = rect(d.stats.x, statsY, d.stats.w, 3 * row)
			out.statRow = row
			out.statText = if row >= 18 then 13 else 12
		end
	end
	return out
end

-- graphics-r1 (UI Study 4.1 / 4.2): the stack inside its design frame, top to bottom: the Surge label and gold
-- pill, then four square boxes with the evasive pip left of box 1. Desktop: 72 px boxes, 8 px gaps, the numbers
-- above the boxes. Touch: 56 px boxes, 6 px gaps, the numbers inside the box top, the pill inside a 54 px tap band.
function HudLayout.barsBlock(touch: boolean): BarsBlock
	local d = if touch then HudLayout.BARS_TOUCH else HudLayout.BARS_DESKTOP
	local slot = if touch then HudLayout.TOUCH_SLOT else 72
	local gap = if touch then 6 else 8
	local x0 = 12 -- 6 px pip + 6 px gap
	local slotY = d.y - slot
	local slots, numbers = {}, {}
	for i = 1, 4 do
		local x = x0 + (i - 1) * (slot + gap)
		table.insert(slots, rect(x, slotY, slot, slot))
		table.insert(numbers, if touch then rect(x, slotY + 2, slot, 13) else rect(x, slotY - 16, slot, 15))
	end
	local rowW = 4 * slot + 3 * gap
	local pillW = if touch then 220 else 296
	local pillX = x0 + (rowW - pillW) / 2
	if touch then
		return {
			surgeLabel = rect(pillX, 18, pillW, 13),
			surge = rect(pillX, 34, pillW, 10),
			surgeHit = rect(pillX, 0, pillW, HudLayout.TOUCH_BAND),
			numbers = numbers,
			slots = slots,
			evasive = rect(0, slotY, 6, slot),
		}
	end
	return {
		surgeLabel = rect(pillX, 0, pillW, 14),
		surge = rect(pillX, 18, pillW, 10),
		surgeHit = rect(pillX, 16, pillW, 14),
		numbers = numbers,
		slots = slots,
		evasive = rect(0, slotY, 6, slot),
	}
end

-- Rows the card grid needs and the canvas height that holds them (the ScrollingFrame reaches every hero).
function HudLayout.canvasHeight(count: number, columns: number, cellH: number): number
	local rows = math.ceil(count / math.max(1, columns))
	return rows * cellH + math.max(0, rows - 1) * 10
end

-- R295 MUST FIX 2: the screen's centre zone (the middle 40 % each way) where the fight happens. On phones the
-- combo counter stays out of it.
function HudLayout.centreZone(width: number, height: number): Rect
	return rect(width * 0.3, height * 0.3, width * 0.4, height * 0.4)
end

function HudLayout.comboClearOfCentre(hud: Hud, width: number, height: number): boolean
	return not HudLayout.overlaps(hud.combo, HudLayout.centreZone(width, height))
end

return table.freeze(HudLayout)
