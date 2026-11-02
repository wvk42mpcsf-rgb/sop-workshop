-- roblox-dev/progress-save: the settings + tutorial save engine against a mock DataStore and a fake clock.
local SaveConfig = require("../src/shared/SaveConfig")
local SaveCore = require("../src/shared/Logic/SaveCore")
local SaveSchema = require("../src/shared/Logic/SaveSchema")
local SettingsModel = require("../src/shared/Logic/SettingsModel")
local expect = require("./lib/expect")

local cases = {}

type World = {
	deps: SaveCore.Deps,
	store: SaveCore.MockStore,
	t: number,
	waited: number,
	budget: number,
	onWait: ((number) -> ())?,
}

local function world(owner: string?, store: SaveCore.MockStore?, shared: { t: number }?): World
	local clock = shared or { t = 1_000_000 }
	local w: any = { store = store or SaveCore.mockStore(), waited = 0, budget = 10 }
	w.clock = clock
	w.deps = {
		store = w.store,
		budget = function()
			return w.budget
		end,
		wait = function(s: number)
			w.waited += s
			clock.t += s
			if w.onWait then
				w.onWait(s)
			end
		end,
		clock = function()
			return clock.t
		end,
		owner = owner or "server-A",
		config = SaveConfig,
	}
	return w
end

local KEY = "u_42"

local function row(id: string): SettingsModel.Row
	for _, r in SettingsModel.ROWS do
		if r.id == id then
			return r
		end
	end
	error(id)
end
local FIRST = SettingsModel.ROWS[1]

cases["flag: on (save-on, Lead Dev's yes 2026-10-23); live only with Enabled, the mock only in Studio"] = function()
	expect.equal(SaveConfig.Enabled, true)
	expect.equal(SaveCore.mode(SaveConfig.Enabled, false, SaveConfig.StudioMock), "live")
	expect.equal(SaveCore.mode(false, false, true), "off")
	expect.equal(SaveCore.mode(false, true, true), "mock")
	expect.equal(SaveCore.mode(false, true, false), "off")
	expect.equal(SaveCore.mode(true, false, true), "live")
	expect.truthy(SaveConfig.StoreName ~= "StarshardPlayers_v1", "never the ProfileStore store")
end

cases["new player: defaults, the lock is taken, a v1 record is written"] = function()
	local w = world()
	local s = SaveCore.load(w.deps, KEY, "s1")
	expect.equal(s.status, "new")
	expect.truthy(s.canSave)
	expect.truthy(SaveSchema.equal(s.data, SaveSchema.defaults()))
	local rec = w.store.raw[KEY]
	expect.equal(rec.v, SaveSchema.VERSION)
	expect.equal(rec.lock.owner, "server-A")
	expect.equal(rec.lock.session, "s1")
	expect.equal(rec.data.tutorialDone, false)
end

cases["save writes the data and refreshes the lock; release clears it"] = function()
	local w = world()
	local s = SaveCore.load(w.deps, KEY, "s1")
	s.data.tutorialDone = true
	w.clock.t += 60
	expect.equal(SaveCore.save(w.deps, s, false), "saved")
	expect.equal(w.store.raw[KEY].data.tutorialDone, true)
	expect.equal(w.store.raw[KEY].lock.at, w.clock.t)
	expect.equal(SaveCore.save(w.deps, s, false), "unchanged", "nothing new, lock fresh: no request")
	expect.equal(SaveCore.save(w.deps, s, true), "saved")
	expect.equal(w.store.raw[KEY].lock, nil)
	expect.equal(SaveCore.save(w.deps, s, false), "skipped", "a released session never writes again")
end

cases["lock: another server's fresh lock waits, then gives up read-only; the record is untouched"] = function()
	local b = world("server-B")
	local held = SaveCore.load(b.deps, KEY, "sb")
	held.data.tutorialDone = true
	SaveCore.save(b.deps, held, false)
	local before = SaveCore.deepCopy(b.store.raw[KEY])
	local a = world("server-A", b.store, b.clock)
	local startT = a.clock.t
	local s = SaveCore.load(a.deps, KEY, "sa")
	expect.equal(s.status, "locked")
	expect.equal(s.canSave, false)
	expect.truthy(a.clock.t - startT <= SaveConfig.LoadDeadline + 0.001, "never waits past LoadDeadline")
	expect.equal(SaveCore.save(a.deps, s, true), "skipped")
	expect.equal(a.store.raw[KEY].lock.owner, before.lock.owner)
	expect.equal(a.store.raw[KEY].data.tutorialDone, true)
