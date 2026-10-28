--!strict
-- codex/fx-cull (R355 Performance Hotspot Read #2, obsidian pro 2026-10-23): relevance culling for per-hit / per-move
-- effects. Before this every HitFx / MoveFx / WallPin went to every player (FireAll) and every client built the
-- flash, rings, arcs and debris for every fight on the map. Pure rules only (no Instances, no services):
--   * server: recipients(...) picks who gets a packet (distance to each player's fighter root, involved always in);
--   * client: decide(...) is the backstop VfxBudget applies when a packet arrives ("full" / "audio" / "skip").
-- Cosmetic only: nothing here touches hit resolution, hitboxes, damage, timings or what the server decides.
local VfxBudgetLogic = require("./VfxBudgetLogic")

local FxRelevance = {}

export type Decision = "full" | "audio" | "skip"

-- One potential receiver: `position` is its fighter root (nil = no live fighter, e.g. in the picker or respawning).
export type Listener = { player: any, position: Vector3? }

-- Server side. Everyone within `radius` studs of `origin`, every `involved` player (attacker / victim owners, the
-- mover) and every listener with no known position (conservative: never cull someone we cannot place).
function FxRelevance.recipients(
	origin: Vector3,
	listeners: { Listener },
	radius: number,
	involved: { [any]: boolean }
): { any }
	local out = {}
	local r2 = radius * radius
	for _, listener in listeners do
		local position = listener.position
		local keep = involved[listener.player] == true or position == nil
		if not keep and position then
			local d = position - origin
			keep = d.X * d.X + d.Y * d.Y + d.Z * d.Z <= r2
		end
		if keep then
			table.insert(out, listener.player)
		end
	end
	return out
end

-- Client radius: phone (touch) or Low tier use the smaller one.
function FxRelevance.clientRadius(
	isPhone: boolean,
	tier: VfxBudgetLogic.Tier,
	config: VfxBudgetLogic.RelevanceConfig
): number
	return if isPhone or tier == "Low" then config.Phone else config.Desktop
end

-- Client side, per packet. involved (my fighter is the attacker / victim / mover) = always "full" (own combo count,
-- confirm beat, camera punch). Beyond the client radius = "skip". Off-screen beyond OffscreenNear = "audio" (sounds
-- and gameplay-relevant state only, no parts). Otherwise "full"; VfxBudget's claim / Reduced Effects rules still apply.
function FxRelevance.decide(
	involved: boolean,
	onScreen: boolean,
	distance: number,
	radius: number,
	config: VfxBudgetLogic.RelevanceConfig
): Decision
	if involved then
		return "full"
	end
	if distance > radius then
		return "skip"
	end
	if not onScreen and distance > config.OffscreenNear then
		return "audio"
	end
	return "full"
end

return FxRelevance
