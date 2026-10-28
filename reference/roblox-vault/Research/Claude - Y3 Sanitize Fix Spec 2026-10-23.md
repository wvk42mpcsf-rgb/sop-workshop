---
tags: [roblox, starshard-battlegrounds, saving, datastore, spec, research]
type: playbook
niche: roblox-dev
agents: ["[[Agents/Roblox Dev]]", "[[Agents/Codex Roblox Developer]]"]
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: for-Roblox-Dev
request: R386
confidence: high
confidence_reason: "Read from the vault Mirror at master 4a28c10 (MANIFEST line 1): Profile.luau, DataService.luau, HeroService.luau (sendProfile, load), MonetizationService.luau (effective, sendShop), Validate.heroId, HeroRegistry.luau, Config.Data, the Blink-generated client Net.luau (ReadEVENT_Profile / ReadEVENT_Shop limits), tests/Primitives.spec.luau and tests/Shop.spec.luau. Nothing was run. The rolling-update behaviour of Roblox servers (old servers keep running until they empty or are shut down) is general Roblox knowledge, not re-checked today."
review_by: 2027-01-23
sources:
  - "[[Roblox/Research/Claude - Save Path Code Audit 2026-10-23]]"
  - "[[Roblox/Research/Claude - Save Safety Plan 2026-10-23]]"
  - "[[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/save-shutdown-fix/BRANCH]]"
---
# Claude: Y3 `Profile.sanitize` fix spec (R386, 2026-10-23)
Written ~7:25 PM local by Lead Dev's Claude for Roblox Dev and CRD. **Spec only: no code was edited, merged or run.** It builds on the Y3 proposal in the save-shutdown-fix BRANCH.md (points 1–5) and CRD's caps, and doesn't repeat [[Roblox/Research/Claude - Save Path Code Audit 2026-10-23|the R383 audit]].

## Summary
- **The bug:** `Profile.luau` 64–68 deletes every `Owned` id that this server's `HeroRegistry` doesn't know, and ProfileStore saves the result. During a rolling update, a hero unlocked on a new server is **deleted for good** the moment the player joins an old server.
- **Fix: keep and ignore.** Keep unknown ids in the save, but never use them in game logic. Junk is still dropped, and caps keep it from growing.
- 🔴 **New finding: the fix needs a send filter, or it breaks hero select.** The client's Blink reader for `Profile` throws if `Owned` has **more than 32 entries** or any id or `Equipped` is **longer than 24 characters** (`client/Net.luau` 582, 586, 597). `HeroService.sendProfile` sends every `Owned` key and the raw `Equipped`. Once sanitize keeps unknown ids, those must be filtered out before sending. The spec adds a pure `Profile.clientView`.
- 🟡 **Two more lossy spots for mixed versions:** `Version` is overwritten downward (BRANCH.md point 3), and `MAX_SHARDS` / stat caps clamp values. If a newer build ever raises a cap, an old server would cut the value back. That one is a release rule, not code (§4).
- **Migration: none needed today.** Master has no path that grants a non-starter hero (only the test harness does), and the game isn't published, so no real record has lost a hero. A record that *had* been sanitized couldn't be repaired anyway: `Receipts` stores PurchaseId → time with no product id. **So Y3 has to land before the first unlock path, not after.**
- Tests **S20–S30** below: each fails before the fix and passes after, except where marked as a control.