end

cases["lock: the other server releases while we wait, so the load gets the saved data"] = function()
	local b = world("server-B")
	local held = SaveCore.load(b.deps, KEY, "sb")
	held.data.tutorialDone = true
	local a = world("server-A", b.store, b.clock)
	local released = false
	a.onWait = function()
		if not released then
			released = true
			SaveCore.save(b.deps, held, true)
		end
	end
	local s = SaveCore.load(a.deps, KEY, "sa")
	expect.equal(s.status, "ok")
	expect.truthy(s.canSave)
	expect.equal(s.data.tutorialDone, true)
	expect.equal(a.store.raw[KEY].lock.session, "sa")
end

cases["lock: a stale lock (the server died) is taken over; that old session then can't write"] = function()
	local b = world("server-B")
	local dead = SaveCore.load(b.deps, KEY, "sb")
	dead.data.tutorialDone = true
	SaveCore.save(b.deps, dead, false)
	b.clock.t += SaveConfig.LockStale + 1
	local a = world("server-A", b.store, b.clock)
	local s = SaveCore.load(a.deps, KEY, "sa")
	expect.equal(s.status, "ok")
	expect.equal(s.data.tutorialDone, true, "kept the dead server's last save")
	expect.equal(a.store.raw[KEY].lock.owner, "server-A")
	dead.data.tutorialDone = false
	expect.equal(SaveCore.save(b.deps, dead, true), "lost")
	expect.equal(dead.canSave, false)
	expect.equal(a.store.raw[KEY].lock.session, "sa", "the old session never cleared the new lock")
	expect.equal(a.store.raw[KEY].data.tutorialDone, true)
end

cases["same-server rejoin: the old session's late leave save can't clobber the new session"] = function()
	local w = world()
	local old = SaveCore.load(w.deps, KEY, "s1")
	local new = SaveCore.load(w.deps, KEY, "s2")
	expect.equal(new.status, "ok")
	expect.equal(SaveCore.save(w.deps, old, true), "lost")
	expect.equal(w.store.raw[KEY].lock.session, "s2")
	new.data.tutorialDone = true
	expect.equal(SaveCore.save(w.deps, new, false), "saved")
end

cases["retry: two failed calls back off (1 s, 2 s) and the third loads"] = function()
	local w = world()
	w.store:failNext(2)
	local s = SaveCore.load(w.deps, KEY, "s1")
	expect.equal(s.status, "new")
	expect.truthy(s.canSave)
	expect.equal(w.store.calls, 3)
	expect.equal(w.waited, 3)
	expect.equal(SaveCore.backoff(SaveConfig, 10), SaveConfig.BackoffMax, "backoff is capped")
end

cases["retry: a save that fails once is retried and lands"] = function()
	local w = world()
	local s = SaveCore.load(w.deps, KEY, "s1")
	s.data.tutorialDone = true
	w.store:failNext(1)
	expect.equal(SaveCore.save(w.deps, s, true), "saved")
	expect.equal(w.store.raw[KEY].data.tutorialDone, true)
	expect.equal(w.store.raw[KEY].lock, nil)
end

cases["data loss: a load that keeps failing plays on defaults and never overwrites the save"] = function()
	local w = world()
	w.store.raw[KEY] = { v = 1, data = { settings = {}, tutorialDone = true }, savedAt = 1 }
	w.store:failNext(1000)
	local startT = w.clock.t
	local s = SaveCore.load(w.deps, KEY, "s1")
	expect.equal(s.status, "error")
	expect.equal(s.canSave, false)
	expect.truthy(w.clock.t - startT <= SaveConfig.LoadDeadline, "the join never waits forever")
	w.store.fail = 0
	s.data.tutorialDone = false
	expect.equal(SaveCore.save(w.deps, s, true), "skipped")
	expect.equal(w.store.raw[KEY].data.tutorialDone, true, "the real save is intact")
