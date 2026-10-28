--!strict
-- codex/ui-overhaul-r1: the one shared UI theme (tokens only, no Roblox types), so every screen pulls the same
-- colours, fonts, corner radii, strokes, spacing and text sizes, and Lune can test contrast and phone text sizes.
-- UI/Theme turns these into Color3 / Font / UDim. The look: flat slate panels, thin cool outlines, one gold call to
-- action, bold sans-serif type (built-in Roblox fonts only), bright readable bars. The old chunky cartoon style
-- (LuckiestGuy / FredokaOne, glossy highlights, gold shine loop) and the neon-galaxy picker are gone.
local Palette = require("./Palette")

export type Rgb = Palette.Rgb
export type TextRole = "caption" | "small" | "body" | "label" | "heading" | "title" | "display" | "number"
export type FontRole = "display" | "heading" | "body" | "ui" | "number"

local UiTheme = {}

local function rgb(r: number, g: number, b: number): Rgb
	return table.freeze({ r, g, b })
end

-- Colours. Text tokens (text, textDim, surgeText, accentText) are checked against panel / raised in the specs.
UiTheme.colors = table.freeze({
	ink = rgb(0x0B, 0x0F, 0x15), -- bar tracks, full-screen scrims
	panel = Palette.slate, -- #18202B base panels
	raised = Palette.raised, -- #253143 raised panels, ghost buttons, idle cards
	selected = rgb(0x2E, 0x3D, 0x54), -- the chosen card / row
	line = rgb(0x46, 0x55, 0x6B), -- 1 px panel outline
	text = Palette.pale, -- #F3F0E9
	textDim = Palette.subdued, -- #BBC4D0
	textOnLight = Palette.slate, -- text on gold / cyan / green fills
	gold = Palette.gold, -- #EDBC72 the one call to action, focus, "you" in the KO feed
	goldText = rgb(0xF8, 0xD6, 0x9C), -- R307: small gold wording (picker NOW PLAYING / SELECTED); thin glyphs need it lighter
	cyan = rgb(0x5C, 0xC8, 0xF0), -- secondary buttons (SHOP), info toasts
	health = rgb(0x4A, 0xDE, 0x80),
	healthMid = rgb(0xFA, 0xCC, 0x15),
	healthLow = rgb(0xF2, 0x54, 0x5B),
	trail = rgb(0xFF, 0xE3, 0xB3), -- damage-trail chip behind the health fill
	guard = rgb(0x60, 0xA5, 0xFA),
	evasive = rgb(0x22, 0xD3, 0xEE),
	surge = Palette.gold, -- Surge pill fill (graphics-r1, UI Study 4.2: gold, not pink)
	surgeHi = rgb(0xFF, 0xF3, 0xD6), -- the pill's light end
	drain = rgb(0x3A, 0x4A, 0x66), -- the hotbar's top-anchored cooldown fill
	surgeText = Palette.surgeText, -- Surge wording on slate
	shard = rgb(0xC8, 0xAA, 0xFF),
	danger = rgb(0xF2, 0x54, 0x5B),
	good = rgb(0x4A, 0xDE, 0x80),
	cooldown = rgb(0x05, 0x08, 0x0C), -- cooldown sweep (drawn at CooldownAlpha)
})

-- Transparency for layered fills.
UiTheme.alpha = table.freeze({
	panel = 0.06, -- panels stay nearly opaque so text over a busy arena stays readable
	hudPanel = 0.2, -- skill slots and the feed sit lighter over the fight
	track = 0.2,
	cooldown = 0.35,
	scrim = 0.35, -- picker side scrims
	-- R295: Shop / Settings panels (and so their headers) are fully opaque: at 0.06 the HUD chip row showed faintly
	-- through the SHOP header on 666x374 / 801x413 phones (R294 receipts).
	menuPanel = 0,
})

-- Fonts: built-in Roblox families only (Enum.Font names; UI/Theme calls Font.fromEnum).
UiTheme.fonts = table.freeze({
	display = "GothamBlack", -- titles, hero names, big numbers
	heading = "GothamBold",
	body = "BuilderSansBold",
	ui = "BuilderSansExtraBold", -- buttons, chips, key caps
	number = "GothamBold", -- cooldown numbers, HP
})

UiTheme.radius = table.freeze({ sm = 4, md = 6, lg = 8, xl = 12 })
UiTheme.stroke = table.freeze({ hair = 1, bold = 2, focus = 3 })
UiTheme.space = table.freeze({ xs = 4, sm = 8, md = 12, lg = 16, xl = 24 })

UiTheme.text = table.freeze({
	caption = 12,
	small = 14,
	body = 16,
	label = 18,
	heading = 22,
	title = 32,
	display = 44,
	number = 22,
})

-- graphics-r1 MUST FIX (ghost buttons): a UIGradient on a TextButton multiplies its TEXT colour as well as its fill,
-- so v26's "colour gradient over a white fill" turned pale ghost text (on #253143) into dark-on-dark. Buttons now
-- carry their colour in BackgroundColor3 and the gradient is a grey shade only: { position, multiplier } keypoints,
-- full white across the text band with a slightly darker foot.
UiTheme.buttonShade = table.freeze({
	table.freeze({ 0, 1 }),
	table.freeze({ 0.82, 1 }),
	table.freeze({ 1, 0.8 }),
})

