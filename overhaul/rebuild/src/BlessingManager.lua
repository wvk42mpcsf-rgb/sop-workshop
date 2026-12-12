--!strict
-- BlessingManager (ModuleScript, ServerScriptService/SOPCore/BlessingManager)
-- Orchestrates the Blessing lifecycle, consolidating the wiring that used to live
-- across KitHandler.server / KitManager / KitMorph / PassiveKits / KitAbilityHandler.
--
-- Terminology: this system is "Blessings" everywhere (standing rule). Remote and
-- attribute names keep their legacy "Kit" spellings so the existing clients keep
-- working unchanged: SelectKit, PerformRoll, SOPKit attribute, SOPAug augment ids.
--
-- What stays where (kept, not rewritten):
--   KitManager.lua        - core module: setKit/getKitName/getKit/effAbilityCooldown/
--                           applyKit/resetStats (port as SOPCore child, API unchanged)
--   KitAbilityHandler     - per-Blessing Q abilities, 42.8KB: keep as its own module,
--                           reachable through BlessingManager.routeAbility
--   KitMorph + rigs       - ServerStorage/KitRigs/<Blessing>/Animate.client.lua per-Blessing rigs
--   PassiveKits           - passives for Blessings with no Q ability (Phoenix fall-save, ...)
--   KitHandler roll flow  - rolls, pity (Legendary 100 exact, Mythic 250 exact, no Epic/Celestial pity)
--
-- What this module owns:
--   - one entry point for round start (equip + water-survival meter reset), used by RoundDirector
--   - the blessing rarity table as data, read from one place
--   - passive tick wiring and per-round passive resets
--   - the cutscene-gate contract read (SOPCutsceneUntil attribute) that RoundDirector waits on

local Players = game:GetService("Players")

local BlessingManager = {}

-- Rarity table read from KitHandler.server.lua (17 Blessings, Tier order Common -> Celestial).
BlessingManager.Rarities = {
	Common = { "Kangaroo", "Flash", "Tank" },
	Rare = { "Swimmer", "Hot Potato", "Sloth" },
	Epic = { "Phantom", "Web Shooter", "Builderman" },
	Legendary = { "Keyboard Warrior", "Phoenix", "Judas" },
	Mythical = { "Berserker", "Infinity", "Necromancer" },
	Celestial = { "Seraph", "Chronos" },
}
BlessingManager.RarityOrder = { "Common", "Rare", "Epic", "Legendary", "Mythical", "Celestial" }
-- Pity rules (the owner's calls, v39/v255): Legendary at 100 = exactly a Legendary,
-- Mythic at 250 = exactly a Mythical, no Epic pity (removed), Celestial has none.
BlessingManager.Pity = { Legendary = 100, Mythical = 250 }

local passives = nil -- PassiveKits module, resolved lazily
local waterMeter = nil -- WaterImmune module, resolved lazily

local function resolve(name, parent)
	local ok, mod = pcall(require, (parent or script.Parent):WaitForChild(name, 10))
	if ok then return mod end
	warn("[BlessingManager] missing module " .. name .. ": " .. tostring(mod))
	return nil
end

-- ---------- round start ----------

-- Called by RoundDirector once per participant placed on a pillar.
function BlessingManager.equipForRound(player, opts)
	opts = opts or {}
	local KitManager = resolve("KitManager", script.Parent)
	if not KitManager then return false end
	local ok = pcall(function() KitManager:applyKit(player) end)
	if not ok then warn("[BlessingManager] applyKit failed for " .. player.Name) end
	-- reset this round's water-survival meter from the Blessing (WaterImmune:resetForRound)
	waterMeter = waterMeter or resolve("WaterImmune", script.Parent)
	if waterMeter then
		pcall(function() waterMeter:resetForRound(player, KitManager:getKitName(player)) end)
	end
	if opts.resetPassives ~= false then BlessingManager.resetPassives(player) end
	return ok
end

-- The cutscene gate: RoundDirector holds the start while any participant is mid-cutscene.
-- Contract: SOPBlessingCutsceneServer sets SOPCutsceneUntil (server time) on the player.
function BlessingManager.cutsceneUntil(player)
	return tonumber(player:GetAttribute("SOPCutsceneUntil")) or 0
end

function BlessingManager.inCutscene(player)
	return BlessingManager.cutsceneUntil(player) > workspace:GetServerTimeNow()
end

-- ---------- passives ----------

function BlessingManager.startPassives()
	passives = passives or resolve("PassiveKits", script.Parent)
	return passives ~= nil
end

function BlessingManager.resetPassives(player)
	if passives and passives.resetForRound then
		pcall(function() passives.resetForRound(player) end)
	end
end

-- ---------- ability routing ----------

-- RoundDirector/UIManager call this with the Q press from a participant.
-- Delegates to the existing KitAbilityHandler contract; nothing is re-implemented here.
function BlessingManager.routeAbility(player)
	local handler = resolve("KitAbilityHandler", script.Parent)
	if handler and handler.handleAbility then
		return handler:handleAbility(player)
	end
	return false
end

-- ---------- roll helpers (read-only views for UI) ----------

function BlessingManager.blessingsAt(rarity)
	return BlessingManager.Rarities[rarity] or {}
end

function BlessingManager.rarityOf(blessingName)
	for _, rarity in ipairs(BlessingManager.RarityOrder) do
		if table.find(BlessingManager.Rarities[rarity], blessingName) then return rarity end
	end
	return nil
end

return BlessingManager