end

cases["budget: waits for request budget; with none it gives up without calling the store"] = function()
	local w = world()
	w.budget = 0
	local n = 0
	w.onWait = function()
		n += 1
		if n == 3 then
			w.budget = 5
		end
	end
	local s = SaveCore.load(w.deps, KEY, "s1")
	expect.equal(s.status, "new")
	expect.equal(w.store.calls, 1)
	local dry = world()
	dry.budget = 0
	local startT = dry.clock.t
	local failed = SaveCore.load(dry.deps, KEY, "s1")
	expect.equal(failed.status, "error")
	expect.equal(dry.store.calls, 0)
	expect.truthy(dry.clock.t - startT <= SaveConfig.LoadDeadline + 0.001)
end

cases["BindToClose: every session is released within CloseDeadline"] = function()
	local w = world()
	local list = {}
	for i = 1, 8 do
		local s = SaveCore.load(w.deps, `u_{i}`, `s{i}`)
		s.data.tutorialDone = i % 2 == 0
		table.insert(list, s)
	end
	w.store:failNext(2) -- a hiccup during shutdown is retried
	local results = SaveCore.closeAll(w.deps, list)
	for i = 1, 8 do
		expect.equal(results[`u_{i}`], "saved")
		expect.equal(w.store.raw[`u_{i}`].lock, nil)
		expect.equal(w.store.raw[`u_{i}`].data.tutorialDone, i % 2 == 0)
	end
end

cases["BindToClose: parallel saves (spawned) and a dead store still return before the deadline"] = function()
	local w = world()
	local list = {}
	for i = 1, 4 do
		table.insert(list, SaveCore.load(w.deps, `u_{i}`, `s{i}`))
	end
	local threads = {}
	w.deps.spawn = function(fn)
		table.insert(threads, coroutine.create(fn))
	end
	local baseWait = w.deps.wait
	w.deps.wait = function(s: number)
		baseWait(s)
		for _, th in threads do
			if coroutine.status(th) == "suspended" then
				coroutine.resume(th)
			end
		end
	end
	local inner = SaveCore.mockStore()
	inner.raw = w.store.raw
	inner:failNext(1000)
	w.deps.store = inner
	local startT = w.clock.t
	local results = SaveCore.closeAll(w.deps, list)
	expect.truthy(w.clock.t - startT <= SaveConfig.CloseDeadline + 0.5, "BindToClose stays inside Roblox's 30 s")
	for i = 1, 4 do
		expect.equal(results[`u_{i}`], "failed", `u_{i} reported, not claimed saved`)
		expect.equal(w.store.raw[`u_{i}`].lock.session, `s{i}`, "an unsaved session's record is untouched")
	end
end

cases["schema: an unversioned (v0) record migrates to v1 and keeps its values"] = function()
	local w = world()
	local slider = nil
	for _, r in SettingsModel.ROWS do
		if r.kind == "slider" then
			slider = r
			break
		end
	end
	assert(slider, "a slider row exists")
	w.store.raw[KEY] = { [slider.id] = slider.min or 0, TutorialDone = true, Junk = "x" }
	local s = SaveCore.load(w.deps, KEY, "s1")
	expect.equal(s.status, "ok")
	expect.equal(s.data.tutorialDone, true)
	expect.equal(s.data.settings[slider.id], slider.min or 0)
	local rec = w.store.raw[KEY]
	expect.equal(rec.v, 1)
	expect.equal(rec.Junk, nil, "the migrated record is rewritten clean")
end

cases["schema: a newer build's record loads read-only and is never downgraded"] = function()
	local w = world()
	local future = { v = SaveSchema.VERSION + 1, data = { settings = {}, tutorialDone = true, extra = 7 } }
	w.store.raw[KEY] = SaveCore.deepCopy(future)
	local s = SaveCore.load(w.deps, KEY, "s1")
	expect.equal(s.status, "future")
	expect.equal(s.canSave, false)
	expect.equal(s.data.tutorialDone, true)
	expect.equal(SaveCore.save(w.deps, s, true), "skipped")
	expect.equal(w.store.raw[KEY].v, SaveSchema.VERSION + 1)
	expect.equal(w.store.raw[KEY].data.extra, 7)
