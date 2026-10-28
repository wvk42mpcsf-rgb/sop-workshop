--!strict
-- A counter is an attacker-independent window on the defender; hit application
-- consumes it once and reports the attacker to the combat service for punishment.
local Workspace = game:GetService("Workspace")

local CounterService = {}
local armedUntil: { [Model]: number } = {}

function CounterService.Arm(character: Model, duration: number): boolean
	if not character.Parent or duration <= 0 or duration > 3 then
		return false
	end
	armedUntil[character] = Workspace:GetServerTimeNow() + duration
	character:SetAttribute("CounterReady", true)
	return true
end

function CounterService.Consume(defender: Model): boolean
	local untilTime = armedUntil[defender]
	if not untilTime then
		return false
	end
	armedUntil[defender] = nil
	if defender.Parent then
		defender:SetAttribute("CounterReady", false)
	end
	return untilTime >= Workspace:GetServerTimeNow()
end

function CounterService.Clear(character: Model)
	armedUntil[character] = nil
	if character.Parent then
		character:SetAttribute("CounterReady", false)
	end
end

return CounterService
