-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: ReplicatedStorage.SOPAmmoCore (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- SOPAmmoCore (ReplicatedStorage ModuleScript) - Tab ammo lab, Oct 15 2026 (SOP Test v286).
-- The pure rules of the AMMO BAR (the uses-left display for items that run out). No Instances are made here, so every
-- rule is unit-tested in Lune. ItemsV2Client draws the bar, BackpackUI's slot badge and SOPActionHUD's item badge use
-- the same state words + colours, so all three counters agree. Presentation only: no ammo count, cooldown or server rule
-- is read from or written to anything but the Tool's own "Uses" / "MaxUses" attributes (set by the server).
local Core = {}

Core.Config = {
	INK = Color3.fromRGB(21, 19, 31),
	WHITE = Color3.fromRGB(255, 255, 255),
	SOCKET = Color3.fromRGB(226, 229, 236),   -- an empty segment
	LOW = Color3.fromRGB(242, 66, 60),        -- last shot / empty (the hotbar's coral)
	FALLBACK = Color3.fromRGB(255, 190, 30),  -- an item with no palette entry (the old pip gold)
	H = 36,             -- bar height (px at scale 1)
	Pad = 7,            -- inner padding
	CountW = 30,        -- the big number
	MaxW = 22,          -- the small "/5"
	Gap = 4,            -- between segments
	SegMax = 22, SegMin = 7, SegH = 16,
	SegRun = 132,       -- the segments never run wider than this (a 6-shot Thunder Bat = 6 x 18)
	DockGap = 8,        -- px between the bar and the top of the hotbar (scaled)
	MinScale = 0.82, MaxScale = 1.25, -- follows the hotbar's DeviceScale, but never smaller than readable on a phone
	Fallback = { 0.5, -122 }, -- UDim2 (scaleY 1, offset) when there is no hotbar to dock on (the old pip spot)
	PulseHz = 2.2,
}

-- per-item colour: the v284 rev3 palette (w/v284/palette284.json: revamp.color / lab.main) and, for the lab items that
-- palette left unset, the item's own rev3 accent from styletest3 mat.json (named beside each).
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
Core.Colors = {
	Longbow = rgb(70, 190, 110), FreezeRay = rgb(159, 227, 255), Hookshot = rgb(230, 161, 36),
	SwapBlaster = rgb(20, 194, 180), BlackHoleBomb = rgb(43, 240, 255), BananaPeel = rgb(255, 210, 30),
	LaunchPad = rgb(255, 194, 26), TurboSoda = rgb(140, 242, 26), SlamHammer = rgb(214, 122, 58),
	Sword = rgb(255, 179, 26), Shield = rgb(255, 179, 26), GustFan = rgb(60, 200, 150),
	WindSword = rgb(58, 168, 255), CometGauntlet = rgb(255, 179, 26), ShadowKnife = rgb(160, 64, 255),
	Fireball = rgb(255, 138, 28),       -- Fireball_shell_FF8A1C
	ThunderBat = rgb(255, 226, 26),     -- ThunderBat_bolt_FFE21A
	MagmaWrench = rgb(255, 90, 16),     -- MagmaWrench_glowjaw_FF5A10
	FrostAxe = rgb(143, 216, 255),      -- FrostAxe_head_8FD8FF
	CycloneMachete = rgb(232, 48, 140), -- CycloneMachete_blade_E8308C
	BubbleWand = rgb(181, 140, 255),    -- BubbleWand_grip_B58CFF
	SpringGlove = rgb(31, 75, 216),     -- SpringGlove_body_1F4BD8
	PhoenixFeather = rgb(255, 178, 30), -- PhoenixFeather_vaneOuter_FFB21E
}

function Core.colorFor(id, def)
	local c = id and Core.Colors[id]
	if c then return c end
	if def and typeof(def.color) == "Color3" then return def.color end
	return Core.Config.FALLBACK
end

local function attr(tool, k)
	if not tool then return nil end
	local ok, v = pcall(function() return tool:GetAttribute(k) end)
	return ok and v or nil
end

-- (left, max) for a held tool, or nil when it has no ammo to show (unlimited items, meter items, no def)
function Core.countFor(tool, defs)
	if not tool then return nil end
	local id = attr(tool, "ItemId")
	local items = defs and (defs.Items or defs)
	local def = id and items and items[id]
	if not def or (def.uses or 0) <= 0 then return nil end
	local mx = attr(tool, "MaxUses")
	if type(mx) ~= "number" or mx <= 0 then mx = def.uses end
	local u = attr(tool, "Uses")
	if type(u) ~= "number" then u = def.uses end
	u = math.max(0, math.floor(u))
	mx = math.max(math.floor(mx), u) -- a refill past max (the bag's +1) grows the bar instead of overflowing it
	return u, mx, id, def
end

-- the state word all three counters share
--   hidden: nothing to show · empty: 0 left (the tool is about to break) · low: the last shot of a multi-shot item
--   full: every segment lit · ok: anything else
function Core.state(left, max)
	if type(max) ~= "number" or max <= 0 or type(left) ~= "number" then return "hidden" end
	if left <= 0 then return "empty" end
	if left == 1 and max >= 2 then return "low" end
	if left >= max then return "full" end
	return "ok"
end

-- geometry at scale 1: segment width, bar width, and each segment's left x inside the bar
function Core.layout(max)
	local C = Core.Config
	max = math.max(1, math.floor(max or 1))
	local seg = math.floor((C.SegRun - C.Gap * (max - 1)) / max)
	seg = math.clamp(seg, C.SegMin, C.SegMax)
	local x0 = C.Pad + C.CountW + C.MaxW + 6
	local xs = {}
	for i = 1, max do xs[i] = x0 + (i - 1) * (seg + C.Gap) end
	local w = x0 + max * seg + (max - 1) * C.Gap + C.Pad + 2
	return { seg = seg, segH = C.SegH, xs = xs, w = w, h = C.H, countX = C.Pad, maxX = C.Pad + C.CountW }
end

-- what changed between two readings of the same item: "down" (shots spent), "up" (refill), or nil
function Core.delta(prevLeft, left)
	if type(prevLeft) ~= "number" or type(left) ~= "number" or prevLeft == left then return nil end
	return left < prevLeft and "down" or "up"
end

-- the bar's scale from the hotbar's DeviceScale (phones ~0.7 read too small: floor 0.82)
function Core.scaleFor(deviceScale)
	local C = Core.Config
	return math.clamp(type(deviceScale) == "number" and deviceScale or 1, C.MinScale, C.MaxScale)
end

-- where the bar's bottom edge goes (absolute Y, same IgnoreGuiInset space as BackpackHUD) above a hotbar whose top is hotTop
function Core.dockBottom(hotTop, scale)
	return hotTop - Core.Config.DockGap * (scale or 1)
end

-- the empty-state shake: x offset (px) at time t after it started (0 after 0.32 s)
function Core.shake(t)
	if t < 0 or t >= 0.32 then return 0 end
	return math.sin(t * 60) * 7 * (1 - t / 0.32)
end

-- the low-ammo pulse: 0..1 at time t
function Core.pulse(t)
	return 0.5 + 0.5 * math.sin(t * Core.Config.PulseHz * 2 * math.pi)
end

-- the small tag over the bar's corner
function Core.tagFor(state)
	if state == "empty" then return "EMPTY" end
	if state == "low" then return "LAST" end
	return nil
end

-- the number's colour
function Core.countColor(state)
	if state == "empty" or state == "low" then return Core.Config.LOW end
	return Core.Config.INK
end

-- v286 melee rule (the owner 4:05 PM Oct 15): a swing weapon with NO ammo (ItemDefs uses = 0) gets the cooldown bar instead
-- of segments: an infinity mark + one bar that refills over the item's cooldown (ItemsV2Client draws it)
function Core.cooldownOnly(def)
	return type(def) == "table" and (def.uses or 0) <= 0 and (def.kind == "melee" or def.kind == "lab")
end
-- 0 (just swung) .. 1 (ready)
function Core.cdFrac(t0, dur, now)
	if type(t0) ~= "number" or type(dur) ~= "number" or dur <= 0 then return 1 end
	return math.clamp((now - t0) / dur, 0, 1)
end

return Core
