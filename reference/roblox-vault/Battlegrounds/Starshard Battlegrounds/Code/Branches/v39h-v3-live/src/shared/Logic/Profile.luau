--!strict
-- Saved player data: the template, and `sanitize`, which repairs anything malformed or out of range after a
-- load (old versions, manual edits, bugs) before the game trusts it.
local Config = require("../Config")
local HeroRegistry = require("../Data/HeroRegistry")
local Monetization = require("../Data/Monetization")
local Shop = require("./Shop")

export type Stats = {
	Kos: number,
	Bonked: number,
	DamageDealt: number,
	SurgesUsed: number,
}

export type Data = {
	Version: number,
	Shards: number,
	Owned: { [string]: boolean },
	Equipped: string,
	Stats: Stats,
	-- Shop (R047): skins bought with developer products, processed receipts (PurchaseId -> time, so a
	-- repeated receipt never grants twice), and the chosen cosmetics (passes are checked live, not saved).
	Skins: { [string]: boolean },
	Receipts: { [string]: number },
	Cosmetics: { Aura: string, KoEffect: string },
}

local Profile = {}

local MAX_SHARDS = 10_000_000

function Profile.template(): Data
	local owned = {}
	for _, id in HeroRegistry.starterIds do
		owned[id] = true
	end
	return {
		Version = Config.Data.Version,
		Shards = 0,
		Owned = owned,
		Equipped = HeroRegistry.defaultId,
		Stats = { Kos = 0, Bonked = 0, DamageDealt = 0, SurgesUsed = 0 },
		Skins = {},
		Receipts = {},
		Cosmetics = { Aura = Monetization.Choices.Aura[1], KoEffect = Monetization.Choices.KoEffect[1] },
	}
end

local function count(value: any): number
	if type(value) ~= "number" or value ~= value or value < 0 then
		return 0
	end
	return math.min(math.floor(value), MAX_SHARDS * 100)
end

function Profile.sanitize(data: Data): Data
	local raw = data :: any
	raw.Version = Config.Data.Version
	raw.Shards = math.min(count(raw.Shards), MAX_SHARDS)
	if type(raw.Owned) ~= "table" then
		raw.Owned = {}
	end
	for id, value in raw.Owned do
		if type(id) ~= "string" or value ~= true or HeroRegistry.byId[id] == nil then
			raw.Owned[id] = nil
		end
	end
	for _, id in HeroRegistry.starterIds do
		raw.Owned[id] = true
	end
	if type(raw.Equipped) ~= "string" or raw.Owned[raw.Equipped] ~= true then
		raw.Equipped = HeroRegistry.defaultId
	end
	if type(raw.Stats) ~= "table" then
		raw.Stats = {}
	end
	for _, key in { "Kos", "Bonked", "DamageDealt", "SurgesUsed" } do
		raw.Stats[key] = count(raw.Stats[key])
	end
	if type(raw.Skins) ~= "table" then
		raw.Skins = {}
	end
	for id, value in raw.Skins do
		if type(id) ~= "string" or value ~= true then
			raw.Skins[id] = nil
		end
	end
	if type(raw.Receipts) ~= "table" then
		raw.Receipts = {}
	end
	for id, at in raw.Receipts do
		if type(id) ~= "string" or type(at) ~= "number" or at ~= at then
			raw.Receipts[id] = nil
		end
	end
	Shop.trimReceipts(raw.Receipts) -- R125: older saves may hold up to 100; keep the newest 50
	if type(raw.Cosmetics) ~= "table" then
		raw.Cosmetics = {}
	end
	for _, slot in { "Aura", "KoEffect" } do
		local choices = (Monetization.Choices :: any)[slot] :: { string }
		if type(raw.Cosmetics[slot]) ~= "string" or not table.find(choices, raw.Cosmetics[slot]) then
			raw.Cosmetics[slot] = choices[1]
		end
	end
	return data
end

return table.freeze(Profile)
