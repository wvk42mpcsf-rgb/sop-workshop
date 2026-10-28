--!strict
-- The one client VFX budget owner (Lead Dev's Codex vfx-budget drop, R139; ported on branch feel-integration, not
-- main). Every cosmetic effect in Feel, MoveFeel (through Feel), CombatFx and Auras asks here for its
-- tier, Reduced Effects, emitter rates, burst sizes, the shadow gate and concurrent-effect slots; Beams/Trails come
-- from its pool and Highlights from its slots. Decisions are pure (Shared/Logic/VfxBudgetLogic, specced); tiers are
-- Controllers/Quality's. Client-only: never touches physics, input, damage, remotes or the server. No asset ids.
--
--   VfxBudget.start()                              Quality / leave / distance hooks (idempotent)
--   VfxBudget.tier() / budget() / reducedEffects() / shadowsEnabled()
--   VfxBudget.setReducedEffects(on) / onChanged(fn)  Feel.setReducedEffects forwards here (visual only;
--                                                  HitAudio reads only tier() for its voice cap, R142)
--   VfxBudget.emitterRate(rate) / burst(count, floor?) / configureEmitter(emitter, rate)
--   VfxBudget.claim(seconds)                       one concurrent-effect slot (GraphicsTier.maxActiveFx)
--   VfxBudget.claimSlot() -> token? / releaseSlot(token)  the same slot, handed back explicitly (R177)
--   VfxBudget.gradeEffect(create) -> ColorCorrectionEffect?  the one reusable impact-frame grade (R177)
--   VfxBudget.acquire(template, parent, life, a0?, a1?) -> (effect?, token) / release(effect, token?)
--   VfxBudget.highlight(model, opts?) / unhighlight(model)
--   VfxBudget.flash(model, opts, seconds) -> boolean   codex/hit-vfx: a short hit flash in a Highlight slot; skipped
--                                                  when the model already holds a highlight (target / Surge cue)
--   VfxBudget.phone()                              the touch-capable "phone" test the flight caps use
--   VfxBudget.requestFlight(req) -> FlightHandle?    R178 projectile flight Trail + light, globally capped per tier
--   VfxBudget.flightCounts() -> (trails, lights, candidates) / flashingLights()
--   VfxBudget.popup(position, text, color, big, priority) -> boolean   codex/ui-polish: every billboard popup
--                                                  (damage numbers, hit words, combo counts, BONKED!) from one
--                                                  pool, capped per tier (Config.Ui.PopupCap; Shared/Logic/PopupPool)
--   VfxBudget.reducedMotion() / cameraMotion() / onMotionChanged(fn)   Roblox ReducedMotion and the Camera Motion
--                                                  setting attribute, read here so UI and popups agree (no bounce,
--                                                  slide or spin when reduced; shake stays SurgeCamera's alone)
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local FxRelevance = require(ReplicatedStorage.Shared.Logic.FxRelevance)
local GraphicsTier = require(ReplicatedStorage.Shared.Logic.GraphicsTier)
local Logic = require(ReplicatedStorage.Shared.Logic.VfxBudgetLogic)
local MotionPolicy = require(ReplicatedStorage.Shared.Logic.MotionPolicy)
local Palette = require(ReplicatedStorage.Shared.Visual.Palette)
local PopupPool = require(ReplicatedStorage.Shared.Logic.PopupPool)
local Quality = require(script.Parent.Parent.Controllers.Quality)

local VfxBudget = {}

local config = Config.Vfx :: Logic.VfxConfig
local REBALANCE_EVERY = 0.5 -- s between distance re-sorts while any highlight is requested
local FLASHING_LIGHTS = "FlashingLights" -- LocalPlayer attribute (Vfx/ImpactFrames reads it through here)

local started = false
local reduced = false
local listeners: { (reducedEffects: boolean) -> () } = {}
local activeFx = 0
local slots = Logic.newSlots()
local grade: ColorCorrectionEffect? = nil
local pool = Logic.newPool(config.PoolMax)

export type HighlightOptions = {
	isLocalTarget: boolean?, -- the local player's current target always gets the first slot
	priority: number?,
	outline: Color3?,
	fill: Color3?, -- nil = outline only
}

type HighlightEntry = {
	highlight: Highlight?, -- leased only while selected (R287: requests and instances are separate)
	outline: Color3,
	fill: Color3,
	fillTransparency: number,
	isLocalTarget: boolean,
	priority: number,
	requestedAt: number,
	connections: { RBXScriptConnection },
}
local highlights: { [Model]: HighlightEntry } = {}
local spareHighlights: { Highlight } = {} -- graphics-r1: parked Highlights reused by the next request
local highlightCount = 0 -- live REQUESTS (unbounded, cheap tables)
local builtHighlights = 0 -- Highlight INSTANCES ever alive (leased + parked), hard-capped at HighlightCap.High

-- ───────── tier and Reduced Effects ─────────

function VfxBudget.tier(): GraphicsTier.Tier
	return Quality.tier()
end

function VfxBudget.budget(): GraphicsTier.Budget
	return Quality.budget()
end

function VfxBudget.reducedEffects(): boolean
	return reduced
end

function VfxBudget.shadowsEnabled(): boolean
	return Logic.shadowsEnabled(Quality.budget().shadows, reduced)
end

function VfxBudget.onChanged(fn: (reducedEffects: boolean) -> ())
	table.insert(listeners, fn)
end

-- ───────── particles and effect slots ─────────

function VfxBudget.emitterRate(authored: number): number
	return Logic.emitterRate(authored, Quality.budget().particleScale, reduced, config)
end

function VfxBudget.burst(count: number, floor: number?): number
	return Logic.burstCount(count, floor or 0, Quality.budget().particleScale, reduced, config)
end

function VfxBudget.configureEmitter(emitter: ParticleEmitter, authored: number): number
	local rate = VfxBudget.emitterRate(authored)
	emitter.Rate = rate
	return rate
end

-- One concurrent-effect slot for `seconds` (crowded fights stay cheap on phones). False = skip the effect.
function VfxBudget.claim(seconds: number): boolean
	if not Logic.canClaim(activeFx, Quality.budget().maxActiveFx, reduced) then
		return false
	end
	activeFx += 1
	task.delay(math.max(0, seconds), function()
		activeFx = math.max(0, activeFx - 1)
	end)
	return true
end

-- One concurrent-effect slot the caller hands back itself (Vfx/ImpactFrames). nil = skip the effect.
function VfxBudget.claimSlot(): number?
	local token = Logic.openSlot(slots, activeFx, Quality.budget().maxActiveFx, reduced)
	if token then
		activeFx += 1
	end
	return token
end

-- Hands a claimSlot slot back; a stale or repeated token does nothing.
function VfxBudget.releaseSlot(token: number)
	if Logic.closeSlot(slots, token) then
		activeFx = math.max(0, activeFx - 1)
	end
end

-- The one ColorCorrectionEffect impact frames use, reused for every cue (never one per hit). Created on first
-- use under Lighting when `create` is true; nil otherwise until then.
function VfxBudget.gradeEffect(create: boolean): ColorCorrectionEffect?
	local existing = grade
	if existing and existing.Parent then
		return existing
	end
	if not create then
		return nil
	end
	local effect = Instance.new("ColorCorrectionEffect")
	effect.Name = "LocalImpactFrame"
	effect.TintColor = Color3.new(1, 1, 1)
	effect.Parent = game:GetService("Lighting")
	grade = effect
	return effect
end

function VfxBudget.activeFx(): number
	return activeFx
end

-- ───────── Beam / Trail pool ─────────

local function detach(effect: Beam | Trail)
	pcall(function()
		local any = effect :: any
		any.Enabled = false
		any.Attachment0 = nil
		any.Attachment1 = nil
		if effect:IsA("Trail") then
			effect:Clear()
		end
	end)
end

-- Ends a checkout early (or from its lifetime timer). A token from an older checkout is ignored, so a timer can't
-- pull an instance that was released and handed out again. A dead effect (its parent was destroyed) is dropped.
function VfxBudget.release(effect: Beam | Trail, token: number?)
	if not Logic.isOut(pool, effect, token) then
		return
	end
	detach(effect)
	local alive = pcall(function()
		(effect :: Instance).Parent = nil
	end)
	if Logic.checkin(pool, effect, token, alive) == "destroy" then
		effect:Destroy()
	end
end

-- A Beam or Trail like `template` (pooled per template), attached to a0/a1 when given, under `parent`, released
-- after `lifetime` s unless released sooner. Returns nil under Reduced Effects (the caller simply skips it).
function VfxBudget.acquire(
	template: Beam | Trail,
	parent: Instance,
	lifetime: number,
	a0: Attachment?,
	a1: Attachment?
): ((Beam | Trail)?, number)
	if reduced or not (template:IsA("Beam") or template:IsA("Trail")) then
		return nil, 0
	end
	local effect: Beam | Trail = Logic.take(pool, template) or template:Clone()
	local any = effect :: any
	if a0 then
		any.Attachment0 = a0
	end
	if a1 then
		any.Attachment1 = a1
	end
	if effect:IsA("Trail") then
		effect:Clear() -- no streak from where a pooled trail was last used
	end
	any.Enabled = true
	(effect :: Instance).Parent = parent
	local token = Logic.checkout(pool, template, effect)
	task.delay(math.max(0, lifetime), function()
		VfxBudget.release(effect, token)
	end)
	return effect, token
end

function VfxBudget.pooledOut(): number
	return Logic.outCount(pool)
end

-- ───────── highlights ─────────

-- R287: a Highlight INSTANCE is leased only to a selected request and returned to the park when deselected or
-- freed, so the constructed total (leased + parked, enabled or not; Roblox counts disabled ones toward its 255
-- slots) never exceeds HighlightCap.High (12) however many requests are live. Requests past the cap simply wait.
local function returnHighlight(highlight: Highlight)
	local parked = pcall(function()
		highlight.Enabled = false
		highlight.Adornee = nil
		highlight.Parent = nil
	end)
	if parked then
		table.insert(spareHighlights, highlight)
	else
		builtHighlights -= 1
		pcall(function()
			highlight:Destroy()
		end)
	end
end

local function leaseHighlight(): Highlight?
	local spare = table.remove(spareHighlights)
	if spare then
		return spare
	end
	if builtHighlights >= config.HighlightCap.High then
		return nil
	end
	builtHighlights += 1
	local highlight = Instance.new("Highlight")
	highlight.Name = "LocalVfxHighlight"
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Enabled = false
	return highlight
end

local function paint(entry: HighlightEntry)
	local highlight = entry.highlight
	if highlight then
		highlight.OutlineColor = entry.outline
		highlight.FillColor = entry.fill
		highlight.FillTransparency = entry.fillTransparency
	end
end

local function rebalance()
	local camera = workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else Vector3.zero
	local requests: { Logic.HighlightRequest } = {}
	for model, entry in highlights do
		table.insert(requests, {
			target = model,
			isLocalTarget = entry.isLocalTarget,
			priority = entry.priority,
			distance = (model:GetPivot().Position - eye).Magnitude,
			requestedAt = entry.requestedAt,
		})
	end
	local chosen: { [Model]: boolean } = {}
	if #requests > 0 then
		for _, request in Logic.selectHighlights(requests, Logic.highlightCap(Quality.tier(), reduced, config)) do
			chosen[request.target] = true
		end
	end
	-- Return the deselected first so the selected can always lease (selected <= cap <= High = the instance cap).
	for model, entry in highlights do
		local highlight = entry.highlight
		if highlight and not chosen[model] then
			entry.highlight = nil
			returnHighlight(highlight)
		end
	end
	for model, entry in highlights do
		if chosen[model] then
			local highlight = entry.highlight
			if not highlight then
				highlight = leaseHighlight()
				if highlight then
					entry.highlight = highlight
					highlight.Adornee = model
					highlight.Parent = model
					paint(entry)
				end
			end
			if highlight then
				highlight.Enabled = true
			end
		end
	end
end

function VfxBudget.unhighlight(model: Model)
	local entry = highlights[model]
	if not entry then
		return
	end
	highlights[model] = nil
	highlightCount -= 1
	for _, connection in entry.connections do
		connection:Disconnect()
	end
	-- graphics-r1 item 9: pooled Highlights. A freed one is parked (Enabled off, no Adornee, out of the world).
	local highlight = entry.highlight
	entry.highlight = nil
	if highlight then
		returnHighlight(highlight)
	end
	rebalance()
end

function VfxBudget.spareHighlights(): number
	return #spareHighlights
end

-- Constructed Highlight instances (leased + parked, enabled or disabled): never above HighlightCap.High.
function VfxBudget.builtHighlights(): number
	return builtHighlights
end

-- Requests (or updates) a Highlight on `model`. The budget owns the instance and frees it on KO, on the model
-- leaving the DataModel, on its player leaving, or on unhighlight; only the best `cap` requests hold an instance.
function VfxBudget.highlight(model: Model, options: HighlightOptions?)
	local opts: HighlightOptions = options or {}
	local entry = highlights[model]
	if not entry then
		if not model:IsDescendantOf(game) then
			return
		end
		local made: HighlightEntry = {
			highlight = nil,
			outline = Color3.new(1, 1, 1),
			fill = Color3.new(1, 1, 1),
			fillTransparency = 1,
			isLocalTarget = false,
			priority = 0,
			requestedAt = 0,
			connections = {},
		}
		local function drop()
			VfxBudget.unhighlight(model)
		end
		table.insert(made.connections, model.Destroying:Connect(drop))
		table.insert(
			made.connections,
			model.AncestryChanged:Connect(function()
				if not model:IsDescendantOf(game) then
					drop()
				end
			end)
		)
		-- A leased instance destroyed by someone else (e.g. the character rebuilt): forget it and its slot.
		table.insert(
			made.connections,
			model.DescendantRemoving:Connect(function(child)
				if child == made.highlight then
					made.highlight = nil
					builtHighlights -= 1
					task.defer(rebalance)
				end
			end)
		)
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if humanoid then
			table.insert(made.connections, humanoid.Died:Connect(drop))
		end
		highlights[model] = made
		highlightCount += 1
		entry = made
	end
	entry.isLocalTarget = opts.isLocalTarget == true
	entry.priority = opts.priority or 0
	entry.requestedAt = os.clock()
	entry.outline = opts.outline or Color3.new(1, 1, 1)
	entry.fill = opts.fill or Color3.new(1, 1, 1)
	entry.fillTransparency = if opts.fill then 0.75 else 1
	paint(entry)
	rebalance()
end

-- codex/hit-vfx: a timed highlight that never replaces another one (the local target or a Surge cue keep theirs).
-- The usual slot cap and ordering apply; it ends after `seconds` unless something re-requested the model since.
function VfxBudget.flash(model: Model, options: HighlightOptions, seconds: number): boolean
	if highlights[model] then
		return false
	end
	VfxBudget.highlight(model, options)
	local entry = highlights[model]
	if not entry then
		return false
	end
	local stamp = entry.requestedAt
	task.delay(seconds, function()
		local current = highlights[model]
		if current == entry and current.requestedAt == stamp then
			VfxBudget.unhighlight(model)
		end
	end)
	return true
end

function VfxBudget.highlightCount(): number
	return highlightCount
end

-- ───────── projectile flight extras (R178) ─────────
-- Lead Dev's Codex projectile-vfx-cap drop. Each shot's core Part (and its two Attachments) is always drawn by
-- CombatFx; it asks here for its flight extras: one pooled Trail and at most one PointLight. A bounded candidate
-- ledger (VfxBudgetLogic, 128) ranks every shot in flight (own visible shot first, unknown owners never local) and
-- only the best `FlightCaps` hold extras. Reconciled on admission / end (next Heartbeat), on settings and quality
-- changes (at once), and every FlightRebalanceSeconds for camera movement. A separate ledger from claim()/claimSlot().

export type FlightRequest = {
	parent: BasePart, -- the shot's core Part (already parented and positioned)
	template: Beam | Trail,
	a0: Attachment,
	a1: Attachment,
	color: Color3,
	ownerUserId: number?, -- ProjectileSpawn.Owner (server-set); nil / 0 = unknown
	expiresAt: number, -- os.clock() after which the shot can hold no extras
}

export type FlightHandle = {
	release: () -> (), -- idempotent; call BEFORE destroying the Part
	redirect: (ownerUserId: number?, expiresAt: number) -> (), -- ProjectileRedirect (reflection moves ownership)
}

type FlightEntry = {
	key: number,
	request: FlightRequest,
	trail: (Beam | Trail)?,
	trailToken: number,
	light: PointLight?,
	connections: { RBXScriptConnection },
}

local flightLedger = Logic.newFlightLedger(config.FlightCandidateMax)
local flightEntries: { [number]: FlightEntry } = {}
local flightDirty = false
local flightTrails = 0
local flightLights = 0

function VfxBudget.flashingLights(): boolean
	local value = Players.LocalPlayer:GetAttribute(FLASHING_LIGHTS)
	if type(value) == "boolean" then
		return value
	end
	return Config.ImpactFrame.FlashingLightsDefault
end

-- R178 review: how a decorative world flash (the Surge cinematic) may show right now.
function VfxBudget.worldFlashMode(): Logic.FlashMode
	return Logic.worldFlashMode(reduced, VfxBudget.flashingLights())
end

local function isPhone(): boolean
	return UserInputService.TouchEnabled -- touch-capable counts as phone for this cosmetic policy (the drop)
end

function VfxBudget.phone(): boolean
	return isPhone()
end

local function flightCap(): Logic.FlightCap
	return Logic.flightCap(
		Quality.tier(),
		isPhone(),
		reduced,
		Quality.budget().auras,
		VfxBudget.flashingLights(),
		config
	)
end

local function localUserId(): number
	local me = Players.LocalPlayer
	return if me then me.UserId else 0
end

local function flightSample(): (Logic.FlightSample, Camera?)
	local camera = workspace.CurrentCamera
	return {
		now = os.clock(),
		localUserId = localUserId(),
		hasCamera = camera ~= nil,
		maxDistance = Logic.flightDistance(isPhone(), config),
	},
		camera
end

-- Camera sample for one point: (onScreen, distance). Behind the camera is off-screen; no camera = nowhere.
local function look(camera: Camera?, position: Vector3): (boolean, number)
	if not camera then
		return false, math.huge
	end
	local _, onScreen = camera:WorldToViewportPoint(position)
	return onScreen, (position - camera.CFrame.Position).Magnitude
end

-- codex/fx-cull (R355 read #2): the client backstop for HitFx / MoveFx / WallPin / projectile-end packets. The
-- server already sends these only to nearby players (Config.Vfx.Relevance.ServerRadius); this owner decides what
-- an arriving packet may build: "full", "audio" (off-screen: sounds and state only) or "skip" (beyond the radius:
-- Phone / Low tier use the smaller one). involved = the local player's own fighter is in it (always "full").
-- Reduced Effects, FlashingLights, the claim caps and Reduced Motion stay the rules every "full" effect still meets.
local relevanceStats = { full = 0, audio = 0, skip = 0 }
function VfxBudget.relevance(position: Vector3, involved: boolean): FxRelevance.Decision
	local onScreen, distance = look(workspace.CurrentCamera, position)
	local decision: FxRelevance.Decision = FxRelevance.decide(
		involved,
		onScreen,
		distance,
		FxRelevance.clientRadius(isPhone(), Quality.tier(), config.Relevance),
		config.Relevance
	)
	relevanceStats[decision] += 1
	return decision :: FxRelevance.Decision
end

-- Counts of relevance decisions since join (read by the perf probe / dev overlay; never sent anywhere).
function VfxBudget.relevanceStats(): { full: number, audio: number, skip: number }
	return table.clone(relevanceStats)
end

local function dropTrail(entry: FlightEntry)
	local trail = entry.trail
	if trail then
		entry.trail = nil
		flightTrails -= 1
		VfxBudget.release(trail, entry.trailToken)
	end
end

local function dropLight(entry: FlightEntry)
	local light = entry.light
	if light then
		entry.light = nil
		flightLights -= 1
		light:Destroy()
	end
end

local function partReady(entry: FlightEntry): boolean
	local r = entry.request
	return r.parent.Parent ~= nil and r.a0.Parent == r.parent and r.a1.Parent == r.parent
end

-- One pooled Trail for a selected shot. False = setup failed (the candidate is marked broken and skipped).
local function takeTrail(entry: FlightEntry, now: number): boolean
	if not partReady(entry) then
		return false
	end
	local r = entry.request
	local ok, effect, token = pcall(function()
		-- The lifetime timer is only a backstop past the shot's own expiry; the ledger hands it back first.
		return VfxBudget.acquire(r.template, r.parent, math.max(0, r.expiresAt - now) + 1, r.a0, r.a1)
	end)
	if not ok or not effect then
		return false
	end
	local colored = pcall(function()
		(effect :: any).Color = ColorSequence.new(r.color) -- every checkout gets this shot's colour
	end)
	if not colored then
		VfxBudget.release(effect, token)
		return false
	end
	entry.trail = effect
	entry.trailToken = token
	flightTrails += 1
	return true
end

local function takeLight(entry: FlightEntry): boolean
	local r = entry.request
	local ok, light = pcall(function()
		local glow = Instance.new("PointLight")
		glow.Name = "LocalShotLight"
		glow.Color = r.color
		glow.Range = math.min(8, config.FlightLight.Range)
		glow.Brightness = math.min(1.5, config.FlightLight.Brightness)
		glow.Shadows = false
		glow.Parent = r.parent
		return glow
	end)
	if not ok then
		return false
	end
	entry.light = light
	flightLights += 1
	return true
end

local function forget(key: number)
	local entry = flightEntries[key]
	if not entry then
		return
	end
	flightEntries[key] = nil
	Logic.removeFlight(flightLedger, key)
	for _, connection in entry.connections do
		connection:Disconnect()
	end
	table.clear(entry.connections)
	dropLight(entry)
	dropTrail(entry)
end

-- Desired sets first, release losers, then acquire winners within the hard caps. Never yields.
local function reconcileFlight()
	flightDirty = false
	if next(flightEntries) == nil then
		return
	end
	local cap = flightCap()
	local sample, camera = flightSample()
	for key, entry in flightEntries do
		local candidate = flightLedger.entries[key]
		if not candidate or candidate.expiresAt <= sample.now or entry.request.parent.Parent == nil then
			forget(key)
			continue
		end
		local trail = entry.trail
		if trail and not Logic.isOut(pool, trail, entry.trailToken) then
			-- acquire()'s lifetime backstop (or a Reduced Effects detach) already took it back: forget the stale
			-- lease so the counters stay true and the shot can get a fresh Trail below.
			entry.trail = nil
			flightTrails -= 1
		end
		candidate.onScreen, candidate.distance = look(camera, entry.request.parent.Position)
	end
	for _ = 1, 4 do -- a failed setup marks its candidate broken and the next one may take the slot
		local selection = Logic.selectFlight(Logic.flightList(flightLedger), cap, sample)
		local held: Logic.FlightHeld = {}
		for key, entry in flightEntries do
			held[key] = { trail = entry.trail ~= nil, light = entry.light ~= nil }
		end
		local plan = Logic.planFlight(held, selection)
		for _, key in plan.releaseLights do
			dropLight(flightEntries[key])
		end
		for _, key in plan.releaseTrails do
			dropTrail(flightEntries[key])
		end
		local failed = false
		for _, key in plan.acquireTrails do
			local entry = flightEntries[key]
			if flightTrails < cap.trails and not takeTrail(entry, sample.now) then
				flightLedger.entries[key].broken = true
				failed = true
			end
		end
		for _, key in plan.acquireLights do
			local entry = flightEntries[key]
			if entry.trail and flightLights < cap.lights and not takeLight(entry) then
				flightLedger.entries[key].broken = true
				dropTrail(entry)
				failed = true
			end
		end
		if not failed then
			break
		end
	end
end

-- Asks for one shot's flight extras. nil = no lease at all (expired, unreadable position, ledger full of
-- better-ranked shots); the core Part still draws either way. Extras may come and go with the caps until release.
function VfxBudget.requestFlight(request: FlightRequest): FlightHandle?
	local sample, camera = flightSample()
	local onScreen, distance = look(camera, request.parent.Position)
	local key, evicted = Logic.admitFlight(flightLedger, {
		ownerUserId = request.ownerUserId,
		expiresAt = request.expiresAt,
		onScreen = onScreen,
		distance = distance,
	}, sample)
	if evicted then
		forget(evicted)
	end
	if not key then
		return nil
	end
	local entry: FlightEntry = {
		key = key,
		request = request,
		trail = nil,
		trailToken = 0,
		light = nil,
		connections = {},
	}
	flightEntries[key] = entry
	local function release()
		if flightEntries[key] == entry then -- this generation only: a stale end can't revoke a newer lease
			forget(key)
			flightDirty = true
		end
	end
	local part = request.parent
	table.insert(entry.connections, part.Destroying:Connect(release))
	table.insert(
		entry.connections,
		part.AncestryChanged:Connect(function()
			if not part:IsDescendantOf(game) then
				release()
			end
		end)
	)
	flightDirty = true
	return {
		release = release,
		redirect = function(ownerUserId: number?, expiresAt: number)
			local candidate = flightLedger.entries[key]
			if candidate and flightEntries[key] == entry then
				candidate.ownerUserId = ownerUserId
				candidate.expiresAt = expiresAt
				entry.request.expiresAt = expiresAt
				flightDirty = true
			end
		end,
	}
end

-- Checked-out flight Trails, live flight lights, and candidates in the ledger (inspection / phone check P4).
function VfxBudget.flightCounts(): (number, number, number)
	return flightTrails, flightLights, flightLedger.count
end

-- ───────── motion settings (codex/ui-polish) ─────────

local motionListeners: { () -> () } = {}

-- Roblox's Reduced Motion accessibility setting (pcall: older clients / test fakes may not have it).
function VfxBudget.reducedMotion(): boolean
	local ok, value = pcall(function()
		return (GuiService :: any).ReducedMotionEnabled
	end)
	return ok and value == true
end

-- The Camera Motion setting (Settings Menu Spec §3; LocalPlayer attribute, 0..1, default 1; no menu yet).
function VfxBudget.cameraMotion(): number
	return MotionPolicy.cameraMotion(Players.LocalPlayer:GetAttribute(Config.Ui.CameraMotionAttribute))
end

function VfxBudget.motionPrefs(): MotionPolicy.Prefs
	return {
		tier = Quality.tier(),
		reducedMotion = VfxBudget.reducedMotion(),
		cameraMotion = VfxBudget.cameraMotion(),
		reducedEffects = reduced,
	}
end

function VfxBudget.onMotionChanged(fn: () -> ())
	table.insert(motionListeners, fn)
end

local reconcilePopups: () -> () = function() end

local function motionChanged()
	reconcilePopups() -- R-review finding 2: live popups settle first (bounce / rise stop under the new style)
	for _, fn in motionListeners do
		task.spawn(fn)
	end
end

-- ───────── billboard popups (codex/ui-polish) ─────────
-- One pool of reusable BillboardGuis (an Attachment in Terrain each). The pool never builds more than the tier's
-- cap; a tier drop destroys the instances above the new cap. Popups never shake and never touch the camera.

type PopupEntry = {
	anchor: Attachment,
	gui: BillboardGui,
	label: TextLabel,
	stroke: UIStroke,
	scale: UIScale,
	tweens: { Tween },
	bounce: Tween?, -- the motion tweens, kept apart from the fade so a setting change can stop just these
	rise: Tween?,
}

local popupLedger = PopupPool.new(PopupPool.cap(Quality.tier(), Config.Ui))
local popupEntries: { [number]: PopupEntry } = {}
local POPUP_STROKE = Color3.fromRGB(Palette.slate[1], Palette.slate[2], Palette.slate[3])

local function popupInstance(index: number): PopupEntry
	local existing = popupEntries[index]
	if existing then
		return existing
	end
	local anchor = Instance.new("Attachment")
	anchor.Name = `Popup{index}`
	local gui = Instance.new("BillboardGui")
	gui.AlwaysOnTop = true
	gui.MaxDistance = 120
	gui.Adornee = anchor
	gui.Enabled = false
	gui.Parent = anchor
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.TextScaled = true
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Color = POPUP_STROKE
	stroke.Parent = label
	local scale = Instance.new("UIScale")
	scale.Parent = label
	anchor.Parent = workspace.Terrain
	local entry = { anchor = anchor, gui = gui, label = label, stroke = stroke, scale = scale, tweens = {} }
	popupEntries[index] = entry
	return entry
end

local function stopTweens(entry: PopupEntry)
	for _, tween in entry.tweens do
		tween:Cancel()
	end
	table.clear(entry.tweens)
	entry.bounce = nil
	entry.rise = nil
end

local function play(entry: PopupEntry, target: Instance, info: TweenInfo, goal: { [string]: any }): Tween
	local tween = TweenService:Create(target, info, goal)
	table.insert(entry.tweens, tween)
	tween:Play()
	return tween
end

-- R-review finding 2: Reduced Motion turned on while popups are live. Their bounce snaps to scale 1 and their rise
-- freezes where it is; the fade keeps running so each popup still leaves on time. No popup is restarted or rebuilt.
reconcilePopups = function()
	local settle = MotionPolicy.popupSettle(PopupPool.style(Quality.tier(), VfxBudget.reducedMotion()))
	for _, entry in popupEntries do
		if entry.gui.Enabled then
			local bounce, rise = entry.bounce, entry.rise
			if settle.stopBounce and bounce then
				bounce:Cancel()
				entry.bounce = nil
				entry.scale.Scale = 1
			end
			if settle.stopRise and rise then
				rise:Cancel()
				entry.rise = nil
			end
		end
	end
end

local function resizePopups()
	for _, index in PopupPool.setCap(popupLedger, PopupPool.cap(Quality.tier(), Config.Ui)) do
		local entry = popupEntries[index]
		if entry then
			stopTweens(entry)
			entry.anchor:Destroy()
			popupEntries[index] = nil
		end
	end
end

-- Shows a popup if the pool has room for its priority (PopupPool.Priority). Returns false when refused.
function VfxBudget.popup(position: Vector3, text: string, color: Color3, big: boolean, priority: number?): boolean
	local life = Config.Ui.PopupLife
	local index, token = PopupPool.acquire(popupLedger, os.clock(), priority or PopupPool.Priority.Other, life)
	if index == nil or token == nil then
		return false
	end
	local style = PopupPool.style(Quality.tier(), VfxBudget.reducedMotion())
	local entry = popupInstance(index)
	stopTweens(entry)
	local offset = Vector3.new(if style.jitter > 0 then (math.random() * 2 - 1) * style.jitter else 0, 2, 0)
	entry.anchor.WorldPosition = position
	-- codex/ui-overhaul-r2 (battlegrounds style): bigger numbers, a thick dark outline, a slam-in and a small tilt.
	entry.gui.Size = UDim2.fromOffset(if big then 190 else 124, if big then 76 else 50)
	entry.gui.StudsOffset = offset
	entry.label.Text = text
	entry.label.FontFace = Font.fromEnum(if style.plain then Enum.Font.GothamBlack else Enum.Font.LuckiestGuy)
	entry.label.TextColor3 = color
	entry.label.TextTransparency = 0
	entry.stroke.Thickness = style.stroke
	entry.stroke.Transparency = 0
	entry.label.Rotation = if style.tilt > 0 then (math.random() * 2 - 1) * style.tilt else 0
	entry.scale.Scale = style.startScale
	entry.gui.Enabled = true
	entry.bounce = if style.bounce
		then play(
			entry,
			entry.scale,
			TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Scale = 1 }
		)
		else nil
	entry.rise = if style.rise > 0
		then play(entry, entry.gui, TweenInfo.new(0.8), { StudsOffset = offset + Vector3.new(0, style.rise, 0) })
		else nil
	local fade = TweenInfo.new(0.35, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0.45)
	play(entry, entry.label, fade, { TextTransparency = 1 })
	play(entry, entry.stroke, fade, { Transparency = 1 })
	task.delay(life, function()
		if PopupPool.release(popupLedger, index, token) then
			local current = popupEntries[index]
			if current then
				current.gui.Enabled = false
			end
		end
	end)
	return true
