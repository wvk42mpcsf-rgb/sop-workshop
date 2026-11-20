# v1275 source pack 27

Dated Nov 19, 2026 reference, exported Nov 20. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0291-part-1

Path: `ServerStorage/RobloxScript/Memory.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `c6ad98847ac78f1a737bfe00b8f6b176548aa4017d4beb3122195c73183cf9a9`.

````lua
return [==[# Project memory
## Overview
Round-based "brainrot" style game. Players collect items/weapons during rounds, earn Coins + BattlePass XP, roll for rarities (COMMON..CELESTIAL). Has lobby, arena, rounds, kits, potions, shop, battle pass, index, spectate.

## Where things live
- Visual identity: `ReplicatedStorage.ThemeModule` (Theme) — bold palette, DarkOutline(20,20,20) thick borders, white cards, gradients (Sunset/CandyBlue/Gold/Green/Red/Purple), RarityColors, helpers: new/corner/stroke/gradient/gloss/sunburst/animateButton/makeWindow/makeHeader/makeCloseButton/textStroke.
- `StarterGui.FontEnforcer` forces Enum.Font.FredokaOne on ALL PlayerGui text — the game's font.
- LIGHTING (tuned, then softened for realism): Ambient RGB(124,155,184), Brightness 3, LightingStyle Realistic, OutdoorAmbient RGB(157,178,255), ShadowSoftness 1, Bloom.Size 40 / Intensity 0.6, SunRays 0.05, DepthOfField (Far 0.12/Near 0.02/Focus 40), Atmosphere Density 0.32/Haze 1.4/Glare 0.15, ColorCorrection Contrast 0.4 / Saturation 0.35 / Brightness -0.02 / Tint RGB(243,234,255). NOTE: Lighting.Technology cannot be read/written via Luau — set manually (Future recommended).
- `StarterPlayer.StarterPlayerScripts.CharacterHighlight` — black Highlight (FillTransparency 0.8, OutlineTransparency 0, Occluded) on EVERY player's character AND their equipped tools (client-side; watches Players, weak-key table prevents re-tag, workspace.DescendantAdded catches tools). Everyone sees everyone highlighted.
- `ReplicatedStorage.GameUI` (ModuleScript) = shared premium UI design system (bold palette `UI.C`, helpers new/corner/stroke/textStroke/grad/shadow/gloss/shine/hover/popIn/card/button, lighten/darken). ShopController v20 is built on it.
- `StarterGui.ShopGui.ShopController` (v20) — shop on GameUI: shop icon badge, "Exclusive Shop!" title, green CASH pill + WHITE-outline ROLLS pill, Permanent Passes = 3-across cards (CASH + ROBUX side by side), Cash Packs (4 green tiles), Roll Packs (4 red tiles). Packs are ROBUX-ONLY (PromptProductPurchase); pass CASH -> ShopPurchase remote, pass ROBUX -> PromptGamePassPurchase. Reads ReplicatedStorage.ShopProducts for IDs. Toast on ShopPurchase result (PurchaseSuccess/InsufficientFunds).
- `StarterGui.BattlePassUI.BuilderV5` (LocalScript wrapped in --__UIWRAP__ pcall -> writes errors to ReplicatedStorage UIError) — restrained style (white cards, soft sky/lilac bg, thin light-grey borders, small colored accent badges). 25-tier track (Free + Premium rows), drag-scroll, preview panel, claim/buy/gift. Reads ReplicatedStorage.BattlePassData. Uses its own local `P` palette (NOT GameUI.C). Buttons text are WHITE.
- `ReplicatedStorage.BattlePassData` (ModuleScript) = source of truth for BP tiers/rewards (Premium/Free tables, TIERS=25, XP_PER_LEVEL=3000, PremiumGamePassId). ⚙️ PremiumGamePassId currently 0 (purchase disabled until user sets it).
- `ServerScriptService.BattlePassClaimServer` = server-authoritative: validates track/tier, looks reward up in BattlePassData, requires premium for Premium, checks level, blocks double-claim (BP_<Track>Claimed_<Tier> + in-flight lock), handles premium gamepass prompt/grant (PromptGamePassPurchaseFinished + join re-check). Client only fires remotes.
- `ServerScriptService.ShopCatalog` (in-game CASH purchases): VIPPass, DoubleCoins, SuperLuck (pass), Rolls25, Rolls100 (rolls), Cash500, Cash2000 (coins). Validated in ShopPurchaseHandler.
- `ReplicatedStorage.ShopProducts` (ModuleScript) = Robux IDs. `.Products` (Cash500/2000/5000/15000, Rolls25/100/250/600), `.GamePasses` (VIPPass/DoubleCoins/SuperLuck), `.CashPrices`, `:getByProductId(id)` / `:getByGamePassId(id)`. Edit IDs HERE only (all 0 = no-op).
- Robux receipt handling lives in `ServerScriptService.LeaderboardManager` (ONLY one ProcessReceipt): tracks RobuxSpent AND grants cash/rolls via ServerUtil for known products (NotProcessedYet retry). PromptGamePassPurchaseFinished also sets Pass_<name>.
- `ServerScriptService.DataManager` re-verifies gamepass ownership on join (verifyGamePasses, UserOwnsGamePassAsync) — only grants, never revokes.
- Passes consumed by: CoinHandler (DoubleCoins x2, VIPPass x1.5), RoundSystem (same), KitHandler (SuperLuck boosts MYTHICAL/CELESTIAL roll). Persisted in DataManager.passes.
- Screens: HUD, InventoryGUI, ShopGui, BattlePassUI, BlessingsGUI (was ClassesGUI), SpectateGUI, IndexGUI, RollUI, BrainrotUI, QuestsGUI, SettingsGUI, CrosshairUI.
- Server: ServerScriptService (RoundSystem, InventoryManager, KitManager, DataManager, PotionManager, etc). Remotes in ReplicatedStorage.
- Backpack/Hotbar UI: `StarterPlayer.StarterCharacterScripts.BackpackUI` — PURE black/white, transparent, frameless; 3D ViewportFrame thumbnails; 6 slots; ` toggles overflow panel; equipped = pulsing red outline; cooldown overlay with decimal countdown; hover name tooltip. Reads ItemCooldown remote.
- Cooldowns server-side in `ServerScriptService.ItemHandler` (WindBlower=6, FreezeGun=8, SpeedBoost=10, Pull=7, Grapple=7, Swap=9, Shield=12, BombLauncher=8, BounceTrap=10, LaserSword=5, BlackHole=12).
- OLD dead duplicate BackpackUI at `Workspace.Arena.Outer4.UngroupinStarterCharacterScripts.BackpackUI` — safe to remove if user OKs.
- `StarterGui.ControlSystem` builds help panel + item-use hints (desktop hint bar DISABLED). Handles X-to-use + mobile ITEM button.
- Items are Tools in ServerStorage (SuperSword, Items.*). Most have NO TextureId (3D model is the visual).
- `ReplicatedStorage.SoundManager` Track IDs were fixed (old 1842808847 invalid).
- KIT BALANCE (rebalanced): stats relative to base 16 walk / 50 jump / mass 1.0. mass = knockback resistance (higher = harder to push off). Current: Default(0/0/1.0), Kangaroo(2/28/0.7), Flash(9/0/0.55), Tank(-3/-4/2.2), Swimmer(3/6/0.9), Phantom(5/8/0.6), HotPotato(1/4/1.3), WebShooter(4/16/0.7), KeyboardWarrior(3/8/0.85), Builderman(1/7/0.95), Invisible(6/8/0.6), Berserker(3/6/1.15), Infinity(2/12/0.7), Seraph(7/26/0.5), Chronos(6/18/0.55).
- ROLL POOL FIXED: previously the client RollUI list and server KitHandler pool DISAGREED (client showed Default which never rolled, and RARE kits were weighted MORE than COMMON — backwards). Now 17 rollable kits (18 with Default): COMMON 20 each (Kangaroo/Flash/Tank), RARE 10 each (Swimmer/HotPotato/Sloth), EPIC 5 each (Phantom/WebShooter/Builderman), LEGENDARY 2 each (KeyboardWarrior/Phoenix/Judas), MYTHICAL 0.5 each (Berserker/Infinity/Necromancer), CELESTIAL 0.3 each (Seraph/Chronos). Builderman moved EPIC. NEW kits: Sloth (RARE, Q=Hibernate: anchors self 6s -> truly immune to knockback since anchored parts can't be moved, but frozen; 25s cd). KitAbilityUI shows the 6s immunity as a BLUE cooldown overlay (uses the SlothImmune attribute) vs the normal dark overlay for the 25s cooldown., Judas (LEGENDARY, Q=Betrayal: teleports directly behind the aimed player within 60 studs), Necromancer (MYTHICAL, Q=Raise Dead: summons a small skeleton carrying 1 random item; gains a charge per player death, attr SkeletonCharges, cap 8; skeletons follow, never attack). Passive (no Q): Swimmer, Keyboard Warrior, Phoenix. NOTE: abilities that read KitManager's table can't be triggered by execute_luau tests (separate module context) — verified Necromancer skeleton spawn works; Sloth/Judas not yet live-verified.

## RollUI backdrop (added this session)
- `StarterGui.RollUI.Builder` now builds an animated rarity-tinted backdrop behind the blessing name: `blessGlow` (ImageLabel, pack glow image 81313405723548, pulsing transparency tween) + `blessTint` (rounded Frame, UIStroke). Both recolor in `applyKit()` to the rolled rarity color from RARITY_C.
- The "ANIMATED GUI BY TERRAINXD" pack (Framewisp v23, 3 LocalScripts ~67KB) was MOVED from Workspace to **StarterGui** (Enabled=false) so its engine actually runs at playtime. Its buttons were removed from Frame 1; one was saved as `ReplicatedStorage.BlessButtonTemplate`. Framewisp animates any element with `Figma*` attributes found under script.Parent + every `FW_ExtraRoot` ObjectValue. `StarterGui.RollUI.Builder` sets `FW_ExtraRoot.Value = RollUI`, so the pack engine now drives the blessing button (adds FW_GleamShine/FW_Scale children, gleam+pulse). RollUI: the colorful pack art belongs on the TOP-RIGHT rarity list (that's the user's requested 'class list' feature), NOT the middle roll display. Rarity headers (RaritySidebar > Drop_<RAR> > Header) each have a `Fill` ImageLabel using the pack's real colored art: COMMON green main 130347668052971/glow 70584490336904, RARE blue 126337263247652/74923560545219, EPIC purple 117690063368162/109159305690905, LEGENDARY yellow 80175273517313/81313405723548, CELESTIAL = yellow art + live scrolling rainbow UIGradient; MYTHICAL = 87552905575591 (pinkish-red block) and RARITY_C.MYTHICAL = red (235,45,45). (User swapped these two on purpose.) Rainbow is a SEAMLESS SCROLL using RAINBOW_SEQ (a ColorSequence holding TWO full rainbow cycles, so it both starts AND ends red). It animates by scrolling g.Offset.X by 0.012/frame and wrapping at 0.5 (not 1.0) - so the loop is invisible AND every visible slice always shows the full spectrum (a single-cycle gradient stretches and shows only one colour at some offsets - don't go back to that). COMMON rarity colour is green (120,230,95). CELESTIAL header AND its kit rows are rainbow; other rarities' rows are rc:Lerp(Deep3, 0.5). Headers 42px, font 16, white text w/ dark stroke, show 1-decimal %, UICorner radius 10, ClipsDescendants, plus a `Studs` ImageLabel overlay tiling "rbxasset://textures/studs.dds" (TileSize 20x20, ImageColor3 WHITE 255,255,255, ImageTransparency 0.82 - keep it white+faint, a grey tint washed out the bright colors and the user hated it). CORNERS: UICorner must go on the header AND on the Fill/Studs children AND header.ClipsDescendants=true - a UICorner on a transparent parent alone shows nothing (the visible thing is the child image). GOTCHA: Creator Store 'stud' assets are all DECALS and do NOT load in an ImageLabel (IsLoaded stays false) - use the built-in rbxasset://textures/studs.dds instead. GOTCHA: images in a disabled ScreenGui report IsLoaded=false; open the screen (Enabled=true) before judging load state. MYTHICAL header uses a white Frame + 6-stop UIGradient (red/orange/green/blue/purple/pink) for a true rainbow, not a blended tint. VIDE SPRINGS: a shared `springValue(initial, period, damping, apply)` helper (defined right before the reel) creates a Vide.source + Vide.spring and pushes {sp, apply} into a `springBank`; ONE RunService.Heartbeat applies every spring. Use this for all spring animation here - do NOT create per-element Heartbeat loops. Current spring users: reel idle bob (reelBobY, +6/-6 every 2.4s), gold marker pulse (markerPulse, grows on landing via markerPulse(18) then settles), sidebar height (sideH), each dropdown height (dropH), each chevron rotation (arrowRot).

