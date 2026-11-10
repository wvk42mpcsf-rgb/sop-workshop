# SOP live system map - v1005 (FOR TAB)

Static trace of the LIVE (non-archived) code in the published v1005 place, pulled Nov 10 ~6:06 PM ET. Every claim below cites the file:line it was read from. Not Studio-tested. 1,030 archived scripts (`_Removed*` folders) are excluded - they still exist in the place but nothing live requires them.

Regenerate the source this was traced from with `tools_for_tab/sync/` (pull + extract). Treat this map as a v1005 snapshot: re-derive after big changes instead of hand-editing it.

## 1. Round lifecycle (ServerScriptService/RoundSystem.lua)

- `TEST_MODE = true` (:38) -> `MIN_PLAYERS = 1` (:41); production intent unconfirmed (pre-release item).
- The loop fires state changes through `RoundStateEvent`, a **BindableEvent** in ServerScriptService (:19-23, fired at :285 and elsewhere) - server-internal bus, not a Remote. Listeners include PillarItemsNov9Server (:981, clears leftover bridges/pads/forts on Intermission/RoundStart).
- Round start: players teleport to pillar platforms (:214), items begin flowing; water rises and `drownCheck` (:708) runs during AND after the rise (:706 comment); `KillPlane` is a position marker only (:586). Collapse + ClosingPillars funnel the endgame.
- Death: **drowning is the only way to die** (SOPDamagePercentServer header, :1-4). `WaterDeath.lua` + the drown check own it; `roundEvent:FireAllClients("WaterDeath", ...)` announces (:733).
- Damage is Smash-style %, not HP: `CombatUtil.dmgHit` raises attribute `SOPDamagePct` on the fighter model; SOPDamagePercentServer only RESETS it (spawn/death/round boundaries). Knockback scales off that %.
- Round end -> payouts in SOPEconomyNov10Server (v1005 change: `goneOut` takes `left`; a quitting player is counted out for place order but not paid 2nd/3rd/play cash).

## 2. Item path, end to end (the trace that matters)

1. **Pool:** `ServerStorage.Items` holds the 13 live Tools (12 Nov9 + Hover Board). `ShelvedItems_Nov9` (82 Tools) is read by NO giver.
2. **Giving:** `RoundSystem.giveRandomItem` (:108) picks uniformly from the pool, clones into the character and `EquipTool`s it (:85-106); bots get theirs in BotBackpack (:96-104). ItemPace5s + the RoundSystem 10 s grant run together for a ~5 s effective cadence. ItemsV2Server adds the cap/refill/receive-card layer on top (ItemCap.MAX = 6).
3. **Input:** client `ItemClient.lua` fires `ReplicatedStorage.ItemAction` with `{ phase = "fire" | "swing" | "use" | ... }` (e.g. :747, :779, :810). Aim previews/charge UI are client-side.
4. **Server gate:** `ItemHandler.lua:15917` `OnServerEvent` - AntiCheat sanity + rate limit (14/s), def must exist, `InRound` and not `RoundFrozen` (:15918-15924).
5. **Dispatch:** `perform` (:14921) runs the status-effect gates (honey/frozen/timestop/grabbed/silenced, jinx backfire, bucket wild aim, donut eats use, etc. :14931-14977), then resolves the def's handler. Lab-kind defs route by `def.lab.mech` through `LabItemsServer.lua:739` (`HANDLERS[mech]`).
6. **Nov9 handlers:** PillarItemsNov9Server registers all `n9_*` mechs into that same table (`Lab.HANDLERS[k] = ...` at :973). This is exactly the registration step Gull Call's `cgull` never got in LabItemsServer (:733-734) - one missing line, same pattern.
7. **Knocks:** every Nov9 knock goes through the game's own push - `_G.SOPItemHandler.pushItem` (PillarItemsNov9Server:86-101, `N9.hit`) - so shields, Tank, kill credit and modifiers apply uniformly. No HP damage anywhere.
8. **FX back:** server fires `Nov9ItemsFX` (`fxAll("n9hit", ...)` at :98) -> `PillarItemsNov9Client.n9hit` (:485) renders flash/bursts/rings/shake/FOV/hit-stop; per-item impact sounds for 4 of 12 items, default `Pow` for the other 8.
9. **Bots:** `BotUseItem` BindableFunction (ItemHandler:15936+) invokes the same `perform()` with bot constraints; Nov9 defs carry `bot = { use = ... }` hints (ExtraDefs_Nov9).