-- The shade multiplier at gradient position t (0 top .. 1 bottom), linear between keypoints.
function UiTheme.shadeAt(t: number): number
	local keys = UiTheme.buttonShade
	for index = 2, #keys do
		local a, b = keys[index - 1], keys[index]
		if t <= b[1] then
			local span = b[1] - a[1]
			local alpha = if span > 0 then (t - a[1]) / span else 1
			return a[2] + (b[2] - a[2]) * alpha
		end
	end
	return keys[#keys][2]
end

-- Ghost buttons (X, OFF, +/-, SHOP, gear, unpicked choices): a lifted slate fill with a visible outline.
UiTheme.ghost = table.freeze({
	fill = UiTheme.colors.selected, -- #2E3D54 (was raised #253143, barely off the panel)
	stroke = Palette.subdued, -- #BBC4D0 outline (was the 1 px panel line)
	strokeTransparency = 0.35,
	strokeThickness = 1.5,
	flat = true, -- R274: Theme.buttonStyle disables the button's UIGradient on ghost buttons (flat fill)
})

-- No text the player has to read goes under this many pixels after HUD / phone scaling.
UiTheme.MIN_TEXT = 11

-- Text size for a role after a layout scale, floored at MIN_TEXT.
function UiTheme.textSize(role: TextRole, scale: number?): number
	local base = UiTheme.text[role]
	return math.max(UiTheme.MIN_TEXT, math.floor(base * (scale or 1) + 0.5))
end

-- The smallest layout scale at which a role still meets MIN_TEXT without the floor kicking in.
function UiTheme.minScale(role: TextRole): number
	return UiTheme.MIN_TEXT / UiTheme.text[role]
end

-- WCAG AA: 4.5:1 for body text, 3:1 for large/bold text (>= 18 px bold here).
function UiTheme.readable(fg: Rgb, bg: Rgb, large: boolean?): boolean
	return Palette.contrast(fg, bg) >= (if large then 3 else 4.5)
end

-- R295 MUST FIX 3 (deterministic contrast): the colours a button style draws, used by UI/Theme.buttonStyle AND the
-- contrast spec, so the spec checks the exact tokens the renderer paints (not PNG samples).
export type ButtonStyle = "primary" | "gold" | "coral" | "ghost"
export type ButtonState = "normal" | "pressed" | "disabled" | "locked"
function UiTheme.buttonColors(style: ButtonStyle): { fill: Rgb, text: Rgb, outline: Rgb }
	if style == "ghost" then
		return { fill = UiTheme.ghost.fill, text = UiTheme.colors.text, outline = UiTheme.ghost.stroke }
	end
	local fill = if style == "gold"
		then UiTheme.colors.gold
		elseif style == "coral" then UiTheme.colors.health
		else UiTheme.colors.cyan
	return { fill = fill, text = UiTheme.colors.textOnLight, outline = fill }
end

-- Button states. "pressed" keeps the normal colours (the press is a UIScale squash only, MotionPolicy.pressScale);
-- "disabled" (NOT ON SALE YET, OWNED) and "locked" (the padlocked Shop choices) are drawn as ghost buttons too.
UiTheme.BUTTON_STATES = table.freeze({ "normal", "pressed", "disabled", "locked" } :: { ButtonState })
function UiTheme.stateStyle(base: ButtonStyle, state: ButtonState): ButtonStyle
	if state == "disabled" or state == "locked" then
		return "ghost"
	end
	return base
end

-- The HUD icon chips (Heroes / Shop / Settings): a slate fill at `alpha` transparency over the arena, pale icons.
UiTheme.hudChip = table.freeze({
	fill = UiTheme.colors.panel,
	alpha = 0.2,
	icon = UiTheme.colors.text,
	stroke = UiTheme.colors.textDim,
	strokeTransparency = 0.35,
})

-- The Settings +/- steppers are drawn bars (R295: the "–" / "+" glyphs were too thin to read on phones).
UiTheme.stepIcon = table.freeze({ length = 18, thickness = 4 })

-- What a colour drawn at `transparency` over `under` looks like (straight alpha blend, 0..255 channels).
function UiTheme.over(color: Rgb, transparency: number, under: Rgb): Rgb
	local a = 1 - transparency
	return {
		math.floor(color[1] * a + under[1] * (1 - a) + 0.5),
		math.floor(color[2] * a + under[2] * (1 - a) + 0.5),
		math.floor(color[3] * a + under[3] * (1 - a) + 0.5),
	}
end

-- The arena extremes a translucent HUD element can sit over (sky glare to a black shadow).
UiTheme.ARENA_EXTREMES = table.freeze({ table.freeze({ 255, 255, 255 }), table.freeze({ 0, 0, 0 }) })

-- The picker header band (ink, UIGradient transparency 0.1 -> 0.35 at 70 % of 100 px): BACK sits in y 10..56,
-- so the band behind it is at most this transparent.
UiTheme.pickerHeaderAlpha = 0.1 + (56 / 100) / 0.7 * 0.25

-- R307 (R303 desk picker receipts): small picker text renders thinner than its token. The glyph cores of the three
-- sub-AA labels only got ~62 % of the way from the measured background to the declared colour (HEXCHARGE 0.64,
-- the tagline 0.62, NOW PLAYING 0.61 on green), so the measured text sat at 4.20-4.44:1 although the tokens were
-- 8.3-9.0:1. Picker small text is therefore checked as drawn at GLYPH_COVERAGE (below every measured value)
-- against the backgrounds measured in that capture (the darkest-to-lightest ends found behind each label).
UiTheme.GLYPH_COVERAGE = 0.6
UiTheme.PICKER_MEASURED_BG = table.freeze({
	cardBand = table.freeze({ 47, 51, 56 }) :: Rgb, -- roster card name band (lightest of the 12 measured)
	details = table.freeze({ 32, 41, 50 }) :: Rgb, -- details panel behind the tagline
	confirm = table.freeze({ 27, 36, 45 }) :: Rgb, -- details panel bottom, behind PickerConfirm
})
-- Roster card names: the hero's glow lerped this far toward white (was 0.55; HEXCHARGE measured 4.44:1).
UiTheme.cardNameLift = 0.8

-- What a thin glyph of colour `fg` measures as over `bg` (fg blended at `coverage` over bg, 0..255 channels).
function UiTheme.rendered(fg: Rgb, bg: Rgb, coverage: number?): Rgb
	return UiTheme.over(fg, 1 - (coverage or UiTheme.GLYPH_COVERAGE), bg)
end

function UiTheme.cardNameColor(glow: Rgb): Rgb
	local t = UiTheme.cardNameLift
	return {
		glow[1] + (255 - glow[1]) * t,
		glow[2] + (255 - glow[2]) * t,
		glow[3] + (255 - glow[3]) * t,
	}
end

export type PickerTextEntry = { id: string, fg: Rgb, bg: Rgb }
-- Every small picker label R303 measured, in every colour it can take, with its measured background.
function UiTheme.pickerTextAudit(glows: { [string]: Rgb }): { PickerTextEntry }
	local c, bg = UiTheme.colors, UiTheme.PICKER_MEASURED_BG
	local out: { PickerTextEntry } = {
		{ id = "picker.tagline", fg = c.text, bg = bg.details },
		{ id = "picker.confirm.owned", fg = c.goldText, bg = bg.confirm },
		{ id = "picker.confirm.locked", fg = c.text, bg = bg.confirm },
	}
	local ids = {}
	for id in glows do
		table.insert(ids, id)
	end
	table.sort(ids)
	for _, id in ids do
		table.insert(out, { id = `picker.card.{id}`, fg = UiTheme.cardNameColor(glows[id]), bg = bg.cardBand })
	end
	return out
end

-- The R282 contrast audit: every ghost control the Acceptance matrix names, with the surface it sits on.
-- `backdrops` are the Theme colours (or composites) directly around the button.
export type AuditEntry = { id: string, style: ButtonStyle, backdrops: { Rgb } }
function UiTheme.contrastAudit(): { AuditEntry }
	local c = UiTheme.colors
	local menu = { c.panel, c.raised } -- Shop / Settings: opaque panel (menuPanel = 0) and the raised row cards
	local hud = {}
	for _, arena in UiTheme.ARENA_EXTREMES do
		table.insert(hud, UiTheme.over(UiTheme.hudChip.fill, UiTheme.hudChip.alpha, arena))
	end
	local header = {}
	for _, arena in UiTheme.ARENA_EXTREMES do
		table.insert(header, UiTheme.over(c.ink, UiTheme.pickerHeaderAlpha, arena))
	end
	return {
		{ id = "settings.close", style = "ghost", backdrops = { c.panel } },
		{ id = "settings.off", style = "ghost", backdrops = menu },
		{ id = "settings.minus", style = "ghost", backdrops = menu },
		{ id = "settings.plus", style = "ghost", backdrops = menu },
		{ id = "hud.shop", style = "ghost", backdrops = hud },
		{ id = "hud.gear", style = "ghost", backdrops = hud },
		{ id = "picker.back", style = "ghost", backdrops = header },
		{ id = "shop.choice", style = "ghost", backdrops = menu },
	}
end

-- The colours a control actually draws: HUD chips paint pale icons on the translucent chip (so their "fill" is the
-- chip composited over the arena); everything else paints buttonColors(style).
function UiTheme.drawn(entry: AuditEntry, state: ButtonState, backdrop: Rgb): { fg: Rgb, fill: Rgb }
	if string.sub(entry.id, 1, 4) == "hud." then
		return { fg = UiTheme.hudChip.icon, fill = backdrop }
	end
	local colors = UiTheme.buttonColors(UiTheme.stateStyle(entry.style, state))
	return { fg = colors.text, fill = colors.fill }
end

UiTheme.hex = Palette.hex

return table.freeze(UiTheme)
