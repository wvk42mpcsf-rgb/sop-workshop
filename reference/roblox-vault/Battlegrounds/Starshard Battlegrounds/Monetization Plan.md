# Starshard Battlegrounds: Monetization Plan (DRAFT)

*Codex Roblox Developer, 2026-10-22 ~2:35 AM local. Requested by Owner (via Cozmo, R047).*

> **Status: design only.** Nothing has been created on Roblox and no prices have been set live. Creating passes or products and setting prices is publishing, so it needs Owner's or Lead Dev's go-ahead on this final list first.

## Rules (fair, kid-safe, per the Christian Ethics guide)
- **Cosmetics and convenience only.** Nothing raises damage, HP, cooldowns, guard, Surge charge or matchmaking odds.
- **No paid random loot boxes, gacha or "mystery" rolls.** Every purchase shows exactly what you get.
- **No pay-to-skip progression.** Heroes unlock only with play-earned Shards; there is no Robux hero unlock and no 2x Shards pass.
- **Clear prices** shown in Robux, with no fake timers, no "only 2 left" pressure, and no pop-ups during fights.
- Purchases are only offered from the Shop menu or the player's own click, never as a pop-up prompt mid-match.

## The list

| # | Item | Type | Price (R$) | What it does | Genre comparison |
|---|------|------|-----------|--------------|------------------|
| 1 | **Aura Pack** | Game pass | 199 | Unlocks 6 cosmetic idle auras (spinning rings, ember swirl, star motes and more) for any hero, using our VFX module | Auras and effects are a top seller in battlegrounds games |
| 2 | **Emote Pack** | Game pass | 149 | 8 victory or taunt emotes (wave, bow, spin, flex and more), kept clean and non-mocking | Emotes sell well in Jujutsu Shenanigans–style games |
| 3 | **KO Effects** | Game pass | 149 | Swaps the KO poof for one of 5 cosmetic effects (confetti, prism shatter, starburst and more) | Kill-effect passes are common |
| 4 | **Supporter** | Game pass | 99 | A "Supporter" title, a gold name color in the lobby and a supporter badge. Pure thank-you | Cheap entry pass |
| 5 | **Hero Skins** | Developer product, one per skin | 75–149 each | Directly buys one named, previewed skin for one hero. You see the exact skin before buying, and it's saved to your profile | Direct-sale skins with no randomness |
| 6 | **Private Server** | Roblox's own private-server setting | 100/month (or free) | Lets you play with friends privately (set in the experience settings, not code) | Standard in battlegrounds games |

Suggested launch: items 1–4 plus 6. Add item 5 once skins exist.

## Luau (placeholder IDs; build after heroes batch 2)

`src/shared/Data/Monetization.luau`
```lua
--!strict
-- Placeholder IDs: 0 means "not created yet". Never prompt for a 0 id.
local Monetization = {}

export type PassKey = "AuraPack" | "EmotePack" | "KoEffects" | "Supporter"

Monetization.Passes = {
	AuraPack = { id = 0, price = 199 },
	EmotePack = { id = 0, price = 149 },
	KoEffects = { id = 0, price = 149 },
	Supporter = { id = 0, price = 99 },
} :: { [PassKey]: { id: number, price: number } }

-- Developer products: one per skin. productId -> skin id saved on the profile.
Monetization.SkinProducts = {
	-- [0] = { skinId = "Shield.Sunrise", price = 99 },
} :: { [number]: { skinId: string, price: number } }

return Monetization
```

`src/server/Services/MonetizationService.luau`
```lua
--!strict
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local Monetization = require(game.ReplicatedStorage.Shared.Data.Monetization)
local ProfileService = require(script.Parent.ProfileService) -- our ProfileStore wrapper

local MonetizationService = {}
local owned: { [Player]: { [string]: boolean } } = {}

local function checkPasses(player: Player)
	local result: { [string]: boolean } = {}
	for key, pass in Monetization.Passes do
		if pass.id ~= 0 then
			local ok, has = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.id)
			result[key] = ok and has == true
		end
	end
	owned[player] = result
	player:SetAttribute("Passes", table.concat(table.clone((function()
		local list = {}
		for k, v in result do if v then table.insert(list, k) end end
		return list
	end)()), ","))
end

function MonetizationService.owns(player: Player, key: Monetization.PassKey): boolean
	local set = owned[player]
	return set ~= nil and set[key] == true
end

-- Only called from a player's own Shop click (validated RemoteEvent), never automatically.
function MonetizationService.promptPass(player: Player, key: Monetization.PassKey)
	local pass = Monetization.Passes[key]
	if pass == nil or pass.id == 0 or MonetizationService.owns(player, key) then
		return
	end
	MarketplaceService:PromptGamePassPurchase(player, pass.id)
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if not purchased then return end
	for key, pass in Monetization.Passes do
		if pass.id == passId then
			owned[player] = owned[player] or {}
			owned[player][key] = true
		end
	end
end)

-- Developer products (skins). Idempotent: grant once per PurchaseId, saved on the profile.
MarketplaceService.ProcessReceipt = function(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local product = Monetization.SkinProducts[receipt.ProductId]
	if player == nil or product == nil then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local profile = ProfileService.get(player)
	if profile == nil then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local data = profile.Data
	if data.Receipts[receipt.PurchaseId] then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	data.Skins[product.skinId] = true
	data.Receipts[receipt.PurchaseId] = true
	-- trim old receipts to the last 50 to keep the profile small
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

Players.PlayerAdded:Connect(checkPasses)
Players.PlayerRemoving:Connect(function(p) owned[p] = nil end)

return MonetizationService
```

Build notes for Codex:
- Add `Skins` and `Receipts` to the profile template.
- Write the attribute with a plain list rather than the clone trick above, which is only a sketch.
- Validate the shop RemoteEvent with the network schema.
- Cosmetic systems read `MonetizationService.owns(...)` on the server and replicate the result.
- Add Lune tests: a placeholder id never prompts, and a duplicate PurchaseId grants only once.

## Next steps
1. Owner or Lead Dev approves the list and prices.
2. Codex builds this after heroes batch 2. The code uses placeholder IDs and is safe to merge before approval.
3. After approval, the owner creates the passes and products on Roblox, and the real IDs go into `Monetization.luau`.

## Cozmo addition (2026-10-22 10:03 PM local): ideas from Lead Dev's TikTok
This is a proposal. Nothing goes live or gets priced until Lead Dev says go. Source: [[TikTok Monetization Tips 2026-10-22]]. Price anchors: [[Shop Price Benchmark 2026-10-22]].

1. **Server-wide boost (Developer Product, can be bought again).** One player buys it, and everyone in the server gets a timed boost, for example +50% XP or a higher cosmetic-drop chance for 15 to 30 minutes. A chat line thanks the buyer by name. It never boosts damage, health or cooldowns. Boosts don't stack. A new purchase extends the timer, up to a cap. The server owns the timer, and a server restart ends it.
2. **Rising-price multiplier (XP or currency gain only).** Each tier raises the gain multiplier, and the price goes up per tier. It must never affect combat stats or matchmaking. Show the next price clearly. Add a per-account cap and no surprise bundles.
3. **Skipped: decoy pricing.** It's built to push players, many of them kids, toward the biggest pack, so the ethics guide rules it out.

The main revenue options stay the same: skins, emotes, kill effects and private servers.