## 3. Defs and roster

- `ReplicatedStorage/ItemSystem/ItemDefs.lua` + the `ExtraDefs_*` hook merges every ExtraDefs module into `Defs.Items` at require time. 95 defs total: 25 ItemDefs core, 27 Combat, 27 Movement, 4 Nov7, 12 Nov9 (ExtraDefs_Nov9: `kind = "lab"`, `lab.mech = "n9_*"`).
- Nov9 Tools are built from parts (no asset uploads) - ExtraDefs_Nov9 header; rollback note there says: move the Tools out of ServerStorage.Items and shelved ones back.

## 4. Live wiring gaps (from the v1004 audit, still true at v1005)

- Live pool wiring VERIFIED (Nov 10 ~6:31 PM ET, against the v1005 place tree + code): all 13 Tools in ServerStorage.Items have defs with exactly matching `tool` names (ExtraDefs_Nov9 x12, ExtraDefs_Movement:223 Hover Board), and all 13 mechs are registered into `Lab.HANDLERS` - the 12 `n9_*` via the PillarItemsNov9Server:973-978 loop, `mv_board` via the MovementItemsServer:1538 loop. Both loops first wait up to 90 s for `_G.SOPLabItems` (PillarItemsNov9Server:26-32, MovementItemsServer:24-30) and `Lab.perform` resolves handlers at call time, so there is no startup-order race on this path. The startup self-check in tools_for_tab should print its OK line on the live pool today.
- `cgull` (Gull Call): def + handler function exist, never assigned into `HANDLERS` (LabItemsServer:733-734). Dormant while its Tool is shelved. One-line fix proposed in this PR, NOT applied.
- ItemFeel.HIT covers the 25 ItemDefs entries (+2 stale: Sword, CycloneMachete) and no live-pool Tool - but that is cosmetic table coverage only: Nov9 items render through their own `n9hit` path (section 2 step 8), so there is no live feedback gap. Remaining real deltas: 8/12 Nov9 items share one default impact sound; one `power >= 90` big/small threshold vs the old 4 weight classes.
- Leave/leak sweep: one remaining candidate, low severity - `PurchaseHandler.playerPurchases:13` (UserId-keyed, no PlayerRemoving). See V1005_DELTA_AND_LEAVE_SWEEP.md.

## 5. Support systems (live, one line each)

- SOPSettingsServer (:56 remote), SprintServer, SpectateFocus, SOPTutorialServer/Client, ClientErrorLog (`ClientErrorReport` remote), SOPAnalytics (:385 remote), DailySpinServer (RemoteFunction :47), BattlePassClaimServer, KitHandler (select/roll remotes - owner-only dev grants confirmed separate), LobbySpinWheel, HudSeenServer, GroundItemSweeper.
- Per-item/per-mechanic server+client pairs beyond the Nov9 set: Phoenix, Kangaroo, Builderman, Phantom, TemporalStasis, InfinitySingularity, HotPotato, WebShooter, MeterItem (SOPMeterItemAction), PillarExtras (water level provider `_G.SOPPillarExtras.waterY`).
- Test-only harness (SOP Test place id 124238640493920 only): SOPTestItemGiver, SOPTestItemCycle, and PillarItemsNov9Server's `/n9` chat commands + F8 auto-playtest driver for the creator and the test alt (:992-1005). None of it runs in other places.
