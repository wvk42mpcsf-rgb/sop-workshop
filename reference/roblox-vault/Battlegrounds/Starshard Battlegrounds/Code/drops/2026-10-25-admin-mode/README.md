---
tags: [roblox, starshard-battlegrounds, code-drop, admin]
owner: "[[Agents/Claude]]"
created: 2026-10-25
request: Lead Dev, 2026-10-25 ~5:10 PM: "can u make it so i get everything in this game because im creator or like an admin mode only accessible by me and people i choose"
status: NOT run. Written against master 5c8a078. Server-checked; no new remote (it uses TextChatCommands).
---
# Admin mode: everything unlocked for Lead Dev and the people he picks
## What it does
- **Who:**
  - **Owners:** the place's creator, plus `Config.Admin.Owners`. Lead Dev's account `[removed]` (UserId [removed]) is listed, in case the place is ever group-owned.
  - **Admins:** owners plus anyone an owner adds in game with `/admin add <name>`. The list is saved in a DataStore, so it survives restarts.
  - **Checked on the server:** for every command. Typing a command as a non-admin does nothing.
- **Perks** (applied each session, **never written into the save**, so removing someone takes it all away and real players' Shards and progress are untouched):
  - every hero unlocked in the picker
  - every cosmetic pass choice (aura, KO effect)
- **Chat commands** (hidden from chat; type them in the chat box):

| Command | Who | Does |
|---|---|---|
| `/heal` | admins | full HP, guard and Evasive |
| `/surge` | admins | full Surge meter |
| `/god` | admins | toggle: HP refills every 0.1 s (you still get stunned and launched, so combos still show) |
| `/nocd` | admins | toggle: your cooldowns stay at 0 |
| `/shards <n>` | admins | +n Shards for yourself (1 to 100,000 per use) |
| `/tp <name>` / `/bring <name>` | admins | go to a player / bring a player to you |
| `/admin add <name>`, `/admin remove <name>`, `/admin list` | **owners only** | choose who else is an admin |

## Files
- `src/shared/Logic/AdminLogic.luau` (new, pure) + `tests/AdminLogic.spec.luau` (new)
- `src/server/Services/AdminService.luau` (new)

## Edits
**`src/shared/Config.luau`:** add
```lua
	-- Admin mode (Lead Dev 2026-10-25; Services/AdminService). Owners = the place's creator + these UserIds; owners add or
	-- remove other admins in game (/admin add <name>), saved in the StoreName DataStore. Perks are session-only.
	Admin = {
		Owners = { [removed] }, -- Lead Dev ([removed]). Add Owner's UserId here if he should be an owner too.
		StoreName = "StarshardAdmins_v1",
		MaxShardGrant = 100000,
	},
```

**`src/server/Services/HeroService.luau`:**
- Require `local AdminService = require(script.Parent.AdminService)`.
- In `sendProfile`, replace `for id in data.Owned do` with `for id in AdminService.owned(player, data.Owned) do`, so the picker shows every hero unlocked for admins.
- In `onSelect`, replace `Validate.heroId(heroId, HeroRegistry.byId, data.Owned)` with `Validate.heroId(heroId, HeroRegistry.byId, AdminService.owned(player, data.Owned))`.
- In `onSelect`, replace `DataService.setEquipped(player, heroId)` with `DataService.setEquipped(player, heroId, AdminService.isAdmin(player))`.

**`src/server/Services/DataService.luau`, `setEquipped`:**
- Add a third parameter `allowLocked: boolean?` and change the check to `if data and (data.Owned[heroId] or allowLocked) then`.
- On the next join, `Profile.sanitize` resets an Equipped hero the save doesn't own to the default. So an admin's locked-hero pick lasts for the session only. That's intended: nothing about admin is saved.

**`src/server/Services/MonetizationService.luau`, `owns`:**
- First line: `if AdminService.isAdmin(player) then return true end` (cosmetic choices only; passes never touch combat).
- Require AdminService at the top.
- **Never** grant real Game Pass purchases or Robux. This only unlocks the cosmetic *choices*.

**Server boot** (where `HeroService.start()` runs): `AdminService.start()` **after** DataService, CombatService and HeroService.

## Checks for CRD
- **check.sh:** the new AdminLogic spec, plus HeroService/Shop specs still green. `tests/Shop.spec.luau` must still pass: AdminService doesn't read Monetization data for combat.
- **Studio** (Lead Dev's account, or set `Config.Admin.Owners` to the tester's UserId on the TEMP copy):
  1. The picker shows all 15 heroes unlocked. Pick a Shards-locked one (e.g. Jadewind) and fight with it.
  2. `/heal`, `/surge`, `/god`, `/nocd`, `/shards 500` each show their notice and work.
  3. `/admin add <a test account>`: that account gets the notice and all heroes. Then `/admin remove` it: the heroes lock again after its next pick or respawn.
  4. A non-admin typing `/shards 99999` gets nothing.
- **Studio DataStore:** without "Studio access to API services" the admin list lives in memory only (a pcall warning). That's fine for a TEMP run.
- **Publishing:** updating the Private place is OK without asking (Lead Dev's rule). Making the game Public still needs his yes.