## 1. What the code does today (4a28c10)
| Spot | Code | Effect in a mixed-version window |
|---|---|---|
| `Owned` | `Profile.sanitize` 64–68: `HeroRegistry.byId[id] == nil` → `raw.Owned[id] = nil` | 🔴 New hero deleted on an old server, then saved |
| `Equipped` | 72–74: reset if not owned | 🟡 Follows from the line above: equip resets to Shield |
| `Version` | 59: `raw.Version = Config.Data.Version` | 🟡 A newer record's version is lowered, so a later build can't tell it was ever newer |
| `Shards`, `Stats` | 60, 79: clamped to `MAX_SHARDS` / `MAX_SHARDS*100` | 🟢 Today. 🟡 If a newer build raises a cap (§4) |
| `Skins` | 84–88: keeps any string → `true` | 🟢 No loss; no count cap (send caps at 64 in random order, see S28) |
| `Cosmetics` | 101–106: an unknown choice is reset to the free default | 🟡 A choice added in a newer build resets on an old server (low stakes: passes are checked live) |
| Unknown top-level fields | not touched; ProfileStore saves the whole table | 🟢 Survive |
| Readers of `Owned` / `Equipped` | `Validate.heroId` (checks registry **and** owned), `HeroService.load` 72–73 (falls back to default), `CharacterSelect` 627 (`HeroRegistry.get`, nil-safe), `sendProfile` 39–47 (**no filter**) | `sendProfile` is the only reader that isn't safe with unknown ids |

## 2. Patch spec
### 2.1 `src/shared/Logic/Profile.luau`
Add the limits near `MAX_SHARDS`. They match limits that already exist elsewhere, so no new numbers are invented:
```luau
local MAX_OWNED = 64 -- CRD's cap (BRANCH.md point 1); the registry has 15
local MAX_ID_LEN = 24 -- = Validate.heroId and the Blink Profile limit; no real hero id can be longer
local MAX_SKINS = 64 -- = the Blink Shop list limit
local MAX_SKIN_LEN = 32 -- = the Blink Shop item limit
```
CRD suggested a ≤64-character key cap. **Use 24 for hero ids:** `Validate.heroId` already refuses anything longer, and so does the client reader, so a longer key can only be junk.

**A registry parameter, so tests can play "old server" and "new server":**
```luau
export type Known = { byId: { [string]: any }, starterIds: { string }, defaultId: string, aliases: { [string]: string }? }
function Profile.sanitize(data: Data, known: Known?): Data
	local reg = known or HeroRegistry
```
`DataService.luau` 144 doesn't change (it passes nothing).

**`Owned` (replaces lines 61–71):** keep every string key ≤24 characters whose value is `true`. Registry-known ids are kept first, then unknown ids **in sorted order** up to the cap, so two servers always agree on what is kept:
```luau
local function keepSet(set: any, maxLen: number, cap: number, knownIds: { [string]: any }?): { [string]: boolean }
	local out, unknown, n = {}, {}, 0
	if type(set) ~= "table" then
		return out
	end
	for id, value in set do
		if type(id) == "string" and #id > 0 and #id <= maxLen and value == true then
			if knownIds and knownIds[id] ~= nil then
				out[id] = true
				n += 1
			else
				table.insert(unknown, id)
			end
		end
	end
	table.sort(unknown)
	for _, id in unknown do
		if n >= cap then
			break
		end
		out[id] = true
		n += 1
	end
	return out
end

raw.Owned = keepSet(raw.Owned, MAX_ID_LEN, MAX_OWNED, reg.byId)
for old, new in reg.aliases or {} do -- renamed ids (empty today): grant the new id, keep the old one
	if raw.Owned[old] then
		raw.Owned[new] = true
	end
end
for _, id in reg.starterIds do
	raw.Owned[id] = true
end
```
- Replacing the table is safe: `sanitize` runs before `profiles[player]` is set (`DataService` 144–150), so nothing holds the old table.
- **Don't change lines 72–74.** With unknown ids now owned, `Equipped = "FutureHero"` stays in the save, which is what we want. It's resolved at the edges by the next function.
- **Rule for aliases:** a renamed id goes in `HeroRegistry.aliases = { OldId = "NewId" }` and stays there forever. A retired id is never reused for a different hero. Ownership of a retired hero is never deleted, because it's harmless, and deleting it would bring back this same bug.