end

cases["schema: a corrupt record is left exactly as it is"] = function()
	for _, bad in { "garbage", 12, { v = "1" }, { v = 1, data = "x" }, { v = 0.5 } } do
		local w = world()
		w.store.raw[KEY] = bad
		local s = SaveCore.load(w.deps, KEY, "s1")
		expect.equal(s.status, "corrupt")
		expect.equal(s.canSave, false)
		expect.equal(w.store.raw[KEY], bad)
	end
end

cases["schema: sanitize keeps known rows only, clamps sliders and fixes wrong types"] = function()
	local slider = nil
	for _, r in SettingsModel.ROWS do
		if r.kind == "slider" and r.max then
			slider = r
			break
		end
	end
	assert(slider, "a slider row exists")
	local raw = { settings = { [slider.id] = 1e9, [FIRST.id] = "yes", Hack = true }, tutorialDone = "true", more = 1 }
	local d = SaveSchema.sanitize(raw)
	expect.equal(d.settings[slider.id], slider.max)
	expect.equal(d.settings[FIRST.id], FIRST.default)
	expect.equal(d.settings.Hack, nil)
	expect.equal(d.tutorialDone, false, "only a real true counts")
	expect.equal((d :: any).more, nil)
	expect.truthy(row(FIRST.id) == FIRST)
end

cases["defaults: one value per Settings row, tutorial not done"] = function()
	local d = SaveSchema.defaults()
	local n = 0
	for _, r in SettingsModel.ROWS do
		n += 1
		expect.equal(d.settings[r.id], r.default)
	end
	local m = 0
	for _ in d.settings do
		m += 1
	end
	expect.equal(m, n)
	expect.equal(d.tutorialDone, false)
end

cases["network: the flat Blink struct round-trips and is sanitized on the way in"] = function()
	local d = SaveSchema.defaults()
	d.tutorialDone = true
	local back = SaveSchema.fromFlat(SaveSchema.toFlat(d))
	expect.truthy(SaveSchema.equal(back, d))
	local hostile = SaveSchema.fromFlat({ [FIRST.id] = 99, Extra = "x", TutorialDone = 1 })
	expect.equal(hostile.settings[FIRST.id], SettingsModel.read(FIRST, 99))
	expect.equal((hostile.settings :: any).Extra, nil)
	expect.equal(hostile.tutorialDone, false)
	expect.truthy(SaveSchema.equal(SaveSchema.fromFlat("nope"), SaveSchema.defaults()))
end

-- save-shutdown-fix (B1, Claude's S7): Roblox may fire PlayerRemoving before or during BindToClose, so a leave save
-- can already be in flight when the close callback runs (its session is gone from the list). The store here yields
-- inside UpdateAsync, like a real network call, and each fake wait resumes the spawned threads.
local function yieldingWorld(yields: number)
	local w = world()
	local threads: { thread } = {}
	w.deps.spawn = function(fn)
		local th = coroutine.create(fn)
		table.insert(threads, th)
		coroutine.resume(th)
	end
	local baseWait = w.deps.wait
	w.deps.wait = function(s: number)
		baseWait(s)
		for _, th in threads do
			if coroutine.status(th) == "suspended" then
				coroutine.resume(th)
			end
		end
	end
	local inner = w.store
	local slow: any = {}
	function slow.UpdateAsync(_self: any, key: string, transform: any): any
		-- Only the test's own threads yield (Lune's main script is itself a coroutine, so isyieldable is not enough).
		if table.find(threads, coroutine.running()) then
			for _ = 1, yields do
				coroutine.yield()
			end
		end
		return inner:UpdateAsync(key, transform)
	end
	w.deps.store = slow
	return w, threads
end

