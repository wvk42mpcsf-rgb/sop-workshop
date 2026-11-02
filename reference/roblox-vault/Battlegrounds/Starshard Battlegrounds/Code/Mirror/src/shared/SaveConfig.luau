--!strict
-- roblox-dev/progress-save: the flags for the settings + tutorial save (Services/SettingsSave, Logic/SaveCore).
-- Hero progress (Shards, owned heroes, stats, receipts) already saves through ProfileStore (Services/DataService)
-- and is untouched. This save only holds the Settings rows and the tutorial-done flag.
--
-- Enabled = true since save-on (2026-10-23, Lead Dev's yes t175u): published places use the live DataStore. With it
-- false, no live DataStore call is ever made.
-- StudioMock = true: in Studio only, if the live store can't be opened (an unpublished file), the same code runs
-- against an in-memory store (Logic/SaveCore.mockStore).
-- StudioStoreSuffix (save-shutdown-fix, Studio isolation): in Studio every store name gets this suffix
-- (SaveCore.storeName), for this save and ProfileStore's hero data, so a Studio playtest with "Enable Studio Access
-- to API Services" on writes StarshardSettings_v1_studio / StarshardPlayers_v1_studio, never real player data.
return table.freeze({
	Enabled = true, -- save-on (2026-10-23): turned on with Lead Dev's yes (t175u); live DataStore in published places
	StudioMock = true,
	StoreName = "StarshardSettings_v1", -- its own store: never the ProfileStore store (Config.Data.StoreName)
	StudioStoreSuffix = "_studio", -- Studio sessions use "<StoreName>_studio" (never the live players' store)
	KeyPrefix = "u_",
	Autosave = 60, -- seconds between autosaves (each one also refreshes the session lock)
	LockStale = 180, -- a lock older than this (3 missed autosaves: the server died) can be taken over
	Tries = 5, -- per call; backoff doubles from BackoffBase up to BackoffMax
	BackoffBase = 1,
	BackoffMax = 8,
	LoadDeadline = 20, -- a load never takes longer than this; on a miss the player plays on defaults, unsaved
	BudgetWait = 5, -- longest wait for request budget before one try
	CloseDeadline = 25, -- BindToClose gets 30 s from Roblox; leave headroom
	-- save-audit-fixes (N3): a same-server rejoin waits this long for its own leave save (LoadDeadline + 1: the leave
	-- save stops by its 20 s deadline, plus one call in flight); if it is still running, the visit is read-only.
	-- Only a failing store waits this long; the join then still loads (up to LoadDeadline), and the tutorial
	-- decides on its own while Save_State is "loading".
	RejoinWait = 21,
	SendEvery = 2, -- client -> server settings updates: at most one per this many seconds (token bucket refill)
	SendBurst = 3,
})
