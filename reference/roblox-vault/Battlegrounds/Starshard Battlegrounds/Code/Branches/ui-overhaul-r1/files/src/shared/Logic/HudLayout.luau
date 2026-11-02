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
	bars: Rect,
	barsScale: number,
	barsDesign: Vector2Like,
	skills: boolean, -- the skill-card row shows under the bars (keyboard / gamepad)
	cluster: Rect, -- touch only (zero size otherwise)
	buttons: { Button },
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
	slots: { Rect }, -- desktop only: five square hotbar slots (M1 + four skills); empty on touch
	labels: boolean, -- guard / evasive bars are tall enough to carry text
}

local HudLayout = {}

HudLayout.MIN_TOUCH = 44
HudLayout.MENU_TARGET = 46
local GAP = 8

-- The touch cluster as authored for a 330 x 300 frame (the R0xx layout), scaled per screen.
HudLayout.CLUSTER = table.freeze({ w = 330, h = 300 })
HudLayout.TOUCH_BUTTONS = table.freeze({
	table.freeze({ action = "M1", text = "HIT", x = 250, y = 220, size = 104 }),
	-- codex/ui-overhaul-r1: skills 62 -> 68 so the move name and cooldown number fit under the glyph.
	table.freeze({ action = "Skill1", text = "1", x = 150, y = 250, size = 68 }),
	table.freeze({ action = "Skill2", text = "2", x = 160, y = 175, size = 68 }),
	table.freeze({ action = "Skill3", text = "3", x = 215, y = 115, size = 68 }),
	table.freeze({ action = "Skill4", text = "4", x = 290, y = 100, size = 68 }),
	table.freeze({ action = "Block", text = "BLOCK", x = 60, y = 250, size = 70 }),
	table.freeze({ action = "Dash", text = "DASH", x = 80, y = 170, size = 62 }),
	table.freeze({ action = "Surge", text = "SURGE", x = 110, y = 95, size = 62 }),
	table.freeze({ action = "BreakFree", text = "FREE", x = 190, y = 40, size = 56 }),
})

-- Bars block design sizes (UIScale'd): touch = bars only, keyboard/gamepad = bars + skill cards.
HudLayout.BARS_TOUCH = table.freeze({ x = 420, y = 88 })
HudLayout.BARS_DESKTOP = table.freeze({ x = 520, y = 176 })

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

function HudLayout.hud(width: number, height: number, touch: boolean, minTouch: number?): Hud
	local min = minTouch or HudLayout.MIN_TOUCH
	local margin = if touch then 10 else 12
	local scale = if touch
		then math.clamp(math.min(width / 900, height / 420), 0.7, 1)
		else math.clamp(math.min(width / 1100, height / 640), 0.75, 1)

	-- Top row: HEROES, Shards, SHOP, Settings gear. Buttons keep full height on every screen.
	-- Phones keep the KO feed in the top-right corner beside the row, so the row goes compact when they'd meet.
	local rowGap = if touch then 8 else 10
	local wideRow = 140 + 140 + 100 + 48 + 3 * rowGap
	local wide = width >= 600 and (not touch or width - 2 * margin - 300 - GAP >= wideRow)
	local heroesW, shardsW, shopW = if wide then 140 else 104, if wide then 140 else 92, if wide then 100 else 80
	local rowH = math.max(44, min)
	local gearW = if wide then math.max(48, rowH) else rowH
	local heroes = rect(margin, margin, heroesW, rowH)
	local shards = rect(heroes.x + heroesW + rowGap, margin + 2, shardsW, rowH - 4)
	local shop = rect(shards.x + shardsW + rowGap, margin, shopW, rowH)
	local settings = rect(shop.x + shopW + rowGap, margin, gearW, rowH)
	local topRow = rect(margin, margin, settings.x + gearW - margin, rowH)
	local hint = rect(margin, topRow.y + rowH + 6, math.min(300, width - 2 * margin), 46)
	local toast = rect((width - math.min(420, width - 2 * margin)) / 2, hint.y, math.min(420, width - 2 * margin), 40)

	-- Touch cluster, bottom-right.
	local cluster = rect(width, height, 0, 0)
	local buttons: { Button } = {}
	if touch then
		local cw, ch = HudLayout.CLUSTER.w * scale, HudLayout.CLUSTER.h * scale
		cluster = rect(width - margin - cw, height - margin - ch, cw, ch)
		for _, b in HudLayout.TOUCH_BUTTONS do
			table.insert(buttons, {
				action = b.action,
				text = b.text,
				x = cluster.x + b.x * scale,
				y = cluster.y + b.y * scale,
				size = math.max(min, math.floor(b.size * scale + 0.5)),
			})
		end
	end

	-- Bars: bottom-centre; beside the cluster when it fits, otherwise stacked above it (portrait).
	local design = if touch then HudLayout.BARS_TOUCH else HudLayout.BARS_DESKTOP
	local barsScale = math.min(scale, (width - 2 * margin) / design.x)
	local bw, bh = design.x * barsScale, design.y * barsScale
	local bars = rect((width - bw) / 2, height - margin - bh, bw, bh)
	if touch and bars.x + bars.w > cluster.x - GAP then
		local available = cluster.x - GAP - margin
		if available >= bw then
			bars.x = margin + (available - bw) / 2
		elseif available >= bw * 0.75 then
			barsScale *= available / bw
			bw, bh = design.x * barsScale, design.y * barsScale
			bars = rect(margin, height - margin - bh, bw, bh)
		else
			bars.y = cluster.y - GAP - bh
		end
	end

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
		skills = not touch,
		cluster = cluster,
		buttons = buttons,
	}
end

-- Character select. Landscape: scrolling flat cards on the left, details on the right, the world showcase stage
-- in between (the one preview). Portrait: cards above, details along the bottom.
-- codex/ui-overhaul-r1: 160 x 112 so a card carries name, role, a two-line tagline and difficulty.
HudLayout.CARD = table.freeze({ x = 160, y = 112 })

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
		columns = math.clamp(math.floor((room + 10) / (cardW + 10)), 1, 2)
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

-- The bars block inside its design frame. Desktop: name + HP number, a tall HP bar, guard | evasive, Surge, then
-- five square 80 px hotbar slots (square so the radial cooldown sweep is round). Touch: bars only (the skill
-- buttons live in the thumb cluster).
function HudLayout.barsBlock(touch: boolean): BarsBlock
	if touch then
		local d = HudLayout.BARS_TOUCH
		return {
			name = rect(0, 0, 250, 20),
			hpText = rect(256, 0, d.x - 256, 20),
			hp = rect(0, 22, d.x, 24),
			guard = rect(0, 50, (d.x - 8) / 2, 8),
			evasive = rect((d.x + 8) / 2, 50, (d.x - 8) / 2, 8),
			surge = rect(0, 62, d.x, 20),
			slots = {},
			labels = false,
		}
	end
	local d = HudLayout.BARS_DESKTOP
	local slot, gap = 80, 10
	local count = 5
	local x0 = (d.x - (count * slot + (count - 1) * gap)) / 2
	local slots = {}
	for i = 1, count do
		table.insert(slots, rect(x0 + (i - 1) * (slot + gap), d.y - slot, slot, slot))
	end
	return {
		name = rect(0, 0, 300, 22),
		hpText = rect(310, 0, d.x - 310, 22),
		hp = rect(0, 24, d.x, 28),
		guard = rect(0, 56, (d.x - 8) / 2, 14),
		evasive = rect((d.x + 8) / 2, 56, (d.x - 8) / 2, 14),
		surge = rect(0, 74, d.x, 18),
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