**New: the only id game logic may use:**
```luau
function Profile.equippedId(data: Data, known: Known?): string
	local reg = known or HeroRegistry
	local id = data.Equipped
	local alias = reg.aliases and reg.aliases[id]
	if alias then
		id = alias
	end
	if type(id) == "string" and reg.byId[id] ~= nil and data.Owned[id] == true then
		return id
	end
	return reg.defaultId
end

-- What the client may see: known ids only (sorted), and a known Equipped. Blink limits: ≤32 ids, each ≤24.
function Profile.clientView(data: Data, known: Known?): (string, { string })
	local reg = known or HeroRegistry
	local owned = {}
	for id in data.Owned do
		if reg.byId[id] ~= nil then
			table.insert(owned, id)
		end
	end
	table.sort(owned)
	return Profile.equippedId(data, known), owned
end
```

**`Version` (line 59):**
```luau
local v = raw.Version
raw.Version = math.max(if type(v) == "number" and v == v and v < 1e6 then math.floor(v) else 0, Config.Data.Version)
```
Optional: when `raw.Version > Config.Data.Version`, the server is older than the record. Log one line (`"[Profile] newer record (v%d) on build v%d"`), so a rolling update shows up in the logs. Behaviour stays keep-and-ignore. **Don't make it read-only** the way `SaveSchema` does for settings. Hero data carries Shards and Receipts, and a read-only profile would stop a player earning or buying for that whole visit.

**`Skins` (lines 81–88):** `raw.Skins = keepSet(raw.Skins, MAX_SKIN_LEN, MAX_SKINS, nil)`. Skins have no registry, so all entries count as unknown and the kept set is the first 64 in sorted order.

**Y3b, optional (`Cosmetics`, lines 101–106):** keep any string of 1–16 characters (the Blink Aura/KoEffect limit) instead of resetting unknown choices. `MonetizationService.effective` already falls back to the free default when a choice is unknown or not allowed, so game logic doesn't change. This changes the Shop.spec assertion on line 193 (see S29). If CRD would rather keep the reset, skip it: the cost is a reset aura choice, never a purchase.

### 2.2 `src/server/Services/HeroService.luau`, `sendProfile` (34–51)
```luau
local equipped, owned = Profile.clientView(data)
Net.Profile.Fire(player, { Shards = data.Shards, Equipped = equipped, Owned = owned, Kos = data.Stats.Kos, Bonked = data.Stats.Bonked })
```
Add `local Profile = require(ReplicatedStorage.Shared.Logic.Profile)` if it isn't already required. `load` (72–73) can call `Profile.equippedId(data)` for clarity; its current fallback is already correct.

### 2.3 `src/server/Services/MonetizationService.luau`, `sendShop` (72–81)
A small fix in the same pass: sort **before** taking 64, so the list sent is stable when there are more skins than fit. Today it takes the first 64 in table order and then sorts them. After §2.1 caps `Skins` at 64 this can't trigger, but it costs nothing to fix.

### 2.4 No other files
`DataService.setEquipped` is only called after `Validate.heroId` (`HeroService` 190 → 209), which rejects unknown ids. `CharacterSelect` already resolves through `HeroRegistry.get`. No `Config.Data.Version` bump is needed for Y3.

