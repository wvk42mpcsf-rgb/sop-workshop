--!strict
-- roblox-dev/progress-save: the save engine behind Services/SettingsSave. Store-agnostic and pure: the DataStore,
-- the request budget, waiting and the clock are injected, so Lune runs every path (lock, takeover, retry,
-- BindToClose, migration, data-loss guards) against SaveCore.mockStore with a fake clock.
--
-- Every write is one UpdateAsync, so reading the lock and writing the record are atomic:
--   load    takes the session lock { owner = JobId, session, at }. Another server's fresh lock: wait and retry (it is
--           usually releasing); a lock older than LockStale (that server died) is taken over.
--   save    writes only while the lock is still this session's, and refreshes `at` (autosave keeps it fresh).
--   release (leave / shutdown) saves and clears the lock in the same write.
-- Data-loss rules: a load that fails, finds a corrupt record or one from a newer build gives defaults for the
-- session and never writes (canSave = false); a save that finds the lock gone stops saving for the session; a call
-- never runs past its deadline, so a join never waits forever.
local SaveSchema = require("./SaveSchema")

export type Store = {
	-- The transform returns the new value and (save-shutdown-fix, Claude's Y5) the key's UserIds, as Roblox's
	-- UpdateAsync allows, so a right-to-erasure request can find the record.
	UpdateAsync: (self: any, key: string, transform: (old: any, keyInfo: any?) -> (any, { number }?)) -> any,
}
export type Config = typeof(require("../SaveConfig")) -- tests pass SaveConfig itself (or a tweaked copy)
export type Deps = {
	store: Store,
	budget: () -> number, -- DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.UpdateAsync)
	wait: (seconds: number) -> (),
	clock: () -> number, -- os.time(): shared by every server, so lock ages compare across servers
	owner: string, -- game.JobId (a GUID in Studio, where JobId is "")
	config: Config,
	spawn: ((() -> ()) -> ())?, -- task.spawn on Roblox; nil runs closeAll's saves one by one
	log: ((string) -> ())?,
}
export type LoadStatus = "ok" | "new" | "future" | "corrupt" | "locked" | "error"
export type Session = {
	key: string,
	session: string,
	data: SaveSchema.Data,
	written: SaveSchema.Data, -- what the store holds for this session (skip a write when nothing changed)
	status: LoadStatus,
	canSave: boolean,
	released: boolean,
	busy: boolean,
	lockAt: number,
	userIds: { number }?, -- Y5: attached to every write (UpdateAsync's userIds) so erasure requests find the key
}
export type SaveResult = "saved" | "unchanged" | "skipped" | "lost" | "failed"

local SaveCore = {}

export type Mode = "live" | "mock" | "off"

-- Which store a server uses (SaveConfig flags): live only with Enabled, the in-memory mock only in Studio.
function SaveCore.mode(enabled: boolean, studio: boolean, studioMock: boolean): Mode
	if enabled then
		return "live"
	elseif studio and studioMock then
		return "mock"
	end
	return "off"
end

-- save-shutdown-fix (Studio isolation): the DataStore name a server opens. A Studio session (RunService:IsStudio())
-- gets `base .. suffix`, so a playtest with Studio API access on can never read or write real player data.
function SaveCore.storeName(base: string, studio: boolean, suffix: string): string
	assert(suffix ~= "", "the Studio suffix must not be empty")
	return if studio then base .. suffix else base
end

local function log(deps: Deps, message: string)
	if deps.log then
		deps.log(message)
	end
end

function SaveCore.backoff(config: Config, attempt: number): number
	return math.min(config.BackoffMax, config.BackoffBase * 2 ^ (attempt - 1))
end

-- Waits (bounded) until one request fits the budget. False if the budget never came back before `until`.
function SaveCore.waitBudget(deps: Deps, untilAt: number): boolean
	local giveUp = math.min(untilAt, deps.clock() + deps.config.BudgetWait)
	while deps.budget() < 1 do
		if deps.clock() >= giveUp then
			return false
		end
		deps.wait(0.5)
	end
	return true
end

-- One UpdateAsync with budget checks and retries. `transform` may run more than once (Roblox retries it on a
-- conflict), so it only sets outcome locals in the caller. True once a call returned without error.
function SaveCore.call(
	deps: Deps,
	key: string,
	transform: (any) -> (any, { number }?),
	untilAt: number
): (boolean, string?)
	local lastErr: string? = nil
	for attempt = 1, deps.config.Tries do
		if deps.clock() >= untilAt and attempt > 1 then
			break
		end
		if SaveCore.waitBudget(deps, untilAt) then
			local ok, err = pcall(function()
				deps.store:UpdateAsync(key, transform)
			end)
			if ok then
				return true, nil
			end
			lastErr = tostring(err)
			log(deps, `[Save] {key} try {attempt} failed: {lastErr}`)
		else
			lastErr = "no request budget"
		end
		if attempt < deps.config.Tries and deps.clock() < untilAt then
			deps.wait(math.min(SaveCore.backoff(deps.config, attempt), math.max(0, untilAt - deps.clock())))
		end
	end
	return false, lastErr
end

local function record(data: SaveSchema.Data, lock: SaveSchema.Lock?, now: number): SaveSchema.Record
	return { v = SaveSchema.VERSION, data = SaveSchema.sanitize(data), lock = lock, savedAt = now }
end

-- Loads `key` and takes its lock for a new session. Never errors and never runs past LoadDeadline.
function SaveCore.load(deps: Deps, key: string, sessionId: string, userIds: { number }?): Session
	local config = deps.config
	local startAt = deps.clock()
	local untilAt = startAt + config.LoadDeadline
	local s: Session = {
		key = key,
		session = sessionId,
		data = SaveSchema.defaults(),
		written = SaveSchema.defaults(),
		status = "error",
		canSave = false,
		released = false,
		busy = false,
		lockAt = 0,
		userIds = userIds,
	}
	local round = 0
	while true do
		round += 1
		local outcome: LoadStatus = "error"
		local loaded: SaveSchema.Data = SaveSchema.defaults()
		local lockAt = 0
		local ok, err = SaveCore.call(deps, key, function(old: any): (any, { number }?)
			local now = deps.clock()
			local lock = SaveSchema.lockOf(old)
			local status, data = SaveSchema.read(old)
			loaded = data
			if status == "corrupt" or status == "future" then
				outcome = status
				return nil -- leave the record exactly as it is
			end
			if lock and lock.owner ~= deps.owner and now - lock.at < config.LockStale then
				outcome = "locked"
				return nil
			end
			if lock and lock.owner ~= deps.owner then
				log(deps, `[Save] {key}: taking over a stale lock from {lock.owner} ({now - lock.at} s old)`)
			end
			outcome = status :: LoadStatus
			lockAt = now
			return record(data, { owner = deps.owner, session = sessionId, at = now }, now), userIds
		end, untilAt)
		if not ok then
			log(deps, `[Save] {key}: load failed ({err}); defaults this session, nothing will be written`)
			s.status = "error"
			return s
		end
		if outcome ~= "locked" then
			s.status = outcome
			s.data = loaded
			s.written = SaveSchema.sanitize(loaded)
			s.canSave = outcome == "ok" or outcome == "new"
			s.lockAt = lockAt
			if not s.canSave then
				log(deps, `[Save] {key}: record is {outcome}; read-only this session`)
			end
			return s
		end
		if deps.clock() >= untilAt then
			log(deps, `[Save] {key}: still locked by another server; defaults this session, nothing written`)
			s.status = "locked"
			return s
		end
		deps.wait(math.min(SaveCore.backoff(config, round), math.max(0, untilAt - deps.clock())))
	end
end

-- save-audit-fixes (N3): reads `key` without writing it or taking its lock (the transform returns nil). The session
-- is read-only: it shows the saved values this visit and never writes. A short deadline (BudgetWait): the caller
-- has usually already waited RejoinWait for a slow store.
function SaveCore.peek(deps: Deps, key: string, sessionId: string, userIds: { number }?): Session
	local s: Session = {
		key = key,
		session = sessionId,
		data = SaveSchema.defaults(),
		written = SaveSchema.defaults(),
		status = "error",
		canSave = false,
		released = false,
		busy = false,
		lockAt = 0,
		userIds = userIds,
	}
	local outcome: LoadStatus = "error"
	local loaded: SaveSchema.Data = SaveSchema.defaults()
	local ok, err = SaveCore.call(deps, key, function(old: any): (any, { number }?)
		local status, data = SaveSchema.read(old)
		outcome = status :: LoadStatus
		loaded = data
		return nil
	end, deps.clock() + deps.config.BudgetWait)
	if ok then
		s.status = outcome
		s.data = loaded
		s.written = SaveSchema.sanitize(loaded)
	else
		log(deps, `[Save] {key}: read-only peek failed ({err}); defaults this visit`)
	end
	return s
end

-- save-audit-fixes (N3): the load for a joining player. Every session on one server shares owner = JobId, so a
-- same-server rejoin would take the lock straight from its own leave save while that save is still retrying, and the
-- first visit's changes since the last autosave would be lost. So: wait up to RejoinWait for the key's leave saves to
-- land, then load as usual; if one is still running, peek instead (read-only this visit, the lock is left alone).
function SaveCore.join(
	deps: Deps,
	key: string,
	sessionId: string,
	userIds: { number }?,
	releasing: { [string]: number }
): Session
	local waitUntil = deps.clock() + deps.config.RejoinWait
	while releasing[key] and deps.clock() < waitUntil do
		deps.wait(0.2)
	end
	if releasing[key] then
		log(deps, `[Save] {key}: the last visit's leave save is still running; read-only this visit`)
		return SaveCore.peek(deps, key, sessionId, userIds)
	end
	return SaveCore.load(deps, key, sessionId, userIds)
end

-- Writes the session's data (and refreshes or clears its lock). Only ever writes over this session's own lock.
function SaveCore.save(deps: Deps, s: Session, release: boolean, untilAt: number?): SaveResult
	if not s.canSave or s.released then
		return "skipped"
	end
	local deadline = untilAt or (deps.clock() + deps.config.LoadDeadline)
	while s.busy do -- an autosave in flight: the leave save waits for it, then writes after it
		if deps.clock() >= deadline then
			return "failed"
		end
		deps.wait(0.1)
	end
	if not s.canSave or s.released then
		return "skipped"
	end
	local now0 = deps.clock()
	local fresh = now0 - s.lockAt < deps.config.Autosave * 0.5
	if not release and fresh and SaveSchema.equal(s.data, s.written) then
		return "unchanged" -- nothing new and the lock is recent: save the request
	end
	s.busy = true
	local data = SaveSchema.sanitize(s.data)
	local lost = false
	local wroteAt = 0
	local ok = SaveCore.call(deps, s.key, function(old: any): (any, { number }?)
		local lock = SaveSchema.lockOf(old)
		if not lock or lock.session ~= s.session then
			lost = true -- another session took over (or the record was replaced): never overwrite it
			return nil
		end
		lost = false
		local now = deps.clock()
		wroteAt = now
		local nextLock: SaveSchema.Lock? = if release
			then nil
			else { owner = deps.owner, session = s.session, at = now }
		return record(data, nextLock, now), s.userIds
	end, deadline)
	s.busy = false
	if not ok then
		return "failed"
	end
	if lost then
		log(deps, `[Save] {s.key}: lock lost to another session; this session stops saving`)
		s.canSave = false
		return "lost"
	end
	s.written = data
	s.lockAt = wroteAt
	if release then
		s.released = true
	end
	return "saved"
end

-- BindToClose: release every session at once (parallel when deps.spawn is given), within CloseDeadline.
-- save-audit-fixes (N4): a save still running at the deadline is reported "failed" (its UpdateAsync either commits
-- atomically or leaves a lock that goes stale in LockStale), and the second value counts them. A save that lands
-- after the deadline doesn't change the reported result.
function SaveCore.closeAll(deps: Deps, sessions: { Session }): ({ [string]: SaveResult }, number)
	local results: { [string]: SaveResult } = {}
	local untilAt = deps.clock() + deps.config.CloseDeadline
	local pending = #sessions
	local done = false
	for _, s in sessions do
		local function one()
			local ok, result = pcall(SaveCore.save, deps, s, true, untilAt)
			if not done then
				results[s.key] = if ok then result :: SaveResult else "failed"
			end
			pending -= 1
		end
		if deps.spawn then
			deps.spawn(one)
		else
			one()
		end
	end
	while pending > 0 and deps.clock() < untilAt do
		deps.wait(0.1)
	end
	done = true
	local unfinished = 0
	for _, s in sessions do
		if results[s.key] == nil then
			results[s.key] = "failed"
			unfinished += 1
		end
	end
	return results, unfinished
end

-- save-shutdown-fix (B1): a leave save marks its key in `releasing` while it runs, so a same-server rejoin and
-- BindToClose can wait for it. pcall: the mark is always cleared, even if the save errors. The mark is a count, so
-- two overlapping leave saves for one key (a rejoin that leaves again while loading) keep it set until both land.
function SaveCore.leave(deps: Deps, s: Session, releasing: { [string]: number }): SaveResult
	releasing[s.key] = (releasing[s.key] or 0) + 1
	local ok, result = pcall(SaveCore.save, deps, s, true)
	local left = (releasing[s.key] or 1) - 1
	if left > 0 then
		releasing[s.key] = left
	else
		releasing[s.key] = nil
	end
	return if ok then result :: SaveResult else "failed"
end

-- save-shutdown-fix (B1): the BindToClose body. Roblox may fire PlayerRemoving before or during the close callback,
-- so a leave save can already be in flight (its session is no longer in the list). Release what is left, then also
-- wait for those in-flight leave saves, all inside the one CloseDeadline. Returns the closeAll results and how many
-- saves (closing + leave, N4) were still running at the deadline (0 = everything landed).
function SaveCore.shutdown(
	deps: Deps,
	sessions: { Session },
	releasing: { [string]: number }
): ({ [string]: SaveResult }, number)
	local untilAt = deps.clock() + deps.config.CloseDeadline
	local results, unfinished = SaveCore.closeAll(deps, sessions)
	while next(releasing) ~= nil and deps.clock() < untilAt do
		deps.wait(0.1)
	end
	local leaving = 0
	for _, n in releasing do
		leaving += n
	end
	local left = unfinished + leaving -- N4: closing saves that missed the deadline count too
	if left > 0 then
		log(
			deps,
			`[Save] shutdown: {left} save(s) still running at the deadline ({unfinished} closing, {leaving} leave)`
		)
	end
	return results, left
end

-- An in-memory store with Roblox's UpdateAsync contract (nil from the transform = no write; values are copied
-- in and out, like the real service). Studio's mock mode and the Lune tests use it. `failNext(n)` makes the next n
-- calls error, `calls` counts calls, `raw` is the stored table.
export type MockStore = Store & {
	raw: { [string]: any },
	userIds: { [string]: { number }? }, -- the UserIds the last write attached to each key
	calls: number,
	failNext: (self: any, n: number) -> (),
	fail: number,
}

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for k, v in value do
		out[deepCopy(k)] = deepCopy(v)
	end
	return out
end
SaveCore.deepCopy = deepCopy

function SaveCore.mockStore(): MockStore
	local store = { raw = {}, userIds = {}, calls = 0, fail = 0 }
	function store.failNext(self: any, n: number)
		self.fail = n
	end
	function store.UpdateAsync(self: any, key: string, transform: (any, any?) -> (any, { number }?)): any
		self.calls += 1
		if self.fail > 0 then
			self.fail -= 1
			error("502: mock DataStore request failed")
		end
		local nextValue, ids = transform(deepCopy(self.raw[key]), nil)
		if nextValue ~= nil then
			self.raw[key] = deepCopy(nextValue)
			self.userIds[key] = deepCopy(ids) -- like Roblox: a write that returns no UserIds clears them
		end
		return deepCopy(self.raw[key])
	end
	return (store :: any) :: MockStore
end

return table.freeze(SaveCore)
