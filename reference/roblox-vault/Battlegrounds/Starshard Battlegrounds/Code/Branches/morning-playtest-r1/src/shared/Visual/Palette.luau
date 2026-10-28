--!strict
-- UI colour tokens (UI Polish Spec, codex/ui-polish) as plain RGB triples so Lune can check contrast without
-- Roblox. UI/Theme turns them into Color3. Slate panels, gold call-to-action, pale text; the old night-purple /
-- neon-pink UI colours are gone (Claude R192: CharacterSelect SURGE line, title/hint strokes, card ring).
-- World materials and hero combat colours are not UI tokens and do not live here.
export type Rgb = { number }

local Palette = {}

Palette.slate = table.freeze({ 0x18, 0x20, 0x2B }) -- #18202B base panels
Palette.raised = table.freeze({ 0x25, 0x31, 0x43 }) -- #253143 raised panels, ghost buttons
Palette.gold = table.freeze({ 0xED, 0xBC, 0x72 }) -- #EDBC72 call to action, focus outline
Palette.pale = table.freeze({ 0xF3, 0xF0, 0xE9 }) -- #F3F0E9 text on slate
Palette.subdued = table.freeze({ 0xBB, 0xC4, 0xD0 }) -- #BBC4D0 secondary text, panel outline
Palette.surgeText = table.freeze({ 0xF2, 0xA6, 0xE8 }) -- Surge accent for text on slate (replaces #FF78F0)

-- Which text colour goes on which button fill. Gold carries slate text (pale on gold is about 1.5:1).
Palette.buttonText = table.freeze({
	gold = Palette.slate,
	primary = Palette.slate,
	coral = Palette.slate,
	ghost = Palette.pale,
})

local function channel(value: number): number
	local c = value / 255
	return if c <= 0.03928 then c / 12.92 else ((c + 0.055) / 1.055) ^ 2.4
end

-- WCAG relative luminance of an sRGB triple (0..255).
function Palette.luminance(rgb: Rgb): number
	return 0.2126 * channel(rgb[1]) + 0.7152 * channel(rgb[2]) + 0.0722 * channel(rgb[3])
end

-- WCAG contrast ratio (1..21) between two colours.
function Palette.contrast(a: Rgb, b: Rgb): number
	local la, lb = Palette.luminance(a), Palette.luminance(b)
	local hi, lo = math.max(la, lb), math.min(la, lb)
	return (hi + 0.05) / (lo + 0.05)
end

function Palette.hex(rgb: Rgb): string
	return string.format("#%02X%02X%02X", rgb[1], rgb[2], rgb[3])
end

return table.freeze(Palette)