cases["S7 shutdown: PlayerRemoving leave saves in flight land and free their locks before BindToClose returns"] = function()
	local w, threads = yieldingWorld(3)
	local s1 = SaveCore.load(w.deps, "u_1", "s1") -- main thread: not one of the test threads, loads at once
	local s2 = SaveCore.load(w.deps, "u_2", "s2")
	s1.data.tutorialDone = true
	s2.data.tutorialDone = true
	local releasing: { [string]: number } = {}
	-- "Shut down all servers": PlayerRemoving fired for both players before the close callback, so both leave
	-- saves are waiting on UpdateAsync and `sessions` (the closeAll list) is already empty.
	for _, s in { s1, s2 } do
		local leaveThread = coroutine.create(SaveCore.leave)
		table.insert(threads, leaveThread)
		coroutine.resume(leaveThread, w.deps, s, releasing)
		expect.truthy(releasing[s.key], `{s.key}: the leave save is in flight`)
		expect.equal(w.store.raw[s.key].lock.session, s.session)
	end
	local startT = w.clock.t
	local _, left = SaveCore.shutdown(w.deps, {}, releasing)
	expect.equal(left, 0, "no leave save still running")
	expect.equal(next(releasing), nil)
	for _, key in { "u_1", "u_2" } do
		expect.equal(w.store.raw[key].lock, nil, `{key}: lock released before BindToClose returned`)
		expect.equal(w.store.raw[key].data.tutorialDone, true, `{key}: the last change is saved`)
	end
	expect.truthy(w.clock.t - startT <= SaveConfig.CloseDeadline, "inside the close deadline")
	-- A rejoin on another server right away gets the record without waiting on a stale lock.
	local other = world("server-B", w.store)
	local again = SaveCore.load(other.deps, "u_1", "s3")
	expect.equal(again.status, "ok")
	expect.equal(other.waited, 0, "no 20 s locked wait")
	expect.equal(again.data.tutorialDone, true)
end

cases["S7 shutdown: one player still in sessions and one leave save in flight both land"] = function()
	local w, threads = yieldingWorld(3)
	local s1 = SaveCore.load(w.deps, "u_1", "s1")
	local s2 = SaveCore.load(w.deps, "u_2", "s2")
	s1.data.tutorialDone = true
	s2.data.tutorialDone = true
	local releasing: { [string]: number } = {}
	local leaveThread = coroutine.create(SaveCore.leave)
	table.insert(threads, leaveThread)
	coroutine.resume(leaveThread, w.deps, s1, releasing)
	local results, left = SaveCore.shutdown(w.deps, { s2 }, releasing)
	expect.equal(results["u_2"], "saved")
	expect.equal(left, 0)
	expect.equal(w.store.raw["u_1"].lock, nil)
	expect.equal(w.store.raw["u_2"].lock, nil)
end

cases["S7 shutdown: a leave save that never finishes still lets BindToClose return by CloseDeadline"] = function()
	local w, threads = yieldingWorld(1_000_000)
	local s1 = SaveCore.load(w.deps, "u_1", "s1")
	local releasing: { [string]: number } = {}
	local leaveThread = coroutine.create(SaveCore.leave)
	table.insert(threads, leaveThread)
	coroutine.resume(leaveThread, w.deps, s1, releasing)
	local startT = w.clock.t
	local _, left = SaveCore.shutdown(w.deps, {}, releasing)
	expect.equal(left, 1, "reported, not claimed saved")
	expect.truthy(w.clock.t - startT <= SaveConfig.CloseDeadline + 0.5, "BindToClose stays inside Roblox's 30 s")
end

cases["leave: the releasing mark is cleared even when the save errors"] = function()
	local w = world()
	local s1 = SaveCore.load(w.deps, "u_1", "s1")
	w.deps.budget = function(): number
		error("boom")
	end
	local releasing: { [string]: number } = {}
	expect.equal(SaveCore.leave(w.deps, s1, releasing), "failed")
	expect.equal(next(releasing), nil)
end