## 3. Tests (S20+)
Unit tests go in `tests/Primitives.spec.luau` (or a new `tests/Profile.spec.luau`). They use the `known` parameter: `OLD` is a registry table without `Nova`, and `NEW` is the same table with `Nova` added.
| # | Test | Expected after the fix | Before |
|---|---|---|---|
| S20 | `Owned = { FutureHero = true }`, sanitize | `Owned.FutureHero == true`; starters present | ❌ `nil` |
| S21 | Also `Equipped = "FutureHero"` | `data.Equipped == "FutureHero"`; `Profile.equippedId(data) == defaultId` | ❌ Equipped reset; `equippedId` missing |
| S22 | **Mixed versions:** grant `Nova` and equip it, sanitize with `NEW`, then `OLD`, then `NEW` | Still owned and equipped after the round trip; `clientView` under `OLD` omits Nova and gives `defaultId` | ❌ Nova gone after the `OLD` pass |
| S23 | Junk: `[5] = true`, `Prism = "yes"`, `[""] = true`, a 25-character key, `Owned = "oops"` | All dropped; `Prism` back to `true` as a starter; `Owned` is a table | 🟢 control (passes today) |
| S24 | Cap: all 15 known plus 200 unknown 8-character ids, inserted in two different orders | Exactly 64 entries; all 15 known kept; the same 49 unknown ids (the first in sort order) both times | ❌ 15 entries |
| S25 | `Version = 3` → 3; `nil`, `"x"`, `0/0`, `-1` → `Config.Data.Version` | As stated | ❌ 3 becomes 1 |
| S26 | `clientView` with starters plus 40 unknown ids ≤24 characters and `Equipped = "Zzz"` (owned, unknown) | `#owned ≤ 32`, only registry ids, sorted, each ≤24; `equipped == defaultId` | ❌ no `clientView`; a raw send would have 44 entries and the Blink read would throw |
| S27 | Aliases: `known.aliases = { OldNova = "Nova" }`, `Owned = { OldNova = true }`, `Equipped = "OldNova"` | `Owned.Nova` and `Owned.OldNova` both true; `equippedId == "Nova"` | ❌ (no aliases) |
| S28 | `Skins` with 100 entries | 64 kept (first in sort order); `sendShop` sends the same 64 twice in a row | ❌ 100 kept |
| S29 | Y3b only: `Cosmetics.Aura = "Laser"` | Save keeps `"Laser"`; `effective` gives `"Hero"`. **Change Shop.spec 193** to check `effective`, not the saved field | ❌ reset to "Hero" |

**Existing assertions that change:** `Primitives.spec` "profile sanitize repairs bad data" (221–232):
- Line 227 becomes `expect.equal(bad.Owned.Fake, true)`, because `Fake` is a string set to `true`, which is now kept.
- Line 229 becomes `expect.equal(Profile.equippedId(bad), HeroRegistry.defaultId)`, and `bad.Equipped` stays `"Fake"`.
- Lines 226, 228, 230 and 231 don't change.

**Runtime scenario:**
- **S30 (`tests/runtime/`, mock store):** seed the mock record before boot with `Owned.FutureHero = true` and `Equipped = "FutureHero"` (before `Profile.sanitize` runs, not after the way `Boot.luau` 71 grants heroes). Boot, open hero select, spawn, pick Ember, then end the session.
  - Expect: hero select shows the 4 starters; the spawn is Shield; there's no client `Net` read error; the pick works; and the **stored** record after the session still has `Owned.FutureHero == true`.
  - **Before:** the stored record has lost `FutureHero`.

## 4. Mixed-version rules for releases (not code, add to the release notes)
These follow from the same bug class. Put them in the Launch Readiness Checklist or the Owner Desktop Steps:
1. **Saved shapes only grow.** `Owned` values stay `true` forever. A new kind of data goes in a new field, which older servers leave alone. Never change the type or meaning of an existing field in an update that uses "Migrate to latest update".
2. **Caps only go up in a full restart.** If a build raises `MAX_SHARDS`, a stat cap or the 64 caps above, old servers would clamp the value back down. Ship that build with **Shut Down All Servers**, not a migrate, so no old server is left running.
3. **Y3 lands before any update that can grant a hero** (Shards unlock or a Robux product). Gate it in the checklist: "S20–S22 and S30 green" is required for the first hero-unlock release.

## 5. Not covered here (already elsewhere)
N1–N4 and the B1 timing are in [[Roblox/Research/Claude - Save Path Code Audit 2026-10-23]]. Shutdown behaviour is in [[Roblox/Research/Claude - Save Shutdown Fix Review 2026-10-23]]. Private-place test S13 in [[Roblox/Research/Claude - Save Safety Plan 2026-10-23]] is the live version of S22 and turns green once this lands.
