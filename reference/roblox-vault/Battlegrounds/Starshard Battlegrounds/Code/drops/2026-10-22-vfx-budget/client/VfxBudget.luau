--!strict
-- Client-only visual budget and reusable Beam/Trail instance pool.
local Logic = require(script.Parent.Parent.shared.VfxBudgetLogic)

local VfxBudget = {}
VfxBudget.__index = VfxBudget

export type Budget = typeof(setmetatable(
	{} :: {
		quality: number,
		reducedEffects: boolean,
		pools: { [string]: { Instance } },
		active: { [Instance]: boolean },
	},
	VfxBudget
))

function VfxBudget.new(quality: number, reducedEffects: boolean?): Budget
	return setmetatable({
		quality = math.clamp(math.floor(quality), 1, 10),
		reducedEffects = reducedEffects == true,
		pools = { Beam = {}, Trail = {} },
		active = {},
	}, VfxBudget) :: any
end

function VfxBudget:setQuality(quality: number)
	self.quality = math.clamp(math.floor(quality), 1, 10)
end

function VfxBudget:setReducedEffects(enabled: boolean)
	self.reducedEffects = enabled
	if enabled then
		for instance in self.active do
			if instance:IsA("Beam") or instance:IsA("Trail") then
				(instance :: any).Enabled = false
			end
		end
	end
end

function VfxBudget:highlightTargets(highlights: { Highlight }, requests: { any }): { any }
	local selected = Logic.selectHighlights(requests, self.quality, self.reducedEffects)
	local selectedSet = {}
	for _, request in selected do
		selectedSet[request.target] = true
	end
	for _, highlight in highlights do
		highlight.Enabled = not self.reducedEffects and selectedSet[highlight.Adornee] == true
	end
	return selected
end

function VfxBudget:configureEmitter(emitter: ParticleEmitter, authoredRate: number): number
	local rate = Logic.emitterRate(authoredRate, self.quality, self.reducedEffects)
	emitter.Rate = rate
	return rate
end

function VfxBudget:shadowsEnabled(): boolean
	return Logic.shadowsEnabled(self.quality, self.reducedEffects)
end

function VfxBudget:acquire(template: Beam | Trail, parent: Instance, lifetime: number): Beam | Trail?
	if self.reducedEffects or (not template:IsA("Beam") and not template:IsA("Trail")) then
		return nil
	end
	local kind = template.ClassName
	local pool = self.pools[kind]
	if not pool then
		return nil
	end
	local effect = table.remove(pool) or template:Clone()
	effect.Parent = parent
	effect.Enabled = true
	self.active[effect] = true
	task.delay(math.max(0, lifetime), function()
		if effect.Parent and self.active[effect] then
			self:release(effect)
		end
	end)
	return effect :: any
end

function VfxBudget:release(effect: Beam | Trail)
	if not self.active[effect] then
		return
	end
	self.active[effect] = nil
	effect.Enabled = false
	effect.Parent = nil
	local pool = self.pools[effect.ClassName]
	if pool and #pool < 16 then
		table.insert(pool, effect)
	else
		effect:Destroy()
	end
end

function VfxBudget:destroy()
	for instance in self.active do
		self.active[instance] = nil
		instance:Destroy()
	end
	for _, pool in self.pools do
		for _, instance in pool do
			instance:Destroy()
		end
		table.clear(pool)
	end
end

return VfxBudget
