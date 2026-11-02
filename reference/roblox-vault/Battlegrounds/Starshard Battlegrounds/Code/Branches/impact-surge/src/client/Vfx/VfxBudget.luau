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
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local GraphicsTier = require(ReplicatedStorage.Shared.Logic.GraphicsTier)
local Logic = require(ReplicatedStorage.Shared.Logic.VfxBudgetLogic)
local Quality = require(script.Parent.Parent.Controllers.Quality)

local VfxBudget = {}

local config = Config.Vfx :: Logic.VfxConfig
local REBALANCE_EVERY = 0.5 -- s between distance re-sorts while any highlight is requested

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
	highlight: Highlight,
	isLocalTarget: boolean,
	priority: number,
	requestedAt: number,
	connections: { RBXScriptConnection },
}
local highlights: { [Model]: HighlightEntry } = {}
local highlightCount = 0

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

local function rebalance()
	if highlightCount == 0 then
		return
	end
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
	for _, request in Logic.selectHighlights(requests, Logic.highlightCap(Quality.tier(), reduced, config)) do
		chosen[request.target] = true
	end
	for model, entry in highlights do
		entry.highlight.Enabled = chosen[model] == true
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
	entry.highlight:Destroy()
	rebalance()
end

-- Requests (or updates) a Highlight on `model`. The budget owns the instance and frees it on KO, on the model
-- leaving the DataModel, on its player leaving, or on unhighlight; only the best `cap` requests are enabled.
function VfxBudget.highlight(model: Model, options: HighlightOptions?)
	local opts: HighlightOptions = options or {}
	local entry = highlights[model]
	if not entry then
		if not model:IsDescendantOf(game) then
			return
		end
		local highlight = Instance.new("Highlight")
		highlight.Name = "LocalVfxHighlight"
		highlight.Adornee = model
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		highlight.Enabled = false
		highlight.Parent = model
		local made: HighlightEntry = {
			highlight = highlight,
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
		table.insert(made.connections, highlight.Destroying:Connect(drop))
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
	entry.highlight.OutlineColor = opts.outline or Color3.new(1, 1, 1)
	entry.highlight.FillColor = opts.fill or Color3.new(1, 1, 1)
	entry.highlight.FillTransparency = if opts.fill then 0.75 else 1
	rebalance()
end

function VfxBudget.highlightCount(): number
	return highlightCount
end

-- ───────── lifecycle ─────────

function VfxBudget.setReducedEffects(on: boolean)
	if reduced == on then
		return
	end
	reduced = on
	if on then
		for item in pool.out do
			detach(item :: any) -- active Beams / Trails go dark now; their timers still return them to the pool
		end
	end
	rebalance()
	for _, fn in listeners do
		task.spawn(fn, on)
	end
end

function VfxBudget.start()
	if started then
		return
	end
	started = true
	Quality.onChanged(rebalance)
	Players.PlayerRemoving:Connect(function(leaving)
		local character = leaving.Character
		if character then
			VfxBudget.unhighlight(character)
		end
	end)
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed >= REBALANCE_EVERY then
			elapsed = 0
			rebalance()
		end
	end)
end

return VfxBudget