MIDDLE ROLL DISPLAY (rewritten): now a CS:GO style horizontal spinning reel. LAYOUT (final): `RollReel` is FULL width and vertically CENTERED (AnchorPoint .5,.5 Position (0.5,0,0.5,0), Size (1,0,0,REEL_H)); it's the centerpiece, NOT the title. Text stack sits BELOW it: titleBig (READY/kit name) ~0.635, rarityLabel ~0.675, descLabel ~0.705, rollsLeft ~0.745, pityLabel ~0.772, ROLL ~0.79, FAST/AUTO ~0.875, FREE ~0.925. RaritySidebar = top-right (1,-14,0,18), Size (0,470,0,288) - a WIDE opaque panel (BackgroundTransparency 0) that sits ABOVE the reel with a small gap (verified live: sidebarBottom 248 vs reelTop 258.5, NO overlap). MUST be tall enough that the TALLEST dropdown (CELESTIAL, 2 kit rows = ~96px expanded) fits without clipping its last row (at 232 the 2nd row Chronos was cut off - user reported only seeing Seraph). Slim rows: header 30px (font 14), kit rows 24px (font 13, spacing 26). DROPDOWN TOGGLE: open/close state is derived from the SHARED `openDropdown` upvalue (NOT a per-dropdown `expanded` flag - a local flag desyncs when opening B force-closes A, causing 'need two clicks' + stuck arrows). Arrow label MUST be named "Arrow" (FindFirstChild("Arrow") is used to reset it). Arrow sits at Pos (1,-16) and sidebar has UIPadding right 16 so the arrow is never clipped at the header's right edge. The ControlSystem help "?" button is hidden while RollUI is open via a polling loop (the ControlSystem ScreenGui can be recreated, so a one-shot hide isn't enough). The middle title/rarity/desc labels are HIDDEN (Visible=false) - user is redesigning that area. If you change sidebar row heights or the reel position, RE-CHECK: (a) sidebar bottom < reel top AND (b) tallest expanded dropdown fits inside the sidebar. (CS:GO style: panels overlay the strip). NOTE: because the reel is full width and the sidebar floats on top, the reel's right end passes BEHIND the sidebar - that's intended, not a bug. GOTCHA: GUI has IgnoreGuiInset=true, so AbsolutePosition.Y reads ~58px LESS than true screen Y - add ~58 before judging vertical centering. holds `Strip` (a Frame of 46 `Item` blocks). TILES are CS2-style: dark base (REEL_TILE 36,34,50) with a child `Glow` Frame carrying a VERTICAL UIGradient (Rotation 90). REEL_TILE is NEUTRAL CHARCOAL (28,28,33) - it MUST stay neutral or the fade passes through muddy tints (a purple base made green/yellow fades look unnatural). Gradient: dark down to 0.58, then clean fade rcSoft (REEL_TILE:Lerp(rc,0.55)) at 0.75 -> rc at 0.92 -> rcVivid (rc:Lerp(white,0.1)) at 1.00. Rainbow rarities get a multi-stop rainbow packed into that bottom band. Tile kit-name text is TextScaled=true (Max 16 Min 9) centred at Pos 0.5,0.5 with a black stroke. SIDEBAR: base height is 207 (exactly 6 rows) - do NOT add extra empty space below; it AUTO-GROWS by (rows*26+4) via tween when a dropdown expands so the last row isn't clipped, and shrinks back on collapse. Lower text (Rolls Left / Pity) has a black stroke for readability. and a gold `Marker` line at center. `spinReel(kit, mode)` refills the strip with the winning kit at REEL_WIN_INDEX (39) and tweens Strip left with Quint/Out (2.4s fast / 4.4s normal) so the winner lands on the marker; then waits 0.35s before applyKit reveals the text. At idle the strip is pre-filled (fillStrip(nil,0)) and centered so it looks alive; titleBig starts as "READY". `BlessAura` (rarity glow, pulsing) still sits behind the reel. Old flat BlessPanel is GONE - don't reintroduce it. Text labels set attribute `FW_TextOwn` to opt OUT of Framewisp scaling (fixes blur). Rarity flash Frame on EPIC+ pulls. GOTCHA: Enum.SizeConstraint has NO None value (only RelativeXY/XX/YY) - setting None crashes the whole builder script.
- OLD NOTE (superseded): the pack was inserted into **Workspace** so its LocalScripts were inert there — it's just a source of image assets (glow 81313405723548, main 80175273517313, innerStroke 73706721937079, effects 84005253931795). Each colored button has its own main/glow image ID + a Framewisp auto-scaler script (not used by us).
- MULTI-STUDIO NOTE: when 2+ Studio instances are open, EVERY command needs a `studio_id`. Get ids from list_roblox_studios. Studio IDs: game = 6481d42d-4ccf-439e-890f-8fab57b7bb39.

## Conventions
- UI built in code with Theme/GameUI helpers; thick dark outlines, rounded corners, white/dark cards.
- DESIGN RULE: visual harmony = RESTRAINT, not saturation. White/off-white cards on ONE soft light background, color only as a small accent badge. Don't fill every card with a loud color.
- Vide (ReplicatedStorage.Vide) used for spring animation.

## Key systems
- Inventory = Tools. Custom hotbar 6 slots; overflow (7+) in a scroll panel toggled by `.
- Rolling: server-authoritative PerformRoll (RemoteFunction) picks kits + handles pity; PerformRoll spends a roll.
- KIT ABILITIES: `ReplicatedStorage.KitAbilities` (data, 15 kits; DATA-DRIVEN: handler dispatches on each entry's `kind` = jump/speed/buff/invis/glide/shield/knock/pull/slow; adding a kit ability of an existing kind = just a data entry) + `ServerScriptService.KitAbilityHandler` (server-authoritative, UseKitAbility remote, requires InRound + per-kit cooldown) + `StarterPlayer.StarterPlayerScripts.KitAbilityUI` (button bottom-center + Q keybind + top-down cooldown overlay). Only kits in KitAbilities get a button.
- KEYBOARD WARRIOR air-walk: `ServerScriptService.AirWalk` (PASSIVE AUTO-ABILITY — no Q/button, no KitAbilities entry). Heartbeat auto-STARTS when kit=="Keyboard Warrior" + InRound + falling faster than FALL_TRIGGER (-2/s) + meter>0.1; auto-STOPS when dead / left round / meter empty / LANDED (FloorMaterial ~= Air). Works on all devices. FALL_TRIGGER + KIT tunable in AirWalk. Locks player Y (BodyPosition P=20000 D=1200 vertical-only) so they walk across the air, with a REALISTIC keyboard prop floating under their feet — BLACK & WHITE theme: dark chassis (18,18,22) + grey plate, staggered QWERTY keycaps (white caps, black letters via SurfaceGui TextLabel on each cap), rows QWERTYUIOP / ASDFGHJKL / ZXCVBNM + wide spacebar, all welded to one base. ~29 parts, ~9x3.8 studs. (User wanted it to look like the real keyboard from the popular '+1 Keyboard Speed Escape' Roblox game, in black & white. UPDATED AGAIN: now a smooth ANIMATED KEYCAP FIELD (5x5 grid) the player stands on. Keys fade in ahead / fade out behind, the key under the player PRESSES DOWN smoothly (eased), every key rotates to face the walk direction, and letters scroll through the alphabet as the player moves. Uses the generated mesh (ServerStorage.KeycapTemplate). Tunables at top of AirWalk: CELL, CAP_SIZE, RADIUS, FADE_IN_DIST/FADE_OUT_DIST, PRESS_DIST, PRESS_DEPTH, FADE_SPEED, PRESS_SPEED, ROT_SPEED, LETTER_SCROLL, LETTER_MAX_RATE, BOB, RIPPLE, SQUASH. Keycaps are POOLED (reused, not created/destroyed per move — pool capped at grid size) for smoothness. Keys also squash slightly when pressed and the whole field has a gentle idle bob. NOTE: user has NOT playtested the latest versions and is busy; I've been improving it blind. Activating cancels downward fall momentum and lifts ~3.5 studs. Keyboard sits dynamically 3.4 studs below HumanoidRootPart (aligned with avatar feet). Attributes: AirMeter (max 4, drain 1/s active, regen 0.6/s idle), AirWalking. The air meter bar in KitAbilityUI appears only for Keyboard Warrior while AirWalking or while refilling up to max, and the ability button dynamically highlights green while active. POLISH ADDED (blind, unplaytested): keys fade in/out by DISTANCE (no cell pop), press eased + ripples to neighbours, keys SQUASH when pressed and GROW IN as they fade, gentle idle BOB, letters rate-capped (LETTER_MAX_RATE=8), keycaps POOLED (no per-move churn; reused caps get size reset), KitManager require pcall-guarded.
- ROUND MODIFIERS (RoundSystem vote + ModifierVoteGUI): Normal, LowGravity, SuperSpeed, MoonJump (jump 120), NoItems (no item drops).
- BLESSING AVATARS (R6 armor overlay, NEW): `ReplicatedStorage.KitAvatarDefs` (ModuleScript) = 6 archetypes (knight/mage/brute/ninja/beast/elemental) + per-kit Specs (arch + pal{primary,secondary,accent} + optional wings="feather|bat|energy" / aura=true). All 18 kits mapped. `ReplicatedStorage.KitAvatarBuilder` (ModuleScript) = build(char, kitName, {anchor}) welds armor Parts (CanCollide/CanTouch/CanQuery=false, Massless, WeldConstraint to the parent body part) + recolors the 6 base R6 body parts (saves original in KA_OrigColor attr); clear(char) destroys the KitAvatarRig folder AND restores body colors + transparency (KA_OrigTrans). UPDATED to the BedWars 'full kit skin' approach: build() now HIDES the 6 base R6 body parts (Transparency=1) so the archetype armor pieces BECOME the character (before, the Robloxian body showed through, so every kit read as 'armored Roblox dude'). clear() restores transparency on unequip/respawn. Never replaces the character model (keeps Torso/Head/HumanoidRootPart names so all existing scripts work). BEDWARS RESEARCH (from wiki): BedWars does NOT overlay armor - it replaces the player with complete custom R6 character models per kit (croc, tree, snowman) + UGC accessories + effects, applied via CharacterAppearance, some morphing on ability. That's the 'vibe' the user wants. Our R6-rig-with-hidden-base-body approach is the compatible version (keeps part names so all scripts work).
- Hooked in `ServerScriptService.KitManager`: applyKit() builds, resetStats() clears, plus a CharacterAdded respawn hook that re-applies while InRound. Preview/showcase: `Workspace.KitAvatarShowcase` folder = 12 static R6 dummies (one per kit, anchored armor via {anchor=true}). NOTE: live-session `require` cache can serve STALE module data after an edit - to verify fresh, load the .Source via loadstring; a real game load is always correct.

## Security fixes (this session)
- `PurchaseHandler`: server now uses server-side PRICE_CATALOG (was trusting client-sent price -> buy anything for 0). Unknown items rejected. (No client sells trails yet, so nothing breaks.)
- `DailyRewardManager`: claim sets claimed date BEFORE granting + in-flight lock (was a repeat-claim race); rolls back date if grant fails.
- `KitHandler` daily free roll: sets DailyRollClaimedDate before adding roll + in-flight lock.
- Already-safe: DailyQuestManager sets QuestClaimed before granting. ShopPurchaseHandler & BattlePassClaimServer are server-authoritative.
- `ShopCatalog`: removed Cash500/Cash2000 ("coins" type) — buying coins with coins = infinite money exploit. Cash packs are ROBUX-ONLY via ShopProducts.
- `SpectatorHandler`: round-update loop was `while true` and only broke when ALL players dead (never, since a winner survives) -> leaked a thread every round. Now gated by a `roundRunning` flag set/cleared by RoundStateEvent.
- `RoundStateEvent` (ServerScriptService BindableEvent) was NEVER fired — so CenterLootSpawner + SpectatorHandler were dead. RoundSystem now fires it: "RoundStart" after GO, "Intermission" at ResetToLobby.
- `CenterLootSpawner`: findCenterPlatform looked for Arena.Center.Platform which doesn't exist — arena center is "MiddlePillar". Added fallback. Also made the loot loop stop on Intermission + clean up the orb.
- `AntiCheat`: added PlayerRemoving cleanup (rateStore/violations leaked per player forever) + helpers validNumber(v,min,max) and flag(player,reason).
- `WaterDeath`: only hooked CharacterAdded for players joining AFTER it loaded — existing players never got lobby respawn set. Now also loops Players:GetPlayers().
- `UIPolishVide`: called Vide spring() OUTSIDE vide.root -> "cannot use spring() outside a stable or reactive scope" spam every round. Moved spring creation inside vide.root (both hookCounter + hookButton).
- All 142 scripts (80 server/replicated/storage + 62 client) compile with no syntax errors.
- WATER SURVIVAL (Swimmer kit): `ServerScriptService.WaterImmune` (ModuleScript) = a per-round meter (METER_MAX=4 seconds) of water survival. `WaterDeath` (base water plane) and RoundSystem's rising sudden-death water both call `WaterImmune:trySurvive(player, dt)` — if the player still has meter, they survive the tick (drain dt); at 0 they drown. Meter is reset by `WaterImmune:resetForRound(player, kitName)` at round start (only kits in `WaterImmune.KITS` get it; currently just Swimmer). It does NOT refill mid-round — leaving water keeps the remainder. Player attribute `WaterMeter` drives a bar in KitAbilityUI (360x18px, bold ink bg + blue gradient + gloss, centered, anchored bottom at 1,-82 so it sits ~18px above the hotbar). Client EASES the displayed value toward the attribute each frame (RenderStepped) so it drains smoothly despite the 0.3s server updates. WaterDeath clamps swimmers to a swim band (FLOAT_BAND=5.5 deep, top at WATER_Y-2.5; can't rise above the water line) so the meter ALWAYS drains while in water but they visibly submerge. NOTE: real water surface is Y=-4 (terrain water was filled continuous from the depths up; the 25 glass OceanTile sheets at Y=-17 are hidden/transparency 1). Underwater blue tint: StarterGui.UnderwaterEffect sets BlurEffect + ColorCorrectionEffect; its WATER_Y threshold is -3 (was -14, the old glass level). Bar has ClipsDescendants=true and the fill has NO UICorner, so it drains as one solid piece (no gaps). No text/icon on the bar. Swimmer's old Tidal Dash Q-ability was removed (water survival is its signature). VERIFIED: resets to 4, drains 4→0 in water, survives while >0, drowns at 0. While underwater with meter active, Swimmer moves 3x faster (BOOST_MULT=3 in WaterDeath; 16->48 verified), restored on surfacing; originals tracked in WaterDeath's `underwater` table, cleared on respawn.
- ACHIEVEMENTS/BADGES (new, scoped): `ServerScriptService.BadgeManager` (ModuleScript) — server-authoritative Roblox badge awards, idempotent (session cache + UserHasBadgeAsync pre-check), CONFIG table maps keys->badge IDs (0 = disabled). First use: key `CelestialBlessing`, fired from `InventoryManager:addKit` ONLY when a CELESTIAL kit (Seraph/Chronos) is genuinely NEWLY unlocked (guarded by wasOwned so setKits restores + duplicate grants never trigger). NOTE: BattlePass tier 25 grants Chronos -> that also fires the badge (any genuine acquisition, not just rolls). ⚙️ CelestialBlessing badge ID is 0 = no-op until user creates the badge on the dashboard.
- BOT ANIMATION (upgraded this session): `ServerScriptService.BotAI` bots are R15 (Players:CreateHumanoidModelFromDescription) and were hard-cutting stock anim IDs (idle/walk/run/jump/fall) with Play/Stop pops. Now uses a crossfading state machine: ANIM_PRIORITY + ANIM_LOOPED tables (idle/walk/run/fall loop, jump is one-shot), playAnimation(tracks, name, fadeTime) early-returns when the state is unchanged (tracks.__active) and uses track:Play(fade)/Stop(fade)/AdjustWeight instead of hard cut. Loop reads hum:GetState() -> Freefall=fall(0.12) / Jumping=jump(0.1) / moving: horizontal speed >16 = run else walk (0.18) / idle(0.25). Stock IDs only - no custom KeyframeSequences exist yet in the place (only rig present is Workspace.KitAvatars_Preview.KANGAROO_KIT_R6, an R6 preview with 0 Motor6D joints, so animation_* tools can't pose it).
- SCOREBOARD (new): `StarterGui.Scoreboard` (LocalScript directly under StarterGui - runs once copied to PlayerGui). Hold TAB (desktop) or hold the bottom-right SCORES button (mobile) to see a centered standings panel: players sorted by Eliminations desc, showing KO / DEATHS / COINS + a green/red alive dot, self row highlighted, live "X / Y alive" in the header. Reads Eliminations/Deaths attributes (set by StatsTracker) + leaderstats Coins/Cash. Refreshes every Heartbeat while open; hides on respawn. No Tab binding existed before, so no conflict.
- `ServerScriptService.DevKitGrant`: gives ALL kits to DEV_USER_IDS only (currently [<owner user id>] = <owner account>). Unconditional 3s top-up loop (dev-only; addKit on an owned kit is a no-op). Sets player attributes DevGranted + DevKitCount. Other players unaffected.
- CRITICAL TESTING GOTCHA: `execute_luau` runs in a SEPARATE module context — it gets its OWN copy of ModuleScript tables (e.g. InventoryManager:getKits reads EMPTY even when the real game has kits). Player ATTRIBUTES are shared + truthful. To verify module state, have the script write the result into a player attribute and read that. This caused hours of false "kits=0" alarms.
- `AntiCheat` improved (still gentle, never auto-punishes): added `AntiCheat.Config` (WINDOW, abuseMultiplier=3, suppressTime=2, violationDecay=20). rateLimit now only briefly SUPPRESSES (2s, self-healing) a player who exceeds the limit by 3x — normal overflow just rejects the one call. flag() tally now decays. Added sink() helper. Verified: 3 allowed, 4th denied, sustained spam suppressed but recovers.
- `PillarCrumbling` (StarterGui): had TWO shake loops moving the same parts; the first drifted (added offset to current position, accumulating). Removed it — now only the correct OriginalPos-based jitter loop runs.
- KIT ABILITIES FULLY VERIFIED — all 9 dispatch kinds live-tested: jump (Kangaroo Y145->215), speed (Flash walk26->86), buff (KeyboardWarrior walk16->56), invis (Phantom torso 0->1), shield (Builderman ForceField created), glide (Seraph fall capped), knock (Tank), pull (Infinity), slow (Chronos). Ability requires InRound=true (refuses in lobby). Per-kit cooldown. Client cooldown is GLOBAL. To test abilities: temporarily set TEST_BYPASS in KitAbilityHandler, then REMOVE it (guard: isSane + rateLimit 4,1 + InRound check).

## Bug fixes (latest)
- DELETED the dead duplicate BackpackUI (12,958-char LocalScript) + its empty folder from Workspace.Arena.Outer4.UngroupinStarterCharacterScripts (LIVE one is StarterPlayer.StarterCharacterScripts.BackpackUI).
- SESSION: anchored the stray AI mesh test model in Workspace ("Single watertight...R6 blocky avatar wearin") so Workspace now has 0 unanchored parts. Restyled StarterGui.ShopGui.ShopController -> v21 (restrained BattlePassUI-style palette: local P table, white cards + Line borders, colored accent badges, soft blue/lilac bg; cash packs green / roll packs orange; packs+passes+remotes unchanged). Added a visible Pity readout to RollUI.Builder (reads EpicPityCounter/MythicPityCounter, thresholds 15/80). Added a Day x/7 + Streak counter to HUD.DailyRewards.DailyRewardHandler (reads DailyRewardStreak). All 3 scripts loadstring-compile clean.
- FIXED a big silent dead feature: PlayerEliminated (BindableEvent) was LISTENED to by CoinHandler (knockout coin rewards!), DailyQuestManager, StatsTracker, SpectatorHandler but NEVER FIRED. Added ServerScriptService.KnockTag (ModuleScript) recording LastKnocker/LastKnockTime (6s window); ItemHandler + KitAbilityHandler tag the knocker on every knockback/pull; RoundSystem.removeParticipant fires PlayerEliminated:Fire(targetPlayer, knocker). KnockTag verified.
- All 147 scripts compile with no syntax errors.

## Full-game audit (this session)
- Removed leftover test junk from Workspace root: `KitSkin_Kangaroo` + `Kangaroo_Lib4` (my earlier failed kangaroo attempts) - they were the only UNANCHORED parts in the whole place (6 physics parts). Workspace now has 0 stray unanchored parts.
- Removed 2 dead duplicate `Lighting` FOLDERS that sat in Workspace (post-effects in a Workspace folder render NOTHING - only the Lighting service applies). Nothing referenced them.
- Removed 8 duplicate `Sky` objects from the Lighting service (9 -> 1). Only the first Sky is used; the rest were inert clutter left by imports.
- All 156 LuaSourceContainers compile clean (verified with loadstring). No broken scripts.
- Audited for deprecated calls: the many `wait(/spawn(/delay(` hits are FALSE POSITIVES (they match inside `task.wait(/task.spawn(/task.delay(`). The BodyVelocity/BodyPosition hits are INTENTIONAL (server-side velocity control requires BodyMovers - see Decisions).
- PerformRoll / ClaimDailyRoll remotes are NOT missing - `ServerScriptService.KitHandler` creates PerformRoll at runtime (line ~119). The client already nil-checks it.
- Removed dead `BLESS_W/BLESS_H` locals left over from the old BlessPanel in RollUI.Builder.

## Index = BLESSING COLLECTION (rebuilt)
- `ReplicatedStorage.BlessingCatalog` (ModuleScript) = NEW single source of truth for every blessing: `.List` (17 entries: name/rarity/desc), `.RarityOrder`, `.RarityColors`, `.RarityRank`, `.Milestones` (4: 6->1000 coins, 10->10 rolls, 14->5000 coins, 17->15000 coins), `.get(name)`, `.color(rarity)`, `.percentOwned(ownedSet)`. Keep in sync with KitHandler.KIT_POOL.
- `StarterGui.IndexGUI.IndexBuilder` was REPLACED: it used to be a 'Player Stats' panel (Wins/K-D/etc). It is now a blessing COLLECTION grid (17 cards; unowned show '???' + 🔒, owned show name + 'Used Nx'), a completion bar + 'N / 17 (X%)' readout, and a bottom row of 4 milestone claim buttons. (The old stats screen content is GONE - if the user wants stats back it needs re-adding elsewhere.)
- `ServerScriptService.IndexMilestoneHandler` (Script) = server-authoritative milestone claims via `ClaimIndexMilestone` RemoteEvent (auto-created). Validates AntiCheat + rate limit + ownedCount >= milestone.count + not-already-claimed (IndexMilestone_<n> attribute). Grants coins/rolls. Pushes claimed state on data load.
- DataManager now persists `indexMilestones` (the IndexMilestone_<n> attributes) in save/gather/apply.
- GOTCHA: milestone state pushes on the ClaimIndexMilestone remote, NOT InventoryUpdate - the client listens on ClaimIndexMilestone for both 'Milestones' (state) and 'Granted' (confirmation).
- GOTCHA: in a normal roblox chat '/resetdata' wipes data. During testing, re-claiming after rejoin is how you'd reset milestones (they persist now).

## Arena resize + bug fixes (this session)
- ARENA RESIZED: 12 outer pillars moved from ring radius ~280 to ~170 (center 200,0) and footprint 60->48; middle pillar scaled too. Gap ~86 -> ~39 studs. NOTE: 39 is STILL not jumpable (a Roblox jump crosses ~9 studs) - user may want tighter (~11 stud gaps) or stepping stones. Spawns auto-follow (BotManager/RoundSystem read pillar bounding boxes - no hardcoded coords).
- BARRIER ADDED: `Workspace.Arena.ArenaBarrier` = 4 invisible walls + ceiling (half-width 250, Y -80..235, ~92 studs headroom above pillar tops ~143). Stops Seraph flight escaping. Lobby (Y400) is above it so teleporting still works.
- ROUND-END ITEM BUG FIXED: RoundSystem round-end loop now calls clearPlayerItems(player) for EVERY player, so nobody keeps weapons/tools into the lobby (before, only ELIMINATED players got cleared - the winner kept items).
- MODIFIER SYSTEM DELETED: removed modifier vote (Normal/LowGravity/SuperSpeed/MoonJump/NoItems) from RoundSystem; deleted StarterGui.ModifierVoteGUI + the ModifierVote RemoteEvent. RoundSystem keeps skip-vote + all round logic; speed/jump use base values now.
- OTHER AIs edited the place while OR was offline but did NOT break anything: all 217 scripts compile, every system intact.

- BARRIER SIGNS: stop-sign image (rbxassetid://135836561793492) TILED on ALL 5 surfaces via SurfaceGuis (`BarrierSigns`): N/S/E/W walls 78 signs each, ceiling 169. GOTCHA: the UIGridLayout CellSize must be computed as (surfacePixels / cols, surfacePixels / rows) so the grid fills EDGE-TO-EDGE - a fixed cell size leaves a blank strip near the corners (user noticed). ImageTransparency 0.25, PixelsPerStud 3.
- BARRIER PUSHED OUT: half-width now 330 (was 250), so walls sit at X=200+-330, Z=+-330; still Y -80..235. Far away from the pillars (~170 radius).- BARRIER ALERT (final v2): ceiling at Y295 (user tuned it: 235 -> 320 -> 295); walls span Y -80..295; half-width 355. The red flash NO LONGER tints the part - it's a `BarrierFlash` SurfaceGui overlay (red Frame) on each wall's INSIDE face only, so a 3rd-person camera behind/outside the wall never sees a red plane (that was the 'buggy red' the user reported). Only the NEAREST wall flashes. Signs + flash fade in on approach (start ~90 studs, full ~30). IMPORTANT: everything is gated on `inArena = root.Position.Y < 300` because the LOBBY (Y~404) is only ~84 studs above the ceiling and was triggering the warning from up there.

## White middle pillar + gold ring (this session)
- The old gold MiddlePillar was DELETED at some point; rebuilt as a WHITE pillar in `Workspace.Arena.MiddlePillar` by cloning Outer1's meshes (abacus/shaft/capital) + PlatformCover. Normal sizes (pole 34, top 49, base 38) but taller: top at Y163 (outer pillars top ~143). Parts OVERLAP so they connect (shaft spans -9..135, capital bottom 132). Name kept = 'MiddlePillar' so CenterLootSpawner's lookup still works.
- MIDDLE PILLAR RING (final): WHITE with a black outline, FUSED + same level. `MiddlePillar.GoldRing` = white cylinder (3x46x46, collide=true) at Y30; `MiddlePillar.RingOutline` = black cylinder (3x50x50, collide=false) at Y29.95 (0.05 lower to avoid z-fighting). White color/material/reflectance now MATCH the pillar exactly (was brightened by a PointLight glow - REMOVED). GOTCHA: two coplanar tops flicker checkered - offset one by ~0.05.

## Pillar colors (this session)
- Pillars recolored AGAIN to max-saturation versions (255,30,40 red / 255,120,0 orange / 255,215,0 yellow / 120,220,10 lime / 0,210,70 green / 0,200,180 teal / 0,180,255 cyan / 20,80,255 blue / 110,50,255 indigo / 180,50,255 purple / 255,30,160 magenta / 255,90,175 pink).
- NOTE: pillars render slightly pastel because Lighting.ColorCorrection has Saturation 0.35 (desaturates the whole world). If the user wants punchier pillar colors, either raise base saturation or lower that ColorCorrection.

## Reel redesign + moving rainbow (this session)
- RAINBOW NOW MOVES: the Celestial rainbow gradients (sidebar header + Seraph/Chronos rows) animate via `rainbowSeq(phase)` which rebuilds the ColorSequence each frame from `Color3.fromHSV((t+phase)%1, 0.8, 1)` (8 keypoints), phase += 0.006 every 0.04s. This gives a full moving spectrum with NO edge-flood (the old Offset-scroll approach flooded the edge red - never use Offset scroll on UIGradient). `rainbowGrads` holds the 3 celestial gradients.
- REEL TILES REDESIGNED: portrait rectangles now (ITEM_W 112 x ITEM_H 138, gap 10; reel 700x170). Each tile = dark base + rarity color band at the BOTTOM (gradient from 0.66 dark -> 1.0 vivid rarity) + a small RARITY TAG at the top (colored text) + the kit name centered (white, black stroke).
- BACK + BUY ROLLS buttons: black text + white outline (TextColor3 black, TextStrokeColor3 white) + white border stroke.

## Reel redesign + moving rainbow (this session)
- RAINBOW NOW MOVES: Celestial rainbow gradients (sidebar header + Seraph/Chronos rows + the celestial reel tiles' rarity band) animate via `rainbowSeq(phase)` rebuilding the ColorSequence each frame from Color3.fromHSV((t+phase)%1,0.8,1). NEVER scroll UIGradient.Offset (it floods the edge with the end color). `rainbowGrads` holds all animated rainbow gradients.
- REEL TILES: HORIZONTAL rectangles now (ITEM_W 140 x ITEM_H 118, gap 10; reel 700x150). Each tile = dark base + kit name centered (white, black stroke) + a DEFINITE solid rarity BAND at the bottom (BAND_H 24, no fade). THE BAND USES THE SAME PACK ART IMAGES AS THE SIDEBAR (art.main) so colors match exactly - NOT RARITY_C flat colors (that's why they didn't match before). Celestial band = moving rainbow gradient. Band sits inside the item (ClipsDescendants + UICorner) so its bottom corners are rounded to match. Rarity name is NOT shown on the band (removed). Band bottom corners: a Frame's ClipsDescendants clips to a RECTANGLE, not the rounded corner - so the band gets its OWN full-size UICorner (10px) and a dark `Cover` (ITEM_H-BAND_H tall) hides the band's top, leaving only a rounded-bottom band visible. This is the correct way to get rounded bottom corners on a partial-height band.
- REMOVED the green 'underglow': (a) reel UIStroke no longer tinted to rolled rarity (neutral dark 70,62,100), (b) markerGlow now uses RARITY_ART.LEGENDARY.glow (gold) instead of COMMON.glow (green).
- BACK + BUY ROLLS: black text + white outline.

## Water + lighting (this session)
- ColorCorrection Saturation 0.35 -> 0.37 (user wanted pillar colors a bit brighter).
- DELETED `Workspace.OceanMeshFolder` (25 leftover invisible glass OceanTile sheets at Y=-17, size 200x8x200) - these were the 'separate layers of water' the user saw under the pillars. The real water is TERRAIN: one continuous body from ~Y-140 up to Y-4 (confirmed by a column voxel scan). No script depended on the tiles (WaterSplashEffect only mentioned them in a comment).

## Sky-high spawn bug (FIXED)
- SYMPTOM: players spawned high in the air (~Y 811) and fell into the lobby.
- CAUSE: the imported flight package's TEMPLATE parts (`Screens`, `FX`) lived INSIDE the Flight LocalScript (StarterCharacterScripts), so they were cloned into every character. Two are anchored at Y~1426/1691, inflating the character bounding box to ~2450 tall -> Roblox spawned the character sky-high. (Fixed earlier too: the character rig is actually R15 in-game, NOT R6 - see note below.)
- FIX: moved `Screens` + `FX` out of the Flight script into `ReplicatedStorage.FlightAssets`. Updated all references: Flight (Screens path), Modules.VFXReplication (FloatTemplate/FlyForwardTemplate), Modules.Trails (Template), Modules.Preload (FX + Screens). Verified spawn is now normal (bbox 4 studs) and scripts compile.

## Flight system (Seraph)
- Imported 'SKATERSTUDIOS FREE Flight System' -> `ReplicatedStorage.Net` + `StarterPlayer.StarterCharacterScripts.Flight` (LocalScript) + `ReplicatedStorage.FlightAssets` (template parts). Character attribute `Flying` is set true/false by Flight. `StarterCharacterScripts.R6FlightPose` eases an R6 pose using that attribute.
- GATED to Seraph: Flight's StartFlight() returns early unless `CurrentKit == "Seraph"`; switching kits mid-flight auto-stops.
- KEYBINDS: flight toggle = **Q** (Config.Inputs.ToggleKey), brake moved to LeftAlt (was Q). KitAbilityUI now SKIPS the Q ability for Seraph (Q = flight, not the glide ability).
- KNOWN ISSUE: the package's custom fly animations (111789064955259 / 131685175167065) are NOT owned by this experience -> 'doesn't have access permission' spam. Flight works but no fly pose (hence R6FlightPose).
- ⚠️ RIG MISMATCH: the LIVE player character is **R15** in-game (UpperTorso/LowerTorso etc), but all the kit-avatar/dummy/armor work is R6. Confirm with the user which the game should be - R6FlightPose only works on R6 characters.

## Audio pass
- `ReplicatedStorage.SoundManager.SFX` now holds working IDs (all verified loading): Click 87437544236708, Roll 1633067850, Whoosh 9126229255, Equip 165970019, Claim/Unlock 93529351909119 (coin), Success 83905358972606, Rare 134464238316794, Hit 96359585058783, KO 79476956608476, Beep 7743999789, Victory 3454671965, Splash 126105529228330. SoundManager:playSFX(name, vol) already exists and scales by the player's GameVolume attribute.
- NOTE: the OLD Claim/Unlock id 2722325253 was BROKEN ('Asset type does not match requested type') - replaced with the coin sound 93529351909119.
- Wired: RoundUILocalScript plays Beep on countdown, Success on GO, Whoosh on FIGHT, Rare on sudden death, KO on eliminations, Splash on water deaths, Unlock on item received, Victory on win. RollUI.Builder plays Roll on roll start + a rarity-scaled reveal chime (Claim/Success/Rare by rank). HitMarker plays Hit when the local player takes damage. ShopController/BattlePassUI/BlessingsGUI already had Click/Claim/Equip.
- GOTCHA: audio does NOT load in Edit mode or reliably in the execute_luau sandbox (IsLoaded stays false / TimeLength 0). Verify audio by playing in a normal client and watching the Output log for 'Failed to load sound'.

## Fast Roll / Auto Roll gamepass
- Roll reel timings: normal roll = 3.5s, fast roll = 1.5s (spinReel dur).
- Fast Roll + Auto Roll are GATED behind the `FastRoll` game pass. `ShopProducts.GamePasses.FastRoll = {gamepassId = <gamepass id>, price = 199, pass = "FastRoll"}` (gamepassId 0 = disabled; user must create the pass on the dashboard and set the id). Ownership is the player attribute `Pass_FastRoll` (DataManager verifyGamePasses auto-checks it on join since it iterates ShopProducts.GamePasses). RollUI shows a 🔒 LockIcon on both buttons until owned; clicking when locked prompts the purchase (MarketplaceService:PromptGamePassPurchase).
- FastRoll is ALSO purchasable in the Shop: `ShopCatalog.Items.FastRoll` (900 coins, type='pass', pass='FastRoll') + a 4th card in ShopController's PASSES (id='FastRoll', color=P.Blue, robux=ROBUX.FastRoll). PassGrid CellSize changed from 0.32 to 0.235 for 4 columns. Cash purchase goes through ShopPurchaseHandler (handles type='pass' generically); Robux through PromptGamePassPurchase.
- To add more passes: add to ShopProducts.GamePasses + ShopCatalog.Items + a ShopController PASSES card. They auto-verify on join + auto-register in the receipt handler.

## Bug fixes (audit session)
- FIXED: dead BOTS piled up as ragdolls during a round (seen: 8 corpses at once cluttering the arena). RoundSystem.removeParticipant now destroys bot models 2.5s after death (players unaffected). NOTE: dead bots are cleared at round end by BotManager:clearBots() too.
- NOT a bug (intentional): during rounds RoundSystem sets EVERY participant's Humanoid MaxHealth/Health to 1e9 (line ~323). This is by design - players only die by falling/drowning, never by damage. It resets to 100 on respawn (BotManager sets bots to 100; players get a fresh character).
- Removed leftover test models from Workspace root (KitSkin_Kangaroo, Kangaroo_Lib4) - they were the only unanchored physics parts in the place.
- Removed 2 dead Workspace 'Lighting' folders + 8 duplicate Sky objects in the Lighting service.
- All 156 scripts compile clean; console clean over multiple full rounds.

## Performance / lag notes
- Removed 10 stray loose models at the Workspace ROOT (6 AI kangaroo generation attempts, Kangaroo_Import, model_download, and the `watertight` AI mesh test). LATER (user request): deleted ALL remaining kangaroo models + AI clutter, keeping only the newly built `Kangaroo_R6_Blocky`. Removed: `Kangaroo` (ProceduralModel), `Kangaroo_R6` (old rigged R6), `KitAvatars_Preview.KANGAROO_KIT_R6`, and two stray AI Seraph generations. Workspace root now = intentional folders (LobbyHub/Arena/LeaderboardHub/Bots/OceanMeshFolder/OceanWavesFolder/Lighting/Terrain/Camera/KitAvatarShowcase) + `Kangaroo_R6_Blocky`. NOTE: KitAvatars_Preview is now EMPTY.

## The working R6 blessing-model method (SOLVED)
- ROOT CAUSE of 'models keep vanishing': a rig built with execute_luau was never given `.Parent = workspace` (only PivotTo was called) -> it got garbage-collected every time. ALWAYS set model.Parent. (Verified: a marker Part DID persist, so the session was fine - it was my bug.)
- BEST TOOL for R6 characters: `generate_procedural_model` (builds REAL Roblox primitive blocks - box torso/head/limbs) beats `generate_mesh` (neural generator, always makes rounded organic blobs even when prompted 'blocky/R6'). generate_mesh can segment into 6 named parts but proportions come out organic; do not use it for R6.
- Rigging recipe: get the procedural model's named mains (BodyMain/TorsoMain, HeadMain, Left/RightArmMain, Left/RightLegMain), rename to Torso/Head/Left Arm/Right Arm/Left Leg/Right Leg, weld all detail parts (eyes/ears/snout/tail/feet/belly) to their nearest main, add invisible HumanoidRootPart, create the 6 standard R6 Motor6D joints (RootJoint/Neck/Left Shoulder/Right Shoulder/Left Hip/Right Hip) with C0/C1 from the joint world position, add Humanoid RigType=R6, set PrimaryPart=HumanoidRootPart, SET model.Parent=workspace.
- Current result: `Workspace.Kangaroo_R6_Final` (17 parts, verified R6) built from a generate_procedural_model kangaroo.
- THE PROBLEM: AI mesh gen (generate_mesh/generate_procedural_model) makes organic blobs; it will NOT produce true R6 geometry even when prompted 'blocky / NOT R15'. It segments into 6 named parts fine (head/torso/L-arm/R-arm/L-leg/R-leg) but the proportions come out rounded (e.g. torso 1.4x2.7x2.6, legs 0.66x1.25).
- THE FIX THAT WORKS: build the R6 rig directly with execute_luau primitives - exact R6 sizes (HumanoidRootPart 2x2x1, Torso 2x2x1, Head 2x1x1, arms/legs 1x2x1), Humanoid RigType=R6, and the 6 standard Motor6D joints (RootJoint, Neck, Left/Right Shoulder, Left/Right Hip) with proper C0/C1. Then weld blocky detail parts (ears/muzzle/belly/tail/feet) to the body parts. This GUARANTEES R6 and is animatable. Optional: AI re-texture AFTER the shape exists.
- `Kangaroo_R6_Blocky` (at ~0,8,100) is the first success: 22 parts, verified Humanoid RigType=R6 + all 6 Motor6D joints + exact R6 part sizes. Flat-colored blocky parts (no baked texture yet). NOTE: the game's water surface is ~Y=-4, so none of that clutter was ever actually 'in the water' - it was floating at Y 0-16.
- Found and removed 420 stray `Explosion` instances that were SAVED in Workspace (no script created them — leftover manual test spam). They were a real client-lag source. If the place ever feels laggy again, check `Workspace` for stray Explosion/part spam.
- `StarterGui.WaterSplashEffect` had TWO duplicated per-frame Heartbeat loops animating 25 glass OceanTile parts that are now invisible — removed both (was pure wasted per-frame work).

## Decisions & gotchas
- CLIENT-OWNED CHARACTER: a player's character physics is owned by that client, so a SERVER script CANNOT hold its velocity (AssemblyLinearVelocity writes get overridden instantly). Server-side velocity control must use a BodyMover (BodyPosition/BodyVelocity) — that's why air-walk works. Client scripts CAN set AssemblyLinearVelocity directly.
- Aeolus slow-fall is a CLIENT script (`StarterPlayer.StarterCharacterScripts.AeolusFall`), NOT server-side, for the reason above. Phoenix revive IS server-side (it teleports, doesn't fight physics).
- A ModuleScript placed in ServerScriptService does NOTHING on its own — it only runs when required. For a self-running system use a Script (this bit PassiveKits for a while).
- StarterPlayer.StarterCharacterScripts has Capabilities — you CANNOT reparent/Instance.new into it via execute_luau. Create scripts there with multi_edit.
- Do NOT write Lighting.Technology via Luau.
- GOTCHA: `Model:GetBoundingBox()` is PIVOT-ALIGNED (size doesn't change when you rotate). For a world-aligned box, compute from all 8 corners of every BasePart.
- Cloning a Tool into a ViewportFrame via execute_luau fails if the clone includes its LocalScript. Build a fresh Model and clone only BaseParts.
- GOTCHA: when centering a UICorner Frame, set BOTH Position=UDim2.new(0.5,0,..) AND AnchorPoint=Vector2.new(0.5,0).
- multi_edit old_string must match byte-for-byte; read first.

## Conventions (renames)
- PLAYER-FACING LABEL = "Blessings" (NOT "Classes"/"Kits"). Only display text was renamed; all other internal identifiers (KitManager, SelectKit/UseKitAbility remotes, CurrentKit/KitUseCount_ attributes, FullKitList/KitAdded) are UNCHANGED. The ScreenGui was also RENAMED ClassesGUI -> BlessingsGUI (2 refs updated: LobbyHUDVisibility POPUPS list + the HUD OpenClasses button script). Renamed strings live in: BlessingsGUI.Builder header("Blessings")+equip btn("EQUIP BLESSING")+Seraph desc, IndexGUI("Best Blessing"/"Top 3 Blessings"), RollUI Seraph desc, InventoryUISetup/PotionsClient/PotionManager potion desc("CELESTIAL blessing"), BattlePassUI("5 Blessings"/"RARE Blessing"), HUD Classes icon label (set on the live label under the IconPanel frame whose Icon has OpenClasses).
## User preferences
- Likes clean, minimal, transparent UIs; angled 3D item thumbnails.
- Wants bold, harmonious "pro game" UIs; frustrated by washed-out/AI-slop looks. Open to a given hex palette.

## Open questions / TODO
- Set BattlePassData.PremiumGamePassId to the real Battle Pass gamepass ID.
- Set real Robux IDs in ShopProducts (currently 0).
- Migrate the Shop to the restrained BP style so both screens match. [DONE - ShopController is now v21 in the BP restrained style]
]==]
````

## s0292-part-1

Path: `ServerStorage/ShopCodes.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `1f06c83905a919a2e0ca4f7f45a7f4389c637186e55d87f02d28d1bd00577b98`.

````lua
-- ShopCodes (Tab, Oct 2026): redeemable codes. Server-only (ServerStorage), so players can't read the list.
-- Add a code: CODE = { cash = N } and/or { rolls = N } and/or { potions = { { id = "PotionId", amount = N, label = "Display Name" } } }.
-- Codes are case-insensitive. Each player can redeem each code once (stored in their saved data as RedeemedCodes).
-- Set active = false to retire a code.
return {
	RELEASE = { cash = 500, rolls = 50, potions = { { id = "LegendaryLuckPotion", amount = 1, label = "Legendary Potion" } }, active = true },
}
````

## s0293-part-1

Path: `ServerStorage/StarCode/Memory.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `6149173f5e133209c2a7a14ce173bff045cd2c91f119fb161c47dc5336ce7eee`.

````lua
return [==[
# Project memory
## Overview
Round-based Roblox arena game (King-of-the-hill style, players spawn on pillars in Workspace.Arena.OuterN, get random items every 10s, water rises during sudden death). Round loop lives in ServerScriptService.RoundSystem. Test mode allows solo rounds (TEST_MODE=true, MIN_PLAYERS=1).

## Where things live
- Item Tool templates: ServerStorage.Items — 11 tools total. Original 7: Wind Blower, Speed Boost, Freeze Sniper, Swapper, Shield, Grapple Hook, Magnet Pull. New 4: Bomb Launcher, Bounce Trap, Laser Sword, Black Hole. All handles are now MeshParts (AI-generated) — keep Name="Handle", CanCollide=true, Massless=true.
- Item preview meshes: ReplicatedStorage.ItemPreviews — 11 MeshParts (WindBlower, FreezeSniper, SpeedBoost, Pull, Grapple, Swap, Shield, BombLauncher, BounceTrap, LaserSword, BlackHole). Used by the InventoryUI hotbar as ViewportFrame icons.
- Item logic (server): ServerScriptService.ItemHandler (listens to UseItem RemoteEvent). Handles itemName strings: WindBlower, FreezeSniper, SpeedBoost, Pull, Grapple, Swap, Shield, BombLauncher (physics bomb + explosion knockback), BounceTrap (bounce pad flings players up), LaserSword (frontal cone damage + knockback), BlackHole (suction orb pulls players).
- HUD icons: StarterGui.HUD.Icons (Frame with UIGridLayout, 2 columns, 70x70 cells, 10px padding). Icons use LayoutOrder 1..6 (Cash/Invite/Index/Shop/Roll/Settings). Every IconPanel is literally named "IconPanel" (6 duplicates), and the button child is either "Icon" or (for LayoutOrder 6) "SettingsIcon" - because of the duplicate names, dot-paths like StarterGui.HUD.Icons.IconPanel.X resolve to the FIRST match, so always iterate panels and match by LayoutOrder / child name. Each button has an IconLabel (TextLabel, AnchorPoint 0.5,1, Position {0.5,0},{1,-2}, Size {1.2,0},{0.28,0}, Font GothamBold, TextScaled, white text) with a black UIStroke (thickness 3, Contextual, Round) for the caption under the icon.
- Settings GUI: imported ScreenGui at StarterGui.SettingsGUI (Enabled=false, ResetOnSpawn=false, DisplayOrder=200, ZIndexBehavior=Sibling). LocalScript StarterGui.HUD.Icons.IconPanel.SettingsIcon.OpenSettings toggles it on click via playerGui:FindFirstChild("SettingsGUI").Enabled.
- Inventory hotbar: StarterGui.InventoryUI (ScreenGui). Bottom-center Hotbar Frame with UIListLayout (AutomaticSize.X centered). Uses HotbarController LocalScript that watches Backpack+Character and renders one 68x68 slot per Tool with a ViewportFrame showing the ItemPreviews mesh (spinning), themed UIStroke color per item, slot number, and item name. HideDefaultBackpack LocalScript disables Roblox's default CoreGui backpack. HotbarTitle label sits above the bar.
- Round UI: StarterGui.RoundUILocalScript (countdown, water bar, kill feed etc.). Listens on ReplicatedStorage.RoundUIEvent RemoteEvent.
- Shop / DailyRewards / BrainrotUI live under StarterGui as separate ScreenGuis.

## Conventions
- Item internal names (used by ItemHandler) differ from Tool display names: WindBlower->Wind Blower, FreezeSniper->Freeze Sniper, SpeedBoost->Speed Boost, Pull->Magnet Pull, Grapple->Grapple Hook, Swap->Swapper, Shield->Shield.
- Tool.RequiresHandle is default true; Handles currently plain 1x2x1 Parts (blue). Replacing handles with MeshParts requires keeping the Part name `Handle`.
- ScreenGuis use ZIndexBehavior.Sibling and IgnoreGuiInset=true.
- Icons in HUD.Icons use Size {1,0},{1,0} + Fit + UIScale for visual tuning.

## Key systems
- RoundSystem loop: intermission -> teleport to platforms -> freeze -> 3-2-1 -> fight -> item drops every 10s -> 60s timer -> sudden death (water rises).
- ItemHandler dispatches on the itemName that the client fires; client scripts inside each Tool must fire the matching string.
- KitManager (require in RoundSystem) handles player kit selection via ReplicatedStorage.SelectKit.

## Decisions & gotchas
- To swap a Tool Handle to a MeshPart, must keep Name="Handle", CanCollide=true (or set via Tool), and re-weld nothing (Tool auto-welds to hand).
- ReplicatedStorage.ItemPreviews meshes are anchored/positioned in the workspace as showcase pieces — check before repositioning.

## User preferences
- Wants polished, appealing, iconic mesh art for gameplay items.
- Prefers proactive completion of long tasks without pausing for confirmations.
- Prefers colorful themed UI (per-item accent colors on hotbar slots).

## Open questions / TODO
- (done) Custom meshes for all round items.
- (done) Inventory hotbar with mesh-preview icons.
- (done) 4 new items with meshes + server logic (Bomb Launcher, Bounce Trap, Laser Sword, Black Hole).
]==]
````

## s0294-part-1

Path: `ServerStorage/ZeroScript/Memory.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `ae5784416eb881011a24ae0dbbc31a239876ab0b5f124feb1c1f902b916e0edc`.

````lua
return [==[
# Project memory
## Overview
Battle royale / Arena game with Kits (classes) and a Battle Pass system.
## Where things live
- UI: StarterGui (InventoryUI, BattlePassUI)
- Events: ReplicatedStorage (SelectKit, InventoryUpdate)
## Conventions
## Soft Fantasy Palette & Vide UI Polish Overhaul
- **Master Palette Source (`ReplicatedStorage.ThemeModule`)**: Updated with soft pastel palette (Ivory `RGB: 245, 243, 238`, Deep Navy `RGB: 30, 38, 55`, Soft Peach/Coral/Lavender/Teal/Sage gradients, Antique Gold `RGB: 210, 170, 85`).
- **Typography**: Single font rule enforced project-wide (`Enum.Font.FredokaOne`) via `StarterGui.FontEnforcer`.
- **Vide-Powered UI Animations (`StarterGui.UIPolishVide`)**: Utilizes `ReplicatedStorage.Vide` (`source` and `spring` inside `vide.root` effects) for zero-lag smooth currency counter interpolations and bouncy spring scale button animations.
- **Visual Restyle**: Processed 43 UIStrokes & UICorners across StarterGui to match deep navy strokes (`30, 38, 55`) and clean 12–20px rounded corners.

## Modern UI Overhaul (Pet Sim & Blade Ball Aesthetic)
- **Exclusive Shop (`StarterGui.ShopGui.ShopController`)**: White window frame, 5px dark border, vibrant sunset gradient header (orange/pink/purple) with rotating sunburst rays, floating 3D basket icon, live Coins & Rolls currency pills, categorized card rows (⭐ Permanent Passes, 🎲 Roll Bundles), bouncy 3D buy buttons with Robux badges (rbxassetid://11560341841) and smooth back-easing scale animations.
- **Classes & Kits GUI (`StarterGui.ClassesGUI.Builder`)**: Two-panel modern layout. Left side has sleek scrollable cards with class rarity badges, equipped state pills, and left-edge rarity accent bars. Right side is an animated hero detail card with glowing sunburst, oversized class emoji, bold name/description, and a prominent 3D EQUIP CLASS button.
- **Battle Pass UI (`StarterGui.BattlePassUI.Builder`)**: Clean blue & white themed battle pass. White window with blue gradient header bar. White cards on light blue track background. Blue gradient buttons (BUY BATTLE PASS, CLAIM). Blue featured Chronos panel with pulsing blue glow and floating hourglass. Navy close button. All text is navy/deep blue on white or white on blue. No gold/red/cream - strictly blues and whites. Mouse-wheel AND touch-drag scrolling. 25 tiers with Free (white cards) and Premium (off-white cards) tracks. Each card shows item name text.
- **Inventory GUI (`StarterGui.InventoryGUI.InventoryUISetup`)**: Two dedicated tabs — GEAR (default, shows only the 11 tools currently equipped in Backpack/Character) and POTIONS (live potion counts from ReplicatedStorage.PotionUpdate, each with a USE button). No Kit Classes tab; kits are browsed/equipped in ClassesGUI only. Close button bug fixed (was hanging on a duplicated tween).
- **Settings GUI (`StarterGui.SettingsGUI`)**: Rounded window container with dark borders, themed category pills, and smooth bouncy close button. Section labels and main title use dark navy (25,32,50) on white with NO stroke; toggle/button text stays white on dark with 2-3px contextual dark stroke.
- **HUD (`StarterGui.HUD`)**: Standardized 16px corner radius, 3px dark strokes, FredokaOne font across all icon panel labels and currency counters.

## Design system (Pet Sim vibe)
- Shared theme module: game.ReplicatedStorage.ThemeModule (ModuleScript). Provides candy palette, gradients, corner/stroke/textStroke/gradient helpers, gloss, sunburst, bob, shine, popIn, animateButton, makeWindow/makeHeader/makeCloseButton. Use this for ALL new GUI work so every screen matches.
- Main popup GUIs (BattlePass, Shop, Classes, Inventory) now use a warm candy gradient backdrop (orange→pink→purple at 120deg) with floating ✨ sparkle labels tweening around.
- Critical gotcha: NEVER shrink a button scale below 0.96 on MouseButton1Down, or the hitbox shrinks and clicks near the edge fail.
- Critical gotcha: the InventoryGUI close button used to create TWO tweens and wait on the second (never played), which froze the script and made the X button dead. Always create ONE tween and wait on THAT instance.
- BattlePass claim button: 108x40, FredokaOne, TextScaled with UITextSizeConstraint Max 16 Min 8, so CLAIM! always fits centered.
- BattlePassUI polish pass: Bedwars-style tier track done — Free row top (Y=0), Premium row bottom (Y=252), central connector line + 30x30 numbered node per level column (150x452 col frames in an AutomaticCanvasSize XY ScrollingFrame). Claimable cards turn green (header+stroke+chip), locked premium shows 🔒 tag, current level card has pulsing gold UIStroke. Cards: 150x200, tier header bar 26px, icon area, name, FREE/PREMIUM tag at Y-32, chip at bottom.
- CRITICAL UIGradient gotcha: a UIGradient inside a TextButton/TextLabel TINTS ITS OWN TEXT, making white text unreadable on colored buttons. Fix pattern: keep button text empty/ignored and overlay a separate child TextLabel (ZIndex higher) with the real text. Applied to buyBtn/buyLbl, giftBtn/giftLbl, claimAllBtn/ClaimAllLbl, and claim chips (ChipLbl). When chip state changes to claimed, destroy the ChipLbl child so the claimed styling shows.
- Rarity band on reel tiles (RollUI Builder makeReelItem): ClipsDescendants does NOT clip to a rounded UICorner - it clips to a plain rect, so a square band showed under the rounded tile. Correct fix (BAND_H=24, R=10): extend the band by R (Size UDim2.new(1,0,0,BAND_H+R), Position UDim2.new(0,0,1,-(BAND_H+R))), give the band its own UICorner(R) so its bottom corners match the tile, then add a REEL_TILE-colored 'BandTopCover' Frame (Size UDim2.new(1,0,0,R), Position UDim2.new(0,0,1,-(BAND_H+R)), ZIndex 11) over the band's rounded TOP corners so only the bottom reads rounded. Works for rainbow/image/color bands alike.
- RollUI reel marker: the gold MarkerGlow ImageLabel (fading gold outline on the roll line) was REMOVED at user request; only the solid Marker line remains. markerPulse no longer references markerGlow.

## Typography consistency pass (2026-08-29)
- All text in the game now uses only FredokaOne (titles, buttons, headers, descriptions, HUD labels, floating text, damage numbers, loading tips). No Gotham/LuckiestGuy/SourceSans. A runtime FontEnforcer LocalScript in StarterGui also force-sets every text descendant to FredokaOne and resets new text.
- Fixed SettingsGUI dark-text-with-white-stroke issue: section labels + main title are now navy (25,32,50) on white with no stroke.
- RollUI Builder: changed all LuckiestGuy titles and GothamBold buttons to FredokaOne.
- QuestsGUI Builder: default scaledLabel font changed from GothamBold to FredokaOne.
- SpectateGUI: TargetName/PrevBtn/NextBtn/ExitBtn now FredokaOne; Main border is 4px dark (18,22,36); Status/TargetName backgrounds transparent; ExitBtn corner 8px.

## Round GUIs & Match HUD Rework
- Location: StarterGui.RoundUILocalScript (LocalScript)
- Design: Consistent Pet Simulator / Blade Ball design with:
  - Intermission/Starting Header card with rotating sunburst rays, gradient header, and bouncing animated Skip button.
  - In-match top HUD pill cards for ⏱️ Timer (pulse animations on low time) and 👥 Alive counter (punch scaling on eliminations).
  - Center dramatic popups for countdown 3-2-1-GO, FIGHT!, SUDDEN DEATH!, and WATER IS RISING! with sunburst rays.
  - Top-right kill & water drowning feed toasts with badge icons and auto-fading.
  - Bottom capsule water level progress bar with cyan/blue gradient.
  - Grand Victory / Winner modal with winner showcase, 3 reward cards (+1 Win, +100 Coins, +250 BP XP), and bouncy AWESOME! button.
- Cleaned up duplicate/deprecated StarterGui.PlayersLeft and StarterGui.FloatingRoundText scripts.

## Key systems
- AntiCheat: ServerScriptService.AntiCheat (ModuleScript) — central validation/rate limiting for all server remotes. Use AntiCheat:isSane(player) and AntiCheat:rateLimit(player, action, maxUses, window) at the top of remote handlers.
- ServerUtil: ServerScriptService.ServerUtil (ModuleScript) — shared helpers for coins/wins/attributes/alive character. Use instead of duplicating leaderstats/attribute boilerplate.
## Economy & shop
- ServerScriptService.ShopCatalog (ModuleScript): defines shop items with coin prices. Items: VIPPass (1000), DoubleCoins (800), SuperLuck (1200), Rolls25 (300), Rolls100 (1000). Coin-buying-coins removed as exploit.
- ServerScriptService.ShopPurchaseHandler (Script): handles ReplicatedStorage.ShopPurchase remote. Deducts coins, grants rolls/passes. Passes stored as Pass_<Name> attributes.
- Passes persisted in DataManager under `passes` table: VIPPass (+50% coins), DoubleCoins (2x coins), SuperLuck (+50% Mythic/Celestial roll weight).
- CoinHandler and RoundSystem apply pass multipliers to elim/win coin rewards. KitHandler applies SuperLuck to roll weights.
- Shop GUI (StarterGui.ShopGui.ShopController) fires ShopPurchase remote with item IDs; prices in Coins (🪙), not Robux.

## MAJOR EXPANSION 2026-11-14 (Tab ran the project ~2 months; memory was stale)
- Scale now: ~128 ServerScriptService scripts (was ~45), 17/17 kits have R6 rigs (was 2), 61 BoolValue feature flags in ReplicatedStorage, ItemSystem with ExtraDefs factory modules.
- KIT RIGS COMPLETE: ServerStorage.KitRigs has all 17 (Tank, Kangaroo, Keyboard Warrior, Swimmer, Sloth, Infinity, Phantom, Necromancer, Seraph, Hot Potato, Berserker, Flash, Judas, Chronos, Web Shooter, Phoenix, Builderman), each 6-8 skins + R6 humanoid. KitManager.Kits has 18 entries.
- FEATURE FLAGS: dozens of BoolValue flags in ReplicatedStorage gate features (ClosingPillars, RoundStartV2, BalanceNov10, ShieldBarrierNov12, AnimsNov11, ItemModelsNov12, GuiLayoutNov11, KnockFeelNov12...). Flags currently FALSE: ClosingPillars, PerfProbeLog, GuiLayoutProbe, BlurProbe, PerfProbeAblate, PrelaunchDevToolsNov13, GuiCenterNov11. NOTE: ClosingPillars flag is false but its script logged 'closing pillars ON' - verify actual gate.
- ITEM SCRIPTS ARE **NOT** DUPLICATES (verified 2026-11-14 - do NOT delete/merge blindly): ItemPace5s (extra item 5s before each RoundSystem give); PillarItemsNov9Server + PillarItemsB1Server (Nov9 base set + B1 batch); PillarItems11AServer/B/C/D (ITEM REHAUL groups A=hits B=movement/recovery C=traps/defence D=unique-mechanic items); PillarItemsNov12Server (steering candidate); ItemModelsNov11 + ItemModelsNov12 (MODEL SWITCHES: each Tool in ServerStorage.Items holds Handle + MeshPart N11Mesh/N12Mesh; old looks kept in ServerStorage.ItemModelsNov12_Old); ItemShelfNov12 (prunes pillar items to the owner's keep-list). 22 tools in ServerStorage.Items.
- ITEM DEFS MODULES (ReplicatedStorage.ItemSystem.ExtraDefs_*) are FACTORY FUNCTIONS that take a shared Defs table and merge in (they set Defs.Rehaul11AOrder etc.). Calling them with no args FAILS - that is expected, NOT a bug. Their real caller is LabItemsServer which builds Defs. Cannot be tested in Edit mode because they depend on runtime _G.SOPLabItems / _G.SOPItemsNov9 globals set up at play start.
- PURCHASEHANDLER IS DEAD/ORPHANED (2026-11-14): disabled=true, and NOTHING fires its PurchaseTrail remote (grep found only the handler + memory). Trails/kill effects (RainbowTrail, FireTrail, GalaxyTrail, ExplosionEffect...) are unreachable. ShopPurchaseHandler (different script) is ENABLED and handles shop coins. Decision pending with user.
- LikeForRewardServer disabled INTENTIONALLY: ServerStorage.SOPv239_Removed.RewardsView_v238 documents that v224 removed the LIKE step (Roblox has no way to verify a like and rewarding likes breaks rules); folded into ServerScriptService.InviteRewards (+10 rolls, 24h, group check). Leave disabled.
- ASSET 'FAILED TO LOAD' CONSOLE LINES ARE A FALSE ALARM: ContentProvider:GetAssetFetchStatus returning None just means 'not fetched this session'. Preloading the same IDs returns Success. Do not 'fix' missing assets based on those lines.
- screen_capture returns BLACK 3D views in this project (GUI renders fine) - known quirk, not a game bug. Use inspect_instance/execute_luau property reads instead of visuals.
- New runtime systems seen in console: Nov9Client, ClosingPillars, ShieldBarrierClient, R11C/R11D (bot abilities: big gust, rolling log, duck/decoy), SOPPerfProbeSrv, ClientErrorLogBoot.

## SECURITY / REMOTE AUDIT (2026-11-14)
- Scanned every script with OnServerEvent for AntiCheat usage. 12 had no AntiCheat: SpectateFocus, MovementItemsServer, SOPBlessingCutsceneServer, PillarExtrasServer, ClosingPillars, SOPAnalytics, BlessingPreviewSetup, SOPTutorialServer, PillarItemsNov9Server, PillarItemsNov12Server, PillarItems11BServer, SeraphFlightServer.
- ALL VERIFIED SAFE on inspection: MovementItemsServer (own bonk flood guard 0.1s + item preamble gating), SeraphFlightServer (own `rate()` 12/s + flying/meter/InRound gates), SOPBlessingCutsceneServer (own rigAsk limiter 12 per 10s + isAvatar whitelist), BlessingPreviewSetup (own `sent[player]` dedupe + name length/type validation, only clones a KitRig to PlayerGui), SpectateFocus/PillarExtras/SOPAnalytics/PillarItemsNov9/Nov12/11B all have their own limiters or os.clock() throttles.
- ClosingPillars + SOPTutorialServer have no remote limiter but are creator-gated (CREATOR_ID/ALLOW_NAMES) - low risk.
- WELL-HARDENED (verified): DataManager SettingsUpdate (whitelist SAVED_SETTINGS + type check + rateLimit 30/10 + DataLoaded gate), ShopPurchaseHandler (server-side prices, qty NaN/inf/floor clamps, PaidRandom policy gate), ItemHandler ItemAction (isSane + rateLimit 14/1 + type gates + InRound/RoundFrozen gates), KitAbilityHandler UseKitAbility (isSane + rateLimit 8/1 + NaN position check + range check + stasis gates), IndexMilestoneHandler (ownedCount check + mark-before-grant).
- InviteRewards: the `invite` step attribute is client-set but does NOT gate the 10-roll claim (only group + favorite do), so it is not exploitable - left as-is.
- ClosingPillars flag 'false in Edit but ON at runtime' is BY DESIGN: ClosingPillars script line ~56 forces flag.Value = true at server start (Nov 8 fix for a stuck-false saved value). Not a bug.
- ClientErrorLog module CANNOT be inspected from edit mode (my execute_luau runs in plugin context; OnServerEvent errors there). Its buffer is only readable during an actual playtest. Reading it requires the user to play.

## Decisions & gotchas
- BARRIER SIGN RENDER FIX (2026-10-09): user reported 'two sides of the red icon barrier missing'. Wall_E's BarrierSigns SurfaceGui was CORRUPTED - byte-identical config to the working walls (same 112 ImageLabels, same Face=Left, same settings) but it rendered NOTHING from inside the arena (it only showed from outside). Fix: destroyed Wall_E.BarrierSigns and re-cloned it from the working Wall_W.BarrierSigns, set Face=Left. If a barrier side ever renders blank again with identical settings, the SurfaceGui instance is corrupt - rebuild it by cloning a working sibling's SurfaceGui.
- BUG FIXES (2026-10-09): (1) SpectateGUI.SpectateController used Enum.KeyCode.LeftArrow/RightArrow/UpArrow/DownArrow which DON'T EXIST -> live error on spectate; fixed to Left/Right/Up/Down. (2) KitMorph.unequip called player:LoadCharacter() unconditionally -> 'can only be called when Player is in the world' errors when a player left mid-morph; now bails if not player.Parent and wraps LoadCharacter in pcall.
- INTENTIONALLY-DISABLED SCRIPTS (do NOT blindly re-enable, verified 2026-10-09): ServerScriptService.SpectatorHandler (older server spectate system firing SpectateEvent; the ACTIVE one is StarterGui.SpectateGUI.SpectateController, client-side/self-contained - running both conflicts). ServerScriptService.VisualPolish (builds Workspace.PolishClouds which no longer exist; sky now uses Workspace.Terrain.Clouds instead - superseded). StarterPlayer.StarterPlayerScripts.CharacterHighlight (disabled at user request - black avatar outlines). StarterGui.MobileControls (unknown, left as-is).
- STRAY Workspace.tankr6-v6: 6 loose MeshParts, the RAW import the Tank rig was built from. NOT referenced by any script; the live Tank blessing rig is ServerStorage.KitRigs.Tank (KitMorph clones from there). Safe to delete but left pending user confirmation.
- SHADOWS MINIMIZED (2026-10-09, user request 'too dark'): Lighting.GlobalShadows set FALSE (was true), ShadowSoftness 0.5->0.7, Ambient (135,130,140)->(150,148,158), OutdoorAmbient (165,155,158)->(172,168,178). If it's too flat now, tune Brightness/ExposureCompensation.
- BLACK AVATAR OUTLINES REMOVED (2026-10-09, user request): StarterPlayer.StarterPlayerScripts.CharacterHighlight drew a black Highlight (FillTransparency 0.8, OutlineColor black, Occluded) on every player's character + tools. Set its `Disabled = true` (kept, not deleted) and removed stray OutlineTag highlights. Re-enable by setting Disabled=false if wanted back.
- LIGHTING BRIGHTENED AGAIN (2026-10-09, user asked 'brighten avatar even more' - skin Color was already max white so lifted lighting instead): Brightness 2->3, ExposureCompensation -0.15->+0.15, EnvironmentDiffuseScale 0.4->0.7, EnvironmentSpecularScale 0.3->0.4, Atmosphere Density 0.18->0.1 Haze 0.15->0.05, MainColor ColorCorrection Brightness +0.05. This is a BIG overall-scene lift - if it looks washed out, pull Brightness/Exposure back down.
- KIT AVATAR SKINS BRIGHTENED (2026-10-09, user request 'Tank too dark'): the Skin_<part> MeshParts on the kit rigs shipped with a grey Color (0.639,0.635,0.647) that MULTIPLIED the textures and darkened them. Set Skin_* Color = white (255,255,255) + Material SmoothPlastic on BOTH Tank and Kangaroo rigs (all 6 skins each). New kit rigs should have white skin Color or they'll look dark.
- WATER LOOK TUNING (2026-10-08): after dropping WaterReflectance to 0.08 to kill the barrier-reflection seam, the water looked flat/dead. Re-tuned to a balance: WaterColor (12,110,200), WaterTransparency 0.3, WaterReflectance 0.28, WaterWaveSize 0.35, WaterWaveSpeed 8. NOTE: my screen_capture is returning BLACK 3D views in this session (GUI renders fine) - likely a capture/camera quirk, NOT a real game problem (the user can see their game normally). Don't chase a black capture as if it were a game bug.
- WATER SEAM FIXED (2026-10-08): the rectangular 'uneven surface / cut' line on the ocean was the terrain water REFLECTING the invisible barrier walls (a 710x710 rectangle matching the arena footprint). Terrain WaterReflectance was 0.6. FIX: lowered Terrain.WaterReflectance to 0.08 - the reflection (and the seam) disappears. (Also fully refilled the whole terrain with one uniform Water block and set barrier walls CastShadow=false along the way, but the reflectance was the real cause.) If the seam ever returns, check WaterReflectance first.
- TANK AVATAR RIG (2026-10-05, asset 121878834259130): same recipe as Kangaroo. VERIFIED: all 6 MeshParts import at canonical R6 positions WITH identity rotation facing -Z (LookVector 0,0,-1) - so NO 180 flip needed (unlike Kangaroo v6 which faced +Z). Built ServerStorage.KitRigs.Tank: 6 canonical R6 body parts (invisible) + standard R6 Motor6Ds + skins welded (Skin_<part>), Humanoid R6 HipHeight 0, Animator + Animate. VERIFIED live: morphed into the Tank, JumpPower 46 (Tank's -4 penalty applied). IMPORTANT: different kit meshes may import facing +Z or -Z - ALWAYS check the Torso's LookVector at import before deciding whether to flip the skins 180.
- TANK AVATAR RIG (2026-10-05, asset 121878834259130): same recipe as Kangaroo. VERIFIED: all 6 MeshParts import at canonical R6 positions WITH identity rotation facing -Z (LookVector 0,0,-1) - so NO 180 flip needed (unlike Kangaroo v6 which faced +Z). Built ServerStorage.KitRigs.Tank: 6 canonical R6 body parts (invisible) + standard R6 Motor6Ds + skins welded (Skin_<part>), Humanoid R6 HipHeight 0, Animator + Animate. VERIFIED live: morphed into the Tank, JumpPower 46 (Tank's -4 penalty applied). IMPORTANT: different kit meshes may import facing +Z or -Z - ALWAYS check the Torso's LookVector at import before deciding whether to flip the skins 180.
- LOBBY RAISED (2026-10-05): LobbyHub.MainPlatform moved Y=400 -> 480 (+80) so it sits ABOVE the ArenaBarrier ceiling (Y=450). LobbySpawn moved to Y=482 (on the platform top). If the ceiling is ever raised again, re-check the lobby is still higher.
- BARRIER SIGNS FIXED (2026-10-05): BarrierAlert captured each sign's baseT = current ImageTransparency, but the signs ship at 1 (invisible), so the fade math 1-(1-baseT)*shown = 1 forever - the red barrier visuals could NEVER appear (looked like the barriers were gone). Fixed: baseT is now a fixed 0.15 target. VERIFIED: signs now fade in (transparency drops to ~0.15) when the player is within ~90 studs of a wall.
- WORKSPACE CLEANUP (2026-10-05): removed 4 stray kangaroo test models (kangaroor6-v4, two kangaroor6-v5-1024, kangaroor6-v6), 3 empty dead folders (OceanWavesFolder, PlayerCard, KitAvatarShowcase), 3 stray PostEffects that were sitting directly in Workspace (ColorCorrection, Blur, SunRays - they don't render there), and a stray 'Lighting' folder in Workspace. Remaining workspace children: GrapplingSystem, LobbyHub, Arena, LeaderboardHub, Bots, Terrain, Camera.
- PILLAR SHADOWS lightened (2026-10-05): Ambient -> (135,130,140), OutdoorAmbient -> (165,155,158), ShadowSoftness -> 0.5 (was 0.2, too harsh/dark).
- SKY + SATURATION TWEAK (2026-10-05): MainColor Saturation 0.35 -> 0.25. Added a new Sky to Lighting: 'SunlessBlueSky' (Creator Store asset 591067775 - 'Sunless Blue Sky Skybox', free) - clean even blue with soft clouds, no harsh sun disc, fits the sunny lighting. Replaced the deleted default sky.
- LOOK OVERHAUL #2 (2026-10-05): (1) deleted the Sky (was asset 570557520) so default sky shows; added Workspace.Terrain Clouds (Cover 0.55, Density 0.7, Color 255,255,255). (2) Terrain water: WaterColor(12,84,160), Transparency 0.15, Reflectance 0.6, WaveSize 0.2, WaveSpeed 10; filled a 724x20x724 block of Water at Y-15. NOTE: the ocean was ALREADY real terrain water (surface ~Y-4) - there was NO flat pale-blue Part to replace. (3) recolored all 12 Outer pillar models evenly across the 6-color palette (Coral 255,107,107 / Sunny 255,200,87 / Mint 46,204,143 / Ocean 52,152,219 / Grape 155,89,182 / Pink 255,121,198), Material SmoothPlastic, Reflectance 0; MiddlePillar kept white; each pillar's GoldRing/RingOutline left alone. (4) Lighting Ambient(120,115,125), OutdoorAmbient(150,140,140), MainColor Saturation 0.15 Contrast 0.18, Atmosphere Haze 0.15 Density 0.18. IMPORTANT FINDING: the red 'no' icons in the world are NOT the sky - they are the arena barrier SurfaceGuis (BarrierSigns on the 4 walls + ceiling) using image asset rbxassetid://135836561793492 which FAILS to load. Left untouched (user said don't change anything else).
- LIGHTING OVERHAUL (2026-10-05, Bedwars-style clean/crisp): deleted all old Atmosphere/Bloom/Blur/ColorCorrection/SunRays/DepthOfField, kept Sky. Lighting props: ClockTime=14, GeographicLatitude=35, Brightness=2, ExposureCompensation=-0.15, Ambient=(105,105,115), OutdoorAmbient=(135,135,145), ColorShift_Top=(255,240,215), ColorShift_Bottom=(0,0,0), EnvironmentDiffuseScale=0.4, EnvironmentSpecularScale=0.3, GlobalShadows=true, ShadowSoftness=0.2, FogEnd=100000. Added: Atmosphere (Density 0.22, Offset 0.1, Color 205,220,235, Decay 110,120,135, Glare 0, Haze 0.3), BloomEffect (Intensity 0.35, Size 24, Threshold 1.8), ColorCorrectionEffect 'MainColor' (Contrast 0.12, Saturation 0.25, Tint 255,250,242), SunRaysEffect (Intensity 0.04, Spread 0.6). Terrain: WaterColor(20,140,200), WaterReflectance 0.25, WaterTransparency 0.35, WaterWaveSize 0.12. SCRIPT CHANGES: VisualPolish no longer tweens ClockTime (animateSky emptied) - it still builds/drifts decorative clouds. WaterRisingEffects' ColorCorrection renamed 'WaterRisingColor' -> 'WaterFX'. UnderwaterEffect keeps its own UnderwaterBlur/UnderwaterTint (only active when submerged). SettingsGUI's LowDetailMode still saves/restores Lighting props (that's a user setting, left intact). NOTE: Lighting.Technology CANNOT be set via script (Roblox locks it) - must be set manually in Studio to ShadowMap.
- ARENA CEILING RAISED (2026-10-05): Kangaroo's 1.5x jump made players hit the arena ceiling (Workspace.Arena.ArenaBarrier.Ceiling was at Y=295). Raised ceiling to Y=450 AND extended all 4 walls (Wall_N/S/E/W) to top=450 (bottom stays -80) so there's no gap. Gives +155 studs of headroom.
- KANGAROO JUMP TUNING (2026-10-05): KitManager Kangaroo jumpPowerBonus 28 -> 25 (base JumpPower 50 x 1.5 = 75). KitAbilities Kangaroo 'Super Jump' power 140 -> 175 (1.25x). BUG FIXED: the morph swaps the character AFTER stats are applied, so the new R6 rig was getting DEFAULT stats - KitMorph.equip now re-calls KitManager:applyKit(player) on the new character (task.spawn, pcall). VERIFIED: morphed Kangaroo has JumpPower 75, WalkSpeed 18. NOTE: 'springy' feel not added yet - the humanoid uses UseJumpPower=true (not JumpHeight).
- KITMORPH + StarterCharacterScripts FIX (2026-10-05): the custom BackpackUI hotbar (and Flight, R6FlightPose) live in StarterPlayer.StarterCharacterScripts. Roblox only copies those into a NORMALLY-spawned character - since KitMorph swaps player.Character itself, the morph was skipping them, so the bottom hotbar vanished. FIX: in KitMorph.equip, after cloning the rig, copy every BaseScript from StarterPlayer.StarterCharacterScripts into the new character. VERIFIED: hasBackpackScript=true on the morph, and the hotbar shows when a tool is present (it hides when inventory is empty by design).
- KANGAROO RIG - THE ONE THAT WORKS (2026-10-05, asset 108831936385733 'KangarooV6', inner model 'kangaroor6-v6'). Tab's v6 fixed the mesh export (v5 had a -90deg X rotation baked into every part's node; v6 baked it into the vertices). VERIFIED AT IMPORT: all 6 MeshParts import at identity rotation (LookVector 0,0,1) with pivots at the correct R6 offsets relative to Torso (Head 0,1.5,0; Right Arm 1.5,0,0; Left Arm -1.5,0,0; Right Leg 0.5,-2,0; Left Leg -0.5,-2,0). RECIPE: build the 6 canonical R6 body parts (invisible, Transparency 1, CanCollide false, Massless) at those offsets + invisible HumanoidRootPart; add the standard R6 Motor6Ds (RootJoint/Neck/Left+Right Shoulder/Left+Right Hip with Tab's exact C0/C1); clone each MeshPart as 'Skin_<part>', set skin.CFrame = bodyPart.CFrame, WeldConstraint it (CanCollide false, Massless); Humanoid RigType=R6 HipHeight=0; Animator + clone of R6Template's Animate. GOTCHA: the mesh actually imports facing +Z (LookVector 0,0,1), NOT -Z as Tab's notes said - so each skin needs a 180deg flip (skin.CFrame = skin.CFrame * CFrame.Angles(0,math.pi,0)) to face the R6 forward (-Z). With that, the kangaroo faces correctly in third person and the R6 skeleton drives animation. VERIFIED live: faces right, walks. NO rotation/offset/LookVector hacks needed beyond the single 180 flip.
- ROLL BUTTON = REAL IMAGE (2026-10-05): RollUI's roll button now uses Tab's uploaded button image rbxassetid://122712440547990 (roll_button.png) as an ImageButton via makeTabRoll in RollUI.Builder (ROLL_BUTTON_IMAGE constant). The PNG has the 'ROLL' text baked in, so the button is a plain ImageButton (no Text/TextScaler children). GOTCHA: ImageButton has NO .Text property - any spin.Text = ... on it throws 'Text is not a valid member of ImageButton'; all such lines were removed. Click handler (spin.MouseButton1Click -> performRoll) + animateHover(spin) intact. Tab's split PNGs: roll_base/roll_button/roll_shine/roll_text are meant to be layered (shine sweeps, text swapable); for now only the single button image is used.
- ROLL BUTTON RESTYLE (2026-10-05): replaced RollUI's old gold `spin` button with Tab's blue roll-button style via a new local function `makeTabRoll(parent)` in RollUI.Builder (blue gradient, black outline, cyan top rim, pale+teal lip, diagonal shine stripes, white FredokaOne text with black stroke). CRITICAL: put the 'ROLL' text directly ON the button (b.Text), NOT on child TextLabels - the Framewisp TextScaler overwrote child-label text to '0' even with FW_TextOwn set; button text is safe. spin.Text references replaced from spin.RollText.Text. Click handler (spin.MouseButton1Click -> performRoll) and animateHover(spin) both intact. Tab's standalone test script (was in Workspace, I wrongly moved it to StarterGui -> it rendered everywhere) is backed up at ServerStorage.RollButton_Backup.
- KANGAROO RIG - CURRENT BUILD (2026-10-05): clean R6 skeleton + welded mesh skins. Built from ServerStorage.R6Template (real R6 rig, correct Motor6Ds + Animate, joints UNTOUCHED); its 6 body parts hidden (Transparency 1); 6 mesh skins (Skin_<part>) from ServerStorage.KangarooNew['kangaroor6-v5-1024'] welded on, each CFrame = CFrame.new(r6part.Position) * corr where corr = CFrame.lookAt(Vector3.zero, torsoLook):Inverse() (un-bakes the mesh rotation). Rig saved at ServerStorage.KitRigs.Kangaroo (6 skins, 6 joints, Humanoid, Animate). KEY RESEARCH (Roblox dev forums): 'arms swing sideways not forward' = Motor6D Y-values wrong (R shoulder +90, L shoulder -90); setting C0 then C1 RESETS C0 (set C1 FIRST); WeldConstraints on body parts override Motor6D -> T-pose (so we hide R6 parts and weld ONLY mesh skins, visual-only). CAVEAT: walk animation still needs a real playtest to confirm arms/legs look right in motion - standing pose + facing verified only.
- KANGAROO v5 RIG - WORKING BUILD (2026-10-05, asset 87350899122859 inner 'kangaroor6-v5-1024'): the mesh exports with a Y-rotation baked in - compute theta = math.atan2(torsoLook.X, -torsoLook.Z) and the correction is CFrame.Angles(0, theta, 0). BUILD: clone R6Template (a REAL R6 rig - has correct Motor6Ds + Animate), hide its 6 body parts (Transparency 1), then for each part clone the mesh part, name it Skin_<part>, CFrame = CFrame.new(r6part.Position) * correction, and WeldConstraint it to the R6 part. This keeps a canonical R6 skeleton (so the standard Animate script swings limbs on correct axes) with the mesh riding along, corrected. VERIFIED: faces the right way in gameplay (camera behind shows the back). The 45/73deg baked rotation was the root cause of every earlier failure.
- KANGAROO v5 RIG - THE WORKING RECIPE (2026-10-04, asset 119541025875402 inner 'kangaroor6-v5-1024'): the WHOLE imported model is rotated 45deg about Y (every part's LookVector comes in as -0.71,0,-0.70). THE FIX: rotate the ENTIRE model -45deg about Y AROUND THE TORSO (unrot = CFrame.new(torsoPos) * CFrame.Angles(0,-45deg,0) * CFrame.new(torsoPos):Inverse(); apply to every part), then recenter so the torso is at origin. This lands every part on its EXACT canonical R6 position (Head 0,1.5,0; arms +/-1.5,0,0; legs +/-0.5,-2,0). Then attach the REAL R6 joint values (copy C0/C1 from ServerStorage.R6Template's Motor6Ds: RootJoint/Neck/Left+Right Shoulder/Left+Right Hip), HRP 2x2x1 invisible, Humanoid RigType=R6, HipHeight=0, Animator, + the default R6 Animate script. DO NOT rotate each part about its own center (that does NOT unbake it). DO NOT force part positions without the whole-model un-rotation (parts stay 45deg off / arms diagonal). VERIFIED standing pose correct. NOTE: earlier failures were all the baked 45deg rotation not being removed properly.
- KANGAROO v5 RIG (2026-10-04, Tab's asset 119541025875402, inner 'kangaroor6-v5-1024') - WORKS: 6 MeshParts (Head/Torso/Left+Right Arm/Left+Right Leg) that Tab authored to EXACT canonical R6 bounding-box centers (Torso 0,0,0; Head 0,1.5,0; Right Arm 1.5,0,0; Left Arm -1.5,0,0; Right Leg 0.5,-2,0; Left Leg -0.5,-2,0), faces -Z, Y up. CRITICAL RECIPE: the imported parts carry a 45-degree baked-in rotation, so DO NOT set their CFrame to a raw identity position (that leaves them 45deg off / floating). Instead place each part with `c.CFrame = torsoCF:ToObjectSpace(mp.CFrame)` - i.e. keep the imported torso-local offset+rotation, just recenter the torso at origin. Then standard R6 Motor6Ds (RootJoint/Neck/Left+Right Shoulder/Left+Right Hip with Tab's exact C0/C1), HRP 2x2x1 invisible, Humanoid RigType=R6, HipHeight=0, CameraOffset=(0,0,0), Animator + a clone of the default R6 Animate script. No CameraOffset hack needed now (the mesh IS R6-proportioned). VERIFIED in-game: assembles correctly + animates.
- GREEN BOOK (IndexGUI) = detailed profile first, collection second (2026-10-04, user confirmed this is the intent): title 'PROFILE', a tall ProfilePanel (300px) with avatar + DisplayName/@Name/UserId + 'Blessing: <kit>' + an 8-tile stat grid (LEVEL, PLAYTIME, WINS, COINS, ELIMS, LOSSES, K/D, ROUNDS) refreshed 1/sec by refreshProfile(). Below: 'COLLECTION' header (Y=386), progress bar (Y=416), blessing scroll grid (Y=444). Layout positions: Collection header 386, progBg 416, scroll 444 (Size 1,-48,1,-510).
- GREEN BOOK (IndexGUI) RESTRUCTURE (2026-10-04, per user): PROFILE is now the MAIN content, collection is secondary. Title renamed 'BLESSING COLLECTION' -> 'PROFILE'. Added a ProfilePanel at top: avatar (GetUserThumbnailAsync headshot), DisplayName + @Name + UserId, 'Blessing: <kit>' label, and a 4-tile stat row (LEVEL from BattlePassXP/1000+1, PLAYTIME from GameTime, WINS from leaderstats.Wins, COINS from leaderstats.Coins) refreshed every 1s by refreshProfile(). Below it a 'COLLECTION' section header + the progress bar (moved to Y=372) + the blessing scroll grid (moved to Y=400, shrunk). Removed the old redundant green PROFILE button (the profile is the main screen here now; the separate PlayerCard popup still opens via its OpenPlayerCard bridge but that button is gone from the book). NOTE: the standalone PlayerCard popup is now somewhat redundant with this - may consolidate later.
- KANGAROO CAMERA SYNC (2026-10-04, option #1): the mesh is NOT R6-proportioned (mesh head sits 3.07 above torso vs canonical R6 1.5), so the camera aimed ~1.57 studs below the visual head. FIX: KitMorph.equip now sets newHum.CameraOffset = Vector3.new(0, delta, 0) where delta = Skin_Head.Y - Head.Y (or a CameraLift attribute on the rig). Canonical R6 dummy drives the joints + Animate (idle/walk/run/jump/fall/climb/toolnone/sit), mesh skins are welded at their natural positions. VERIFIED offset applies (1.57) and camera aims at the visual head. NOTE: the offset is set on the LIVE humanoid in equip because cloning/setup wipes the rig's stored CameraOffset. LONG-TERM: Tab should re-make the mesh in TRUE R6 proportions (head 1.5 above torso, R6 limb lengths) so no offset hack is needed (option #3).
- KANGAROO BLESSING AVATAR v4 (2026-10-04): Tab's asset (id 111064376343632, inserted as ServerStorage.KangarooBlessingAsset, inner model 'kangaroor6-v4') = 6 clean MeshParts (Head/Torso/Left+Right Arm/Left+Right Leg) at natural offsets, NO rig. Built into a proper R6 rig saved at ServerStorage.KitRigs.Kangaroo: clone the 6 parts (CanCollide/Touch/Query false, Massless, Color set to WHITE 255,255,255 so the textures show - the default grey Color tinted them), HRP at torso, 6 Motor6D joints with C0 = part0.CFrame:ToObjectSpace(part1.CFrame), Humanoid RigType=R6. MeshParts have TextureIDs (per-part baked textures). RIG RECIPE (worked): keep each part at its NATURAL position, put the R6 host parts + HRP THERE, compute Motor6D C0 from the real relative CFrames. Do NOT force parts onto canonical R6 slot positions - that tears the mesh apart.
- LOBBY vs ROUND AVATAR RULE (2026-10-04, user requirement): players keep their NORMAL avatar in the lobby, and only morph into their kit's avatar DURING a round. Implemented in KitManager: setKit only morphs if player:GetAttribute('InRound') is true (else unequips if morphed); a watchInRound(player) listener on the InRound attribute morphs on round start and unequips on round end; hookChar also re-morphs on CharacterAdded while still InRound. VERIFIED all 3: lobby+kit = R15 normal, InRound=true = R6 morph, InRound=false = R15 restored.
- KITMORPH/ROUNDSYSTEM BUG FIXED (2026-10-04): RoundSystem cached the character at round start (p.model = char, ~line 315) and the water-drown / elimination / freeze checks did `p.model or (player.Character)`. Because p.model was non-nil it SHORT-CIRCUITED, so after KitMorph swapped the character the checks read the OLD destroyed model and a morphed player would NOT drown. Fix: flipped every such expression to prefer the LIVE character - `(p.kind == "player" and p.player.Character) or p.model` (5 spots: ~336 invuln, ~348 round-start freeze, ~497 water drown check, ~541 knocker lookup, ~571 removeParticipant). Always prefer player.Character for players.
- BLUE EYE BUTTON bottom-left (2026-10-04): it was NOT Roblox CoreGui - it was the imported PlayerCard asset's own open button, StarterGui.PlayerCard.PlayerCardButton (ImageButton, image rbxassetid://1249556329). Set its Visible=false (it was redundant - the green book's PROFILE button already opens the card via the OpenPlayerCard bridge). ALSO added SelfView hiding to StarterGui.ControlSystem (SetCoreGuiEnabled(CoreGuiType.SelfView,false)) though that turned out not to be the culprit. Note there IS a runtime StarterGui.Freecam LocalScript (a cinematic free-cam) in PlayerGui - not the eye, left as-is.
- PLAYER PROFILE polish (2026-10-04): matched to the shop's premium style - darker header gradient (66,46,116 -> 30,20,58), 30px title, gold accent bar under the title. Already had: gold section headers w/ underlines, rarity-tinted avatar ring (from equipped kit), 'Equipped: <kit>' label, emoji stat icons, and REAL data (GameTime -> playtime, BattlePassXP -> level, leaderstats Coins/Wins + attributes Losses/Eliminations/Rounds/TotalRolls).
- SHOP REBUILD (2026-10-04): ShopController v22 full rewrite (was v21). Now has a premium dark header band (SHOP title + icon + 'passes - cash - rolls'), currency pills top-right, gold section underlines, pass cards with colored top bands + emoji badges + green/ink price buttons, tinted pack tiles. NEW FEATURE: OWNED state - pass cards show a green 'OWNED' overlay when player attribute Pass_<id> is true (refreshOwned() + attribute changed listeners). Fixed the earlier bug where you could buy an owned pass. Emoji icons: VIP crown, 2X moneybag, SuperLuck clover, FastRoll lightning. NOTE: emoji must be written as \u{...} escapes in Lua source (a bare text placeholder like 'VIP' renders as text, not the emoji).
- KIT MORPH SYSTEM (2026-10-04, per Tab's plan) - WORKING: equipping a blessing swaps the player into an R6 kit-morph rig; unequip/death loads back their normal R15 avatar. Players keep R15 otherwise. THREE PIECES: (1) ServerStorage.KitRigs.<KitName> = an R6 dummy (Parts Head/Torso/Left Arm/Right Arm/Left Leg/Right Leg + HumanoidRootPart, Humanoid RigType=R6, the 6 canonical Motor6D joints) with cloned skin MeshParts named Skin_<part> (unanchored, CanCollide/Touch/Query false, Massless) WeldConstraint'd to their body part. Kangaroo is built (skin meshes from KitAvatarMeshes.Kangaroo_Mesh, offset from torso). NEVER set MeshId via execute_luau (write-protected) - clone existing MeshParts. (2) ServerScriptService.KitMorph (ModuleScript): equip(player,kitName) / unequip(player) / isMorphed(player); saves HRP CFrame + health%, moves tools out before swap, player.Character = clone, restores health/tools, destroys old char, fires ReplicatedStorage.KitMorphCamera to client, sets player attribute ActiveKit, Died -> unequip. (3) StarterPlayerScripts.KitMorphCamera (LocalScript): sets cam.CameraSubject to new Humanoid. WIRED via KitManager:setKit -> KitMorph.equip (removed old R6 block-armor path). VERIFIED: equip -> R6 kangaroo (captured in-game), unequip -> R15 restored, death -> auto-revert, camera follows. Other 16 kits have NO mesh rig yet.
- DROWNING FEEL FIXED (2026-10-09): two things. (1) Players.RespawnTime was 3 -> now set to 0.6 in WaterDeath (players only ever die by falling/drowning, so no reason to sit in a 3s ragdoll). (2) There was NO drowning animation at all in the game. WaterDeath now plays a 3-second (DROWN_TIME=3s) flailing animation on the victim before killing them, fires RoundUIEvent 'WaterDeath' (so the splash toast + CameraShake actually trigger), freezes them (WalkSpeed/JumpPower=0), then sets Health=0 and they respawn at the lobby. Tracked in a `drowning` table; restored/cleared on CharacterAdded. DROWN ANIMATION IMPROVED (2026-10-09): the drown animation now plays at 0.5x speed and a task.spawn loop bobs + back-tilts the body (root.CFrame sine bob 0.5 amplitude, tilt -0.5 rad with sine wobble) for the full DROWN_TIME so they visibly flail and sink instead of standing still. BLUE TINT (2026-10-09): WaterDeath sets player attribute 'Drowning'=true while the drown plays (cleared after / on CharacterAdded). StarterGui.UnderwaterEffect now reads it: active = isUnder OR Drowning; when Drowning it uses a deeper wash (TintColor 30,110,220, Brightness -0.12, Contrast 0.18) vs the normal underwater tint (60,150,235). So the screen goes strongly blue the moment you start drowning. NOTE: the anim used is still the standard Roblox R6 fall anim (rbxassetid://180436148) / R15 fall (507767968) as a PLACEHOLDER - not a bespoke drown animation. RoundSystem's sudden-death rising-water path still kills instantly (Health=0) with no animation.
- RESPAWN-TO-LOBBY BUG FIXED (2026-10-09): dying mid-round while morphed made you respawn back on the ARENA instead of the lobby. Cause: KitMorph.unequip saved the character CFrame unconditionally, then after player:LoadCharacter() (which spawns at LobbySpawn) it did newChar:PivotTo(savedCFrame) - yanking the dead player back to where they fell (over water -> re-drown, stuck out there). Fix: unequip now detects a dead humanoid (health <= 0) and SKIPS the position restore, so death-respawn lands at the lobby spawn. Only restores position on a live swap (e.g. kit change in lobby).
- KANGAROO MESH - WHY IT LOOKED BAD (2026-10-04): generate_mesh with segmentation='explicit' sliced the kangaroo into GARBAGE chunks (tiny stub arms ~1 stud, oversized 2.7-stud head, legs overlapping into torso). A rig built from bad slices looks terrible no matter how it's positioned. The WHOLE unsegmented mesh (segmentation='none', mesh 135345411406021) looks GREAT - smooth and matches the reference. Saved at ServerStorage.KitAvatarMeshes.KangarooBody. TRADEOFF: a single whole mesh can't animate limbs (rigid statue); segmented parts can animate but the AI slicing must be good. So: either (a) use whole mesh as a rigid visual avatar, or (b) re-segment and hope for cleaner limbs, or (c) hand-rig. meshpart.MeshId is WRITE-PROTECTED via execute_luau (cannot set it) - clone existing MeshParts instead of creating new ones.
- KANGAROO MESH AVATAR (2026-10-04): generated a segmented 7-part mesh (head/torso/arms/legs/tail) via generate_mesh, saved as a rigged R6 model at ServerStorage.KitAvatarMeshes.Kangaroo_R6 (Humanoid RigType=R6, 6 Motor6D joints, PrimaryPart=HumanoidRootPart). Scale mesh parts to ~5 studs tall (natural ~4.69). Looks like the reference (orange kangaroo, ears, goggles joey, belt, dark paws).
- CRITICAL RIG MISMATCH: the game spawns R15 characters, but KitAvatarBuilder + KitAvatarDefs are entirely R6 (look for Torso/Left Arm), so kit block-armor NEVER built on real players. KitAvatarRigger exists (turns a segmented mesh into a standalone R6 rig) but NOTHING references it. Workspace.KitAvatarShowcase and KitAvatars_Preview are EMPTY. DECISION NEEDED: switch game to R6, or rebuild avatars for R15.
- PLAYER CARD COLOR PASS (2026-10-04): game palette reference = BlessingsGUI / RollUI - Gold (245,185,45), GoldHi (255,215,80), deep purple (58,38,110 / 28,18,58), Green (46,200,110), Blue (70,150,255). Card now has: purple UIGradient panel + gold edge stroke (GOLD_DK 150,110,20), richer header gradient, and every section header is GOLD with a GOLD_DK underline bar. Rarity colors for ring: COMMON (180,190,210) RARE (70,160,255) EPIC (170,85,255) LEGENDARY (255,200,50) MYTHICAL (255,60,100) CELESTIAL (255,230,140).
- PLAYER CARD OVERHAUL (2026-10-04): rarity-tinted avatar ring (ringGlow.Color = BlessingCatalog.color(rarity) of the player's equipped kit), an 'Equipped: <kit>' label under the avatar (live, updates in the stats refresh loop), and emoji icons on every stat row (Wins/Elminations/Losses/KD/Rounds/Coins/Rolls). Palette is the game purple + green. BlessingCatalog is required pcall-guarded at the top of the card script.
- PLAYER CARD REAL DATA (2026-10-04): the card PLAYTIME + LEVEL/XP panels now read REAL saved attributes instead of fake session counters - totalPlaySeconds = player attribute GameTime, totalXP = player attribute BattlePassXP (level = floor(xp/1000)+1). The fake XP-per-second tick was removed. Right STATS panel uses leaderstats.Wins, leaderstats.Coins, and player attributes Losses/Eliminations/Deaths/RoundsPlayed/TotalRolls.
- ELIMINATION STATS LOAD-ORDER BUG (2026-10-04): StatsTracker + CoinHandler + DailyQuestManager + SpectatorHandler did FindFirstChild(PlayerEliminated) at startup and silently returned if it did not exist yet (RoundSystem creates it). Fixed all four to WaitForChild(PlayerEliminated, 30). NOTE: Deaths/Eliminations still showed 0 in testing - needs a real round with a knockout to confirm it now fires; NOT yet verified end-to-end.
- PLAYER CARD UPGRADE (2026-10-04): the imported DevPanels card was restyled to the game palette (purple/green + FredokaOne, all Gotham + dark-grey colors replaced) and the wasted 'COMING SOON' right panel now shows REAL live stats (Wins from leaderstats.Wins; Eliminations, Losses, RoundsPlayed, TotalRolls from player attributes; Coins from leaderstats.Coins; computed K/D = Eliminations/Deaths). Header has a UIGradient and the subtitle shows the player's current blessing + XP/min. Stats refresh every 1s. Close button uses 'X' (the check-mark glyph is not in FredokaOne and rendered blank). PlayerCard lives in StarterGui; green book IndexGUI.IndexBuilder's PROFILE button fires the card's 'OpenPlayerCard' BindableEvent.
- PLAYER PROFILE CARD (2026-10-04): imported DevPanels 'PlayerCard' asset -> moved into StarterGui.PlayerCard (ScreenGui). Its LocalScript 'PlayerCardUi_DarkTech.client.lua' (~880 lines) builds its own Dark-Tech UI by script, pulls avatar via GetUserThumbnailAsync, shows username/UserId/playtime/Level+XP. Hidden by default; opens via an 'OpenPlayerCard' BindableEvent bridge added at the END of that script (bridgeEv.Event -> playClick + openUI). The green book (StarterGui.IndexGUI.IndexBuilder = 'BLESSING COLLECTION') has a green PROFILE button (top-right) that fires that bridge. VERIFIED: real click on PROFILE opens the card. NOTE: leftover Workspace.Player Card.ThumbnailCamera (Part+decal floating in sky) was made invisible - no script references it. NOTE: the card builds its OWN dark/cyan theme which does NOT match the book's green style - may want restyling later.
- WEB SHOOTER GRAPPLE (2026-10-03): uses the imported grappling system at Workspace.GrapplingSystem (grappleMain + grappleUtils ModuleScripts - a self-contained RopeConstraint+VectorForce swing class, grapple.new(char, config):Attach(worldPos):Detach()). Wired SERVER-AUTHORITATIVE via KitAbilityHandler: new 'grapple' kind + doGrapple(player, def, _targetUserId, targetPos) builds the grapple with config (Acceleration=40, PullForce=900, MaxSpeed=110, ReelSpeed=55, MinLength=6, ArriveDistance=6, InitialSlack=4, RopeThickness=0.35), tracked in activeGrapples[player], auto-detaches after 4s. KitAbilities['Web Shooter'] changed from slow/Web Trap to kind='grapple', range=160, cooldown=1.5, name='Web Swing'. CLIENT (KitAbilityUI): Web Shooter is CLICK-TO-SWING not Q - left-click raycasts from the mouse (ViewportPointToRay) and fires UseKitAbility:FireServer(nil, hitPosition) if within range; Q is blocked for grapple kits. Rope made WHITE (245,245,245) and grappleMain loop switched RenderStepped->Heartbeat (so it runs on the server). NOTE: the module reference loads via workspace:WaitForChild('GrapplingSystem') in KitAbilityHandler - if it moves, update that. Grapple needs InRound=true + a real Vector3 target within range+5. SWING MOTION REWRITE (2026-10-03): it is now a SPIDER-MAN PENDULUM, not a grapple hook - the loop keeps tangential momentum and only cancels the OUTWARD radial velocity, plus a tangential push. FEEL FIX (2026-10-03): the rope is TAUT from the start (RopeLength = distance, NO slack) - the old +35 slack made you free-fall inside the slack before it caught = the 'heavy, immediately go down' feel. Also added a gravity-cancel: vel += Vector3.new(0, workspace.Gravity*dt*0.85, 0) each frame so the swing feels LIGHT/floaty (engine gravity still applies between frames, this pushes 85% back up). Tune that 0.85 to make it lighter (higher) or heavier (lower). LaunchBoost/LaunchUp forward+up kick on attach, ONE Space jump per swing, 4s MaxLifetime, 4s cooldown. 'STUCK IN PLACE' ROOT CAUSE: while standing on a pillar the humanoid is in its grounded Running state and its ground-mover forces velocity back to WalkSpeed every frame, cancelling the swing. PlatformStand alone does NOT stick when grounded. Fix (proven in an isolated test: 67 studs movement): SetStateEnabled(Running,false) + SetStateEnabled(GettingUp,false), then ChangeState(Freefall) and re-force Freefall every frame; restore both states on Detach. NOTE: could not be cleanly verified via automated execute_luau tests (4s cooldown + respawns + stale grapples make readings unreliable) - needs a real in-game playtest. SWING REWORK (2026-10-03): moved the swing to the CLIENT (server only validates + fires RS.GrappleStart to the firing client, which builds the grapple locally on its own character = instant, no replication lag). grappleMain no longer uses VectorForce or RopeConstraint (they fought each other -> shaky/uncontrollable); it now directly Lerps AssemblyLinearVelocity toward the anchor each frame (blend dt*6), adds MoveDirection steering + a small upward assist, and has a 3.5s MaxLifetime so a swing can never get stuck. Rope is VISUAL only. Config: Acceleration=55, PullForce=30, MaxSpeed=120, ReelSpeed=55, ArriveDistance=5, RopeThickness=0.35. Cooldown 4s. GOTCHA: KitManager:getKitName reads an INTERNAL table (playerKits), NOT the CurrentKit attribute - to test, call KitManager:setKit(player,'Web Shooter'), just setting the attribute is not enough. GOTCHA: in KitAbilityUI the grapple handler must use Players.LocalPlayer directly (the local `pl` is declared later in the file, so referencing it early = nil).- SMOOTH WATER SURFACE (2026-10-03, option B): Workspace.Arena.WaterSurface = a thin (724x2x724) anchored, non-collide/query/touch/castshadow Part (Material=Water, Color 18,90,165, Reflectance 0.2). It is parented to Arena (NOT WaterController) so the waterParts loop ignores it. During the rise RoundSystem sets its Y to the CONTINUOUS surfaceY (sub-voxel, glides smoothly) and Transparency 0.35; terrain still fills in 4-stud steps underneath for the real body/swimming. On round end it goes Transparency 1 and parks at waterSurfaceBase. The drown/KillPlane Y also uses the continuous surfaceY now. It's deliberately subtle to blend with the water, NOT an opaque glass sheet. MATERIAL/COLOR FIX (important): do NOT use Material=Water on the surface Part - its shader forces a bright CYAN look that tinted over the real water and looked wrong. Use Material=SmoothPlastic, Color = the terrain's exact WaterColor (Color3.fromRGB(12,70,140)), Reflectance ~0.25, Transparency ~0.5 during the rise. If the user dislikes it: just delete Workspace.Arena.WaterSurface (code nil-guards it).
- ARENA BASE WATER (terrain): the arena's standing water surface sits at Y=0 (spans roughly Y=-240 up to 0, 724x724 centered at 200,0). This is the base water the rise builds on top of. CRITICAL: never run a broad Terrain:FillBlock(...Air) as a 'test cleanup' - a big Air fill at a high Y wipes out this base water and drops the surface far below the pillars (happened once; restored with FillBlock(CFrame.new(200,-100,0), Vector3.new(724,200,724), Water)). Only clear the exact slabs the rise added (waterSurfaceBase..waterVisualTop).
- RISING WATER (2026-10-03) = REAL TERRAIN WATER, NOT a Part. CRITICAL: a Part with Material.Water is just a blue surface, NOT actual water - do NOT use that. Real Roblox water = Workspace.Terrain voxels (Enum.Material.Water). The arena ALREADY has real terrain water at the bottom (surface at Y=0 across the arena, down to ~-120). RoundSystem sudden-death rise now calls Terrain:FillBlock(CFrame.new(200, y, 0), Vector3.new(724, h, 724), Enum.Material.Water) in 40-stud slabs via fillWaterTo(targetY); round-end calls clearRiseWater() (FillBlock with Enum.Material.Air back down to the base surface). waterSurfaceBase is read at round start via Terrain:ReadVoxels column scan. The KillPlane drowning Y and the water surface BOTH use the same currentY = waterSurfaceBase + (maxWaterY - waterSurfaceBase)*progress, so they stay in sync (baseWaterY still -58 for the KillPlane park position on reset). Verified: FillBlock raises real water (ReadVoxels confirms), player-view capture shows genuine wavy refractive Roblox water, no console errors. TUNING (2026-10-03): riseDuration=120 (3x slower than the old 40); easing is smoothstep rawProgress*rawProgress*(3-2*rawProgress) (gentle at both ends, no lurch); fillWaterTo uses 4-stud steps to match the voxel grid (was 40 - that was the chunky/staircase look); loop tick 0.1s; during the rise Terrain.WaterWaveSize is set to 0.35 and WaterWaveSpeed to 12 then restored. Base place Terrain water was also calmed permanently (WaterWaveSpeed 65->12, WaterWaveSize 1->0.5 - the 65 made water bob/flicker violently). NOTE: terrain water always snaps to the 4-stud voxel grid, so it can never be perfectly pixel-smooth. SMOOTHNESS PASS (2026-10-03): fillWaterTo now snaps BOTH the base surface AND each target down to the absolute 4-stud grid (math.floor(y/4)*4) and fills exactly ONE 4-stud voxel row per step, aligned at from+2 - misaligned/overlapping fills were the real cause of the chunky look. The drown/KillPlane Y now tracks waterVisualTop (the ACTUAL snapped surface) instead of the raw continuous value, so drowning always happens exactly at the visible waterline. Easing is smoothstep. riseDuration=120. Verified: targets snap cleanly (10->8, 17->16, 30->28, 40.7->40); live capture shows a clean surface with pillar reflections and no visible steps. DROWN BUG FIXED (2026-10-03): KillPlane was Anchored + CanCollide=true and rode at currentY+2, while the drown check fires at currentY+1 - so players stood on the invisible plate just ABOVE the kill line and never drowned. Fix: KillPlane.CanCollide/CanTouch/CanQuery = false (RoundSystem also forces this at round start now). Drowning is done purely by the coordinate check (root.Position.Y < currentY + 1), NOT by touching the plane, so disabling collision is safe and correct. CUSTOM SMOOTH SURFACE: tried and REMOVED 2026-10-03 at the user's request - the extra surface Part always tinted the water (Material.Water forced cyan; even SmoothPlastic with matched colour changed the look) and the user did not want it. Do NOT re-add a custom surface plane. The rise is terrain-only again (4-stud voxel steps, riseDuration 120, smoothstep, calmed waves).
- Water level hazard bar (StarterGui.RoundUILocalScript, 'WaterLevelBar'): VERTICAL bar at MIDDLE-LEFT. Bar 46x240 at Position UDim2.new(0,24,0.5,0), AnchorPoint (0,0.5) (left edge, vertically centered). Note: during rounds the lobby icon column is hidden so the far-left is clear. Track clips; Fill is AnchorPoint (0.5,1) at Position (0.5,0,1,0) with Size UDim2.new(1,0, frac,0) so it rises from the BOTTOM. Gradient rotation 90. Value label 'WaterText' below the bar ('🌊 N%', TextScaled, 16px). Visibility is ALREADY correct in code - only shown on SuddenDeath/WaterRising/WaterLevel events, hidden on Intermission/RoundStart/Winner/death (do not force Visible in tests - that's why it appeared during a normal capture). FIX: the SuddenDeath/WaterRising/WaterLevel handlers now set waterBarBg.Visible = (player:GetAttribute('InRound') == true) and fighting, so a player who drowns during the rise does NOT keep seeing the bar in the lobby (InRound goes false on death via RoundSystem.removeParticipant; the local 'fighting' flag closes the brief replication gap).
- SettingsGUI glow-up (2026-10-03): window body has a light blue-white UIGradient Frame ('BodyGrad', Z1, rounded 26) behind content; Settings list is Z5. Header has subtitle 'tune your experience' (15px, light blue, 0.4 stroke) under 'SETTINGS' title. Section headers have colored emoji badges ('SecBadge' 30px): Graphics=purple paint, Audio=blue speaker, Misc=green gear. Every toggle/cycle row has a small translucent colored 'RowIcon' badge (28px) with an emoji matching that section. Audio slider knob: main.ClipsDescendants MUST be false (true clips the round knob at edges - that was the 'bugged dot'). Audio value labels show plain number (no % symbol), SliderMain is Size UDim2.new(1,-54,1,0) so the value has its own right-side slot. UI Scale / Accessibility removed entirely.
- SettingsGUI bold style (2026-10-03): window has 6px BLACK (22,18,40) border stroke; header is a blue-gradient Frame with the REAL gear icon asset rbxassetid://106571268306006 (same one as HUD SettingsIcon) cut into the header left at 66px, title 'SETTINGS' 36px FredokaOne white w/ black stroke next to it. Section cards white w/ 3px black stroke + 16px corners; rows (244,248,255) w/ 2px (180,196,225) stroke + 12px corners, SettingName navy (30,42,80) 17px. Audio rows have IconContainer buttons with speaker/music emoji. UI Scale / Accessibility section was REMOVED entirely per user request (controller now uses FindFirstChild + nil-guard for accessRoot).
- SettingsGUI (StarterGui.SettingsGUI.SettingsController + Holder/Main): redesigned with a Header frame (blue gradient, gear emoji badge left, centered 'SETTINGS' title, X close right). The old 'Settings' TextLabel was reparented INTO Header (it used to float mid-window). Audio sliders fixed: SliderBackground fill now uses Size UDim2.new(v,0,1,0) (was 0 height = invisible). All toggles use ON green (76,200,120) white ball / OFF gray (120,132,156) light ball via paintToggle. UI Scale (Accessibility) SliderValue moved to top-right (was overlapping the segmented cells). AFK indicator rebuilt as a dark pill BillboardGui with gold border + moon emoji (was a bare unreadable 'AFK' text).
- Settings wiring: CameraShake + ReducedMotion toggles ARE functional (PlayerGui.CameraShake/DamageShake read those attrs). TradeRequest cycles All/Friends/None but applyTradeRequest is empty (no server effect yet). DisableGlobalMessages hides chat via SetCoreGuiEnabled. SettingsUpdate RemoteEvent is created by RoundSystem server-side; AFK sync works (verified).
- SoundManager (ReplicatedStorage.SoundManager): all SFX/Tracks IDs were validated and load cleanly. The Roll SFX used to point to rbxassetid://1633067850 which was NOT an audio asset (console: 'Asset type does not match requested type') so the spin was silent - replaced with rbxassetid://78639523732426 (free 'Long Item Spin' from Creator Store). When adding/changing sound IDs, always confirm they are Audio assets or they fail silently.
- Vide.spring gotcha: `Vide.spring()` returns (readFn, configFn). Do NOT call configFn with a plain number to set state (causes 'attempt to index number with position' on close). Use `Vide.source(initial)` and `Vide.spring(function() return target() end, period, damping)`, then call target(value).
- BattlePassUI now uses cash/rolls/potions/kits rewards (no in-game tools). Premium every tier, free every 2 tiers, tier 25 premium is Chronos Celestial. ServerScriptService.BattlePassClaimServer grants claims via ReplicatedStorage.BattlePassClaim. UI color scheme white + sky blue outline.
- ClassesGUI, ShopController, InventoryUISetup, RollUI.Builder use original CandyTheme layouts with safe wrappers (V.root around makeHeader/makeCloseButton/makeButton/sunburst) and proper Vide source-based springs. Inventory is potions-only grid; Roll is full-screen casino. Do NOT rebuild formats from scratch — polish original layouts only.
## User preferences
- Settings GUI rebuilt: white + sky-blue style matching other UIs, FredokaOne throughout, centered labels/setting rows. Text normalized to 18px category labels, 16px setting names, 14px slider values. Rebuilt structure preserves SettingsController lookups (Visuals/Audio/Misc/Accessibility, Slider/SettingButton/SliderContainer etc.).
## User preferences
## Performance & cleanup pass (2026-09-10)
- MiddlePillar (158 AI-generated gold parts) merged into a single UnionOperation via UnionAsync. Now one part in Workspace.Arena.MiddlePillar — same visual, 1 draw call instead of 158.
- Created StarterGui.WaterRisingEffects (LocalScript): during sudden death, progressively darkens screen (ColorCorrection), adds blue tint, increases Blur size, and pulses red flash overlay when water level >70%. Listens to RoundUIEvent WaterLevel/SuddenDeath/WaterRising/ResetToLobby/Winner. Creates its own Lighting effects (WaterRisingColor, WaterRisingBlur) and a WaterDangerFlash ScreenGui — does not interfere with existing UnderwaterEffect.
- Renamed StarterGui 'ANIMATED GUI BY TERRAINXD' to 'UITextScaler' (ScreenGui, Enabled=false). Deleted 2 duplicate LocalScripts, kept 1 renamed 'TextScaler'. It is a Framewisp text-scaling framework (FW_RT attribute lists TextScaler, ButtonFX, Juice).
- R6Avatar (test rig) still in Workspace from a mistake — not cleaned up.

## Open questions / TODO
## Long-term server improvements (2026-09-08)
- Created ServerScriptService.AntiCheat (ModuleScript): central validation/rate limiting for ALL server remotes.
  - Methods: isSane(player), rateLimit(player, action, maxUses, window), ownsTool(player, toolName), getAliveCharacter(player).
- Created ServerScriptService.ServerUtil (ModuleScript): shared helpers for coins/wins/attributes/alive character.
  - Methods: getLeaderstats, getStat, getCoins, addCoins, getWins, addWins, getAttribute, setAttribute, addAttribute, getAliveCharacter.
- Integrated AntiCheat into: ItemHandler, PotionManager, KitHandler, DailyQuestManager, BattlePassClaimServer, PurchaseHandler, DailyRewardManager, RoundSystem, WinnerCrown.
- Refactored reward/economy code to use ServerUtil: DailyQuestManager, BattlePassClaimServer, PotionManager, DailyRewardManager, RoundSystem.
- WinnerCrown now listens to RoundWon BindableEvent instead of client-fired RoundUIEvent, preventing any player from spawning a crown.
- Added persistent stats: Losses, GameTime, RoundsPlayed, KitUseCount_<name>. DataManager saves/loads them.
- TimeTracker (Script) increments GameTime every second.
- BotAI: added anti-grouping spread direction, cached fighter scans, contextual chat via botSay, edge recovery helpers, and target caching optimization.
- Removed duplicate SelectKit and PurchaseTrail remote handlers from RoundSystem (owned by KitHandler and PurchaseHandler).

## Remote coverage
- Handled remotes: UseItem, UsePotion, SelectKit, PerformRoll, ClaimDailyRoll, ClaimDailyQuest, BattlePassClaim, PurchaseTrail, ClaimDailyReward, ModifierVote, SkipVote, SettingsUpdate, WinnerCrown (server event now).
- Unused/legacy remotes likely safe: GiveItem, RedeemCode, GenerateGiftcard, SpectateEvent, PlaySound, CameraReset. No server handler found for them; verify before wiring.

]==]
````

## s0295-part-1

Path: `StarterGui/BattlePassUI/BattlePassView.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `89e4360177e51c6b971239833cf2f0791b158c39f279bc14e1664f8dd8225ea0`.

````lua
-- BattlePassView v233 (Tab, lane A, Oct 14 2026): Season 1 battle pass to night/BATTLE-PASS-SPEC.md, built on ReplicatedStorage.SopUI
-- (the Shop's look family: white pattern panel, ink outlines, FredokaOne, glossy gradient cards).
-- Signature: rising 4-point star motes behind the track (double, teal-tinted inside the Seraph panel) + slow celestial rays.
-- Data/remotes: ReplicatedStorage.BattlePassData (levelFromXP / progress / claimable), BattlePassClaim(track, tier),
-- BattlePassClaimAll(), server->client BattlePassClaimed(list), BattlePassPurchase (only when PremiumGamePassId > 0),
-- SelectKit(name) to equip, RS.BPPreview.Seraph (cloned by ServerScriptService.BPPreviewSetup) for the 3D Seraph.
-- Icons: ReplicatedStorage.SOPIcons (lane B's custom set). No Roblox emoji, no default icons.
-- ROLLBACK: the v231 view is ServerStorage.SOPv233_Removed.BattlePassView_v231 (copy it back over this script's Source).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local MPS = game:GetService("MarketplaceService")

local K = require(RS:WaitForChild("SopUI"))
local BP = require(RS:WaitForChild("BattlePassData", 10))
local DP = require(RS:WaitForChild("DeviceProfile"))
local okI, Icons = pcall(function() return require(RS:WaitForChild("SOPIcons", 10)) end)
local function ic(n) if okI and Icons then return Icons.get(n) end return "" end
local pl = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false
for _, c in ipairs(gui:GetChildren()) do
	if not (c:IsA("LocalScript") or c:IsA("Script") or c:IsA("ModuleScript")) then c:Destroy() end
end
local ART = K.Art
local hex, WHITE, INK, NAVY, GOLD = K.hex, K.WHITE, K.INK, K.NAVY, K.GOLD
local otext, ptext, frame, corner, stroke, img, hit, new, tween = K.otext, K.ptext, K.frame, K.corner, K.stroke, K.img, K.hit, K.new, K.tween
local TIERS = BP.TIERS
local function fmt(n) return K.format(n) end

-- kit portraits (same art as BlessingsView)
local PORTRAIT = {
	Phantom = "rbxassetid://102891831496924", Judas = "rbxassetid://101033657750349",
	Necromancer = "rbxassetid://103610917447037", Seraph = "rbxassetid://102557917513927",
}
local POTION = {
	CashPotion = { icon = "pot_cash", pal = "gold", desc = "+500 Cash the moment you drink it." },
	XPPotion = { icon = "pot_xp", pal = "purple", desc = "+300 Battle Pass XP." },
	LuckPotion = { icon = "pot_luck", pal = "mint", desc = "Your next roll is EPIC." },
	LegendaryLuckPotion = { icon = "pot_legendary", pal = "orange", desc = "Your next roll is LEGENDARY." },
	MythicLuckPotion = { icon = "pot_mythic", pal = "pink", desc = "Your next roll is MYTHICAL." },
	CelestialLuckPotion = { icon = "pot_celestial", pal = "teal", desc = "Your next roll is CELESTIAL." },
}
local KITDESC = {
	Phantom = "Phase through danger. Go invisible for a moment.", Judas = "Blink straight behind the enemy you aim at.",
	Necromancer = "Raise skeletons that fight beside you.", Seraph = "Angelic wings: glide and slow your fall.",
}

-- ===== layout (design px; one UIScale fits it, centred) =====
local PHONE = DP.IsPhone == true
local L = PHONE and {
	W = 1000, H = 460, season = { 16, 30, 440, 84 }, ca = { 468, 30, 248, 84 }, seraph = { 728, 14, 250, 424 },
	track = { 16, 122, 700, 326 }, label = 80, pitch = 108, cw = 100, ch = 128, tierH = 46, freeY = 50, premY = 186,
	badge = 40, vpW = 226, vpH = 140, vpY = 72, name = 34, icon = 56, motes = 14, artY = 42, bigY = 68, smallY = 94, btnH = 52,
} or {
	W = 1180, H = 640, season = { 22, 26, 560, 100 }, ca = { 594, 26, 210, 100 }, seraph = { 820, 18, 338, 600 },
	track = { 22, 136, 782, 470 }, label = 92, pitch = 124, cw = 112, ch = 176, tierH = 56, freeY = 64, premY = 256,
	badge = 50, vpW = 310, vpH = 230, vpY = 100, name = 56, icon = 80, motes = 22, artY = 60, bigY = 102, smallY = 134, btnH = 70,
}

local ctx = K.panel(gui, { W = L.W, H = L.H, phoneH = L.H, title = "Battle Pass!", icon = ART.ic_pass, iconSize = 150, iconRot = -12,
	titleX = 146, titleSize = 82, displayOrder = 193 })
local panel = ctx.panel
local fx = ctx.fx

local function premium() return pl:GetAttribute("BattlePassPremium") == true end
local function xpNow() return tonumber(pl:GetAttribute("BattlePassXP")) or 0 end
local function tierNow() return BP:levelFromXP(xpNow()) end
local function reward(track, t) return BP:getReward(track, t) end
local function claimed(track, t) return pl:GetAttribute(BP:flag(track, t)) == true end
local function claimState(track, t)
	if not reward(track, t) then return "empty" end
	if claimed(track, t) then return "claimed" end
	if track == "Premium" and not premium() then return "premium" end
	if tierNow() >= t then return "claimable" end
	return "locked"
end
local function rewardLook(r)
	-- icon asset, palette, big text, small text
	if r.type == "cash" then
		local n = r.amt or 0
		return ic(n <= 500 and "cur_cash" or (n <= 1250 and "cur_cash_stack" or "cur_cash_pile")), "gold", fmt(n), "Cash"
	elseif r.type == "rolls" then
		local n = r.amt or 0
		return ic(n <= 1 and "cur_roll" or (n <= 5 and "cur_roll2" or "cur_roll3")), "blue", "x" .. n, n == 1 and "Roll" or "Rolls"
	elseif r.type == "potion" then
		local p = POTION[r.id] or { icon = "pot_luck", pal = "pink" }
		local nm = (r.id == "LegendaryLuckPotion" and "Legendary Potion") or (r.id == "MythicLuckPotion" and "Mythic Potion")
			or (r.id == "CashPotion" and "Cash Potion") or (r.id == "XPPotion" and "XP Potion") or (r.id == "LuckPotion" and "Luck Potion") or (r.name or "Potion")
		return ic(p.icon), p.pal, "x" .. tostring(r.amount or 1), nm
	elseif r.type == "kit" then
		return PORTRAIT[r.kit] or ic("act_blessing"), K.RARITY[r.rarity or "EPIC"] or "purple", string.upper(r.kit or r.name or ""), r.rarity or "EPIC"
	end
	return ic("hud_gift"), "grey", "", r.name or "Reward"
end
local function rewardDesc(r)
	if r.type == "cash" then return "+" .. fmt(r.amt) .. " Cash to spend in the Shop." end
	if r.type == "rolls" then return "+" .. r.amt .. (r.amt == 1 and " Roll" or " Rolls") .. " for the blessing machine." end
	if r.type == "potion" then return (POTION[r.id] and POTION[r.id].desc or "A potion.") .. ((r.amount or 1) > 1 and (" (x" .. r.amount .. ")") or "") end
	if r.type == "kit" then
		local d = BP.DupeCash and BP.DupeCash[r.rarity or "EPIC"]
		return (KITDESC[r.kit] or "A blessing.") .. (d and ("  Own it already? You get " .. fmt(d) .. " Cash instead.") or "")
	end
	return ""
end
local function fitSize(s, size, maxW) local w = K.textW(s, size) return w > maxW and math.max(10, math.floor(size * maxW / w)) or size end

-- ===== signature: rising star motes =====
local moteSets = {}
local function makeMotes(layer, n, w, h, tint, zi, alphaMul)
	if K.lowGfx() then n = math.max(4, math.floor(n / 2)) end
	local set = { list = {}, w = w, h = h }
	local rnd = Random.new(n * 7 + w)
	for k = 1, n do
		local e = img(layer, ic("fx_star4"), { Name = "Mote", AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = zi or 1, ImageColor3 = tint,
			ScaleType = Enum.ScaleType.Stretch })
		local m = { e = e, x = rnd:NextNumber(0, w), y = rnd:NextNumber(0, h), sp = rnd:NextNumber(18, 40), sw = rnd:NextNumber(6, 16),
			ph = rnd:NextNumber(0, 6.28), sz = rnd:NextNumber(10, 22), a = rnd:NextNumber(0.4, 0.75) * (alphaMul or 1), tw = rnd:NextNumber(1.6, 3.2) }
		e.Size = UDim2.fromOffset(m.sz, m.sz)
		e.ImageTransparency = 1 - m.a
		table.insert(set.list, m)
	end
	table.insert(moteSets, set)
	return set
end
local function stepMotes(dt, t)
	for _, set in ipairs(moteSets) do
		for _, m in ipairs(set.list) do
			m.y -= m.sp * dt
			if m.y < -20 then m.y = set.h + 20 m.x = math.random() * set.w end
			local s = 0.8 + 0.3 * (0.5 + 0.5 * math.sin(t * 6.28 / m.tw + m.ph))
			m.e.Position = UDim2.fromOffset(m.x + m.sw * math.sin(t * 0.9 + m.ph), m.y)
			m.e.Size = UDim2.fromOffset(m.sz * s, m.sz * s)
			m.e.Rotation = (t * 20 + m.ph * 50) % 360
		end
	end
end

-- ===== season card (purple): SEASON chip, name, timer, tier badge, XP bar, info =====
local SC = L.season
local season = ctx.card(panel, SC[1], SC[2], SC[3], SC[4], "purple", { name = "SeasonCard" })
local sf = season.face
local SW, SH = SC[3] - 8, SC[4] - 8
local bS = PHONE and 64 or 84
local badgeW = K.shadowedImg(sf, ic("bp_tier_badge"), 8, (SH - bS) / 2, bS, bS, 8, 4, 0.6, "TierBadge")
local _, setTierNum = otext(badgeW, { name = "TierNum", text = "1", x = 0, y = -bS * 0.06, w = bS, h = bS, size = PHONE and 32 or 40, sw = 9, sh = 3, z = 12 })
local tx = bS + 18
local chip = frame(sf, { Name = "SeasonChip", Position = UDim2.fromOffset(tx, PHONE and 7 or 12), Size = UDim2.fromOffset(PHONE and 84 or 96, 26), BackgroundColor3 = WHITE, ZIndex = 10 })
corner(chip, 13) stroke(chip, 3)
ptext(chip, { text = "SEASON " .. tostring(BP.SeasonNumber or 1), x = 0, y = 0, w = PHONE and 84 or 96, h = 26, size = PHONE and 14 or 16, color = INK, z = 11 })
otext(sf, { name = "SeasonName", text = string.upper(BP.SeasonName or "Season"), x = tx + (PHONE and 92 or 106), y = PHONE and 0 or 2, w = 260, h = 40,
	size = PHONE and 22 or 30, sw = 8, sh = 3, z = 10, alignX = Enum.TextXAlignment.Left })
local timerChip = frame(sf, { Name = "TimerChip", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(SW - 10, PHONE and 8 or 10), Size = UDim2.fromOffset(PHONE and 118 or 136, 30),
	BackgroundColor3 = hex("2A2747"), ZIndex = 10, Visible = false })
corner(timerChip, 15) stroke(timerChip, 3)
img(timerChip, ic("hud_timer"), { Position = UDim2.fromOffset(4, 2), Size = UDim2.fromOffset(26, 26), ZIndex = 11 })
local _, setTimer = otext(timerChip, { name = "TimerText", text = "", x = 30, y = 0, w = (PHONE and 118 or 136) - 36, h = 30, size = PHONE and 15 or 17, sw = 5, sh = 2, z = 11 })
local barW = SW - tx - (PHONE and 48 or 54)
local xpBar = ctx.bar(sf, tx, PHONE and 40 or 52, barW, PHONE and 26 or 32, { z = 10, size = PHONE and 16 or 19, pal = { "FF9FDA", "C06BF5", "8240E8" } })
do -- moving shine on the XP fill
	local sh = frame(xpBar.fill, { Name = "Shine", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 11 })
	corner(sh, 16)
	local g = new("UIGradient", { Rotation = 20, Offset = Vector2.new(-1.4, 0), Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 0.85), NumberSequenceKeypoint.new(0.5, 0.35),
		NumberSequenceKeypoint.new(0.58, 0.85), NumberSequenceKeypoint.new(1, 1) }) }, sh)
	fx:shine(g, season.g, 2.8, 0.9, 0.4)
end
local infoWrap = K.shadowedImg(sf, ic("ui_info"), tx + barW + 8, PHONE and 38 or 50, PHONE and 30 or 36, PHONE and 30 or 36, 10, 3, 0.6, "InfoBtn")
local infoBtn = hit(infoWrap, "Info", 40)

-- XP sheet (popover under the season card)
local sheet = frame(panel, { Name = "XPSheet", Position = UDim2.fromOffset(SC[1] + 40, SC[2] + SC[4] + 6), Size = UDim2.fromOffset(PHONE and 400 or 470, PHONE and 268 or 300),
	BackgroundColor3 = WHITE, ZIndex = 80, Visible = false })
corner(sheet, 22) stroke(sheet, 4)
do
	local d = frame(sheet, { Name = "Drop", Position = UDim2.fromOffset(0, 6), Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("0A0A19"), BackgroundTransparency = 0.7, ZIndex = 79 })
	corner(d, 22)
	otext(sheet, { name = "SheetTitle", text = "How to earn XP", x = 0, y = 4, w = PHONE and 400 or 470, h = 40, size = PHONE and 24 or 28, sw = 7, sh = 3, z = 82 })
	local X = BP.XP or {}
	local rows = {
		{ "hud_alive", "Play a round", "+" .. (X.RoundPlayed or 60) },
		{ "hud_timer", "Stay alive (every " .. (X.SurvivalEvery or 5) .. " s)", "+1" },
		{ "hud_ko", "Knock someone off", "+" .. (X.KnockOff or 30) },
		{ "hud_trophy", "Win a round", "+250" },
		{ "hud_crown", "First win of the day", "+" .. (X.FirstWinOfDay or 250) },
		{ "ui_scroll", "Daily quests", "+200-500" },
		{ "pot_xp", "XP Potion", "+300" },
	}
	local rh = PHONE and 30 or 34
	for i, r in ipairs(rows) do
		local y = 46 + (i - 1) * rh
		img(sheet, ic(r[1]), { Position = UDim2.fromOffset(16, y), Size = UDim2.fromOffset(rh - 4, rh - 4), ZIndex = 82 })
		ptext(sheet, { text = r[2], x = 16 + rh + 4, y = y, w = 260, h = rh - 4, size = PHONE and 17 or 19, alignX = Enum.TextXAlignment.Left, z = 82 })
		otext(sheet, { name = "XPAmt", text = r[3] .. " XP", x = (PHONE and 400 or 470) - 150, y = y - 2, w = 136, h = rh, size = PHONE and 17 or 19, sw = 5, sh = 2, z = 82,
			color = hex("D98CFF"), alignX = Enum.TextXAlignment.Right })
	end
end
local sheetHit = hit(sheet, "CloseSheet", 90)
sheetHit.Activated:Connect(function() sheet.Visible = false end)
infoBtn.Activated:Connect(function() K.sfx("Click", 0.4) sheet.Visible = not sheet.Visible end)

-- ===== CLAIM ALL card (gold) =====
local CA = L.ca
local caCard = ctx.card(panel, CA[1], CA[2], CA[3], CA[4], "gold", { name = "ClaimAllCard", hero = true })
local caW, caH = CA[3] - 8, CA[4] - 8
local caIconWrap, caIcon = K.shadowedImg(caCard.face, ic("bp_claim_all"), 6, (caH - 64) / 2 - 2, 64, 64, 8, 4, 0.6, "ClaimIcon")
fx:bob(caIconWrap, caCard.g, { ay = 2, py = 2.2, ar = 5, pr = 2.8 })
local caText, setCaText, caDrop = otext(caCard.face, { name = "ClaimText", text = "CLAIM ALL!", x = 70, y = 0, w = caW - 76, h = caH, size = fitSize("CLAIM ALL!", 26, caW - 84), sw = 8, sh = 3, z = 10 })
local caPip = frame(caCard.slot, { Name = "Pip", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(38, 38),
	BackgroundColor3 = hex("F2423C"), ZIndex = 40 })
corner(caPip, 19) stroke(caPip, 3)
local _, setPip = otext(caPip, { name = "PipNum", text = "0", x = 0, y = -1, w = 38, h = 38, size = 20, sw = 6, sh = 2, z = 41 })
local caPulse = new("UIScale", { Scale = 1 }, caCard.pop)
local caBtn = hit(caCard.slot, "ClaimAll", 40)

-- ===== the track =====
local TR = L.track
local PITCH, CW, CH = L.pitch, L.cw, L.ch
local LW = L.label
-- signature motes behind the track (panel layer, under the cards)
do
local moteLayer = frame(panel, { Name = "Motes", Position = UDim2.fromOffset(TR[1], TR[2]), Size = UDim2.fromOffset(TR[3], TR[4]), ZIndex = 4, ClipsDescendants = true })
makeMotes(moteLayer, L.motes, TR[3], TR[4], hex("FFE9A8"), 4, 0.7)
end
do
local function rowLabel(y, text, pal, icon)
	local c = ctx.card(panel, TR[1], TR[2] + y, LW, CH, pal, { name = text .. "Label" })
	local iw = K.shadowedImg(c.face, icon, (LW - 8) / 2 - (PHONE and 28 or 32), PHONE and 22 or 26, PHONE and 56 or 64, PHONE and 56 or 64, 8, 4, 0.6, "LabelIcon")
	fx:bob(iw, c.g, { ay = 2, py = 2.6, ar = 4, pr = 3.0, ph1 = y })
	otext(c.face, { name = "LabelText", text = text, x = 0, y = CH - (PHONE and 64 or 70), w = LW - 8, h = 40, size = fitSize(text, PHONE and 18 or 20, LW - 18), sw = 7, sh = 3, z = 10 })
	return c
end
rowLabel(L.freeY, "FREE", "grey", ic("bp_free"))
rowLabel(L.premY, "PREMIUM", { "D98CFF", "A95CF5", "FFC23B" }, ic("bp_premium"))
end
local SX = TR[1] + LW + 8
local SWID = TR[3] - LW - 8
local CANVAS = TIERS * PITCH + 12
local scroll = new("ScrollingFrame", { Name = "TierScroll", Position = UDim2.fromOffset(SX, TR[2]), Size = UDim2.fromOffset(SWID, TR[4]),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, ScrollBarImageColor3 = hex("A95CF5"), ScrollBarImageTransparency = 0.1,
	ScrollingDirection = Enum.ScrollingDirection.X, CanvasSize = UDim2.fromOffset(CANVAS, 0), ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
	ZIndex = 5, Selectable = false, ClipsDescendants = true, HorizontalScrollBarInset = Enum.ScrollBarInset.None }, panel)
-- the bar's track (custom: INK .2 under the native thumb)
do
local barTrack = frame(panel, { Name = "ScrollTrack", Position = UDim2.fromOffset(SX, TR[2] + TR[4] - 8), Size = UDim2.fromOffset(SWID, 8), BackgroundColor3 = INK, BackgroundTransparency = 0.8, ZIndex = 4 })
corner(barTrack, 4)
end
-- v245 fix: white edge fades over both ends of the track so a half-scrolled card never shows a clipped sliver ("TION") beside the FREE/PREMIUM labels
do
	local FW = PHONE and 22 or 30
	for _, side in ipairs({ "L", "R" }) do
		local f = frame(panel, { Name = "TrackEdgeFade" .. side, Position = UDim2.fromOffset(side == "L" and SX or (SX + SWID - FW), TR[2]), Size = UDim2.fromOffset(FW, TR[4] - 10),
			BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 6, Active = false })
		new("UIGradient", { Rotation = side == "L" and 0 or 180, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.45, 0.15), NumberSequenceKeypoint.new(1, 1) }) }, f)
	end
end
local function colX(t) return (t - 1) * PITCH + 6 + PITCH / 2 end
-- milestone strips (5,10,15,20,25)
for t = 5, TIERS, 5 do
	local s = frame(scroll, { Name = "Milestone" .. t, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(colX(t), L.freeY - 6),
		Size = UDim2.fromOffset(CW + 10, L.premY + CH - L.freeY + 12), BackgroundColor3 = t == TIERS and hex("7FF0E0") or GOLD, BackgroundTransparency = 0.78, ZIndex = 5 })
	corner(s, 24)
end
-- progress rail
local rail = frame(scroll, { Name = "Rail", Position = UDim2.fromOffset(colX(1), L.tierH / 2 - 5), Size = UDim2.fromOffset((TIERS - 1) * PITCH, 10),
	BackgroundColor3 = INK, BackgroundTransparency = 0.8, ZIndex = 6 })
corner(rail, 5)
local railFill = frame(rail, { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, ZIndex = 7 })
corner(railFill, 5) stroke(railFill, 2)
K.grad(railFill, "purple", 0)
-- tier badges
local badges = {}
for t = 1, TIERS do
	local milestone = (t % 5 == 0)
	local bsz = (t == TIERS and L.badge + 14) or (milestone and L.badge + 8) or L.badge
	local asset = (t == TIERS and ic("bp_tier_celestial")) or (milestone and ic("bp_tier_gold")) or ic("bp_tier_badge")
	local wrap = frame(scroll, { Name = "Tier" .. t, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(colX(t), L.tierH / 2), Size = UDim2.fromOffset(bsz, bsz), ZIndex = 8 })
	local ring = frame(wrap, { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(bsz * 0.9, bsz * 0.9), ZIndex = 8, Visible = false })
	corner(ring, bsz) local rs = stroke(ring, 4, WHITE)
	local ringScale = new("UIScale", { Scale = 1 }, ring)
	local im = img(wrap, asset, { Name = "Badge", Size = UDim2.fromScale(1, 1), ZIndex = 9 })
	local _, setN = otext(wrap, { name = "Num", text = tostring(t), x = 0, y = -bsz * 0.07, w = bsz, h = bsz, size = math.floor(bsz * 0.46), sw = 7, sh = 2, z = 11 })
	badges[t] = { wrap = wrap, img = im, ring = ring, ringStroke = rs, ringScale = ringScale, milestone = milestone }
end
-- cards
local slots = { Free = {}, Premium = {} }
local hidePreviewRef -- set once the preview popover exists
local claimOne -- forward
local preview -- forward
for t = 1, TIERS do
	for _, track in ipairs({ "Free", "Premium" }) do
		local r = reward(track, t)
		local y = track == "Free" and L.freeY or L.premY
		local x = colX(t) - CW / 2
		if not r then
			-- empty free slot: a faint dotted ring keeps the rhythm
			local holder = frame(scroll, { Name = "Empty" .. t, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(CW, CH), ZIndex = 6 })
			for k = 0, 11 do
				local a = k / 12 * math.pi * 2
				local d = frame(holder, { Name = "Dot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CW / 2 + math.cos(a) * 28, CH / 2 + math.sin(a) * 28),
					Size = UDim2.fromOffset(6, 6), BackgroundColor3 = INK, BackgroundTransparency = 0.85, ZIndex = 6 })
				corner(d, 3)
			end
		else
			local asset, pal, big, small = rewardLook(r)
			if r.kit == "Seraph" then pal = "teal" end
			local c = ctx.card(scroll, x, y, CW, CH, pal, { name = track .. t, hero = r.milestone == true })
			local fw = CW - 8
			local isz = L.icon
			ctx.art(c, fw / 2, L.artY, isz * 2.3, r.milestone and 0.55 or 0.4, isz * 1.7, { (fw - isz) / 2, L.artY - isz / 2, isz, isz }, asset)
			otext(c.face, { name = "Big", text = big, x = 0, y = L.bigY, w = fw, h = 34, size = fitSize(big, PHONE and 20 or 26, fw - 14), sw = 8, sh = 3, z = 10 })
			-- v247: the small name keeps clear of the lock badge in the corner (it covered "CASH POTION"): fit into the width
			-- left of the lock (kept centred), and a two-word name that would shrink goes onto two lines instead
			local sTxt, sz0 = string.upper(small), PHONE and 12 or 14
			local sAvail = fw - 2 * (PHONE and 22 or 26)
			local sSize, sY, sH, sWrap = fitSize(sTxt, sz0, sAvail), L.smallY, 22, false
			if sSize < sz0 - 1 and string.find(sTxt, " ", 1, true) then
				local wMax = 0
				for wd in string.gmatch(sTxt, "%S+") do wMax = math.max(wMax, K.textW(wd, sz0)) end
				sSize, sWrap = (wMax > sAvail) and math.max(10, math.floor(sz0 * sAvail / wMax)) or sz0, true
				sH = sSize * 2 + 4
				sY = L.smallY - math.floor(sSize / 2) - 1
			end
			local smallL, _, smallD = otext(c.face, { name = "Small", text = sTxt, x = math.floor((fw - sAvail) / 2), y = sY, w = sAvail, h = sH, wrap = sWrap, lineH = 0.95,
				size = sSize, sw = 5, sh = 2, z = 10 })
			local e = { c = c, r = r, track = track, t = t, small = smallL, smallD = smallD }
			e.dim = frame(c.face, { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 1, ZIndex = 24 })
			corner(e.dim, 18)
			e.whiten = frame(c.face, { Name = "Whiten", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 24 })
			corner(e.whiten, 18)
			e.lock = img(c.slot, ic("ui_lock"), { Name = "Lock", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -14, 1, -14), Size = UDim2.fromOffset(30, 30), ZIndex = 32, Visible = false }) -- v247: tucked into the corner
			e.plock = img(c.slot, ic("bp_lock_premium"), { Name = "PremiumLock", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -15, 1, -15), Size = UDim2.fromOffset(34, 34), ZIndex = 32, Visible = false }) -- v247: tucked into the corner
			e.plockScale = new("UIScale", { Scale = 1 }, e.plock)
			e.check = img(c.slot, ic("ui_check"), { Name = "Check", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CW / 2, L.artY + 2), Size = UDim2.fromOffset(isz * 0.95, isz * 0.95),
				Rotation = -12, ZIndex = 32, Visible = false })
			local TGH = PHONE and 26 or 32
			local tag = frame(c.slot, { Name = "ClaimTag", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, PHONE and -14 or -18), Size = UDim2.fromOffset(CW - 18, TGH),
				BackgroundColor3 = WHITE, ZIndex = 33, Visible = false })
			corner(tag, TGH / 2) stroke(tag, 3)
			K.grad(tag, "lime") K.gloss(tag, TGH, TGH / 2, 33)
			otext(tag, { name = "TagText", text = "CLAIM!", x = 0, y = -1, w = CW - 18, h = TGH, size = PHONE and 15 or 19, sw = 6, sh = 2, z = 34 })
			fx:pillPulse(new("UIScale", { Scale = 1 }, tag), nil, nil, c.g)
			e.tag = tag
			e.bob = 0
			local b = hit(c.slot, "Button", 40)
			ctx.wire(c, b, function() claimOne(e) end)
			slots[track][t] = e
		end
	end
end
-- arrows
local function arrow(side)
	local s = PHONE and 42 or 48
	local x = side < 0 and (SX - s / 2 + 4) or (SX + SWID - s / 2 - 4)
	local w = K.shadowedImg(panel, ic(side < 0 and "ui_arrow_l" or "ui_arrow_r"), x, TR[2] + L.premY - s / 2 - 4, s, s, 45, 3, 0.55, side < 0 and "ArrowL" or "ArrowR")
	local b = hit(w, "Arrow", 46)
	b.Activated:Connect(function()
		K.sfx("Click", 0.4)
		local maxX = math.max(0, CANVAS - SWID)
		tween(scroll, 0.25, { CanvasPosition = Vector2.new(math.clamp(scroll.CanvasPosition.X + side * PITCH * 4, 0, maxX), 0) })
	end)
	return w
end
local arrowL, arrowR = arrow(-1), arrow(1)
local function updateArrows()
	local maxX = math.max(0, CANVAS - SWID)
	arrowL.Visible = scroll.CanvasPosition.X > 4
	arrowR.Visible = scroll.CanvasPosition.X < maxX - 4
end
scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function() updateArrows() if hidePreviewRef then hidePreviewRef() end end)
-- mouse wheel + drag scroll sideways (touch scrolls natively)
scroll.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseWheel then
		local maxX = math.max(0, CANVAS - SWID)
		scroll.CanvasPosition = Vector2.new(math.clamp(scroll.CanvasPosition.X - input.Position.Z * PITCH, 0, maxX), 0)
	end
end)
do
local dragging, dragStart, canvasStart = false, 0, 0
scroll.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = true dragStart = input.Position.X canvasStart = scroll.CanvasPosition.X end
end)
UIS.InputChanged:Connect(function(input)
	if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
		local maxX = math.max(0, CANVAS - SWID)
		scroll.CanvasPosition = Vector2.new(math.clamp(canvasStart + (dragStart - input.Position.X) / math.max(ctx.fitScale.Scale, 0.3), 0, maxX), 0)
	end
end)
UIS.InputEnded:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end end)
end

-- ===== SERAPH panel (right) =====
local SP = L.seraph
local SPW, SPH = SP[3] - 8, SP[4] - 8
local sera = ctx.card(panel, SP[1], SP[2], SP[3], SP[4], "teal", { name = "SeraphPanel", hero = true, radius = 24, noCascade = false })
local sface = sera.face
-- moving gold edge (inner 3 px stroke whose gradient turns)
local edge = frame(sface, { Name = "GoldEdge", Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), ZIndex = 19 })
corner(edge, 21)
local edgeStroke = stroke(edge, 3, WHITE)
local edgeGrad = new("UIGradient", { Color = K.seq({ hex("FFE23A"), hex("FFFFFF"), hex("FFAE1F"), hex("FFE23A") }, { 0, 0.35, 0.7, 1 }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(1, 0) }) }, edgeStroke)
local VPW, VPH = L.vpW, L.vpH
local VP = VPH
local vpY = L.vpY
local vpCX = SPW / 2
local glowS = img(sface, ART.fx_softglow, { Name = "HeroGlow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(vpCX, vpY + VP / 2), Size = UDim2.fromOffset(VPW * 1.2, VPW * 1.2),
	ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 0.05, ZIndex = 2 })
local raysS = img(sface, ART.rays_hero or ART.rays_card, { Name = "HeroRays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(vpCX, vpY + VP / 2),
	Size = UDim2.fromOffset(VPW * 1.7, VPW * 1.7), ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 0.73, ZIndex = 2 })
fx:spin(raysS, sera.g, 4, 0)
do
local seraMotes = frame(sface, { Name = "Motes", Size = UDim2.fromScale(1, 1), ZIndex = 3 })
makeMotes(seraMotes, L.motes * 2, SPW, SPH, hex("D9FFF8"), 3, 1)
end
-- "PREMIUM" micro chip + TIER 25 ribbon
do
local pch = frame(sface, { Name = "PremChip", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(SPW / 2, PHONE and 6 or 8), Size = UDim2.fromOffset(PHONE and 96 or 110, 22), BackgroundColor3 = WHITE, ZIndex = 21 })
corner(pch, 11) stroke(pch, 3)
K.grad(pch, { "D98CFF", "A95CF5", "8240E8" })
otext(pch, { name = "PremText", text = "PREMIUM", x = 0, y = -1, w = PHONE and 96 or 110, h = 22, size = PHONE and 13 or 15, sw = 5, sh = 1, z = 22 })
end
local ribW = math.floor(SPW * 0.82)
local ribH = math.floor(ribW * 320 / 1024)
local rib = img(sface, ic("ui_ribbon"), { Name = "Ribbon", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(SPW / 2, PHONE and 20 or 24), Size = UDim2.fromOffset(ribW, ribH), ZIndex = 20,
	ScaleType = Enum.ScaleType.Stretch })
otext(rib, { name = "RibbonText", text = "TIER 25", x = 0, y = -ribH * 0.06, w = ribW, h = ribH, size = PHONE and 24 or 30, sw = 8, sh = 3, z = 22 })
-- the 3D Seraph (RS.BPPreview.Seraph), turntable; portrait fallback, never an empty box
local function makeSeraphView(parent, w, h, cx, cy, z)
	local holder = frame(parent, { Name = "SeraphView", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(w, h), ZIndex = z })
	local fallback = img(holder, PORTRAIT.Seraph, { Name = "Portrait", Size = UDim2.fromScale(1, 1), ZIndex = z + 1 })
	local view = { holder = holder, active = false, ang = 0 }
	local function build(src)
		if view.vf or not src then return end
		local ok = pcall(function()
			local vf = new("ViewportFrame", { Name = "VF", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(190, 205, 225),
				LightColor = WHITE, LightDirection = Vector3.new(-1, -1.2, -0.6), ZIndex = z + 1 }, holder)
			local wm = new("WorldModel", {}, vf)
			local m = src:Clone()
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BaseScript") or d:IsA("ModuleScript") then d:Destroy()
				elseif d:IsA("BasePart") then d.Anchored = true end
			end
			local hum = m:FindFirstChildOfClass("Humanoid")
			if hum then hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff end
			m.Parent = wm
			local root = m.PrimaryPart or m:FindFirstChild("HumanoidRootPart")
			local rot = root and (root.CFrame - root.CFrame.Position) or CFrame.new()
			m:PivotTo(CFrame.new() * rot:Inverse() * (m:GetPivot() - m:GetPivot().Position))
			local bcf, bsize = m:GetBoundingBox()
			local center = bcf.Position
			view.base = m:GetPivot() - center
			view.model = m
			local cam = new("Camera", { FieldOfView = 30 }, vf)
			vf.CurrentCamera = cam
			local hgt = math.max(bsize.Y, bsize.X * 0.9, 4)
			local d = (hgt / 2 * 1.12) / math.tan(math.rad(15))
			cam.CFrame = CFrame.lookAt(Vector3.new(0, hgt * 0.04, -d), Vector3.new(0, 0, 0))
			view.vf = vf
		end)
		if ok and view.vf then fallback.Visible = false end
	end
	local function find()
		local f = RS:FindFirstChild("BPPreview")
		local s = f and f:FindFirstChild("Seraph")
		if s then build(s) end
		return f
	end
	local f = find()
	if not f then
		local con
		con = RS.ChildAdded:Connect(function(c)
			if c.Name == "BPPreview" then
				con:Disconnect()
				task.wait(0.2)
				local s = c:FindFirstChild("Seraph") or c:WaitForChild("Seraph", 10)
				if s then build(s) end
			end
		end)
	elseif not f:FindFirstChild("Seraph") then
		task.spawn(function() local s = f:WaitForChild("Seraph", 10) if s then build(s) end end)
	end
	function view.step(dt, t)
		if not view.model or not view.active then return end
		view.ang = (view.ang + dt * math.rad(18)) % (math.pi * 2)
		local bob = 0.15 * math.sin(t * 6.28 / 2.4)
		view.model:PivotTo(CFrame.new(0, bob, 0) * CFrame.Angles(0, view.ang, 0) * view.base)
	end
	return view
end
local seraView = makeSeraphView(sface, VPW, VPH, vpCX, vpY + VPH / 2, 6)
local eyeS = PHONE and 38 or 44
local eyeWrap = K.shadowedImg(sface, ic("ui_eye"), vpCX + VPW / 2 - eyeS - 2, vpY + 2, eyeS, eyeS, 24, 3, 0.55, "PreviewEye")
local eyeBtn = hit(eyeWrap, "Preview", 40)
local ny = vpY + VP + (PHONE and 0 or 2)
otext(sface, { name = "SeraphName", text = "SERAPH", x = 0, y = ny, w = SPW, h = L.name + 8, size = L.name, sw = 10, sh = 4, z = 20 })
local celY = ny + L.name + (PHONE and 6 or 8) -- v245: PC gaps tightened so the price chip clears the GLIDE line
local celW = PHONE and 150 or 190
local cel = frame(sface, { Name = "CelestialChip", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(SPW / 2, celY), Size = UDim2.fromOffset(celW, PHONE and 26 or 30),
	BackgroundColor3 = WHITE, ZIndex = 20 })
corner(cel, 15) stroke(cel, 3)
local celGrad = new("UIGradient", { Color = K.seq({ hex("2FD4C0"), hex("FFFFFF"), hex("FFD43B"), hex("2FD4C0") }, { 0, 0.4, 0.75, 1 }) }, cel)
otext(cel, { name = "CelText", text = "C E L E S T I A L", x = 0, y = -1, w = celW, h = PHONE and 26 or 30, size = PHONE and 15 or 18, sw = 6, sh = 2, z = 21 })
local tagY = celY + (PHONE and 30 or 36)
if not PHONE then
	otext(sface, { name = "Tagline", text = "The best blessing in the game.", x = 8, y = tagY, w = SPW - 16, h = 26, size = 19, sw = 6, sh = 2, z = 20 })
	tagY += 30
end
do
	local row = frame(sface, { Name = "AbilityRow", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(SPW / 2, tagY), Size = UDim2.fromOffset(SPW - 24, 30), ZIndex = 20 })
	local txt = "GLIDE  \u{B7}  slow your fall"
	local ts = PHONE and 14 or 17
	local tw = K.textW(txt, ts)
	local x0 = (SPW - 24 - (tw + 32)) / 2
	img(row, ic("act_blessing"), { Position = UDim2.fromOffset(x0, 1), Size = UDim2.fromOffset(28, 28), ZIndex = 21 })
	otext(row, { name = "AbilityText", text = txt, x = x0 + 32, y = 0, w = tw + 6, h = 30, size = ts, sw = 5, sh = 2, z = 21, alignX = Enum.TextXAlignment.Left })
end
-- bottom button
local btnH = L.btnH
local sbtn = ctx.pill(sface, 12, SPH - btnH - 12, SPW - 24, btnH, "UNLOCK PREMIUM", { pal = "lime", size = PHONE and 19 or 23, name = "SeraphBtn", noCascade = true })
local sbtnPulse = new("UIScale", { Scale = 1 }, sbtn.pop)
local priceChip = frame(sbtn.slot, { Name = "PriceChip", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, PHONE and 6 or 14), Size = UDim2.fromOffset(110, 28), BackgroundColor3 = WHITE, ZIndex = 45, Visible = false })
corner(priceChip, 14) stroke(priceChip, 3)
img(priceChip, ART.robux_dark or "", { Position = UDim2.fromOffset(6, 3), Size = UDim2.fromOffset(22, 22), ZIndex = 46 })
local priceText = ptext(priceChip, { text = "", x = 30, y = 0, w = 74, h = 28, size = 17, color = INK, z = 46 })
local miniBar = ctx.bar(sface, 18, SPH - btnH - 12, SPW - 36, btnH - 22, { z = 30, size = PHONE and 16 or 19, pal = "teal", name = "SeraphProgress" })
miniBar.track.Visible = false
local GPID = tonumber(BP.PremiumGamePassId) or 0
if GPID > 0 then
	task.spawn(function()
		local ok, info = pcall(function() return MPS:GetProductInfo(GPID, Enum.InfoType.GamePass) end)
		if ok and info and info.PriceInRobux then priceText.Text = fmt(info.PriceInRobux) end
	end)
end

-- ===== state =====
local function applyState(e)
	local s = claimState(e.track, e.t)
	e.state = s
	e.dim.BackgroundTransparency = (s == "locked") and 0.55 or ((s == "premium") and 1 or 1)
	e.whiten.BackgroundTransparency = (s == "claimed") and 0.45 or 1
	if s == "premium" then e.dim.BackgroundColor3 = hex("4B2A8A") e.dim.BackgroundTransparency = 0.5 else e.dim.BackgroundColor3 = INK end
	e.lock.Visible = (s == "locked")
	e.plock.Visible = (s == "premium")
	e.check.Visible = (s == "claimed")
	e.tag.Visible = (s == "claimable")
	e.small.Visible = (s ~= "claimable")
	if e.smallD then e.smallD.Visible = (s ~= "claimable") end
	e.c.ring.Thickness = (s == "claimable") and 4 or 0
	e.c.ring.Transparency = (s == "claimable") and 0 or 1
end
local lastTier = nil
local function refresh()
	local xp = xpNow()
	local tier, into, need = BP:progress(xp)
	setTierNum(tostring(tier))
	if need <= 0 then xpBar.set(1, "MAX TIER!") else xpBar.set(into / need, fmt(into) .. " / " .. fmt(need) .. " XP") end
	local frac = need > 0 and math.min(into / need, 0.999) or 0
	railFill.Size = UDim2.fromScale(math.clamp((tier - 1 + frac) / (TIERS - 1), 0, 1), 1)
	for t, b in ipairs(badges) do
		local reached = tier >= t
		if not b.milestone and t ~= TIERS then
			b.img.ImageColor3 = reached and WHITE or Color3.fromRGB(196, 196, 212)
		else
			b.img.ImageColor3 = reached and WHITE or Color3.fromRGB(222, 222, 232)
		end
		b.ring.Visible = (t == tier)
	end
	local ready = 0
	for _, track in ipairs({ "Free", "Premium" }) do
		for t = 1, TIERS do
			local e = slots[track][t]
			if e then applyState(e) if e.state == "claimable" then ready += 1 end end
		end
	end
	setPip(tostring(ready))
	caPip.Visible = ready > 0
	if ready > 0 then
		ctx.setPal(caCard, "gold") caIcon.Image = ic("bp_claim_all") setCaText("CLAIM ALL!")
	else
		ctx.setPal(caCard, "grey") caIcon.Image = ic("ui_check") setCaText("ALL CLAIMED")
	end
	caText.TextSize = fitSize(caText.Text, 26, caW - 84)
	if caDrop then caDrop.TextSize = caText.TextSize end
	-- season timer
	local ends = tonumber(BP.SeasonEndsUtc)
	if ends then
		local left = math.max(0, ends - os.time())
		local d, h = math.floor(left / 86400), math.floor(left % 86400 / 3600)
		setTimer(d > 0 and (d .. "d " .. h .. "h left") or (h .. "h left"))
		timerChip.Visible = true
	else timerChip.Visible = false end
	-- seraph button
	local sState = claimState("Premium", TIERS)
	miniBar.track.Visible = false
	sbtn.slot.Visible = true
	priceChip.Visible = false
	sbtn.btn.Visible = true
	if not premium() then
		if GPID > 0 then sbtn.set("UNLOCK PREMIUM") ctx.setPal(sbtn, "lime") priceChip.Visible = priceText.Text ~= ""
		else sbtn.set("COMING SOON") ctx.setPal(sbtn, "grey") end
	elseif sState == "locked" then
		sbtn.slot.Visible = false
		miniBar.track.Visible = true
		miniBar.set(math.clamp((tier - 1 + frac) / (TIERS - 1), 0, 1), "TIER " .. tier .. " / " .. TIERS)
	elseif sState == "claimable" then
		sbtn.set("CLAIM SERAPH!") ctx.setPal(sbtn, "gold")
	else
		local eq = pl:GetAttribute("CurrentKit") == "Seraph"
		sbtn.set(eq and "EQUIPPED" or "EQUIP SERAPH") ctx.setPal(sbtn, eq and "grey" or "lime")
	end
	lastTier = tier
end

-- ===== FX helpers =====
local function centerOf(e) local ap, as = e.c.slot.AbsolutePosition, e.c.slot.AbsoluteSize return ap + as / 2 end
local function celebrate(e, big)
	if K.reduced() then return end
	local p = centerOf(e)
	fx:burst(ctx.overlay, ART.fx_sparkle, p, ctx.fitScale.Scale, big and 22 or 14)
	fx:ripple(ctx.overlay, ART.fx_ripple, p, ctx.fitScale.Scale)
end
local function flip(e)
	if K.reduced() then applyState(e) return end
	local s = e.c.inScale
	tween(s, 0.08, { Scale = 0.94 })
	task.delay(0.08, function() applyState(e) tween(s, 0.14, { Scale = 1 }, Enum.EasingStyle.Back) end)
end
local function shake(e)
	local p = e.c.pop
	for i = 1, 4 do task.delay((i - 1) * 0.04, function() p.Position = UDim2.new(0.5, (i % 2 == 0) and 5 or -5, 0.5, 0) end) end
	task.delay(0.17, function() p.Position = UDim2.fromScale(0.5, 0.5) end)
end

-- ===== reveal overlay (kits: mini reveal; Seraph: full celestial reveal) =====
local revealGui = frame(gui, { Name = "Reveal", Size = UDim2.fromScale(1, 1), ZIndex = 40, Visible = false })
local revealDim = frame(revealGui, { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("0F1428"), BackgroundTransparency = 0.25, ZIndex = 70 })
revealDim.Active = true
local flash = frame(revealGui, { Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 79 })
local rbox = frame(revealGui, { Name = "Box", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(640, 560), ZIndex = 71 })
local rboxScale = new("UIScale", { Scale = 1 }, rbox)
local rRays = img(rbox, ART.rays_hero or ART.rays_card, { Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(320, 230), Size = UDim2.fromOffset(760, 760),
	ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 0.45, ZIndex = 71 })
local rGlow = img(rbox, ART.fx_softglow, { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(320, 230), Size = UDim2.fromOffset(460, 460),
	ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 0.1, ZIndex = 72 })
local rArtHolder = frame(rbox, { Name = "ArtHolder", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(320, 230), Size = UDim2.fromOffset(340, 340), ZIndex = 73 })
local rArtScale = new("UIScale", { Scale = 1 }, rArtHolder)
local rPortrait = img(rArtHolder, "", { Name = "Portrait", Size = UDim2.fromScale(1, 1), ZIndex = 74 })
local rSera = makeSeraphView(rArtHolder, 340, 340, 170, 170, 74)
local rTitle, setRTitle = otext(rbox, { name = "RevealTitle", text = "", x = 0, y = 404, w = 640, h = 64, size = 50, sw = 12, sh = 5, z = 76 })
do
local revealMotes = frame(rbox, { Name = "Motes", Size = UDim2.fromScale(1, 1), ZIndex = 72 })
makeMotes(revealMotes, 26, 640, 560, hex("FFF3B0"), 72, 1)
end
local rEquip = ctx.pill(rbox, 120, 474, 220, 70, "EQUIP NOW", { pal = "lime", size = 26, name = "RevealEquip", noCascade = true })
local rLater = ctx.pill(rbox, 352, 474, 168, 70, "LATER", { pal = "grey", size = 26, name = "RevealLater", noCascade = true })
local revealKit = nil
local revealToken = 0
local function closeReveal()
	revealToken += 1
	revealGui.Visible = false
	rSera.active = false
end
local function reveal(kit, rarity, featured, previewOnly)
	revealToken += 1
	local my = revealToken
	revealKit = kit
	rboxScale.Scale = math.clamp(ctx.fitScale.Scale * 1.05, 0.45, 1.2)
	revealGui.Visible = true
	local pal = K.cols3(featured and "teal" or (K.RARITY[rarity or "EPIC"] or "purple"))
	rRays.ImageColor3 = featured and hex("FFE7A0") or pal[1]
	local isSera = kit == "Seraph" and rSera.vf ~= nil
	rSera.holder.Visible = isSera
	rSera.active = isSera
	rPortrait.Visible = not isSera
	rPortrait.Image = PORTRAIT[kit] or ic("act_blessing")
	local full = string.upper(kit) .. " UNLOCKED!"
	setRTitle("")
	rEquip.slot.Visible = true
	if previewOnly then
		setRTitle(string.upper(kit) .. "  \u{B7}  TIER 25")
		rArtScale.Scale = 1
		rEquip.slot.Visible = claimed("Premium", TIERS)
		return
	end
	if K.reduced() then
		setRTitle(full) rArtScale.Scale = 1
	else
		if featured then
			flash.BackgroundTransparency = 0
			tween(flash, 0.35, { BackgroundTransparency = 1 })
			K.sfx("Claim", 0.9)
		end
		rArtScale.Scale = 0.3
		tween(rArtScale, 0.35, { Scale = 1.1 }, Enum.EasingStyle.Back)
		task.delay(0.36, function() if my == revealToken then tween(rArtScale, 0.18, { Scale = 1 }) end end)
		for i = 1, #full do
			task.delay(0.25 + i * (featured and 0.06 or 0.035), function() if my == revealToken then setRTitle(string.sub(full, 1, i)) end end)
		end
		task.delay(0.3, function()
			if my ~= revealToken then return end
			local p = rArtHolder.AbsolutePosition + rArtHolder.AbsoluteSize / 2
			fx:burst(ctx.overlay, ART.fx_sparkle, p, rboxScale.Scale, featured and 30 or 18)
		end)
	end
	rEquip.set("EQUIP NOW") ctx.setPal(rEquip, "lime")
end
rEquip.btn.Activated:Connect(function()
	local ev = RS:FindFirstChild("SelectKit")
	if ev and revealKit then
		if pl:GetAttribute("InRound") == true then
			ctx.toast("Equip " .. tostring(revealKit) .. " in the lobby!", hex("E8A317")) -- v236: refused mid-round by the server
		else
			ev:FireServer(revealKit) K.sfx("Equip", 0.6)
		end
	end
	closeReveal()
end)
rLater.btn.Activated:Connect(closeReveal)

-- ===== preview popover (tap a card that can't be claimed right now) =====
local pop = frame(panel, { Name = "Preview", Size = UDim2.fromOffset(PHONE and 300 or 330, PHONE and 196 or 214), BackgroundColor3 = WHITE, ZIndex = 85, Visible = false })
corner(pop, 22) stroke(pop, 4)
do local d = frame(pop, { Name = "Drop", Position = UDim2.fromOffset(0, 6), Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("0A0A19"), BackgroundTransparency = 0.7, ZIndex = 84 }) corner(d, 22) end
local popW = PHONE and 300 or 330
local popIcon = img(pop, "", { Name = "Icon", Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(84, 84), ZIndex = 86 })
local popName, setPopName, popNameDrop = otext(pop, { name = "PName", text = "", x = 104, y = 10, w = popW - 114, h = 40, size = 24, sw = 7, sh = 3, z = 86, alignX = Enum.TextXAlignment.Left })
local popSub = ptext(pop, { text = "", x = 104, y = 50, w = popW - 114, h = 22, size = 16, color = hex("8240E8"), alignX = Enum.TextXAlignment.Left, z = 86 })
local popDesc = ptext(pop, { text = "", x = 14, y = 98, w = popW - 28, h = 50, size = 16, wrap = true, alignX = Enum.TextXAlignment.Left, alignY = Enum.TextYAlignment.Top, z = 86 })
local popBtn = ctx.pill(pop, 14, (PHONE and 196 or 214) - 58, popW - 28, 50, "", { pal = "grey", size = 20, name = "PopBtn", noCascade = true, z = 88 })
local popEntry = nil
local function hidePreview() pop.Visible = false popEntry = nil end
hidePreviewRef = hidePreview
preview = function(e)
	if popEntry == e and pop.Visible then hidePreview() return end
	popEntry = e
	local asset, _, big, small = rewardLook(e.r)
	popIcon.Image = asset
	setPopName(e.r.type == "kit" and string.upper(e.r.kit) or (big .. " " .. small))
	popName.TextSize = fitSize(popName.Text, 24, popW - 120)
	if popNameDrop then popNameDrop.TextSize = popName.TextSize end
	popSub.Text = "Tier " .. e.t .. "  \u{B7}  " .. (e.track == "Premium" and "Premium" or "Free")
	popDesc.Text = rewardDesc(e.r)
	local s = claimState(e.track, e.t)
	if s == "premium" then popBtn.set(GPID > 0 and "UNLOCK PREMIUM" or "PREMIUM SOON") ctx.setPal(popBtn, GPID > 0 and "lime" or "grey")
	elseif s == "locked" then popBtn.set("REACH TIER " .. e.t) ctx.setPal(popBtn, "grey")
	elseif s == "claimed" then popBtn.set("CLAIMED") ctx.setPal(popBtn, "grey")
	else popBtn.set("CLAIM!") ctx.setPal(popBtn, "lime") end
	-- above the card, inside the panel
	local pAbs = panel.AbsolutePosition
	local sc = math.max(ctx.fitScale.Scale, 0.01)
	local cAbs = e.c.slot.AbsolutePosition
	local cx = (cAbs.X - pAbs.X) / sc + CW / 2
	local cy = (cAbs.Y - pAbs.Y) / sc
	local px = math.clamp(cx - popW / 2, 10, L.W - 20 - popW)
	local ph = PHONE and 196 or 214
	local py = cy - ph - 8
	if py < 10 then py = cy + CH + 8 end
	if py + ph > L.H - 20 then py = math.max(10, L.H - 20 - ph) end
	pop.Position = UDim2.fromOffset(px, py)
	pop.Visible = true
end
local buyEv = RS:FindFirstChild("BattlePassPurchase")
local function tryBuy()
	if premium() then ctx.toast("Your Premium pass is active!", hex("1FAA50")) return end
	if GPID <= 0 then ctx.toast("Premium unlocks soon!", NAVY) return end
	buyEv = buyEv or RS:FindFirstChild("BattlePassPurchase")
	if buyEv then buyEv:FireServer() end
end
popBtn.btn.Activated:Connect(function()
	local e = popEntry
	if not e then return end
	local s = claimState(e.track, e.t)
	hidePreview()
	if s == "claimable" then claimOne(e) elseif s == "premium" then tryBuy() end
end)

-- ===== claiming =====
local claimEv = RS:FindFirstChild("BattlePassClaim")
local claimAllEv = RS:FindFirstChild("BattlePassClaimAll")
local claimedEv = RS:FindFirstChild("BattlePassClaimed")
local pending = {}
claimOne = function(e)
	local s = claimState(e.track, e.t)
	if s ~= "claimable" then preview(e) return end
	hidePreview()
	claimEv = claimEv or RS:FindFirstChild("BattlePassClaim")
	if not claimEv then ctx.toast("Try again in a moment!", hex("FF3B5C")) shake(e) return end
	claimEv:FireServer(e.track, e.t)
	K.sfx("Claim", 0.5)
	tween(e.c.inScale, 0.08, { Scale = 0.94 })
	task.delay(0.1, function() tween(e.c.inScale, 0.14, { Scale = 1 }, Enum.EasingStyle.Back) end)
	local key = e.track .. e.t
	pending[key] = os.clock()
	task.delay(2, function()
		if pending[key] and not claimed(e.track, e.t) then pending[key] = nil shake(e) ctx.toast("Try again!", hex("FF3B5C")) end
	end)
	if not (claimedEv or RS:FindFirstChild("BattlePassClaimed")) then
		-- older server without the "what you got" event: celebrate right away
		celebrate(e) local _, _, big, small = rewardLook(e.r) ctx.toast("+" .. big .. " " .. small, hex("1FAA50"))
	end
end
local function summaryText(list)
	local cash, rolls, items = 0, 0, {}
	for _, it in ipairs(list) do
		local r = it.reward or reward(it.track, it.tier) or {}
		if it.dupe and it.dupe.cash then cash += it.dupe.cash
		elseif r.type == "cash" then cash += r.amt or 0
		elseif r.type == "rolls" then rolls += r.amt or 0
		elseif r.type == "potion" or r.type == "kit" then local _, _, _, small = rewardLook(r) table.insert(items, r.type == "kit" and string.upper(r.kit) or small) end
	end
	local parts = {}
	if cash > 0 then table.insert(parts, "+" .. fmt(cash) .. " Cash") end
	if rolls > 0 then table.insert(parts, "+" .. rolls .. (rolls == 1 and " Roll" or " Rolls")) end
	for _, s in ipairs(items) do table.insert(parts, s) end
	return table.concat(parts, "  \u{B7}  ")
end
local function onClaimed(list)
	if type(list) ~= "table" or #list == 0 then return end
	table.sort(list, function(a, b) if a.tier ~= b.tier then return (a.tier or 0) < (b.tier or 0) end return a.track == "Free" end)
	local kitReveal
	for i, it in ipairs(list) do
		pending[(it.track or "") .. tostring(it.tier)] = nil
		local e = slots[it.track] and slots[it.track][it.tier]
		if e then task.delay((i - 1) * 0.04, function() if gui.Enabled then celebrate(e, it.featured) flip(e) end end) end
		local r = it.reward or (e and e.r)
		if r and r.type == "kit" and not it.dupe then
			if not kitReveal or it.featured then kitReveal = { kit = r.kit, rarity = r.rarity, featured = it.featured or r.kit == "Seraph" } end
		end
	end
	local msg = (#list > 1 and ("Claimed " .. #list .. " rewards  \u{B7}  ") or "") .. summaryText(list)
	for _, it in ipairs(list) do if it.dupe and it.dupe.kit then msg ..= "  (you own " .. it.dupe.kit .. ")" break end end
	ctx.toast(msg, hex("1FAA50"))
	K.sfx("Claim", 0.6)
	if kitReveal and gui.Enabled then task.delay(0.25 + #list * 0.04, function() reveal(kitReveal.kit, kitReveal.rarity, kitReveal.featured) end) end
	task.defer(refresh)
end
local function bindClaimed(ev)
	if ev and ev:IsA("RemoteEvent") then claimedEv = ev ev.OnClientEvent:Connect(onClaimed) end
end
if claimedEv then bindClaimed(claimedEv) else
	task.spawn(function() bindClaimed(RS:WaitForChild("BattlePassClaimed", 30)) end)
end
local caBusy = 0
caBtn.Activated:Connect(function()
	if os.clock() < caBusy then return end
	local ready = BP:claimable(function(n) return pl:GetAttribute(n) end)
	if #ready == 0 then ctx.toast("Nothing to claim yet. Play rounds to earn XP!", NAVY) K.sfx("Click", 0.4) return end
	caBusy = os.clock() + 2.1
	tween(caCard.inScale, 0.08, { Scale = 0.94 })
	task.delay(0.1, function() tween(caCard.inScale, 0.14, { Scale = 1 }, Enum.EasingStyle.Back) end)
	claimAllEv = claimAllEv or RS:FindFirstChild("BattlePassClaimAll")
	if claimAllEv then
		claimAllEv:FireServer()
	else
		-- older server: one claim at a time, paced
		claimEv = claimEv or RS:FindFirstChild("BattlePassClaim")
		for i, it in ipairs(ready) do task.delay(0.3 * (i - 1), function() if claimEv then claimEv:FireServer(it.track, it.tier) end end) end
		caBusy = os.clock() + 0.3 * #ready + 0.2
	end
end)
sbtn.btn.Activated:Connect(function()
	local s = claimState("Premium", TIERS)
	if not premium() then tryBuy() return end
	if s == "claimable" then claimOne(slots.Premium[TIERS]) return end
	if s == "claimed" then
		if pl:GetAttribute("CurrentKit") == "Seraph" then ctx.toast("Seraph is equipped!", hex("1FAA50")) return end
		local ev = RS:FindFirstChild("SelectKit")
		-- v236 (reviewer fix): the server refuses kit changes mid-round (KitHandler), so say so instead of a false "equipped!"
		if pl:GetAttribute("InRound") == true then ctx.toast("Equip Seraph in the lobby!", hex("E8A317")) return end
		if ev then ev:FireServer("Seraph") K.sfx("Equip", 0.6) ctx.toast("Seraph equipped!", hex("1FAA50")) end
	end
end)
-- big preview of Seraph (eye): the full celestial view, no claim
eyeBtn.Activated:Connect(function()
	K.sfx("Click", 0.4)
	reveal("Seraph", "CELESTIAL", true, true)
end)

-- premium bought while open: the purple locks shatter left -> right
pl:GetAttributeChangedSignal("BattlePassPremium"):Connect(function()
	if premium() and gui.Enabled and not K.reduced() then
		local n = 0
		for t = 1, TIERS do
			local e = slots.Premium[t]
			if e and e.plock.Visible then
				n += 1
				task.delay(n * 0.03, function()
					tween(e.plockScale, 0.18, { Scale = 1.2 })
					task.delay(0.18, function() tween(e.plockScale, 0.16, { Scale = 0 }) end)
					task.delay(0.36, function() e.plockScale.Scale = 1 applyState(e) end)
				end)
			end
		end
		task.delay(n * 0.03 + 0.4, refresh)
		ctx.toast("Premium unlocked!", hex("1FAA50"))
	else refresh() end
end)

-- ===== per-frame: motes, seraph turntable, gold edge, celestial chip, current-tier ring, claimable bob =====
local hb
local t0 = os.clock()
local function step(dt)
	local t = os.clock() - t0
	local red = K.reduced()
	if not red then stepMotes(dt, t) end
	seraView.step(red and 0 or dt, red and 0 or t)
	rSera.step(dt, t)
	edgeGrad.Rotation = (t * 30) % 360
	celGrad.Offset = Vector2.new(math.sin(t * 1.2) * 0.4, 0)
	if not red then
		rRays.Rotation = (t * 8) % 360
		local tier = lastTier or 1
		local b = badges[math.clamp(tier, 1, TIERS)]
		if b then
			local ph = (t % 1.4) / 1.4
			b.ringScale.Scale = 1 + 0.35 * ph
			b.ringStroke.Transparency = ph
		end
		local readyN = tonumber(caPip.Visible and 1 or 0)
		caPulse.Scale = readyN > 0 and (1 + 0.02 + 0.02 * math.sin(t * 6.28 / 1.2)) or 1
		if claimState("Premium", TIERS) == "claimable" then sbtnPulse.Scale = 1 + 0.03 + 0.03 * math.sin(t * 6.28 / 1.0) else sbtnPulse.Scale = 1 end
	end
end
local function startLoop() if not hb then t0 = os.clock() hb = RunService.RenderStepped:Connect(step) end seraView.active = true end
local function stopLoop() if hb then hb:Disconnect() hb = nil end seraView.active = false closeReveal() hidePreview() sheet.Visible = false end

-- ===== open: sweep to the current tier (1/3 from the left) =====
local swept = false
local function scrollTarget()
	local tier = tierNow()
	local maxX = math.max(0, CANVAS - SWID)
	-- v245 fix: snap to a card boundary so the resting view never starts on a half-clipped card
	local raw = colX(tier) - SWID / 3
	return math.clamp(math.floor(raw / PITCH + 0.5) * PITCH, 0, maxX)
end
ctx.opts.onOpen = function()
	refresh()
	local target = scrollTarget()
	if not swept and not K.reduced() then
		swept = true
		scroll.CanvasPosition = Vector2.zero
		task.delay(0.2, function() tween(scroll, 0.45, { CanvasPosition = Vector2.new(target, 0) }, Enum.EasingStyle.Quad) end)
	else
		scroll.CanvasPosition = Vector2.new(target, 0)
	end
	updateArrows()
	startLoop()
end
ctx.opts.onClose = function() stopLoop() end
pl:GetAttributeChangedSignal("BattlePassXP"):Connect(function()
	local before = lastTier
	refresh()
	if gui.Enabled and before and lastTier and lastTier > before then ctx.toast("TIER " .. lastTier .. " reached!", hex("8240E8")) K.sfx("Claim", 0.5) end
end)
pl:GetAttributeChangedSignal("CurrentKit"):Connect(function() if gui.Enabled then refresh() end end)
pl.AttributeChanged:Connect(function(name)
	if type(name) == "string" and string.sub(name, 1, 3) == "BP_" and gui.Enabled then refresh() end
end)
refresh()
updateArrows()
ctx.ready()
if gui.Enabled then startLoop() end
````

## s0296-part-1

Path: `StarterGui/BattlePassUI/BuilderV5Legacy.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `855470e708d832977f9179091a4c574ae3a482b7b4cf67f76b0b2d7ac8192191`.

````lua
-- BattlePassUI v3 — built on the GameUI design system (bold, depth, gloss, shine)
--__UIWRAP__
local __ok, __err = pcall(function()
local Players = game:GetService("Players")
local TS = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Vide = require(RS:WaitForChild("Vide"))
local UI = require(RS:WaitForChild("GameUI", 10))
local C = UI.C

--===== RESTRAINED, HARMONIOUS PALETTE =====
local rgb = Color3.fromRGB
local P = {
	Ink     = rgb(38, 32, 74),
	Sub     = rgb(142, 152, 190),
	BgTop   = rgb(92, 128, 232),
	BgBot   = rgb(146, 114, 226),
	White   = rgb(255, 255, 255),
	Panel   = rgb(250, 251, 255),
	CardBg  = rgb(255, 255, 255),
	Line    = rgb(214, 224, 244),
	LockBg  = rgb(240, 243, 250),
	Track   = rgb(232, 238, 250),
	Gold    = rgb(250, 190, 60),
	GoldSoft= rgb(255, 226, 150),
	Green   = rgb(74, 205, 138),
	GreenHi = rgb(140, 240, 180),
	Blue    = rgb(90, 168, 245),
	Purple  = rgb(162, 128, 245),
	Orange  = rgb(248, 168, 96),
	Pink    = rgb(244, 132, 180),
}

local pl = Players.LocalPlayer
local sc = pl:FindFirstChildOfClass("PlayerGui") and pl.PlayerGui:WaitForChild("BattlePassUI", 10)
if not sc then sc = game:GetService("StarterGui"):WaitForChild("BattlePassUI") end
if not sc:IsA("ScreenGui") then return end
sc.ResetOnSpawn = false
sc.IgnoreGuiInset = true
sc.DisplayOrder = 193
sc.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sc.Enabled = false
for _, c in ipairs(sc:GetChildren()) do
	if not (c:IsA("LocalScript") or c:IsA("Script")) then c:Destroy() end
end

local BPData = require(RS:WaitForChild("BattlePassData", 10))
local XPL = BPData.XP_PER_LEVEL
local TIERS = BPData.TIERS

local REWARDS = {}
for i = 1, TIERS do
	REWARDS[i] = { prem = BPData.Premium[i], free = BPData.Free[i] or nil }
end

-- reward accent color (used ONLY as a small badge, never a full-card fill)
local function rewardColor(r)
	if r.type=="kit" then
		local m = { COMMON=P.Sub, RARE=P.Blue, EPIC=P.Purple, LEGENDARY=P.Gold, MYTHICAL=P.Pink, CELESTIAL=P.Orange }
		return m[r.rarity or "RARE"] or P.Blue
	end
	if r.type=="potion" then return P.Purple end
	if r.type=="rolls" then return P.Orange end
	if r.type=="cash" then return P.Green end
	return P.Blue
end
local function rewardEmoji(r)
	if r.type=="cash" then return "💰" end
	if r.type=="rolls" then return "🎲" end
	if r.type=="potion" then return "🧪" end
	if r.type=="kit" then return r.kit=="Chronos" and "⏳" or "⭐" end
	return "🎁"
end
local function corner(p,r) return UI.new("UICorner",{CornerRadius=UDim.new(0,r or 12),Parent=p}) end
local function stroke(p,t,col) return UI.new("UIStroke",{Thickness=t or 2,Color=col or P.Line,ApplyStrokeMode=Enum.ApplyStrokeMode.Border,LineJoinMode=Enum.LineJoinMode.Round,Parent=p}) end
local function label(parent, props)
	local l = UI.new("TextLabel", {
		BackgroundTransparency=1, Font=Enum.Font.FredokaOne, Text=props.Text or "",
		TextColor3=props.Color or P.Ink, TextSize=props.Size or 14,
		Size=props.Dim or UDim2.fromScale(1,1), Position=props.Pos or UDim2.new(),
		AnchorPoint=props.Anchor or Vector2.zero, TextXAlignment=props.X or Enum.TextXAlignment.Center,
		TextYAlignment=props.Y or Enum.TextYAlignment.Center, TextWrapped=props.Wrap or false,
		TextScaled=props.Scaled or false, ZIndex=props.Z or 10, Parent=parent,
	})
	if props.Max then UI.new("UITextSizeConstraint",{MaxTextSize=props.Max,MinTextSize=props.Min or 8,Parent=l}) end
	if props.Stroke then UI.textStroke(l, props.Stroke, P.Ink) end
	return l
end

-- window
local backdrop = UI.new("TextButton",{Name="Backdrop",Size=UDim2.fromScale(1,1),BackgroundColor3=P.Ink,BackgroundTransparency=0.55,BorderSizePixel=0,Text="",AutoButtonColor=false,ZIndex=1,Parent=sc})
local DP = require(game:GetService("ReplicatedStorage"):WaitForChild("DeviceProfile")) -- device fit (Tab)
local win = UI.new("Frame",{Name="Main",AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(1180,660),BackgroundColor3=P.White,BorderSizePixel=0,ZIndex=3,Parent=sc})
UI.corner(win,28); UI.stroke(win,6,P.Ink)
local bg = UI.new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=P.White,BorderSizePixel=0,ZIndex=3,Parent=win})
UI.corner(bg,22); UI.grad(bg,P.BgTop,P.BgBot,90)
local winScale = UI.new("UIScale",{Scale=0.85,Parent=win})
UI.new("UISizeConstraint",{MinSize=Vector2.new(0,0),MaxSize=Vector2.new(1320,780),Parent=win})
local scaleTarget = Vide.source(0.85)
local scaleSp
Vide.root(function() scaleSp = Vide.spring(function() return scaleTarget() end,0.45,0.75); scaleTarget(0.85) end)
-- LW x LH = the current layout's design size (1180x660 everywhere except the phone layout, see applyLayout)
local LW, LH = 1180, 660
local BADGE, BADGE_EMOJI = 150, 76
RunService.Heartbeat:Connect(function() local fit = DP.panelFactor(LW, LH); winScale.Scale = scaleSp() * fit; win.Position = UDim2.new(0.5, 0, 0.5, DP.panelOffsetY(LH, fit, sc)) end)
local function closeUI()
	local sm=RS:FindFirstChild("SoundManager"); if sm then pcall(function() require(sm):playSFX("Click",0.4) end) end
	scaleTarget(0.85); task.delay(0.2,function() sc.Enabled=false end)
end
backdrop.MouseButton1Click:Connect(closeUI)

local titleLbl = label(win,{Text="Battle Pass",Size=40,Color=P.White,Pos=UDim2.fromOffset(30,14),Dim=UDim2.new(0.6,0,0,46),X=Enum.TextXAlignment.Left,Stroke=5})
local closeBtn = UI.new("TextButton",{Name="Close",Size=UDim2.fromOffset(48,48),AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-20,0,20),BackgroundColor3=P.White,BorderSizePixel=0,Text="",AutoButtonColor=false,ZIndex=12,Parent=win})
corner(closeBtn,14); stroke(closeBtn,3,P.Line)
label(closeBtn,{Text="X",Size=24,Color=P.Ink,Dim=UDim2.fromScale(1,1),Z=15})
UI.hover(closeBtn,1,1.08)
closeBtn.MouseButton1Click:Connect(closeUI)
-- console (Tab, v11): B on a gamepad closes like the X
sc:SetAttribute("DP_CloseHook", true)
sc:GetAttributeChangedSignal("DP_Close"):Connect(closeUI)


-- top row (white cards, soft)
local top = UI.new("Frame",{Position=UDim2.fromOffset(24,72),Size=UDim2.new(1,-48,0,120),BackgroundTransparency=1,ZIndex=5,Parent=win})
local season = UI.new("Frame",{Size=UDim2.fromOffset(340,120),BackgroundColor3=P.White,BorderSizePixel=0,ZIndex=6,Parent=top})
corner(season,16); stroke(season,2,P.Line)
local seasonLbl = label(season,{Text="Season 9",Size=26,Color=P.Ink,Pos=UDim2.fromOffset(18,12),Dim=UDim2.new(1,-36,0,30),X=Enum.TextXAlignment.Left})
local remainLbl = label(season,{Text="6 weeks 2 days remaining",Size=13,Color=P.Sub,Pos=UDim2.fromOffset(18,42),Dim=UDim2.new(1,-36,0,18),X=Enum.TextXAlignment.Left})
local xpTrack = UI.new("Frame",{Position=UDim2.fromOffset(18,72),Size=UDim2.new(1,-36,0,30),BackgroundColor3=P.LockBg,BorderSizePixel=0,ZIndex=7,Parent=season})
corner(xpTrack,10)
local xpFill = UI.new("Frame",{Name="Fill",Size=UDim2.fromScale(0,1),BackgroundColor3=P.Green,BorderSizePixel=0,ZIndex=8,Parent=xpTrack})
corner(xpFill,10); UI.grad(xpFill,P.GoldSoft,P.Gold,0)
local xpFillTarget = Vide.source(0)
local xpFillSp
Vide.root(function() xpFillSp = Vide.spring(function() return xpFillTarget() end,0.45,0.8) end)
RunService.Heartbeat:Connect(function() xpFill.Size = UDim2.fromScale(xpFillSp(),1) end)
local xpLbl = label(xpTrack,{Text="Lv. 1  ·  500 / 3000",Size=14,Color=P.Ink,Dim=UDim2.fromScale(1,1),Z=9})

local descLbl = label(top,{Text="5 Blessings, 3 Kill Effects, 4 Lobby Gadgets,\n25 Images, 14 Titles!",Size=16,Color=P.White,Pos=UDim2.fromOffset(364,10),Dim=UDim2.fromOffset(320,100),X=Enum.TextXAlignment.Left,Y=Enum.TextYAlignment.Top,Wrap=true,Z=7,Stroke=3})

local btnCol = UI.new("Frame",{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,0,0,0),Size=UDim2.fromOffset(340,120),BackgroundTransparency=1,ZIndex=6,Parent=top})
local buyBtn = UI.new("TextButton",{Name="BuyBP",Size=UDim2.fromOffset(340,54),Position=UDim2.fromOffset(0,4),BackgroundColor3=P.Green,BorderSizePixel=0,Text="",AutoButtonColor=false,ZIndex=7,Parent=btnCol})
corner(buyBtn,14); stroke(buyBtn,3,P.Ink); UI.grad(buyBtn,P.Green,P.Green:Lerp(P.Ink,0.25),90)
local buyLbl = label(buyBtn,{Text="BUY BATTLE PASS",Size=20,Color=P.White,Dim=UDim2.fromScale(1,1),Z=14,Stroke=3})
UI.hover(buyBtn,1,1.03)
local giftBtn = UI.new("TextButton",{Name="GiftBP",Size=UDim2.fromOffset(340,54),Position=UDim2.fromOffset(0,64),BackgroundColor3=P.Gold,BorderSizePixel=0,Text="",AutoButtonColor=false,ZIndex=7,Parent=btnCol})
corner(giftBtn,14); stroke(giftBtn,3,P.Ink); UI.grad(giftBtn,P.GoldSoft,P.Gold,90)
local giftLbl = label(giftBtn,{Text="GIFT BATTLE PASS",Size=20,Color=P.Ink,Dim=UDim2.fromScale(1,1),Z=14})
UI.hover(giftBtn,1,1.03)

-- body
local body = UI.new("Frame",{Position=UDim2.fromOffset(24,204),Size=UDim2.new(1,-48,1,-224),BackgroundTransparency=1,ZIndex=5,Parent=win})
local trackPanel = UI.new("Frame",{Size=UDim2.new(1,-352,1,0),BackgroundColor3=P.White,BorderSizePixel=0,ZIndex=5,Parent=body})
corner(trackPanel,18); stroke(trackPanel,2,P.Line)
local side = UI.new("Frame",{Size=UDim2.new(0,56,1,0),BackgroundColor3=P.Panel,BorderSizePixel=0,ZIndex=6,Parent=trackPanel})
corner(side,18); stroke(side,2,P.Line)
local freeSideLbl = label(side,{Text="FREE\nPASS",Size=13,Color=P.Sub,Pos=UDim2.fromOffset(0,80),Dim=UDim2.new(1,0,0,60)})
local premSideLbl = label(side,{Text="BATTLE\nPASS",Size=13,Color=P.Gold,Pos=UDim2.fromOffset(0,310),Dim=UDim2.new(1,0,0,60)})
local scroll = UI.new("ScrollingFrame",{Name="TierScroll",Position=UDim2.fromOffset(64,12),Size=UDim2.new(1,-76,1,-24),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=5,ScrollBarImageColor3=P.Line,ScrollBarImageTransparency=0.2,ScrollingDirection=Enum.ScrollingDirection.X,CanvasSize=UDim2.fromOffset(TIERS*120+16,0),ZIndex=6,Parent=trackPanel})

local preview = UI.new("Frame",{Name="Preview",Size=UDim2.new(0,328,1,0),AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,0,0,0),BackgroundColor3=P.White,BorderSizePixel=0,ZIndex=5,Parent=body})
corner(preview,18); stroke(preview,2,P.Line)
local prevArt = UI.new("Frame",{Name="Art",Position=UDim2.fromOffset(16,16),Size=UDim2.new(1,-32,0,296),BackgroundColor3=P.Panel,BorderSizePixel=0,ClipsDescendants=true,ZIndex=7,Parent=preview})
corner(prevArt,14); stroke(prevArt,2,P.Line)
local prevName = label(preview,{Text="Select a reward",Size=24,Color=P.Ink,Pos=UDim2.fromOffset(18,318),Dim=UDim2.new(1,-36,0,30),X=Enum.TextXAlignment.Left,Z=7})
local prevSub = label(preview,{Text="Click any tier card to preview",Size=14,Color=P.Sub,Pos=UDim2.fromOffset(18,348),Dim=UDim2.new(1,-36,0,60),X=Enum.TextXAlignment.Left,Y=Enum.TextYAlignment.Top,Wrap=true,Z=7})
local claimBtn = UI.new("TextButton",{Name="ClaimBtn",Size=UDim2.new(1,-32,0,54),AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,1,-16),BackgroundColor3=P.Green,BorderSizePixel=0,Text="",AutoButtonColor=false,ZIndex=8,Parent=preview})
corner(claimBtn,14); stroke(claimBtn,3,P.Ink); UI.grad(claimBtn,P.Green,P.Green:Lerp(P.Ink,0.25),90)
local claimLbl = label(claimBtn,{Text="CLAIM",Size=19,Color=P.White,Dim=UDim2.fromScale(1,1),Z=14,Stroke=3})
UI.hover(claimBtn,1,1.03)

-- tiers
local tiles, chips, selected, claimConn = {}, {}, nil, nil
local cols = {}
local function playerLevel() local xp=pl:GetAttribute("BattlePassXP") or 0; return math.floor(xp/XPL)+1, xp end
local function claimState(track, lv)
	local r = REWARDS[lv] and (track=="Premium" and REWARDS[lv].prem or REWARDS[lv].free)
	if not r then return "empty" end
	if pl:GetAttribute("BP_"..track.."Claimed_"..lv) then return "claimed" end
	local lvl = playerLevel()
	if lvl >= lv and (track=="Free" or pl:GetAttribute("BattlePassPremium")) then return "claimable" end
	return "locked"
end
local function clearArt()
	for _, c in ipairs(prevArt:GetChildren()) do
		if c:IsA("TextLabel") or c:IsA("UIGradient") or c:IsA("Frame") then c:Destroy() end
	end
end
local function setClaimVisual(state, track, lv)
	if claimConn then claimConn:Disconnect() claimConn=nil end
	if state=="claimable" then claimLbl.Text="CLAIM REWARD"
	elseif state=="claimed" then claimLbl.Text="CLAIMED"
	elseif track=="Premium" and not pl:GetAttribute("BattlePassPremium") then claimLbl.Text = (lv==TIERS) and "UNLOCK CHRONOS" or "PURCHASE BATTLE PASS"
	else claimLbl.Text="LOCKED" end
end
local function selectReward(track, lv)
	local r = REWARDS[lv] and (track=="Premium" and REWARDS[lv].prem or REWARDS[lv].free)
	if selected and selected.stroke then selected.stroke.Color = P.Line; selected.stroke.Thickness = 2 end
	for _,t in ipairs(tiles) do if t.track==track and t.lv==lv then selected=t; if t.stroke then t.stroke.Color=P.Gold; t.stroke.Thickness=3 end break end end
	clearArt()
	if not r then
		prevName.Text="Empty Slot"; prevSub.Text="No free reward on Tier "..lv.."."
		setClaimVisual("empty",track,lv); label(prevArt,{Text="—",Size=40,Color=P.Sub,Dim=UDim2.fromScale(1,1),Z=8}); return
	end
	local rc = rewardColor(r)
	-- soft tinted art area + accent badge
	local tint = UI.new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=P.White,BorderSizePixel=0,ZIndex=7,Parent=prevArt})
	corner(tint,14); UI.grad(tint, rc:Lerp(P.White,0.82), rc:Lerp(P.White,0.62), 90)
	local badge = UI.new("Frame",{Size=UDim2.fromOffset(BADGE,BADGE),AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),BackgroundColor3=rc,BorderSizePixel=0,ZIndex=9,Parent=prevArt})
	corner(badge,24); stroke(badge,3,rc:Lerp(P.Ink,0.25))
	UI.grad(badge, rc:Lerp(P.White,0.12), rc:Lerp(P.Ink,0.22), 90)
	label(badge,{Text=rewardEmoji(r),Size=BADGE_EMOJI,Dim=UDim2.fromScale(1,1),Z=10})
	local bs = UI.new("UIScale",{Scale=0.6,Parent=badge})
	TS:Create(bs, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
	prevName.Text = r.name or "Reward"; prevName.TextColor3=P.Ink
	if r.type=="kit" and r.kit=="Chronos" then prevName.Text="CHRONOS"; prevName.TextColor3=P.Gold end
	prevSub.Text = (r.type=="kit" and ((r.rarity or "RARE").." Blessing") or "Reward").."\nRequires Level "..lv..(track=="Premium" and "\nRequires Battle Pass" or "")
	setClaimVisual(claimState(track,lv),track,lv)
	claimConn = claimBtn.MouseButton1Click:Connect(function()
		local now = claimState(track,lv)
		if now=="claimable" and r then
			-- server validates + grants; it sets the claimed flag itself
			local ev=RS:FindFirstChild("BattlePassClaim"); if ev then ev:FireServer(track, lv) end
			local sm=RS:FindFirstChild("SoundManager"); if sm then pcall(function() require(sm):playSFX("Claim",0.5) end) end
			task.delay(0.2, function() selectReward(track,lv) end)
		elseif track=="Premium" and not pl:GetAttribute("BattlePassPremium") then
			-- purchase is server-authoritative; never set premium on the client
			local ev=RS:FindFirstChild("BattlePassPurchase"); if ev then ev:FireServer() end
		end
	end)
end
local chipCols = { P.Pink, P.Purple, P.Blue, P.Gold, P.Orange }
for i = 1, TIERS do
	local col = UI.new("Frame",{Name="Tier"..i,Position=UDim2.fromOffset((i-1)*120+6,0),Size=UDim2.fromOffset(112,430),BackgroundTransparency=1,ZIndex=7,Parent=scroll})
	table.insert(cols, col)
	local chip = UI.new("Frame",{Size=UDim2.new(1,0,0,34),BackgroundColor3=chipCols[((i-1)%#chipCols)+1],BorderSizePixel=0,ZIndex=8,Parent=col})
	corner(chip,10)
	UI.grad(chip, chipCols[((i-1)%#chipCols)+1]:Lerp(P.White,0.05), chipCols[((i-1)%#chipCols)+1]:Lerp(P.Ink,0.18), 90)
	label(chip,{Text=tostring(i),Size=18,Color=P.White,Dim=UDim2.fromScale(1,1),Z=12,Stroke=3})
	local function card(y, r)
		local btn = UI.new("TextButton",{Size=UDim2.fromOffset(112,182),Position=UDim2.fromOffset(0,y),BackgroundColor3=P.CardBg,BorderSizePixel=0,Text="",AutoButtonColor=false,ZIndex=8,Parent=col})
		corner(btn,14)
		local st = stroke(btn,2,P.Line)
		local cScale = UI.new("UIScale",{Scale=1,Parent=btn})
		if r then
			local rc = rewardColor(r)
			-- colored accent badge only
			local badge = UI.new("Frame",{Size=UDim2.fromOffset(58,58),AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,16),BackgroundColor3=rc,BorderSizePixel=0,ZIndex=10,Parent=btn})
			corner(badge,16); UI.grad(badge, rc:Lerp(P.White,0.12), rc:Lerp(P.Ink,0.18), 90)
			label(badge,{Text=rewardEmoji(r),Size=32,Dim=UDim2.fromScale(1,1),Z=11})
			label(btn,{Text=r.name or "Reward",Size=12,Color=P.Ink,Pos=UDim2.new(0,6,1,-42),Dim=UDim2.new(1,-12,0,36),Wrap=true,Z=12,Scaled=true,Max=12,Min=8})
		else
			btn.BackgroundColor3 = P.LockBg
			label(btn,{Text="🔒",Size=28,Pos=UDim2.fromScale(0.5,0.42),Anchor=Vector2.new(0.5,0.5),Dim=UDim2.fromOffset(40,40),Z=10})
		end
		UI.hover(btn, 1, 1.03)
		return btn, st, cScale
	end
	local freeCard, freeStroke, freeScale = card(44, REWARDS[i].free)
	local premCard, premStroke, premScale = card(238, REWARDS[i].prem)
	table.insert(tiles, {track="Free", lv=i, stroke=freeStroke, card=freeCard, scale=freeScale})
	table.insert(tiles, {track="Premium", lv=i, stroke=premStroke, card=premCard, scale=premScale})
	table.insert(chips, chip)
	freeCard.MouseButton1Click:Connect(function() selectReward("Free", i) end)
	premCard.MouseButton1Click:Connect(function() selectReward("Premium", i) end)
end

-- ===== LIFE: pulses, chip progress, entrance stagger =====
local pulseConns = {}
local function setPulse(entry, on)
	if on and not pulseConns[entry] then
		if entry.stroke then
			pulseConns[entry] = RunService.Heartbeat:Connect(function()
				local a = (math.sin(os.clock() * 4.5) + 1) * 0.5
				entry.stroke.Color = P.Line:Lerp(P.GoldSoft, a)
				entry.stroke.Thickness = 2 + a * 1.6
			end)
		end
	elseif not on and pulseConns[entry] then
		pulseConns[entry]:Disconnect(); pulseConns[entry] = nil
		if entry.stroke then entry.stroke.Color = P.Line; entry.stroke.Thickness = 2 end
	end
end
local function entranceStagger()
	for idx, entry in ipairs(tiles) do
		local sc2 = entry.scale
		if sc2 then
			sc2.Scale = 0.6
			task.delay((idx - 1) * 0.012, function()
				TS:Create(sc2, TweenInfo.new(0.36, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
			end)
		end
	end
end

local function refreshStats()
	local lvl, xp = playerLevel()
	xpLbl.Text = "Lv. "..lvl.."  ·  "..(xp % XPL).." / "..XPL
	xpFillTarget(math.clamp((xp % XPL)/XPL, 0, 1))
	if pl:GetAttribute("BattlePassPremium") then buyLbl.Text="OWNED"; buyBtn.BackgroundColor3=P.Blue
	else buyLbl.Text="BUY BATTLE PASS"; buyBtn.BackgroundColor3=P.Green end
	for i, chip in ipairs(chips) do
		local base = chipCols[((i-1)%#chipCols)+1]
		local c = (lvl >= i) and base or base:Lerp(P.Track, 0.6)
		chip.BackgroundColor3 = c
		local g = chip:FindFirstChildOfClass("UIGradient")
		if g then g.Color = ColorSequence.new(c:Lerp(P.White,0.06), c:Lerp(P.Ink,0.18)) end
	end
	for _, entry in ipairs(tiles) do
		setPulse(entry, claimState(entry.track, entry.lv) == "claimable")
	end
end
buyBtn.MouseButton1Click:Connect(function()
	-- server-authoritative purchase (prompts the game pass)
	local ev=RS:FindFirstChild("BattlePassPurchase"); if ev then ev:FireServer() end
end)
giftBtn.MouseButton1Click:Connect(function()
	local ev=RS:FindFirstChild("BattlePassPurchase"); if ev then ev:FireServer() end
end)

local dragging, dragStart, canvasStart = false, 0, 0
scroll.InputBegan:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then dragging=true; dragStart=input.Position.X; canvasStart=scroll.CanvasPosition.X end end)
UIS.InputChanged:Connect(function(input) if not dragging then return end; if input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch then scroll.CanvasPosition=Vector2.new(math.max(0,canvasStart+(dragStart-input.Position.X)),0) end end)
UIS.InputEnded:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then dragging=false end end)

-- ===== DEVICE LAYOUT (Tab, v9): phones get their own arrangement instead of shrinking the 1180x660 design.
-- Phone: 1040x426. Header row = title + season/XP card + BUY/GIFT side by side + close; the tier cards are
-- shorter (140) and scroll sideways; the preview column is narrower. Every other device keeps the original
-- design exactly (restoreL puts back every property the phone layout changed). Layout only: no colours/logic.
local orig = {}
local function setL(inst, props)
	if not inst then return end
	local o = orig[inst]
	if not o then o = {}; orig[inst] = o end
	for k, v in pairs(props) do
		if o[k] == nil then o[k] = inst[k] end
		inst[k] = v
	end
end
local function restoreL()
	for inst, o in pairs(orig) do
		for k, v in pairs(o) do pcall(function() inst[k] = v end) end
	end
end
local layoutMode = nil
local function applyLayout()
	local mode = DP.IsPhone and "phone" or "full"
	if mode == layoutMode then return end
	layoutMode = mode
	restoreL()
	if mode == "phone" then
		LW, LH = 1040, 426
		BADGE, BADGE_EMOJI = 104, 54
		setL(win, {Size = UDim2.fromOffset(LW, LH)})
		setL(titleLbl, {Position = UDim2.fromOffset(24, 12), Size = UDim2.fromOffset(230, 46), TextSize = 34})
		setL(closeBtn, {Size = UDim2.fromOffset(52, 52), Position = UDim2.new(1, -14, 0, 10)})
		setL(top, {Position = UDim2.fromOffset(258, 8), Size = UDim2.new(1, -336, 0, 52)})
		setL(season, {Size = UDim2.fromOffset(330, 52)})
		setL(seasonLbl, {Position = UDim2.fromOffset(12, 4), Size = UDim2.fromOffset(120, 20), TextSize = 17})
		setL(remainLbl, {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 6), Size = UDim2.fromOffset(190, 16),
			TextXAlignment = Enum.TextXAlignment.Right, TextSize = 13})
		setL(xpTrack, {Position = UDim2.fromOffset(12, 26), Size = UDim2.new(1, -24, 0, 20)})
		setL(xpLbl, {TextSize = 13})
		setL(descLbl, {Visible = false})
		setL(btnCol, {Size = UDim2.fromOffset(354, 52)})
		setL(buyBtn, {Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(172, 52)})
		setL(giftBtn, {Position = UDim2.fromOffset(182, 0), Size = UDim2.fromOffset(172, 52)})
		setL(buyLbl, {TextSize = 17})
		setL(giftLbl, {TextSize = 17})
		setL(body, {Position = UDim2.fromOffset(24, 68), Size = UDim2.new(1, -48, 1, -80)})
		setL(trackPanel, {Size = UDim2.new(1, -272, 1, 0)})
		setL(freeSideLbl, {Position = UDim2.fromOffset(0, 86)})
		setL(premSideLbl, {Position = UDim2.fromOffset(0, 232)})
		setL(preview, {Size = UDim2.new(0, 260, 1, 0)})
		setL(prevArt, {Position = UDim2.fromOffset(12, 12), Size = UDim2.new(1, -24, 0, 136)})
		setL(prevName, {Position = UDim2.fromOffset(14, 152), Size = UDim2.new(1, -28, 0, 26), TextSize = 20})
		setL(prevSub, {Position = UDim2.fromOffset(14, 180), Size = UDim2.new(1, -28, 0, 96), TextSize = 13})
		setL(claimBtn, {Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(1, -24, 0, 52)})
		setL(claimLbl, {TextSize = 17})
		for _, col in ipairs(cols) do setL(col, {Size = UDim2.fromOffset(112, 320)}) end
		for _, chip in ipairs(chips) do setL(chip, {Size = UDim2.new(1, 0, 0, 30)}) end
		for _, t in ipairs(tiles) do
			setL(t.card, {Position = UDim2.fromOffset(0, t.track == "Free" and 34 or 180), Size = UDim2.fromOffset(112, 140)})
			for _, d in ipairs(t.card:GetDescendants()) do
				if d:IsA("UITextSizeConstraint") and d.MaxTextSize <= 12 then setL(d, {MaxTextSize = 14, MinTextSize = 10}) end
			end
		end
	else
		LW, LH = 1180, 660
		BADGE, BADGE_EMOJI = 150, 76
	end
	if selected then selectReward(selected.track, selected.lv) end
end
applyLayout()
DP.Changed:Connect(applyLayout)

selectReward("Premium", TIERS)
refreshStats()
pl:GetAttributeChangedSignal("BattlePassXP"):Connect(refreshStats)
pl:GetAttributeChangedSignal("BattlePassPremium"):Connect(refreshStats)
pl.AttributeChanged:Connect(function(name)
	if type(name) == "string" and (string.sub(name,1,3) == "BP_" or name == "BattlePassPremium") then
		refreshStats()
		if selected then selectReward(selected.track, selected.lv) end
	end
end)
sc:GetPropertyChangedSignal("Enabled"):Connect(function() if sc.Enabled then refreshStats(); entranceStagger(); scaleTarget(1) end end)

end)
if not __ok then game.ReplicatedStorage:SetAttribute("UIError", tostring(__err)) end
````

## s0297-part-1

Path: `StarterGui/BattlePassUI/DarkSkin.client.lua`

Class: LocalScript. Source line 1; part 1 of 1. Full script SHA-256: `d7a10c6d8ba3886eeec63bd30eca188fc5f6d08fb0f85f94839faf0b8b6d8485`.

````lua
-- DarkSkin v394 (Tab, ui-oct22 finish lane, Oct 22 2026): dark restyle of this menu to the owner's protocol palette, the same look as
-- the v392 Settings redo. the owner 8:05 AM Oct 22: the Shop stays white, everything else dark (this script is never added to ShopGui).
-- A SEPARATE LocalScript: the menu's own view script is byte-identical (RollView and BattlePassView are in the 71-script lock census
-- because they hold pass prompts, so they may not be edited). Look only: no layout, wiring, odds, pity, price, remote or data change.
-- It waits for the view to build its panel (K.panel "Main", or the Quests drawer "Container"), skins it, then skins anything built later.
-- ROLLBACK: delete or disable this one script; the menu goes back to its white look.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local K = require(RS:WaitForChild("SopUI"))
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
local hex, WHITE, new, frame = K.hex, K.WHITE, K.new, K.frame
local INK = K.INK
local function findPanel(main)
	local pop = main:FindFirstChild("Pop")
	local p = pop and pop:FindFirstChild("Panel")
	if p then return p end
	for _, d in ipairs(main:GetDescendants()) do if d.Name == "Panel" and d:IsA("Frame") then return d end end
end
local skinned = setmetatable({}, { __mode = "k" })
local function attach(main, panel)
	if skinned[main] then return end
	skinned[main] = true
	local DS_D0, DS_D1, DS_D2, DS_D3 = hex("12161E"), hex("1B2232"), hex("263049"), hex("2E3A57")
	local DS_EDGE, DS_LIGHT = hex("46557E"), hex("C9D1E3")
	local dsDone = setmetatable({}, { __mode = "k" })
	local dsDark = setmetatable({}, { __mode = "k" })
	local dsTextFix = setmetatable({}, { __mode = "k" })
	local DS_SKIP = { "Gloss", "Shine", "Lip", "Bulb", "Spark", "Feather", "Bubble", "Ring", "Shockwave", "Glint", "Knob", "Ray", "Drop", "Shadow", "Flash", "Halo", "Fill", "Glow", "Stripe", "Dim", "Backdrop", "Confetti", "Burst", "Star" }
	local function dsLum(c) return 0.299 * c.R + 0.587 * c.G + 0.114 * c.B end
	local function dsSat(c) return math.max(c.R, c.G, c.B) - math.min(c.R, c.G, c.B) end
	local function dsSkip(n) for _, s in ipairs(DS_SKIP) do if string.find(n, s, 1, true) then return true end end return false end
	local function dsSurface(o) return o:IsA("Frame") or o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("ImageLabel") or o:IsA("ImageButton") or o:IsA("ScrollingFrame") end
	local function dsPaleSeq(cs, tr)
		if tr then for _, k in ipairs(tr.Keypoints) do if k.Value > 0.2 then return false end end end
		for _, k in ipairs(cs.Keypoints) do if dsLum(k.Value) < 0.7 or dsSat(k.Value) > 0.15 then return false end end
		return true
	end
	local function dsGrad(o) for _, c in ipairs(o:GetChildren()) do if c:IsA("UIGradient") and c.Name ~= "DarkSkin" then return c end end end
	local function dsLightish(c) return dsLum(c) > 0.78 and dsSat(c) < 0.12 end
	local function dsBg(o) -- nearest opaque ancestor surface
		local a = o.Parent
		while a and a ~= gui do
			if dsSurface(a) and a.BackgroundTransparency < 0.5 then return a end
			a = a.Parent
		end
	end
	local function dsText(o)
		if string.find(o.Name, "Drop", 1, true) then return end
		local function fix()
			local bg = dsBg(o)
			if not (bg and dsDark[bg]) then return end
			local c = o.TextColor3
			if dsLum(c) < 0.3 then o.TextColor3 = WHITE
			elseif dsLum(c) < 0.75 and dsSat(c) < 0.25 then o.TextColor3 = DS_LIGHT end
		end
		dsTextFix[o] = fix
		fix()
		o:GetPropertyChangedSignal("TextColor3"):Connect(fix)
	end
	local function dsPlate(o)
		local sk = new("UIGradient", { Name = "DarkSkin", Rotation = 90, Color = ColorSequence.new(DS_D3, DS_D1) }, o)
		dsDark[o] = true
		local function sync() local on = dsLightish(o.BackgroundColor3) local was = dsDark[o] sk.Enabled = on dsDark[o] = on or nil if was ~= dsDark[o] then for _, d in ipairs(o:GetDescendants()) do local f = dsTextFix[d] if f then f() end end end end
		sync()
		o:GetPropertyChangedSignal("BackgroundColor3"):Connect(sync)
		for _, c in ipairs(o:GetChildren()) do if c:IsA("UIStroke") and not (o:IsA("TextLabel") or o:IsA("TextButton")) and dsLum(c.Color) < 0.2 then c.Color = DS_EDGE end end
	end
	local function dsKeepTier(o) -- the Roll odds chips + reel tiles keep their tier colours (Common stays its pale grey)
		local a = o
		while a and a ~= gui do if string.sub(a.Name, 1, 5) == "Odds_" or a.Name == "Tile" then return true end a = a.Parent end
		return false
	end
	local function dsDarkSeq(cs) for _, k in ipairs(cs.Keypoints) do if dsLum(k.Value) > 0.3 then return false end end return true end
	local function dsNeutral(o, g) -- the kit's neutral white/grey palette -> the same dark plate gradient as the Settings rows
		-- v394: watched for life, so a plate the view later repaints grey (claimed / done / disabled states) goes dark too,
		-- and one it repaints a colour (lime, gold, a rarity) shows that colour true.
		local function fix()
			if not g.Enabled then return end
			if dsPaleSeq(g.Color, g.Transparency) and not dsKeepTier(o) then
				g.Color = ColorSequence.new(DS_D3, DS_D1)
			end
			local was = dsDark[o]
			dsDark[o] = dsDarkSeq(g.Color) or nil
			if dsDark[o] then for _, c in ipairs(o:GetChildren()) do if c:IsA("UIStroke") and dsLum(c.Color) < 0.2 then c.Color = DS_EDGE end end end
			if was ~= dsDark[o] then for _, d in ipairs(o:GetDescendants()) do local f = dsTextFix[d] if f then f() end end end
		end
		fix()
		g:GetPropertyChangedSignal("Color"):Connect(fix)
		g:GetPropertyChangedSignal("Enabled"):Connect(fix)
	end
	local function dsOne(o)
		if dsDone[o] then return end
		dsDone[o] = true
		if o:IsA("UIStroke") then
			if o.Parent and o.Parent.Name ~= "Selector" and not (o.Parent:IsA("TextLabel") or o.Parent:IsA("TextButton") or o.Parent:IsA("TextBox")) then -- (Roll's gold landing ring keeps its pop)
				-- v394: border strokes stay 2-4 even when the view later sets or pops them thicker (selection / today rings)
				local function clamp() if o.Thickness > 4 then o.Thickness = 4 end end
				clamp()
				o:GetPropertyChangedSignal("Thickness"):Connect(clamp)
			end
			return
		end
		if o:IsA("UICorner") then
			local p = o.Parent
			if p and p:IsA("GuiObject") and p.Name ~= "Panel" and p.Name ~= "PanelDrop" and o.CornerRadius.Scale == 0 and o.CornerRadius.Offset > 14 then
				local s = p.Size
				local h = (s.Y.Scale == 0) and s.Y.Offset or nil
				local w = (s.X.Scale == 0) and s.X.Offset or nil
				local m = (h and w) and math.min(h, w) or h or w
				if m and o.CornerRadius.Offset < m / 2 - 1 then o.CornerRadius = UDim.new(0, 14) end
			end
			return
		end
		if o:IsA("ScrollingFrame") then o.ScrollBarImageColor3 = hex("5B6B94") end
		if gui.Name == "QuestsGUI" and (o.Name == "TabFace" or (o.Name == "Face" and o.Parent and (o.Parent.Name == "TopRoll" or o.Parent.Name == "BottomRoll"))) then
			-- v394 tidy: the Quests drawer's cream paper rolls + tab become the same dark plate (the gold roll-end caps stay as trim)
			local g = dsGrad(o)
			if g then g.Color = ColorSequence.new(DS_D3, DS_D1) dsDark[o] = true
				for _, c in ipairs(o:GetChildren()) do if c:IsA("UIStroke") then c.Color = INK end end end
			return
		end
		if dsSurface(o) and o.BackgroundTransparency < 0.5 and not dsSkip(o.Name) then
			local g = dsGrad(o)
			if dsLightish(o.BackgroundColor3) then
				if not g then dsPlate(o)
				elseif g.Enabled and dsPaleSeq(g.Color, nil) and not dsPaleSeq(g.Color, g.Transparency) and not dsKeepTier(o) then
					g.Color = ColorSequence.new(DS_D1) -- v394: a white edge fade (scroll-track ends) now fades into the dark panel
				elseif not dsKeepTier(o) then dsNeutral(o, g) end
			end
		end
		if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then dsText(o) end
	end
	local function dsTree(r) dsOne(r) for _, d in ipairs(r:GetDescendants()) do dsOne(d) end end
	-- the panel itself: the v392 Settings treatment
	panel.BackgroundColor3 = WHITE
	dsDone[panel] = true dsDark[panel] = true
	new("UIGradient", { Name = "DarkSkin", Rotation = 90, Color = ColorSequence.new(DS_D1, DS_D0) }, panel)
	for _, s in ipairs(panel:GetChildren()) do if s:IsA("UIStroke") then s.Thickness = 4 s.Color = INK dsDone[s] = true end end
	do
		local pw, ph = panel.AbsoluteSize.X, panel.AbsoluteSize.Y
		local pat = frame(panel, { Name = "BackingPattern", Size = UDim2.fromScale(1, 1), ZIndex = 1, ClipsDescendants = true })
		local PW_, PH_ = 1400, 1000
		for k = -8, math.ceil((PW_ + PH_) / 44) do
			frame(pat, { Name = "Stripe", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(k * 44, PH_ / 2), Size = UDim2.fromOffset(12, PH_ * 2.2),
				Rotation = 35, BackgroundColor3 = WHITE, BackgroundTransparency = 0.965, ZIndex = 1 })
		end
		local glow = frame(panel, { Name = "TopGlow", Size = UDim2.new(1, 0, 0, 160), BackgroundColor3 = hex("3B6BFF"), ZIndex = 1 })
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.82, 1) }, glow)
		dsDone[pat] = true dsDone[glow] = true
		for _, s in ipairs(pat:GetChildren()) do dsDone[s] = true end
	end
	for _, c in ipairs(gui:GetChildren()) do if not c:IsA("LuaSourceContainer") then dsTree(c) end end
	gui.DescendantAdded:Connect(function(o) task.defer(function() if o.Parent then dsTree(o) end end) end)
end
local function try(main)
	if not (main and main.Parent == gui) then return end
	local panel
	if main.Name == "Main" then panel = findPanel(main)
	elseif main.Name == "Container" then panel = main:FindFirstChild("Panel", true) -- the Quests drawer's scroll body
	else return end
	if panel and panel:IsA("Frame") then attach(main, panel) end
end
gui.ChildAdded:Connect(function(c) if c.Name == "Main" or c.Name == "Container" then task.defer(try, c) end end)
for _, n in ipairs({ "Main", "Container" }) do
	local m0 = gui:FindFirstChild(n)
	if m0 then task.defer(try, m0) end
end
````