-- save-shutdown-fix (Studio isolation, Claude's Y2): Studio sessions never open the live players' stores.
cases["studio isolation: a Studio session opens <StoreName>_studio; a live server opens the real store"] = function()
	local suffix = SaveConfig.StudioStoreSuffix
	expect.equal(suffix, "_studio")
	expect.equal(SaveCore.storeName(SaveConfig.StoreName, true, suffix), "StarshardSettings_v1_studio")
	expect.equal(SaveCore.storeName(SaveConfig.StoreName, false, suffix), "StarshardSettings_v1")
	expect.equal(SaveCore.storeName("StarshardPlayers_v1", true, suffix), "StarshardPlayers_v1_studio")
	expect.equal(SaveCore.storeName("StarshardPlayers_v1", false, suffix), "StarshardPlayers_v1")
	expect.truthy(not pcall(SaveCore.storeName, "x", true, ""), "an empty suffix is refused")
end

cases["studio isolation: SettingsSave and DataService open their stores through SaveCore.storeName + IsStudio"] = function()
	local fs = require("@lune/fs")
	local settings = fs.readFile("src/server/Services/SettingsSave.luau")
	expect.truthy(
		string.find(
			settings,
			"GetDataStore(\n\t\t\t\tSaveCore.storeName(SaveConfig.StoreName, RunService:IsStudio(), SaveConfig.StudioStoreSuffix)",
			1,
			true
		) ~= nil,
		"SettingsSave opens the suffixed store in Studio"
	)
	local data = fs.readFile("src/server/Services/DataService.luau")
	expect.truthy(
		string.find(
			data,
			"ProfileStore.New(\n\tSaveCore.storeName(Config.Data.StoreName, RunService:IsStudio(), SaveConfig.StudioStoreSuffix)",
			1,
			true
		) ~= nil,
		"DataService's ProfileStore opens the suffixed store in Studio"
	)
	expect.equal(select(2, string.gsub(data, "ProfileStore.New%(", "")), 1, "only one ProfileStore store")
end

-- save-shutdown-fix (Claude's Y5): the settings record carries the player's UserId on every write (UpdateAsync's
-- userIds return), so a right-to-erasure request can find u_<UserId>, like ProfileStore's AddUserId for hero data.
cases["userIds: load, autosave and release all attach the player's UserId; none given attaches none"] = function()
	local w = world()
	local s = SaveCore.load(w.deps, KEY, "s1", { 42 })
	expect.equal(w.store.userIds[KEY] and w.store.userIds[KEY][1], 42)
	s.data.tutorialDone = true
	expect.equal(SaveCore.save(w.deps, s, false), "saved")
	expect.equal(w.store.userIds[KEY] and w.store.userIds[KEY][1], 42, "an autosave keeps the UserId")
	expect.equal(SaveCore.save(w.deps, s, true), "saved")
	expect.equal(w.store.userIds[KEY] and w.store.userIds[KEY][1], 42, "the release keeps the UserId")
	SaveCore.load(w.deps, "u_7", "s2")
	expect.equal(w.store.userIds["u_7"], nil)
end

cases["leave: two overlapping leave saves for one key keep the mark until both land"] = function()
	local w, threads = yieldingWorld(3)
	local s1 = SaveCore.load(w.deps, "u_1", "s1")
	local again = table.clone(s1) -- its own session table for the same key, taken before the first save marks s1 busy
	local releasing: { [string]: number } = {}
	local first = coroutine.create(SaveCore.leave)
	table.insert(threads, first)
	coroutine.resume(first, w.deps, s1, releasing)
	-- The same key leaves again (a rejoin that left while loading) while the first save is still in flight.
	local second = coroutine.create(SaveCore.leave)
	table.insert(threads, second)
	coroutine.resume(second, w.deps, again, releasing)
	expect.equal(releasing["u_1"], 2)
	-- Run the first save to the end; the second is still pending, so shutdown must still see the key.
	while coroutine.status(first) ~= "dead" do
		coroutine.resume(first)
	end
	expect.equal(releasing["u_1"], 1, "the first leave landing does not clear the second one's mark")
	while coroutine.status(second) ~= "dead" do
		coroutine.resume(second)
	end
	expect.equal(next(releasing), nil)
end

-- save-audit-fixes (Claude's Save Path Code Audit): a small scheduler on the fake clock. A test thread's wait sleeps
-- until the clock reaches its wake time; a main-thread wait moves the clock and resumes every sleeping thread once.
-- Each UpdateAsync made from a test thread takes `delay` seconds of fake time, like a slow DataStore.
local function timedWorld(delay: number)
	local w = world()
	local threads: { thread } = {}
	local logs: { string } = {}
	local function isTestThread(): boolean
		return table.find(threads, coroutine.running()) ~= nil
	end
	local function resumeAll()
		for _, th in threads do
			if coroutine.status(th) == "suspended" then
				local ok, err = coroutine.resume(th)
				assert(ok, err)
			end
		end
	end
	w.deps.spawn = function(fn)
		local th = coroutine.create(fn)
		table.insert(threads, th)
		local ok, err = coroutine.resume(th)
		assert(ok, err)
	end
	w.deps.wait = function(sec: number)
		if isTestThread() then
			local wake = w.clock.t + sec
			repeat
				coroutine.yield()
			until w.clock.t >= wake
		else
			w.waited += sec
			w.clock.t += sec
			resumeAll()
		end
	end
	w.deps.log = function(message: string)
		table.insert(logs, message)
	end
	local inner = w.store
	local slow: any = {}
	function slow.UpdateAsync(_self: any, key: string, transform: any): any
		if isTestThread() then
			w.deps.wait(delay)
		end
		return inner:UpdateAsync(key, transform)
	end
	w.deps.store = slow
	return w, logs
end

local function countLogs(logs: { string }, needle: string): number
	local n = 0
	for _, line in logs do
		if string.find(line, needle, 1, true) then
			n += 1
		end
	end
	return n
end

cases["S14c shutdown: saves still running at the close deadline are reported failed and counted"] = function()
	local w, logs = timedWorld(40) -- each UpdateAsync hangs past the 25 s deadline
	local s1 = SaveCore.load(w.deps, "u_1", "s1") -- main thread: fast
	local s2 = SaveCore.load(w.deps, "u_2", "s2")
	s1.data.tutorialDone = true
	s2.data.tutorialDone = true
	local startT = w.clock.t
	local results, left = SaveCore.shutdown(w.deps, { s1, s2 }, {})
	expect.truthy(w.clock.t - startT <= SaveConfig.CloseDeadline + 0.1 + 1e-6, "returns by 25.1 s")
	expect.equal(results["u_1"], "failed")
	expect.equal(results["u_2"], "failed")
	expect.equal(left, 2, "both unfinished saves are counted")
	expect.equal(countLogs(logs, "still running at the deadline"), 1, "one log line")
	for _, s in { s1, s2 } do
		local rec = w.store.raw[s.key]
		expect.equal(rec.lock.session, s.session, `{s.key}: the record and lock are unchanged`)
		expect.equal(rec.data.tutorialDone, false)
	end
	-- A save that lands after the deadline does not flip the reported result.
	for _ = 1, 300 do
		w.deps.wait(0.1)
	end
	expect.equal(results["u_1"], "failed")
end

cases["S14a shutdown control: a 4 s store still lands 3 closing saves and 1 leave save"] = function()
	local w, logs = timedWorld(4)
	local list = {}
	for i = 1, 3 do
		local s = SaveCore.load(w.deps, `u_{i}`, `s{i}`)
		s.data.tutorialDone = true
		table.insert(list, s)
	end
	local leaver = SaveCore.load(w.deps, "u_9", "s9")
	leaver.data.tutorialDone = true
	local releasing: { [string]: number } = {}
	w.deps.spawn(function()
		SaveCore.leave(w.deps, leaver, releasing)
	end)
	local startT = w.clock.t
	local results, left = SaveCore.shutdown(w.deps, list, releasing)
	expect.equal(left, 0)
	expect.equal(countLogs(logs, "still running"), 0)
	for i = 1, 3 do
		expect.equal(results[`u_{i}`], "saved")
	end
	for _, key in { "u_1", "u_2", "u_3", "u_9" } do
		expect.equal(w.store.raw[key].lock, nil, `{key} released`)
		expect.equal(w.store.raw[key].data.tutorialDone, true)
	end
	expect.truthy(w.clock.t - startT <= SaveConfig.CloseDeadline + 0.1 + 1e-6)
end

-- N3 (S19): all sessions on one server share owner = JobId, so a same-server rejoin could take the lock from its own
-- leave save while that save is still retrying, and the first visit's last changes were lost.
cases["S19 rejoin: a same-server rejoin waits for its own retrying leave save, then loads that save's data"] = function()
	local w = timedWorld(1)
	local s = SaveCore.load(w.deps, KEY, "s1", { 42 })
	s.data.tutorialDone = true -- changed since the last autosave
	w.store:failNext(3) -- the leave save retries with backoff: ~11 s of fake time before it lands
	local releasing: { [string]: number } = {}
	local leaveResult: string? = nil
	w.deps.spawn(function()
		leaveResult = SaveCore.leave(w.deps, s, releasing)
	end)
	expect.equal(releasing[KEY], 1, "the leave save is in flight")
	local again = SaveCore.join(w.deps, KEY, "s2", { 42 }, releasing)
	for _ = 1, 300 do -- 30 s in small steps: let anything still in flight finish before checking the store
		w.deps.wait(0.1)
	end
	expect.equal(leaveResult, "saved", "the first visit's leave save landed, not lost")
	expect.equal(w.store.raw[KEY].data.tutorialDone, true, "the change from the first visit is kept")
	expect.equal(again.status, "ok")
	expect.truthy(again.canSave)
	expect.equal(again.data.tutorialDone, true, "the rejoin loads the first visit's data")
	expect.equal(w.store.raw[KEY].lock.session, "s2")
end

cases["S19b rejoin: a leave save still running after 21 s gives a read-only session that writes nothing"] = function()
	local w, logs = timedWorld(60) -- the leave save's UpdateAsync hangs
	local s = SaveCore.load(w.deps, KEY, "s1")
	s.data.tutorialDone = true
	local releasing: { [string]: number } = {}
	w.deps.spawn(function()
		SaveCore.leave(w.deps, s, releasing)
	end)
	local before = SaveCore.deepCopy(w.store.raw[KEY])
	local startT = w.clock.t
	local again = SaveCore.join(w.deps, KEY, "s2", nil, releasing)
	expect.truthy(w.clock.t - startT <= SaveConfig.LoadDeadline + 1 + 0.2 + 1e-6, "the join waits at most ~21 s")
	expect.equal(again.canSave, false, "read-only this visit")
	expect.equal(again.status, "ok", "the saved values are still published")
	expect.equal(w.store.raw[KEY].lock.session, "s1", "the leave save's lock is not taken")
	expect.truthy(SaveSchema.equal(w.store.raw[KEY].data, before.data), "nothing written")
	expect.equal(countLogs(logs, "read-only this visit"), 1)
	expect.equal(SaveCore.save(w.deps, again, true), "skipped", "a read-only session never writes")
end

cases["S19c rejoin: a read-only peek on a dead store plays on defaults and writes nothing"] = function()
	local w = world()
	local logs: { string } = {}
	w.deps.log = function(message: string)
		table.insert(logs, message)
	end
	local s = SaveCore.load(w.deps, KEY, "s1")
	local before = SaveCore.deepCopy(w.store.raw[KEY])
	w.store:failNext(1000)
	local again = SaveCore.join(w.deps, KEY, "s2", nil, { [KEY] = 1 }) -- a leave save that never lands
	expect.equal(again.status, "error")
	expect.equal(again.canSave, false)
	expect.equal(again.data.tutorialDone, false, "defaults")
	expect.equal(w.store.raw[KEY].lock.session, s.session, "the lock is untouched")
	expect.truthy(SaveSchema.equal(w.store.raw[KEY].data, before.data))
	local peekFailed = false
	for _, line in logs do
		peekFailed = peekFailed or string.find(line, "peek failed", 1, true) ~= nil
	end
	expect.truthy(peekFailed, "the failed peek is logged")
end

cases["join: no leave save in flight loads at once (same-server rejoin stays fast)"] = function()
	local w = world()
	local s = SaveCore.load(w.deps, KEY, "s1")
	SaveCore.save(w.deps, s, true)
	local again = SaveCore.join(w.deps, KEY, "s2", nil, {})
	expect.equal(again.status, "ok")
	expect.truthy(again.canSave)
	expect.equal(w.waited, 0)
end

return cases
