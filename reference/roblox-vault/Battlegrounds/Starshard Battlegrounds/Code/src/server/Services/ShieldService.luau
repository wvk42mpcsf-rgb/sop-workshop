--!strict
-- Server-owned temporary shield pools. Values come only from registered move data.
local Workspace = game:GetService("Workspace")

local ShieldService = {}
local shields: { [Model]: { amount: number, expiresAt: number } } = {}

function ShieldService.Grant(character: Model, amount: number, duration: number): boolean
	if not character.Parent or amount <= 0 or amount > 100 or duration <= 0 or duration > 10 then
		return false
	end
	local now = Workspace:GetServerTimeNow()
	local current = shields[character]
	if not current or current.expiresAt <= now then
		current = { amount = 0, expiresAt = now + duration }
		shields[character] = current
	end
	current.amount = math.min(100, current.amount + amount)
	current.expiresAt = math.max(current.expiresAt, now + duration)
	character:SetAttribute("CombatShield", current.amount)
	return true
end

function ShieldService.Absorb(character: Model, damage: number): (number, number)
	local shield = shields[character]
	local now = Workspace:GetServerTimeNow()
	if not shield then
		return damage, 0
	end
	if shield.expiresAt <= now or shield.amount <= 0 then
		shields[character] = nil
		character:SetAttribute("CombatShield", 0)
		return damage, 0
	end
	local absorbed = math.min(shield.amount, damage)
	shield.amount -= absorbed
	character:SetAttribute("CombatShield", shield.amount)
	if shield.amount <= 0 then
		shields[character] = nil
	end
	return damage - absorbed, absorbed
end

function ShieldService.Clear(character: Model)
	shields[character] = nil
	if character.Parent then
		character:SetAttribute("CombatShield", 0)
	end
end

return ShieldService
