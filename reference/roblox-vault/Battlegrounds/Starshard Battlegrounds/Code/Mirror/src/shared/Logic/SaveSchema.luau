--!strict
-- roblox-dev/progress-save: the saved settings + tutorial record, its version, defaults and migrations. Pure, so
-- Lune tests every shape a record can come back in (new player, unversioned, current, future, corrupt).
local SettingsModel = require("./SettingsModel")

export type Data = {
	settings: { [string]: number | boolean }, -- keyed by SettingsModel row id
	tutorialDone: boolean,
}
export type Lock = { owner: string, session: string, at: number }
export type Record = { v: number, data: Data, lock: Lock?, savedAt: number? }
-- How a stored value reads: "new" (nothing saved), "ok" (current or migrated), "future" (written by a newer
-- build: read-only, never downgraded) or "corrupt" (not a record: read-only, never overwritten).
export type Status = "new" | "ok" | "future" | "corrupt"

local SaveSchema = {}

SaveSchema.VERSION = 1

function SaveSchema.defaults(): Data
	local settings = {}
	for _, row in SettingsModel.ROWS do
		settings[row.id] = row.default
	end
	return { settings = settings, tutorialDone = false }
end

-- Any table -> a clean Data: known rows only, each through SettingsModel.read (wrong type / NaN -> default,
-- sliders clamped). Unknown keys are dropped, so a client can never grow the record.
function SaveSchema.sanitize(raw: any): Data
	local out = SaveSchema.defaults()
	if type(raw) ~= "table" then
		return out
	end
	local settings = if type(raw.settings) == "table" then raw.settings else {}
	for _, row in SettingsModel.ROWS do
		out.settings[row.id] = SettingsModel.read(row, settings[row.id])
	end
	out.tutorialDone = raw.tutorialDone == true
	return out
end

-- Migrations: MIGRATIONS[n] turns a version-n record's data into version n + 1. Version 0 is an unversioned
-- table (no `v`): a flat { [rowId] = value, TutorialDone = bool }, the shape a hand-written or draft save has.
local MIGRATIONS: { [number]: (any) -> any } = {
	[0] = function(flat: any): any
		local settings = {}
		for _, row in SettingsModel.ROWS do
			settings[row.id] = flat[row.id]
		end
		return { settings = settings, tutorialDone = flat.TutorialDone == true }
	end,
}
SaveSchema.MIGRATIONS = MIGRATIONS

-- The network shape (Blink SaveSettings struct): flat { [rowId] = value, TutorialDone = bool }, the same shape as a
-- v0 record. fromFlat sanitizes, so a client can only send known rows with in-range values.
function SaveSchema.fromFlat(flat: any): Data
	if type(flat) ~= "table" then
		return SaveSchema.defaults()
	end
	return SaveSchema.sanitize(MIGRATIONS[0](flat))
end

function SaveSchema.toFlat(data: Data): { [string]: number | boolean }
	local flat: { [string]: number | boolean } = {}
	for _, row in SettingsModel.ROWS do
		flat[row.id] = data.settings[row.id]
	end
	flat.TutorialDone = data.tutorialDone
	return flat
end

-- A stored value -> (status, clean data). Never errors.
function SaveSchema.read(stored: any): (Status, Data)
	if stored == nil then
		return "new", SaveSchema.defaults()
	end
	if type(stored) ~= "table" then
		return "corrupt", SaveSchema.defaults()
	end
	local v = stored.v
	local data: any
	if v == nil then
		v, data = 0, stored
	elseif type(v) ~= "number" or v ~= v or v < 0 or v % 1 ~= 0 then
		return "corrupt", SaveSchema.defaults()
	else
		data = stored.data
	end
	if v > SaveSchema.VERSION then
		return "future", SaveSchema.sanitize(data) -- best effort for this session; the record stays as it is
	end
	if type(data) ~= "table" then
		return "corrupt", SaveSchema.defaults()
	end
	while v < SaveSchema.VERSION do
		local step = MIGRATIONS[v]
		if not step then
			return "corrupt", SaveSchema.defaults()
		end
		local ok, migrated = pcall(step, data)
		if not ok or type(migrated) ~= "table" then
			return "corrupt", SaveSchema.defaults()
		end
		data, v = migrated, v + 1
	end
	return "ok", SaveSchema.sanitize(data)
end

-- The lock a stored value carries (nil for none, or any shape that is not a lock).
function SaveSchema.lockOf(stored: any): Lock?
	if type(stored) ~= "table" or type(stored.lock) ~= "table" then
		return nil
	end
	local l = stored.lock
	if type(l.owner) ~= "string" or type(l.session) ~= "string" or type(l.at) ~= "number" then
		return nil
	end
	return { owner = l.owner, session = l.session, at = l.at }
end

function SaveSchema.equal(a: Data, b: Data): boolean
	if a.tutorialDone ~= b.tutorialDone then
		return false
	end
	for _, row in SettingsModel.ROWS do
		if a.settings[row.id] ~= b.settings[row.id] then
			return false
		end
	end
	return true
end

return table.freeze(SaveSchema)