end

-- Live popups and built popup instances (inspection / phone check).
function VfxBudget.popupCounts(): (number, number)
	local built = 0
	for _ in popupEntries do
		built += 1
	end
	return PopupPool.live(popupLedger, os.clock()), built
end

-- ───────── lifecycle ─────────

function VfxBudget.setReducedEffects(on: boolean)
	if reduced == on then
		return
	end
	reduced = on
	reconcileFlight() -- flight extras go (or come back within the caps) now, before the generic detach below
	if on then
		for item in pool.out do
			detach(item :: any) -- active Beams / Trails go dark now; their timers still return them to the pool
		end
	end
	rebalance()
	for _, fn in listeners do
		task.spawn(fn, on)
	end
	motionChanged()
end

function VfxBudget.start()
	if started then
		return
	end
	started = true
	Quality.onChanged(rebalance)
	Quality.onChanged(reconcileFlight)
	Quality.onChanged(resizePopups)
	Quality.onChanged(motionChanged)
	Players.LocalPlayer:GetAttributeChangedSignal(Config.Ui.CameraMotionAttribute):Connect(motionChanged)
	pcall(function()
		GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(motionChanged)
	end)
	Players.LocalPlayer:GetAttributeChangedSignal(FLASHING_LIGHTS):Connect(reconcileFlight)
	Players.PlayerRemoving:Connect(function(leaving)
		local character = leaving.Character
		if character then
			VfxBudget.unhighlight(character)
		end
	end)
	local elapsed = 0
	local flightElapsed = 0
	RunService.Heartbeat:Connect(function(dt) -- the one shared heartbeat (never one per projectile)
		elapsed += dt
		if elapsed >= REBALANCE_EVERY then
			elapsed = 0
			rebalance()
		end
		flightElapsed += dt
		if flightDirty or (flightElapsed >= config.FlightRebalanceSeconds and next(flightEntries) ~= nil) then
			flightElapsed = 0
			reconcileFlight()
		end
	end)
end

return VfxBudget
