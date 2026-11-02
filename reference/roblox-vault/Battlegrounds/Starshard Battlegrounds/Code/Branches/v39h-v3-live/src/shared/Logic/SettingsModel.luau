--!strict
-- codex/ui-overhaul-r1: the in-game Settings panel model (Settings Menu Spec). Rows write LocalPlayer attributes that
-- the client already listens to: FlashingLights (VfxBudget, default OFF), Set_CameraMotion (MotionPolicy /
-- SurgeCamera / CameraFollow, 0..1 default 1), Set_SfxVolume / Set_MusicVolume (AudioBus). Session only: nothing is
-- saved to a DataStore in this round. Pure so Lune can test clamping, stepping and labels.
local Config = require("../Config")

export type Kind = "toggle" | "slider"
export type Row = {
	id: string,
	attribute: string,
	label: string,
	hint: string,
	kind: Kind,
	default: number | boolean,
	min: number?,
	max: number?,
	step: number?,
}

local SettingsModel = {}

local audio = (Config.Feel.Audio :: any).Buses :: { SfxDefault: number, MusicDefault: number }

local function defineRow(r: Row): Row
	return table.freeze(r)
end

SettingsModel.ROWS = table.freeze({
	defineRow({
		id = "FlashingLights",
		attribute = "FlashingLights",
		label = "Flashing Lights",
		hint = "Bright full-screen flashes on big hits",
		kind = "toggle",
		default = Config.ImpactFrame.FlashingLightsDefault,
	}),
	defineRow({
		id = "CameraMotion",
		attribute = Config.Ui.CameraMotionAttribute,
		label = "Camera Motion",
		hint = "Shake, zoom and screen motion",
		kind = "slider",
		default = 1,
		min = 0,
		max = 1,
		step = 0.1,
	}),
	defineRow({
		id = "SfxVolume",
		attribute = "Set_SfxVolume",
		label = "Effects Volume",
		hint = "Hits, moves and footsteps",
		kind = "slider",
		default = audio.SfxDefault,
		min = 0,
		max = 1,
		step = 0.1,
	}),
	defineRow({
		id = "MusicVolume",
		attribute = "Set_MusicVolume",
		label = "Music Volume",
		hint = "Menu and Surge music",
		kind = "slider",
		default = audio.MusicDefault,
		min = 0,
		max = 1,
		step = 0.1,
	}),
	-- graphics-r1 (TSB/JJS UI Study 4.3 / 4.4): session-only like the rest (no DataStore without Owner's approval).
	defineRow({
		id = "ShowHpNumbers",
		attribute = "Set_ShowHpNumbers",
		label = "Show HP Numbers",
		hint = "Health as a number next to the bar",
		kind = "toggle",
		default = false,
	}),
	defineRow({
		id = "ButtonLabels",
		attribute = "Set_ButtonLabels",
		label = "Button Labels",
		hint = "Small words under the phone buttons",
		kind = "toggle",
		default = true,
	}),
} :: { Row })

-- The value a row shows for a raw attribute (wrong type / NaN = the default; sliders clamped).
function SettingsModel.read(row: Row, raw: any): number | boolean
	if row.kind == "toggle" then
		if type(raw) == "boolean" then
			return raw
		end
		return row.default
	end
	if type(raw) ~= "number" or raw ~= raw then
		return row.default
	end
	return math.clamp(raw, row.min or 0, row.max or 1)
end

-- One press of - (direction -1) or + (+1), snapped to the step grid so repeated presses never drift.
function SettingsModel.step(row: Row, value: number, direction: number): number
	local step = row.step or 0.1
	local lo, hi = row.min or 0, row.max or 1
	local n = math.floor(value / step + 0.5) + (if direction < 0 then -1 else 1)
	local snapped = math.floor(n * step * 1000 + 0.5) / 1000
	return math.clamp(snapped, lo, hi)
end

function SettingsModel.format(row: Row, value: number | boolean): string
	if row.kind == "toggle" then
		return if value == true then "ON" else "OFF"
	end
	local lo, hi = row.min or 0, row.max or 1
	local share = if hi > lo then ((value :: number) - lo) / (hi - lo) else 0
	return `{math.floor(share * 100 + 0.5)}%`
end

return table.freeze(SettingsModel)
