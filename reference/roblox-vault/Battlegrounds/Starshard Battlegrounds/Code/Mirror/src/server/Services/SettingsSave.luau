--!strict
-- roblox-dev/progress-save: saves each player's Settings rows and the tutorial-done flag (Logic/SaveCore engine,
-- Logic/SaveSchema record). Hero progress stays on ProfileStore (Services/DataService); no Robux or purchase code
-- is touched.
--
-- On since save-on (SaveConfig.Enabled, Lead Dev's yes). Enabled = false means no live DataStore call. In Studio the
-- store is "<StoreName>_studio" (SaveCore.storeName), never the live players' store; with no API access Studio falls
-- back to the in-memory mock (SaveConfig.StudioMock).
--
-- Player attributes it sets (server-owned, they replicate to the client):
--   Save_State        "loading" | "ready" | "readonly" | "off"  (the tutorial waits briefly while "loading")
--   Save_TutorialDone true once the tutorial was finished or skipped in an earlier visit
--   SavedSet_<attr>   each saved Settings value, for Controllers/SettingsSync to apply once on join
-- The client sends changes through SettingsSave.receive(player, payload) (wired to a Blink event by the hook).
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local RateLimiter = require(ReplicatedStorage.Shared.Logic.RateLimiter)
local SaveConfig = require(ReplicatedStorage.Shared.SaveConfig)
local SaveCore = require(ReplicatedStorage.Shared.Logic.SaveCore)
local SaveSchema = require(ReplicatedStorage.Shared.Logic.SaveSchema)
local SettingsModel = require(ReplicatedStorage.Shared.Logic.SettingsModel)

type Mode = SaveCore.Mode

local SettingsSave = {}

local sessions: { [Player]: SaveCore.Session } = {}
local buckets: { [Player]: RateLimiter.Bucket } = {}
local releasing: { [string]: number } = {} -- in-flight leave saves per key (SaveCore.leave)
local deps: SaveCore.Deps? = nil
local mode: Mode = "off"

local function keyFor(player: Player): string
	return SaveConfig.KeyPrefix .. tostring(player.UserId)
end

local function publish(player: Player, s: SaveCore.Session)
	-- A load that failed or stayed locked knows nothing about this player: publish no values (the session keeps
	-- its defaults and the tutorial decides on its own), only the state.
	local known = s.status == "ok" or s.status == "new" or s.status == "future"
	if known then
		for _, row in SettingsModel.ROWS do
			player:SetAttribute("SavedSet_" .. row.attribute, s.data.settings[row.id])
		end
		player:SetAttribute("Save_TutorialDone", s.data.tutorialDone)
	end
	player:SetAttribute("Save_State", if s.canSave then "ready" else "readonly")
end

local function onPlayerAdded(player: Player)
	local d = deps
	if not d then
		player:SetAttribute("Save_State", "off")
		return
	end
	player:SetAttribute("Save_State", "loading")
	local key = keyFor(player)
	-- N3: a same-server rejoin waits up to RejoinWait for its own leave save, else is read-only. Y5: UserIds on the key.
	local s = SaveCore.join(d, key, HttpService:GenerateGUID(false), { player.UserId }, releasing)
	if player.Parent == nil then -- left while loading: hand the lock straight back
		SaveCore.leave(d, s, releasing) -- B1: shutdown waits for this release too
		return
	end
	sessions[player] = s
	publish(player, s)
end

local function onPlayerRemoving(player: Player)
	buckets[player] = nil
	local s = sessions[player]
	local d = deps
	sessions[player] = nil
	if not (s and d) then
		return
	end
	SaveCore.leave(d, s, releasing) -- marks `releasing` while it runs (B1: BindToClose waits for it)
end

-- Client -> server: { settings = { [rowId] = value }, tutorialDone = bool }. Rate-limited, sanitized through
-- SaveSchema (unknown rows dropped, values clamped). tutorialDone can only go false -> true.
function SettingsSave.receive(player: Player, payload: any)
	local s = sessions[player]
	if not s or type(payload) ~= "table" then
		return
	end
	local bucket = buckets[player]
	if not bucket then
		bucket = RateLimiter.new(SaveConfig.SendBurst, 1 / SaveConfig.SendEvery, os.clock())
		buckets[player] = bucket
	end
	if not RateLimiter.take(bucket, os.clock()) then
		return
	end
	local clean = SaveSchema.sanitize(payload)
	clean.tutorialDone = s.data.tutorialDone or clean.tutorialDone
	s.data = clean
end

-- The Blink handler: the event carries the flat struct (SaveSchema.fromFlat).
function SettingsSave.receiveFlat(player: Player, flat: any)
	if type(flat) == "table" then
		SettingsSave.receive(player, SaveSchema.fromFlat(flat))
	end
end

function SettingsSave.state(): Mode
	return mode
end

function SettingsSave.start()
	mode = SaveCore.mode(SaveConfig.Enabled, RunService:IsStudio(), SaveConfig.StudioMock)
	-- save-on: GetDataStore throws in an unpublished Studio file (and in the Lune harness). Then Studio falls back to
	-- the in-memory mock (if StudioMock) and anything else plays with defaults and no saving, instead of a failed start.
	local liveStore: any = nil
	if mode == "live" then
		local ok, result = pcall(function()
			-- Studio isolation: a Studio session opens "<StoreName>_studio", never real player data.
			return DataStoreService:GetDataStore(
				SaveCore.storeName(SaveConfig.StoreName, RunService:IsStudio(), SaveConfig.StudioStoreSuffix)
			)
		end)
		if ok then
			liveStore = result
		else
			mode = if RunService:IsStudio() and SaveConfig.StudioMock then "mock" else "off"
			warn("[SettingsSave] no DataStore (" .. tostring(result) .. "); save mode is now " .. mode)
		end
	end
	if mode ~= "off" then
		local store: SaveCore.Store = if mode == "live" then liveStore else SaveCore.mockStore()
		local budget = if mode == "live"
			then function(): number
				return DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.UpdateAsync)
			end
			else function(): number
				return 60
			end
		deps = {
			store = store,
			budget = budget,
			wait = function(seconds: number)
				task.wait(seconds)
			end,
			clock = os.time,
			owner = if game.JobId ~= "" then game.JobId else "studio-" .. HttpService:GenerateGUID(false),
			config = SaveConfig,
			spawn = function(fn: () -> ())
				task.spawn(fn)
			end,
			log = function(message: string)
				warn(message)
			end,
		}
	end
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	local d = deps
	if not d then
		return
	end
	task.spawn(function()
		while true do
			task.wait(SaveConfig.Autosave)
			for _, s in sessions do
				task.spawn(SaveCore.save, d, s, false)
			end
		end
	end)
	-- pcall: the Lune runtime harness's DataModel has no BindToClose. A real server always has it.
	pcall(function()
		game:BindToClose(function()
			local list = {}
			for _, s in sessions do
				table.insert(list, s)
			end
			table.clear(sessions)
			-- B1 (save-shutdown-fix): also waits for leave saves PlayerRemoving already started, same deadline.
			SaveCore.shutdown(d, list, releasing)
		end)
	end)
end

return SettingsSave
