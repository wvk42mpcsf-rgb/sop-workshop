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
	cyan = rgb(0x5C, 0xC8, 0xF0), -- secondary buttons (SHOP), info toasts
	health = rgb(0x4A, 0xDE, 0x80),
	healthMid = rgb(0xFA, 0xCC, 0x15),
	healthLow = rgb(0xF2, 0x54, 0x5B),
	trail = rgb(0xFF, 0xE3, 0xB3), -- damage-trail chip behind the health fill
	guard = rgb(0x60, 0xA5, 0xFA),
	evasive = rgb(0x22, 0xD3, 0xEE),
	surge = rgb(0xE8, 0x79, 0xF9), -- Surge bar fill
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

UiTheme.hex = Palette.hex

return table.freeze(UiTheme)
