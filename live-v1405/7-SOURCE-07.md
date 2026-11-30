# v1405 source pack 07

Dated Nov 29, 2026 reference, exported Nov 29. Not the current game. Redacted placeholders must never be deployed. These are excerpts from separate scripts, not one executable file. Use the script index to find every part and its original path. No code has been changed.

## s0094-part-1

Path: `ReplicatedStorage/SeraphFlightCore.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `6e49730a07044f69be257b29151ba3de4c5d98b48d4cdf8c86d5e5cf37301461`.

````lua
-- SeraphFlightCore (Nov 10 2026, Tab task deafae32; the owner 10:34 AM "her PASSIVE should be that she floats down ... her ability
-- should be she floats up fastly in the air and has a cooldown like swimmer or keyboard warrior and she can fly freely ... her
-- flying should feel fluid and easy to control"). Shared numbers + pure maths for Seraph's flight v2 (switch RS.SeraphV2).
-- Used by StarterPlayerScripts.SeraphFlightV2 (client controller), ServerScriptService.SeraphFlightServer (meter authority)
-- and StarterPlayerScripts.SeraphFlightFX (looks). No instances, no state: every function is pure, so it is unit-testable.
local C = {}

-- ===== the flight meter (seconds of flight) =====
C.METER_MAX = 6        -- a full meter = 6 s of flight
C.START_MIN = 1        -- she needs at least 1 s in the meter to take off
C.DRAIN = 1            -- per second while flying
C.REFILL_DELAY = 1     -- refilling starts 1 s after she stops flying
C.REFILL_RATE = 0.75   -- per second (empty -> full in 8 s, plus the 1 s delay)
C.HIT_LOCK = 1         -- a knock mid-flight ends the flight; she can take off again 1 s later

-- ===== flying =====
C.TAKEOFF_SPEED = 110  -- studs/s straight up the moment she takes off ("shoots up fast")
C.TAKEOFF_TIME = 0.45  -- the burst eases out over this long (she rises ~35-40 studs with no input)
C.TAKEOFF_RATE = 2.2   -- vertical easing during the burst (1/s)
C.CRUISE = 48          -- studs/s flat-out (walk is 23)
C.UP = 36              -- studs/s climbing (jump / Space / A held)
C.DOWN = 44            -- studs/s diving (C / B held, or the phone's down button)
C.ACCEL = 5            -- speeding up / turning (1/s, exponential: ~90% of the way in 0.46 s)
C.DECEL = 3.2          -- slowing to a hover with no input (~90% in 0.72 s)
C.VERT_ACCEL = 7       -- up / down respond a bit quicker than turning (~90% in 0.33 s)
C.PITCH_DEAD = 18      -- degrees of camera pitch that still fly level (the default camera looks down a little)
C.PITCH_MAX = 70       -- the steepest climb / dive the camera pitch gives
C.BANK_MAX = 24        -- degrees she leans into a turn
C.LEAN_MAX = 28        -- degrees she leans forward at full speed
C.LAND_DIST = 3.4      -- root-to-ground distance that counts as landed when coming down
C.LAND_MIN_TIME = 0.6  -- no auto-landing in the first 0.6 s (the take-off burst)

-- ===== the passive glide (automatic, no button) =====
C.GLIDE_FALL = 12      -- studs/s: the slowest she falls while gliding (a normal fall reaches 100+)
C.GLIDE_RATE = 6       -- how fast a fast fall eases to the glide speed (1/s): ~0.4 s from a hard fall
C.GLIDE_MIN_DROP = 9   -- only when the ground below is farther than this (a hop on a pillar never glides)
C.GLIDE_KEEP_DROP = 3  -- once gliding, she keeps gliding until the ground is this close
C.GLIDE_TRIGGER_VY = -6 -- and only once she is really falling

-- ===== the arena box (read from Workspace.Arena.ArenaBarrier at run time when present; these are the v990 values) =====
C.CEILING_BOTTOM = 449 -- underside of ArenaBarrier.Ceiling
C.HEAD_ROOM = 6        -- the root stays this far under the ceiling (her head top is ~3 above the root)
C.WALL = { minX = -154, maxX = 554, minZ = -354, maxZ = 354 } -- inner faces of Wall_W/E/N/S
C.WALL_PAD = 4
C.SOFT = 14            -- within this many studs of a limit she is eased to a stop (no bonk, no jitter)

local function expo(rate, dt) return 1 - math.exp(-rate * dt) end
C.expo = expo

function C.approach(v, target, dt, rate)
	return v + (target - v) * expo(rate, dt)
end

-- the box from the arena's own barrier parts (falls back to the numbers above)
function C.boxFrom(arena)
	local box = { top = C.CEILING_BOTTOM - C.HEAD_ROOM, minX = C.WALL.minX + C.WALL_PAD, maxX = C.WALL.maxX - C.WALL_PAD,
		minZ = C.WALL.minZ + C.WALL_PAD, maxZ = C.WALL.maxZ - C.WALL_PAD }
	local ok = pcall(function()
		local ab = arena and arena:FindFirstChild("ArenaBarrier")
		if not ab then return end
		local function face(name, axis, side)
			local p = ab:FindFirstChild(name)
			if not (p and p:IsA("BasePart")) then return nil end
			local c, s = p.CFrame.Position, p.Size
			return c[axis] + side * s[axis] / 2
		end
		local ceil = face("Ceiling", "Y", -1)
		if ceil then box.top = ceil - C.HEAD_ROOM end
		local w = face("Wall_W", "X", 1) if w then box.minX = w + C.WALL_PAD end
		local e = face("Wall_E", "X", -1) if e then box.maxX = e - C.WALL_PAD end
		local n = face("Wall_N", "Z", 1) if n then box.minZ = n + C.WALL_PAD end
		local s = face("Wall_S", "Z", -1) if s then box.maxZ = s - C.WALL_PAD end
	end)
	if not ok then
		box.top = C.CEILING_BOTTOM - C.HEAD_ROOM
	end
	return box
end

-- camera pitch (radians) -> the pitch she flies at: level inside the dead zone, then up to PITCH_MAX
function C.flightPitch(lookY)
	local p = math.deg(math.asin(math.clamp(lookY, -1, 1)))
	local a = math.abs(p)
	if a <= C.PITCH_DEAD then return 0 end
	local t = (a - C.PITCH_DEAD) / (90 - C.PITCH_DEAD)
	return math.rad(math.sign(p) * math.min(C.PITCH_MAX, t * 90 * 1.15))
end

-- desired velocity. look = camera LookVector, fwd/side = move input (-1..1, forward positive), vert = +1 up / -1 down / 0
function C.desired(look, fwd, side, vert)
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 1e-3 then flat = Vector3.new(0, 0, -1) end
	flat = flat.Unit
	local right = Vector3.new(-flat.Z, 0, flat.X)
	local pitch = C.flightPitch(look.Y)
	local fwdDir = flat * math.cos(pitch) + Vector3.new(0, math.sin(pitch), 0)
	local dir = fwdDir * fwd + right * side
	local m = dir.Magnitude
	if m > 1 then dir = dir / m end
	local v = dir * C.CRUISE
	if vert > 0 then
		v = Vector3.new(v.X, math.max(v.Y, C.UP), v.Z)
	elseif vert < 0 then
		v = Vector3.new(v.X, math.min(v.Y, -C.DOWN), v.Z)
	end
	return v
end

-- ease the velocity to zero toward any limit of the box (soft wall); never pushes her INTO a limit
function C.limit(pos, vel, box)
	local x, y, z = vel.X, vel.Y, vel.Z
	local function cap(v, room) -- v toward the limit, room = studs left
		if room <= 0 then return math.min(v, -math.min(8, -room * 4 + 2)) end -- past it (knocked up / lag): drift back in
		if v <= 0 then return v end
		if room < C.SOFT then return math.min(v, room * 4) end
		return v
	end
	y = cap(y, box.top - pos.Y)
	x = cap(x, box.maxX - pos.X)
	x = -cap(-x, pos.X - box.minX)
	z = cap(z, box.maxZ - pos.Z)
	z = -cap(-z, pos.Z - box.minZ)
	return Vector3.new(x, y, z)
end

-- one flight step: returns the new commanded velocity
-- t = seconds since take-off; input = { fwd, side, vert }
function C.step(vel, pos, look, input, dt, t, box)
	local target = C.desired(look, input.fwd or 0, input.side or 0, input.vert or 0)
	local moving = (math.abs(input.fwd or 0) + math.abs(input.side or 0) + math.abs(input.vert or 0)) > 0.05
	local rate = moving and C.ACCEL or C.DECEL
	local nx = C.approach(vel.X, target.X, dt, rate)
	local nz = C.approach(vel.Z, target.Z, dt, rate)
	local ny
	if t < C.TAKEOFF_TIME and (input.vert or 0) >= 0 then
		ny = C.approach(vel.Y, math.max(target.Y, 0), dt, C.TAKEOFF_RATE)
	else
		ny = C.approach(vel.Y, target.Y, dt, ((input.vert or 0) ~= 0) and C.VERT_ACCEL or rate)
	end
	return C.limit(pos, Vector3.new(nx, ny, nz), box)
end

-- facing + lean: yaw from horizontal velocity (or the camera when slow / holding an item), banks into turns, and leans the way
-- she is moving in her own frame (forward = nose down, sideways = a roll), so a strafe never looks like a dive
function C.facing(vel, look, prevYaw, dt, faceCamera)
	local flat = Vector3.new(vel.X, 0, vel.Z)
	local yaw
	if faceCamera or flat.Magnitude < 4 then
		yaw = math.atan2(-look.X, -look.Z)
	else
		yaw = math.atan2(-flat.X, -flat.Z)
	end
	local d = (yaw - prevYaw + math.pi) % (2 * math.pi) - math.pi
	local step = d * expo(10, dt)
	local newYaw = prevYaw + step
	local turnRate = (dt > 0) and (step / dt) or 0
	local fwdDir = Vector3.new(-math.sin(newYaw), 0, -math.cos(newYaw))
	local rightDir = Vector3.new(-fwdDir.Z, 0, fwdDir.X)
	local f = math.clamp(flat:Dot(fwdDir) / C.CRUISE, -1, 1)
	local s = math.clamp(flat:Dot(rightDir) / C.CRUISE, -1, 1)
	local speedA = math.clamp(flat.Magnitude / C.CRUISE, 0, 1)
	local bank = math.clamp(-turnRate * 0.35, -1, 1) * math.rad(C.BANK_MAX) * speedA - s * math.rad(C.BANK_MAX)
	bank = math.clamp(bank, -math.rad(C.BANK_MAX * 1.4), math.rad(C.BANK_MAX * 1.4))
	local lean = -math.rad(C.LEAN_MAX) * f + math.clamp(vel.Y / 60, -1, 1) * math.rad(-10)
	return newYaw, bank, lean
end

-- meter: returns the new meter value (gliding: she is in her passive glide in the air; only read while TuneNov10b is on)
function C.meter(m, dt, flying, sinceStop, gliding)
	if flying then return math.max(0, m - C.DRAIN * dt) end
	if C.tuned then
		-- TuneNov10b: no refill while she is gliding in the air (fly 9 s -> glide down -> land -> refill), so fly / glide / fly can't
		-- keep her up forever; and the meter can never sit above a full one
		if gliding or sinceStop < C.REFILL_DELAY then return math.min(m, C.METER_MAX) end
		return math.min(C.METER_MAX, m + C.TUNE_B.REFILL_RATE * dt)
	end
	if sinceStop < C.REFILL_DELAY then return m end
	return math.min(C.METER_MAX, m + C.REFILL_RATE * dt)
end

-- passive glide: the vertical speed to set after this physics step (nil = leave it alone). g = workspace gravity: the next step
-- takes g*dt off again, so adding it back holds her at exactly -GLIDE_FALL instead of sagging below it
function C.glideVy(vy, dt, g)
	if vy >= -C.GLIDE_FALL + 0.5 then return nil end
	return C.approach(vy, -C.GLIDE_FALL, dt, C.GLIDE_RATE) + (g or 196.2) * dt
end

-- ===== TUNE Nov 10b (the owner 4:44 PM Nov 10: "she has to have maybe like 2-3 seconds more on her flying thing ... make her slow
-- feather like flying thing less broken, rn the slower fall is way too damn slow make it fall down faster") =====
-- SWITCH: ReplicatedStorage.TuneNov10b (BoolValue), read on the server AND on every client. true = the numbers below; false = the
-- v1001 numbers above, instantly. (RS.BalanceNov10 still owns REFILL_RATE for the switch-off case.)
C.TUNE_B = {
	METER_MAX = 9,     -- a full meter = 9 s of flight (was 6)
	REFILL_RATE = 0.9, -- per second, after the same 1 s wait: empty -> full in 10 s (v1001: 0.65/s -> 9.2 s); none while gliding
	GLIDE_FALL = 24,   -- studs/s while gliding (was 12): a pillar top (146) to the water (~20) in ~5.5 s instead of ~10.6 s
	                   -- (real client, 9-25 FPS: 26 here measured 29.4 studs/s, so 24 lands her at ~27)
}
C.BASE_A = { METER_MAX = C.METER_MAX, GLIDE_FALL = C.GLIDE_FALL }
C.tuned = false
function C.setTune(on)
	on = on == true
	C.tuned = on
	C.METER_MAX = on and C.TUNE_B.METER_MAX or C.BASE_A.METER_MAX
	C.GLIDE_FALL = on and C.TUNE_B.GLIDE_FALL or C.BASE_A.GLIDE_FALL
	return on
end
pcall(function()
	local RS = game:GetService("ReplicatedStorage")
	local function upd()
		local b = RS:FindFirstChild("TuneNov10b")
		C.setTune(b ~= nil and b:IsA("BoolValue") and b.Value == true)
	end
	upd()
	task.spawn(function()
		local b = RS:FindFirstChild("TuneNov10b") or RS:WaitForChild("TuneNov10b", 30)
		if b then upd() b:GetPropertyChangedSignal("Value"):Connect(upd) end
	end)
end)

return C
````

## s0095-part-1

Path: `ReplicatedStorage/ShopConfig.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `33b015a623de3d382e9e702ac37e330cb0ff4bba29ae72e4eb52c4934be8821b`.

````lua
-- ============================================================
-- ShopConfig: THE one config file for the shop (Robux ids, prices, catalog, art).
-- Read by: ShopService (client purchase API) + the shop view, the receipt handler
-- (LeaderboardManager.ProcessReceipt), DataManager (pass save + re-check on join),
-- KitHandler (luck), GlobalLuck, RollUI (Auto/Fast roll locks).
-- ReplicatedStorage.ShopProducts is a one-line alias of this module (older scripts
-- require it by that name), so there is still only one place to edit.
--
-- SHIPPING TO THE REAL GAME: gamepasses + developer products belong to ONE
-- universe. The ids below were created on SOP Test (universe <universe id>).
-- Re-create them on the real game and paste the new ids here; nothing else
-- needs to change.
-- ============================================================
local ShopProducts = {}

-- Developer Products (Robux, buy many times) -> grant coins or rolls
ShopProducts.Products = {
	Cash500   = { productId = <product id>, price = 49,  type = "coins", amount = 500 },
	Cash2000  = { productId = <product id>, price = 199, type = "coins", amount = 2500 },
	Cash5000  = { productId = <product id>, price = 399, type = "coins", amount = 5000 },
	Cash15000 = { productId = <product id>, price = 799, type = "coins", amount = 10000 },
	Rolls25   = { productId = <product id>, price = 49,  type = "rolls", amount = 25 },
	Rolls100  = { productId = <product id>, price = 149, type = "rolls", amount = 100 },
	Rolls250  = { productId = <product id>, price = 299, type = "rolls", amount = 250 },
	Rolls600  = { productId = <product id>, price = 699, type = "rolls", amount = 600 },
	-- v742 (owner-approved paid spins, Nov 6): bonus Daily Spin wheel spins. Paid random item - odds are on the
	-- wheel's ODDS popup; PolicyGate-restricted players can't buy (wheel buttons hide + ProcessReceipt rechecks).
	Spin1    = { productId = <product id>, price = 39,  type = "bonusspins", amount = 1 },
	Spin10   = { productId = 3728942343, price = 249, type = "bonusspins", amount = 10 },
	-- v13: Global 2x Luck is a REPEATABLE product: each buy = +1 hour of 2x luck for every player in every server
	-- (ServerScriptService.GlobalLuckService). Buys stack (end = max(now, end) + 1 hour).
	Global2xLuck1h = { productId = <product id>, price = 2499, type = "globalluck", seconds = 3600 },
}

-- Game Passes (Robux, permanent) -> player attribute Pass_<pass> = true
ShopProducts.GamePasses = {
	-- new shop (Oct 2026)
	Global2xLuck = { gamepassId = <gamepass id>, price = 2499, pass = "Global2xLuck" }, -- OLD pass (v12). The shop sells the product Global2xLuck1h now; see GlobalLuck below
	VIPPass      = { gamepassId = <gamepass id>, price = 399,  pass = "VIPPass" },      -- existing VIP perks (+50% cash)
	Luck2x       = { gamepassId = <gamepass id>, price = 249,  pass = "Luck2x" },       -- 2x luck on the owner's rolls
	AutoRoll     = { gamepassId = <gamepass id>, price = 79,   pass = "AutoRoll",     ownedBy = { "AutoRoll", "FastRoll" } },     -- unlocks AUTO ROLL only
	FastRollPass = { gamepassId = <gamepass id>, price = 49,   pass = "FastRollPass", ownedBy = { "FastRollPass", "FastRoll" } }, -- unlocks FAST ROLL only
	-- legacy passes (no Robux pass on this universe; still honoured for anyone who has the attribute)
	DoubleCoins = { gamepassId = 0, price = 149, pass = "DoubleCoins" },
	SuperLuck   = { gamepassId = 0, price = 249, pass = "SuperLuck" },
	FastRoll    = { gamepassId = 0, price = 199, pass = "FastRoll" }, -- legacy combo: unlocks FAST + AUTO
}

-- Every pass attribute DataManager saves (Pass_<name>)
ShopProducts.SavedPasses = { "VIPPass", "DoubleCoins", "SuperLuck", "FastRoll", "AutoRoll", "FastRollPass", "Luck2x", "Global2xLuck" }

-- Luck multipliers (used server-side by KitHandler on LEGENDARY / MYTHICAL / CELESTIAL weights)
ShopProducts.Luck = { Personal2x = 2, Global2x = 2 }

-- v13 world-wide Global 2x Luck (ServerScriptService.GlobalLuckService)
ShopProducts.GlobalLuck = {
	ProductKey = "Global2xLuck1h",    -- the product the hero card sells
	Seconds = 3600,                   -- per purchase
	MemoryMap = "GlobalLuck",         -- MemoryStore sorted map ...
	MemoryKey = "GlobalLuckEnd",      -- ... and key holding { endsAt = unix seconds, ids = recent PurchaseIds }
	Topic = "GlobalLuck",             -- MessagingService topic (instant cross-server update)
	PollSeconds = 30,                 -- fallback re-read of the store
	LegacyPassGivesServerLuck = false, -- true = the OLD gamepass also turns luck on while its owner is in the server
}

-- ===== v13 shop behaviour switches =====
-- TESTING ONLY: true = every pass card shows its price / buy pill even if you own it (the game's owner owns every
-- pass, so otherwise the test shop says "Owned!" everywhere) and tapping still opens Roblox's prompt.
-- THE REAL GAME MUST HAVE THIS false (then players see "Owned!" on passes they bought; Global 2x Luck is never owned).
ShopProducts.PreviewIgnoreOwnership = false -- v224 (Tab, Oct 13 2026): launch mode, owners see "Owned!" (was true = test mode)

-- The shop only opens in the lobby: it won't open while the player is in a round (player attribute InRound, set by
-- ServerScriptService.RoundSystem), and it closes itself if a round pulls the player in.
ShopProducts.LobbyOnly = true

-- HUD hidden while the shop is open (faded + slid out, restored exactly on close). "Gui/Child" = a top-level frame
-- inside a ScreenGui in PlayerGui, "Gui" alone = a whole ScreenGui, "@PlayerList" = Roblox's player list (only if
-- it was showing). To keep one of these on screen, move it to KeepHudWhenOpen (Keep wins).
ShopProducts.HideHudWhenOpen = {
	"HUD/Icons",               -- left button grid: Pass, Blessings, Shop, Roll, Settings, Items + Spectate
	"HUD/CurrencyContainer",   -- the cash box with +
	"HUD/DailyRewardsButton",  -- top-left calendar "31"
	"HUD/IndexButton",         -- top-left book
	"HUD/Icon",                -- top-left face with +
	"QuestsGUI/Container",     -- the purple side tab on the right edge
	"@PlayerList",             -- Roblox leaderboard, if it is open
}
-- Stays visible while the shop is open; the shop is centred in the space BELOW these when they show at the top.
-- RoundUI = the ROUND STARTING / INTERMISSION banner and the round timer + players-left pill.
ShopProducts.KeepHudWhenOpen = { "RoundUI" }
-- v14: the exact on-screen bars the shop measures (live AbsolutePosition / AbsoluteSize) and sits BELOW, 12 px clear,
-- together with Roblox's own top bar (GuiService:GetGuiInset / TopbarInset). Only these count: RoundUI also holds
-- an invisible full-time KillFeedContainer (top-right, 320x300) that v13 wrongly treated as part of the banner.
-- v15 (the owner, Oct 10 12:29 AM: "remove all the gui except the shop one when the shop is open"): while the shop is open
-- EVERY other game GUI is switched off by ReplicatedStorage.PanelHud (RoundUI's banner / timer / players-left included);
-- the shop is centred once below Roblox's top bar. false = back to the v13/v14 behaviour (HideHudWhenOpen only, RoundUI
-- kept; KeepHudBars is no longer measured in v15 either way).
ShopProducts.UsePanelHud = true
ShopProducts.KeepHudBars = { "RoundUI/IntermissionBar", "RoundUI/BannerShadow", "RoundUI/MatchStatusContainer" }

-- In-game (cash) prices for the legacy pass cards (ShopCatalog)
ShopProducts.CashPrices = {
	VIPPass = 1000,
	DoubleCoins = 800,
	SuperLuck = 1200,
}

-- Shop art (uploaded Oct 2026, owner user <owner user id>)
-- Shop art. v12 (Oct 10 2026, the approved v4m look) uploaded by Tab as Images for owner user <owner user id>;
-- ids + source files: files/game/shop/asset_ids_v12.json. Swap any icon by pasting a new rbxassetid here
-- (e.g. bal_cash / bal_roll = the balance-box icons, which the purchase fly-to-counter also uses).
ShopProducts.Art = {
	hero_earth = "rbxassetid://108592491890594",
	vip = "rbxassetid://98321729209491",
	luck2x = "rbxassetid://121521400614244",
	autoroll = "rbxassetid://115713349087240",
	fastroll = "rbxassetid://86651916858147",
	cash1 = "rbxassetid://137231125533467",
	cash2 = "rbxassetid://79089179045034",
	cash3 = "rbxassetid://100753751850655",
	cash4 = "rbxassetid://130635670666178",
	roll1 = "rbxassetid://80161755444471",
	roll2 = "rbxassetid://74853785672566",
	roll3 = "rbxassetid://94630739906074",
	roll4 = "rbxassetid://113175513768343",
	codes = "rbxassetid://115613909963626",
	bal_cash = "rbxassetid://89949741033281",
	bal_roll = "rbxassetid://77170855709570",
	basket = "rbxassetid://128243723889060",
	close_x = "rbxassetid://113515451471885",
	robux_dark = "rbxassetid://114428700749381",
	robux_hero = "rbxassetid://126279165450450",
	pattern = "rbxassetid://99269512886973",
	rays_card = "rbxassetid://113918428317679",
	rays_hero = "rbxassetid://79184445564938",
	clover_fx = "rbxassetid://124878965645535",
	fx_sparkle = "rbxassetid://112381050041303",
	fx_softglow = "rbxassetid://92572439839617",
	fx_pillglow = "rbxassetid://91434631402833",
	fx_ripple = "rbxassetid://117340115897655",
	-- older uploads, kept for the legacy / v2 views
	burst = "rbxassetid://139895958550221",
	glow = "rbxassetid://72181544636936",
	hero_clover = "rbxassetid://106170674554654",
	sparkle = "rbxassetid://126830701242503",
	sparkle_flat = "rbxassetid://73705147708558",
	star_gold = "rbxassetid://130880546666715",
	tab_cash = "rbxassetid://125228382715338",
	tab_clover = "rbxassetid://82629454126434",
	tab_codes = "rbxassetid://131212576046188",
	tab_dice = "rbxassetid://97383829158301",
	tab_star = "rbxassetid://114297922074788",
	robux = "rbxassetid://104482518836699",
}

-- What the shop shows, in order. A view renders this; to add a section or an item, add it here.
-- kind = "pass" (key into GamePasses) or "product" (key into Products) or "codes".
-- layout is a hint for the view: "hero" (full width), "pair" (2 per row), "tiles" (4 per row), "codes".
local ShopConfig_Catalog = {
	{ key = "boost", title = "Global Boost", layout = "hero", items = {
		{ kind = "product", key = "Global2xLuck1h", title = "GLOBAL 2x LUCK", desc = "2x luck for EVERYONE in the World for 1 hour!", art = "hero_earth" },
	} },
	{ key = "passes", title = "Passes", layout = "pair", items = {
		{ kind = "pass", key = "VIPPass",      title = "VIP",       desc = "+50% cash from every win & elimination!", art = "vip" },
		{ kind = "pass", key = "Luck2x",       title = "2x LUCK",   desc = "Double your luck on every roll, forever!", art = "luck2x" },
		{ kind = "pass", key = "AutoRoll",     title = "AUTO ROLL", desc = "Rolls for you automatically!",            art = "autoroll" },
		{ kind = "pass", key = "FastRollPass", title = "FAST ROLL", desc = "Skip the spin and roll way faster!",      art = "fastroll" },
	} },
	{ key = "cash", title = "Cash", layout = "tiles", items = {
		{ kind = "product", key = "Cash500",   art = "cash1" },
		{ kind = "product", key = "Cash2000",  art = "cash2" },
		{ kind = "product", key = "Cash5000",  art = "cash3" },
		{ kind = "product", key = "Cash15000", art = "cash4" },
	} },
	{ key = "rolls", title = "Rolls", layout = "tiles", items = {
		-- Nov 4 2026: roll packs are bought with CASH now (25 = 500, 100 = 1,500, 250 = 3,000) and the 600 tile
		-- became Custom (player picks the amount, priced on the pack curve - see customRollsCost below). The Robux
		-- roll dev products stay in Products so legacy receipts still grant; the shop UI no longer sells them.
		{ kind = "cashrolls",   key = "Rolls25",  art = "roll1", amount = 25,  cash = 500 },
		{ kind = "cashrolls",   key = "Rolls100", art = "roll2", amount = 100, cash = 1500 },
		{ kind = "cashrolls",   key = "Rolls250", art = "roll3", amount = 250, cash = 3000 },
		{ kind = "customrolls", key = "RollsCustom", art = "roll4" },
	} },
	{ key = "codes", title = "Codes", layout = "codes", items = {} },
}
ShopProducts.Catalog = ShopConfig_Catalog

-- Which ModuleScript inside StarterGui.ShopGui draws the shop. Swap the look by dropping in a new view module
-- and changing this name (the view contract is at the top of ShopGui.ShopController).
ShopProducts.View = "ShopView"

-- Lookups by real id (only non-zero ids are registered)
local byProduct, byPass = {}, {}
for key, p in pairs(ShopProducts.Products) do
	if p.productId and p.productId > 0 then byProduct[p.productId] = { key = key, def = p } end
end
for key, g in pairs(ShopProducts.GamePasses) do
	if g.gamepassId and g.gamepassId > 0 then byPass[g.gamepassId] = { key = key, def = g } end
end

function ShopProducts:getByProductId(id)
	return byProduct[id]
end

function ShopProducts:getByGamePassId(id)
	return byPass[id]
end

-- Attributes that count as owning a pass (legacy FastRoll owners own both Auto and Fast).
function ShopProducts:ownedAttrs(passKey)
	local g = self.GamePasses[passKey]
	if not g then return {} end
	local t = {}
	for _, n in ipairs(g.ownedBy or { g.pass }) do table.insert(t, "Pass_" .. n) end
	return t
end

-- v48 (Tab, Oct 10 2026): the Roblox GROUP for the Free Rolls panel's "Join the Group" step.
-- 0 = no group yet: the step shows "COMING SOON", is greyed out, and is NOT required for the 10 rolls.
-- Once you make a group, paste its id here (the number in its link: roblox.com/communities/<THIS NUMBER>/name)
-- and republish. The step turns on by itself (the server checks player:IsInGroup); nothing else needs to change.
ShopProducts.GroupId = 0

-- Custom rolls (Nov 4 2026): price for a player-chosen quantity, piecewise-linear ON the pack curve
-- (25 = 500, 100 = 1,500, 250 = 3,000; 10 Cash/roll beyond 250). Pack tiles sit exactly on this curve, so a
-- custom buy at a pack quantity costs exactly the pack price - no arbitrage either way. ONE source of truth:
-- the server (ShopPurchaseHandler) charges by this and the client (ShopService) displays it.
ShopProducts.CUSTOM_ROLLS_MAX = 10000
function ShopProducts.customRollsCost(qty)
	qty = math.floor(tonumber(qty) or 0)
	if qty <= 0 then return 0 end
	if qty <= 25 then return qty * 20 end
	if qty <= 100 then return 500 + math.floor((qty - 25) * 40 / 3) end
	if qty <= 250 then return 1500 + (qty - 100) * 10 end
	return 3000 + (qty - 250) * 10
end

return ShopProducts
````

## s0096-part-1

Path: `ReplicatedStorage/ShopProducts.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `cc7a3f049c9bcf89d619c95e131db79d3b3f7fbcad1f0593d1b7608fbd6f71dc`.

````lua
-- Alias kept for older scripts (LeaderboardManager, DataManager, RollUI, ...). Edit ReplicatedStorage.ShopConfig instead.
return require(script.Parent:WaitForChild("ShopConfig"))
````

## s0097-part-1

Path: `ReplicatedStorage/ShopService.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `cb486a3ffb565322bd7ec6fc545533228f2308dc2ca2df1321e8f4b361580a47`.

````lua
-- ShopService (Tab, Oct 2026): the shop's CLIENT wiring, with no visuals in it.
-- A shop view (StarterGui.ShopGui.<ShopConfig.View>) draws the shop and calls these; swapping the look never
-- touches purchases, ownership, balances or codes. Everything server-side is authoritative:
--   passes   -> MarketplaceService:PromptGamePassPurchase  (LeaderboardManager + DataManager grant Pass_<name>)
--   products -> MarketplaceService:PromptProductPurchase   (LeaderboardManager.ProcessReceipt grants cash / rolls)
--   codes    -> ReplicatedStorage.RedeemCode (RemoteFunction, ServerScriptService.CodesServer)
--   cash buys of legacy roll packs -> ReplicatedStorage.ShopPurchase (ServerScriptService.ShopPurchaseHandler; v60: passes refused)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local Config = require(ReplicatedStorage:WaitForChild("ShopConfig"))
local player = Players.LocalPlayer

local Shop = {}
Shop.Config = Config
Shop.Catalog = Config.Catalog
Shop.Art = Config.Art or {}

-- tiny signal
local function signal()
	local s = { fns = {} }
	function s:Connect(fn)
		table.insert(self.fns, fn)
		local c = { Connected = true }
		function c.Disconnect()
			c.Connected = false
			local i = table.find(s.fns, fn)
			if i then table.remove(s.fns, i) end
		end
		return c
	end
	function s:Fire(...)
		for _, fn in ipairs(table.clone(self.fns)) do task.spawn(fn, ...) end
	end
	return s
end

Shop.BalanceChanged = signal()      -- (cash, rolls)
Shop.OwnershipChanged = signal()    -- (passKey, owned)
Shop.GlobalLuckChanged = signal()   -- (active, ownerName)
Shop.PurchaseFinished = signal()    -- ("pass" | "product", key, bought)
Shop.CashPurchaseResult = signal()  -- (status, itemId, itemName) from the legacy cash shop remote
Shop.RewardGranted = signal()       -- ("cash" | "rolls" | "globalluck", amount, productKey, info) after the server GRANTED a dev product
                                    --   (purely visual: the view plays its fly-to-counter; balances still come from the server)

-- ===== numbers =====
function Shop.format(n)
	local s = tostring(math.floor(tonumber(n) or 0))
	while true do
		local k
		s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
		if k == 0 then break end
	end
	return s
end

-- ===== catalog lookups =====
function Shop.pass(key) return Config.GamePasses[key] end
function Shop.product(key) return Config.Products[key] end
function Shop.price(item)
	if item.kind == "pass" then local g = Config.GamePasses[item.key] return g and g.price or 0 end
	if item.kind == "product" then local p = Config.Products[item.key] return p and p.price or 0 end
	if item.kind == "cashrolls" then return item.cash or 0 end
	return 0
end
function Shop.amount(item)
	if item.kind == "cashrolls" then return item.amount or 0, "rolls" end
	if item.kind == "customrolls" then return 0, "custom" end
	local p = item.kind == "product" and Config.Products[item.key]
	return p and p.amount or 0, p and p.type or nil
end
function Shop.section(key)
	for _, s in ipairs(Config.Catalog or {}) do if s.key == key then return s end end
end

-- ===== ownership =====
function Shop.owns(passKey)
	for _, a in ipairs(Config:ownedAttrs(passKey)) do
		if player:GetAttribute(a) == true then return true end
	end
	return false
end
-- what the shop SHOWS: "Owned!" only for real ownership and only when ShopConfig.PreviewIgnoreOwnership is off
function Shop.showOwned(passKey)
	if Config.PreviewIgnoreOwnership then return false end
	return Shop.owns(passKey)
end
do
	local watched = {}
	for key in pairs(Config.GamePasses) do
		for _, a in ipairs(Config:ownedAttrs(key)) do
			watched[a] = watched[a] or {}
			table.insert(watched[a], key)
		end
	end
	for attr, keys in pairs(watched) do
		player:GetAttributeChangedSignal(attr):Connect(function()
			for _, k in ipairs(keys) do Shop.OwnershipChanged:Fire(k, Shop.owns(k)) end
		end)
	end
end

-- ===== buying (never spends anything by itself: Roblox shows its own confirm prompt) =====
-- returns false, reason when the item can't be bought here
function Shop.buyPass(key)
	local g = Config.GamePasses[key]
	if not g or (g.gamepassId or 0) <= 0 then return false, "unavailable" end
	-- paid-random-items policy: Luck2x is a paid odds modifier ("probability modifier item") - blocked for
	-- restricted players. VIP (cash earnings on the free path) and Fast/Auto (speed/convenience) are not odds
	-- modifiers and stay purchasable.
	if key == "Luck2x" and player:GetAttribute("PaidRandomRestricted") == true then
		return false, player:GetAttribute("PaidRandomCheckFailed") == true and "check_failed" or "restricted"
	end
	if Shop.owns(key) and not Config.PreviewIgnoreOwnership then return false, "owned" end
	local ok = pcall(function() MarketplaceService:PromptGamePassPurchase(player, g.gamepassId) end)
	return ok, (not ok) and "prompt_failed" or nil
end
function Shop.buyProduct(key)
	local p = Config.Products[key]
	if not p or (p.productId or 0) <= 0 then return false, "unavailable" end
	-- paid-random-items policy: PolicyGate-tagged restricted players can't buy rolls, the Robux cash that
	-- buys them (cash is spendable on rolls via ShopPurchase, so it is a paid in-game currency for random
	-- items), or paid luck boosts (the policy lists "probability modifier items" as paid random items).
	-- Free earnable rolls stay open. check_failed = lookup unavailable (fail-closed), not a regional restriction.
	if player:GetAttribute("PaidRandomRestricted") == true and (p.type == "rolls" or p.type == "coins" or p.type == "globalluck") then
		return false, player:GetAttribute("PaidRandomCheckFailed") == true and "check_failed" or "restricted"
	end
	local ok = pcall(function() MarketplaceService:PromptProductPurchase(player, p.productId) end)
	return ok, (not ok) and "prompt_failed" or nil
end
function Shop.buy(item)
	if item.kind == "pass" then return Shop.buyPass(item.key) end
	if item.kind == "product" then return Shop.buyProduct(item.key) end
	if item.kind == "cashrolls" then return Shop.buyWithCash(item.key) end
	return false, "unknown"
end
local shopRemote = ReplicatedStorage:FindFirstChild("ShopPurchase")
function Shop.buyWithCash(legacyItemId, qty) -- in-game cash prices (ServerScriptService.ShopCatalog); qty only for RollsCustom
	-- v60: passes are Robux-only now (the server refuses cash for them), so a pass card shows the real Robux prompt instead
	if Config.GamePasses[legacyItemId] then return Shop.buyPass(legacyItemId) end
	shopRemote = shopRemote or ReplicatedStorage:FindFirstChild("ShopPurchase")
	if not shopRemote then return false, "unavailable" end
	shopRemote:FireServer(legacyItemId, qty)
	return true
end
-- Custom rolls (Nov 4 2026): display-side price for a player-chosen quantity. The server recomputes the charge
-- authoritatively from the same ShopConfig.customRollsCost, so a tampered client can only fool itself.
function Shop.customRollsCost(qty) return Config.customRollsCost(qty) end
task.spawn(function()
	shopRemote = shopRemote or ReplicatedStorage:WaitForChild("ShopPurchase", 10)
	if shopRemote then
		shopRemote.OnClientEvent:Connect(function(status, id, nm) Shop.CashPurchaseResult:Fire(status, id, nm) end)
	end
end)

local passById, productById = {}, {}
for k, g in pairs(Config.GamePasses) do if (g.gamepassId or 0) > 0 then passById[g.gamepassId] = k end end
for k, p in pairs(Config.Products) do if (p.productId or 0) > 0 then productById[p.productId] = k end end
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(plr, id, bought)
	if plr == player then Shop.PurchaseFinished:Fire("pass", passById[id], bought == true) end
end)
MarketplaceService.PromptProductPurchaseFinished:Connect(function(uid, id, bought)
	if uid == player.UserId then Shop.PurchaseFinished:Fire("product", productById[id], bought == true) end
end)

-- server -> client "your cash / rolls pack was granted" (LeaderboardManager.ProcessReceipt fires it after a successful grant)
task.spawn(function()
	local ev = ReplicatedStorage:WaitForChild("ShopRewardGranted", 15)
	if ev and ev:IsA("RemoteEvent") then
		ev.OnClientEvent:Connect(function(info)
			if type(info) ~= "table" then return end
			local kind = info.type == "rolls" and "rolls" or (info.type == "globalluck" and "globalluck" or "cash")
			Shop.RewardGranted:Fire(kind, tonumber(info.amount) or 0, info.key, info)
		end)
	end
end)

-- ===== codes =====
-- yields; returns ok, message (message is ready to show)
local redeemBusy = false
function Shop.redeem(code)
	if type(code) ~= "string" or code:gsub("%s", "") == "" then return false, "Type a code first!" end
	if redeemBusy then return false, "One sec..." end
	local rf = ReplicatedStorage:FindFirstChild("RedeemCode") or ReplicatedStorage:WaitForChild("RedeemCode", 5)
	if not rf then return false, "Codes are offline right now" end
	redeemBusy = true
	local ok, res = pcall(function() return rf:InvokeServer(code) end)
	redeemBusy = false
	if ok and type(res) == "table" then return res.ok == true, tostring(res.msg or "") end
	return false, "Try again in a sec!"
end

-- ===== balances =====
local coinsValue
function Shop.cash() return coinsValue and coinsValue.Value or 0 end
function Shop.rolls() return player:GetAttribute("Rolls") or 0 end
local function fireBalance() Shop.BalanceChanged:Fire(Shop.cash(), Shop.rolls()) end
player:GetAttributeChangedSignal("Rolls"):Connect(fireBalance)
task.spawn(function()
	local ls = player:WaitForChild("leaderstats", 30)
	coinsValue = ls and (ls:FindFirstChild("Coins") or ls:WaitForChild("Coins", 10))
	if coinsValue then coinsValue.Changed:Connect(fireBalance) end
	fireBalance()
end)

-- ===== global luck (v13: world-wide timer; ServerScriptService.GlobalLuckService sets these) =====
-- end time = ReplicatedStorage.GlobalLuckEndsAt (NumberValue, unix seconds) / workspace attribute GlobalLuckEndsAt;
-- workspace.GlobalLuck2x = the server's own "luck is on" flag.
local endsValue = ReplicatedStorage:FindFirstChild("GlobalLuckEndsAt")
function Shop.serverNow()
	local ok, t = pcall(function() return workspace:GetServerTimeNow() end)
	return ok and t or os.time()
end
function Shop.globalLuckEndsAt()
	endsValue = endsValue or ReplicatedStorage:FindFirstChild("GlobalLuckEndsAt")
	local a = endsValue and endsValue.Value or 0
	local b = tonumber(workspace:GetAttribute("GlobalLuckEndsAt")) or 0
	return math.max(a, b)
end
function Shop.globalLuckRemaining() return math.max(0, Shop.globalLuckEndsAt() - Shop.serverNow()) end
-- returns active, buyerOrOwnerName, secondsLeft (0 when it has no timer, e.g. the legacy pass switch)
function Shop.globalLuck()
	local left = Shop.globalLuckRemaining()
	local on = left > 0 or workspace:GetAttribute("GlobalLuck2x") == true
	return on, workspace:GetAttribute("GlobalLuckOwner") or "", left
end
-- "42:10" / "1:05:09"
function Shop.formatTime(sec)
	sec = math.max(0, math.ceil(tonumber(sec) or 0))
	local h, m, s = math.floor(sec / 3600), math.floor(sec % 3600 / 60), sec % 60
	if h > 0 then return string.format("%d:%02d:%02d", h, m, s) end
	return string.format("%02d:%02d", m, s)
end
local function fireGL() Shop.GlobalLuckChanged:Fire(Shop.globalLuck()) end
workspace:GetAttributeChangedSignal("GlobalLuck2x"):Connect(fireGL)
workspace:GetAttributeChangedSignal("GlobalLuckOwner"):Connect(fireGL)
workspace:GetAttributeChangedSignal("GlobalLuckEndsAt"):Connect(fireGL)
task.spawn(function()
	endsValue = endsValue or ReplicatedStorage:WaitForChild("GlobalLuckEndsAt", 30)
	if endsValue then endsValue.Changed:Connect(fireGL) fireGL() end
end)

-- ===== lobby / round =====
function Shop.inRound() return player:GetAttribute("InRound") == true end

-- ===== settings =====
function Shop.reducedMotion() return player:GetAttribute("ReducedMotion") == true end

return Shop
````

## s0098-part-1

Path: `ReplicatedStorage/ShopStyle.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `5ed15f7c65f1fdbdb4a66d5a99506010b450a9f05c3d61fc17a430d6d4baf5fa`.

````lua
-- ShopStyle (Tab, overnight GUI lane, Nov 2 2026 / SOP Test v598+): the Shop GUI's design language for every OTHER menu.
-- Owner, Nov 1 2026 10:56 PM: "for every main gui ... revamp it to make look good use the same design color scheme and methods
-- from Shop GUI keep the shop GUI the same and improve the others".
-- The Shop (StarterGui.ShopGui, byte-identical, never edited) is the reference: white panel + 5 px ink outline + hard drop,
-- saturated 3-stop gradient cards with gloss / bottom shade / shine sweep, white FredokaOne with thick ink outlines + a hard
-- drop copy, the pink X, green pill buttons, pop-in (0.8 -> 1 Back 0.15 s) / pop-out (0.85 Quad In 0.12 s), hover 1.04 + gold ring.
-- ReplicatedStorage.SopUI already builds every menu from those same parts (it was extracted from the Shop on Oct 10); on
-- Oct 22 a "DarkSkin" LocalScript per menu repainted them dark. This module is what those scripts run now ("ShopSkin"):
-- the menus keep the Shop's white + colour look and get a few Shop-consistency fixes on top. LOOK ONLY: it never touches a
-- remote, a value, a price, the odds, a button's wiring or a view's data flow.
-- The Shop's tiled icon pattern stays Shop-only (owner rule, Oct 14 2026: "the icon pattern is ONLY for the Shop").
-- ROLLBACK: put the DarkSkin sources back (ServerStorage.SOPovnB_Removed_gui) or disable the ShopSkin scripts.
local Players = game:GetService("Players")
local TextService = game:GetService("TextService")

local S = {}
local rgb = Color3.fromRGB
local function hex(s) return Color3.fromHex(s) end
S.hex = hex
S.FONT = Enum.Font.FredokaOne
S.INK = rgb(21, 19, 31)          -- #15131F outlines / text strokes
S.NAVY = rgb(27, 31, 59)         -- #1B1F3B numbers on white
S.WHITE = Color3.new(1, 1, 1)
S.GOLD = hex("FFE23A")           -- hover ring / NEW! tag
S.LIME = hex("B6FF6A")           -- ACTIVE / owned
S.BOX_TOP, S.BOX_BOTTOM = S.WHITE, hex("F3F5FA") -- the balance boxes' white face
S.MUTED = hex("6B7090")          -- secondary text on white
S.DROP = rgb(10, 10, 25)
-- 3-stop card gradients (top, 55 %, bottom), straight from ShopView's PASS_LOOK / TILE_LOOK (+ SopUI's extra colours)
S.PAL = {
	gold = { "FFD43B", "FFAE1F", "FF8A0A" }, green = { "A8F04A", "5FD23A", "2FB53A" }, red = { "FF8A78", "F2423C", "C8172E" },
	purple = { "D98CFF", "A95CF5", "8240E8" }, blue = { "8FD3FF", "4FAAF8", "3386D3" }, mint = { "65D07B", "3FC45A", "37AC4F" },
	sky = { "85C9FF", "67BBFF", "5BA5E0" }, pink = { "FFA3D2", "FF6FB5", "E2408F" }, orange = { "FFC56B", "FF9A2E", "F0700F" },
	grey = { "F4F6FB", "DCE1EC", "B9C0D0" }, teal = { "7FF0E0", "2FD4C0", "16A99A" }, lime = { "D8FF6A", "8EE83A", "4DC22B" },
	codes = { "A8A0FF", "7F6BFF", "6248F0" }, pill = { "9CF04A", "62D424", "3FB514" },
}
-- the game's rarity colours (the Roll odds chips / reel tiles / Index use these; unchanged)
S.RARITY_PAL = { COMMON = "grey", RARE = "blue", EPIC = "purple", LEGENDARY = "gold", MYTHICAL = "pink", CELESTIAL = "teal", SECRET = "purple" }
S.MOTION = { open = 0.15, openFrom = 0.8, close = 0.12, closeTo = 0.85, hover = 0.16, hoverScale = 1.04, press = 0.95, cascadeStep = 0.025 }
S.PATTERN = false -- Shop-only (see the header)

function S.seq(t)
	return ColorSequence.new({ ColorSequenceKeypoint.new(0, hex(t[1])), ColorSequenceKeypoint.new(0.55, hex(t[2])), ColorSequenceKeypoint.new(1, hex(t[3])) })
end
function S.boxSeq() return ColorSequence.new(S.BOX_TOP, S.BOX_BOTTOM) end
local function lum(c) return 0.299 * c.R + 0.587 * c.G + 0.114 * c.B end
local function sat(c) return math.max(c.R, c.G, c.B) - math.min(c.R, c.G, c.B) end
S.lum, S.sat = lum, sat

local function absRect(o)
	local ok, p, s = pcall(function() return o.AbsolutePosition, o.AbsoluteSize end)
	if not ok or not p or not s then return nil end
	return p.X, p.Y, s.X, s.Y
end
local function overlap(a, b)
	return a[1] < b[1] + b[3] and b[1] < a[1] + a[3] and a[2] < b[2] + b[4] and b[2] < a[2] + a[4]
end
local function visibleIn(o, top)
	local x = o
	while x and x ~= top do
		if x:IsA("GuiObject") and not x.Visible then return false end
		x = x.Parent
	end
	return true
end

-- The panel title ("Daily Rewards!", "Free Rolls!") hangs over the panel's top edge like the Shop's; on short phone panels a
-- section header placed at the very top ("This Week!", "Do these, get rolls!") sat right under the big title. The dark skin
-- hid that by accident (dark ink on dark); on the Shop's white it shows as a ghost behind the title. Any header whose text
-- runs under the title (or the title icon) is hidden; it comes back on a screen where it is clear.
function S.fixHeadersUnderTitle(gui, main)
	local pop = main:FindFirstChild("Pop") or main
	local title = pop:FindFirstChild("Title")
	if not (title and title:IsA("TextLabel")) then return end
	local icon = pop:FindFirstChild("TitleIcon")
	local hidden = {}
	local function check()
		if not gui.Enabled then return end
		local tx, ty, tw_, th = absRect(title)
		if not tx or th <= 0 then return end
		-- the title's ink is narrower than its box: measure the text and scale to the screen size of the box
		local k = th / math.max(1, title.Size.Y.Offset)
		local inkW = TextService:GetTextSize(title.Text, title.TextSize, title.Font, Vector2.new(4000, 400)).X * k
		local rects = { { tx, ty, inkW, th * 0.86 } }
		if icon then local ix, iy, iw, ih = absRect(icon) if ix then table.insert(rects, { ix, iy, iw, ih }) end end
		for _, d in ipairs(main:GetDescendants()) do
			if d.Name == "HeaderText" and d:IsA("TextLabel") then
				local slot = d.Parent and d.Parent.Parent
				if slot and slot.Name == "Header" then
					local was = hidden[slot]
					if was then slot.Visible = true end
					local hx, hy, hw, hh = absRect(d)
					-- gui2: with a ribbon behind the words, the ribbon is what must stay clear of the big title
					local rb = d.Parent and d.Parent:FindFirstChild(d.Name .. "_Ribbon")
					if rb then
						local rx, ry, rw, rh = absRect(rb)
						if rx and rw > 0 then hx, hy, hw, hh = rx - 2, ry - 2, rw + 4, rh + 4 end
					end
					local clash = false
					if hx and hw > 0 then
						for _, r in ipairs(rects) do if overlap(r, { hx, hy, hw, hh }) then clash = true break end end
					end
					if clash then slot.Visible = false hidden[slot] = true elseif was then hidden[slot] = nil end
				end
			end
		end
	end
	local pending = false
	local function soon()
		if pending then return end
		pending = true
		task.delay(0.3, function() pending = false check() end) -- after the 0.15 s pop-in has settled
	end
	gui:GetPropertyChangedSignal("Enabled"):Connect(soon)
	main:GetPropertyChangedSignal("AbsoluteSize"):Connect(soon)
	title:GetPropertyChangedSignal("Text"):Connect(soon)
	soon()
end

-- Quests drawer: its cream "paper" rolls become the Shop's white box face (ink outline kept; the gold roll-end caps stay as trim).
function S.whitePaper(gui)
	local function one(o)
		if not (o:IsA("Frame") or o:IsA("ImageLabel")) then return end
		if o.Name == "TabFace" or (o.Name == "Face" and o.Parent and (o.Parent.Name == "TopRoll" or o.Parent.Name == "BottomRoll")) or o.Name == "Paper" then
			for _, g in ipairs(o:GetChildren()) do
				if g:IsA("UIGradient") then
					local warm = true
					for _, kp in ipairs(g.Color.Keypoints) do if lum(kp.Value) < 0.7 then warm = false end end
					if warm then g.Color = S.boxSeq() end
				end
			end
			for _, c in ipairs(o:GetChildren()) do if c:IsA("UIStroke") then c.Color = S.INK end end
		end
	end
	for _, d in ipairs(gui:GetDescendants()) do one(d) end
	gui.DescendantAdded:Connect(function(d) task.defer(function() if d.Parent then one(d) end end) end)
end

-- ===================== round 2 (gui2 lane, Nov 2 2026 ~06:00 UTC): real Shop elements on top of the white =====================
-- Shared helpers (lane gui2b may READ/call these; it never edits this module):
--   S.lightTracks(root)          every progress-bar track that SopUI builds dark (#2A2747) becomes the Shop's light box track
--   S.ribbon(label, pal, o)      a coloured gradient pill behind a header text (Shop card language: 3-stop gradient, ink stroke,
--                                gloss lip, hard drop); the text turns white with an ink outline
--   S.ribbonHeaders(root, pal)   every SopUI section header ("This Week!", "Your Profile!" ...) becomes a ribbon
--   S.cardFace(frame, pal, o)    paint any Frame as a Shop card face (gradient + ink stroke + gloss + bottom shade)
--   S.rays(parent, o)            the Shop's spinning sunburst rays (ART.rays_card) inside a card, behind its content
S.ART = { rays_card = "rbxassetid://113918428317679", rays_hero = "rbxassetid://79184445564938", softglow = "rbxassetid://92572439839617",
	sparkle = "rbxassetid://112381050041303" }
S.TRACK_DARK = rgb(42, 39, 71) -- #2A2747, SopUI ctx.bar's dark track
S.TRACK = { "FFFFFF", "EEF1F8", "DCE1EC" } -- the light track (balance-box white -> soft grey)
local RunService = game:GetService("RunService")
local function reduced()
	local lp = Players.LocalPlayer
	if lp and lp:GetAttribute("ReducedMotion") then return true end
	local ok, ugs = pcall(function() return UserSettings():GetService("UserGameSettings") end)
	if ok and ugs then
		local ok2, rm = pcall(function() return ugs.ReducedMotion end)
		if ok2 and rm then return true end
	end
	return false
end
S.reduced = reduced
local function close(a, b) return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.06 end
local function child(o, cls, name)
	for _, c in ipairs(o:GetChildren()) do if c:IsA(cls) and (not name or c.Name == name) then return c end end
end
local function mk(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
S.mk = mk

function S.cardFace(f, pal, o)
	o = o or {}
	local t = type(pal) == "table" and pal or S.PAL[pal] or S.PAL.blue
	f.BackgroundColor3 = S.WHITE
	f.BackgroundTransparency = 0
	local g = child(f, "UIGradient")
	if not g then g = mk("UIGradient", { Rotation = 90 }, f) end
	g.Rotation = o.rotation or 90
	g.Color = S.seq(t)
	g.Transparency = NumberSequence.new(0)
	local st = child(f, "UIStroke")
	if not st then st = mk("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f) end
	st.Color = S.INK
	st.Thickness = o.stroke or st.Thickness
	if st.Thickness < 2 then st.Thickness = 3 end
	st.Transparency = 0
	if o.gloss ~= false and not f:FindFirstChild("SkinGloss") then
		local gl = mk("Frame", { Name = "SkinGloss", BackgroundColor3 = S.WHITE, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0.5, 0),
			BackgroundTransparency = 0, ZIndex = f.ZIndex, Active = false }, f)
		local c0 = child(f, "UICorner")
		if c0 then mk("UICorner", { CornerRadius = c0.CornerRadius }, gl) end
		mk("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.5, 0.8),
			NumberSequenceKeypoint.new(1, 1) }) }, gl)
	end
	return g
end

-- spinning sunburst rays (Shop: ART.rays_card, ~26 % alpha, 9 s a turn) behind a card's content
local raysAlive = setmetatable({}, { __mode = "k" })
local raysConn
function S.rays(parent, o)
	o = o or {}
	local r = parent:FindFirstChild(o.name or "SkinRays")
	if r then return r end
	local sz = o.size or 1.6
	r = mk("ImageLabel", { Name = o.name or "SkinRays", BackgroundTransparency = 1, Image = o.image or S.ART.rays_card, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = o.position or UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(sz, sz), ImageTransparency = o.alpha or 0.72,
		ImageColor3 = o.color or S.WHITE, ZIndex = o.z or parent.ZIndex, ScaleType = Enum.ScaleType.Fit }, parent)
	local ar = mk("UIAspectRatioConstraint", { AspectRatio = 1, DominantAxis = o.axis or Enum.DominantAxis.Width }, r)
	raysAlive[r] = o.speed or 40
	if not raysConn then
		raysConn = RunService.Heartbeat:Connect(function(dt)
			if reduced() then return end -- the player's Reduce Motion, read live (it can change while a menu is open)
			for img, spd in pairs(raysAlive) do
				if img.Parent then img.Rotation = (img.Rotation + spd * dt) % 360 else raysAlive[img] = nil end
			end
		end)
	end
	return r
end

-- the Shop's shine sweep (a soft white band crossing a card now and then); one shared loop, staggered, off with ReducedMotion
local TweenService = game:GetService("TweenService")
local shines = setmetatable({}, { __mode = "k" })
local shineLoop = false
function S.shine(face, o)
	o = o or {}
	if face:FindFirstChild("SkinShine") then return end
	local sh = mk("Frame", { Name = "SkinShine", BackgroundColor3 = S.WHITE, BackgroundTransparency = 0, BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1), ZIndex = o.z or (face.ZIndex + 2), Active = false }, face)
	local c0 = child(face, "UICorner")
	if c0 then mk("UICorner", { CornerRadius = c0.CornerRadius }, sh) end
	local g = mk("UIGradient", { Rotation = 20, Offset = Vector2.new(-1.4, 0), Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.5, o.alpha or 0.55),
		NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1) }) }, sh)
	shines[g] = (o.phase or math.random()) * 4
	if not shineLoop then
		shineLoop = true
		task.spawn(function()
			local t = 0
			while true do
				task.wait(0.5)
				t += 0.5
				for gr, ph in pairs(shines) do
					if not gr.Parent then
						shines[gr] = nil
					elseif (t + ph) % 4.5 < 0.5 and not reduced() then
						gr.Offset = Vector2.new(-1.4, 0)
						TweenService:Create(gr, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Offset = Vector2.new(1.4, 0) }):Play()
					end
				end
			end
		end)
	end
	return sh
end

-- a light track for every dark SopUI progress bar (XP, pity, streak, quest, steps): white box face + ink outline, the fill keeps
-- its own gold / pink / lime gradient, the white numbers keep their ink outline. Re-applied if a view repaints the track.
local tracked = setmetatable({}, { __mode = "k" })
local function lightOne(o)
	if tracked[o] or not o:IsA("Frame") then return end
	if not close(o.BackgroundColor3, S.TRACK_DARK) then return end
	if not (o:FindFirstChild("Fill") or o:FindFirstChildWhichIsA("UIStroke")) then return end
	tracked[o] = true
	local function paint()
		o.BackgroundColor3 = S.WHITE
		local g = o:FindFirstChild("SkinTrack")
		if not g then
			g = mk("UIGradient", { Name = "SkinTrack", Rotation = 90 }, o)
		end
		g.Color = S.seq(S.TRACK)
		for _, c in ipairs(o:GetChildren()) do
			if c:IsA("UIGradient") and c ~= g then c.Enabled = false end
		end
	end
	paint()
	o:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
		if close(o.BackgroundColor3, S.TRACK_DARK) then task.defer(paint) end
	end)
end
function S.lightTracks(root)
	for _, d in ipairs(root:GetDescendants()) do lightOne(d) end
	root.DescendantAdded:Connect(function(d) task.defer(function() if d.Parent then lightOne(d) end end) end)
end

-- a header text gets a ribbon: a gradient pill (holder > Drop + Face) placed behind the text's ink, kept in place when the view
-- moves / resizes / re-texts the label. Text: white + ink outline (the Shop's card titles).
local function textWidth(l)
	local ok, v = pcall(function() return TextService:GetTextSize(l.Text, l.TextSize, l.Font, Vector2.new(4000, 400)).X end)
	if ok and v and v > 0 then return v end
	return #l.Text * l.TextSize * 0.55
end
function S.ribbon(l, pal, o)
	o = o or {}
	if not (l and l:IsA("TextLabel")) then return end
	local par = l.Parent
	if not par or par:FindFirstChild(l.Name .. "_Ribbon") then return end
	local drop = par:FindFirstChild(l.Name .. "Drop")
	local z = l.ZIndex
	if drop and drop:IsA("GuiObject") then z = math.min(z, drop.ZIndex) end
	local holder = mk("Frame", { Name = l.Name .. "_Ribbon", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = z - 1, Active = false }, par)
	local rd = mk("Frame", { Name = "Drop", BackgroundColor3 = S.DROP, BackgroundTransparency = 0.55, Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromOffset(0, o.drop or 3), ZIndex = 1, BorderSizePixel = 0 }, holder)
	mk("UICorner", { CornerRadius = UDim.new(0.5, 0) }, rd)
	local face = mk("Frame", { Name = "Face", BackgroundColor3 = S.WHITE, Size = UDim2.fromScale(1, 1), ZIndex = 2, BorderSizePixel = 0 }, holder)
	mk("UICorner", { CornerRadius = UDim.new(0.5, 0) }, face)
	mk("UIStroke", { Color = S.INK, Thickness = o.stroke or 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, face)
	S.cardFace(face, pal, { stroke = o.stroke or 3 })
	local gl = face:FindFirstChild("SkinGloss")
	if gl then gl.ZIndex = 3 end
	S.shine(face, { z = 4 })
	-- text: white with an ink outline
	l.TextColor3 = S.WHITE
	for _, g in ipairs(l:GetChildren()) do
		if g:IsA("UIGradient") then
			g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, S.WHITE), ColorSequenceKeypoint.new(0.42, S.WHITE),
				ColorSequenceKeypoint.new(0.5, hex("FFF3A6")), ColorSequenceKeypoint.new(0.58, S.WHITE), ColorSequenceKeypoint.new(1, S.WHITE) })
		end
	end
	if not l:FindFirstChildWhichIsA("UIStroke") then
		mk("UIStroke", { Color = S.INK, Thickness = math.max(2, math.floor(l.TextSize / 9)), LineJoinMode = Enum.LineJoinMode.Round }, l)
	end
	local padX = o.padX or math.max(10, math.floor(l.TextSize * 0.55))
	local function place()
		local tw = textWidth(l)
		local p, s, a = l.Position, l.Size, l.AnchorPoint
		local cxS, cxO = p.X.Scale + s.X.Scale * (0.5 - a.X), p.X.Offset + s.X.Offset * (0.5 - a.X)
		if l.TextXAlignment == Enum.TextXAlignment.Left then
			cxS, cxO = p.X.Scale - s.X.Scale * a.X, p.X.Offset - s.X.Offset * a.X + tw / 2
		elseif l.TextXAlignment == Enum.TextXAlignment.Right then
			cxS, cxO = p.X.Scale + s.X.Scale * (1 - a.X), p.X.Offset + s.X.Offset * (1 - a.X) - tw / 2
		end
		local cyS, cyO = p.Y.Scale + s.Y.Scale * (0.5 - a.Y), p.Y.Offset + s.Y.Offset * (0.5 - a.Y)
		local h = o.height or math.floor(l.TextSize * 1.3 + 6)
		holder.Position = UDim2.new(cxS, cxO + (o.dx or 0), cyS, cyO + (o.dy or 0))
		holder.Size = UDim2.fromOffset(math.floor(tw + 2 * padX), h)
		holder.Visible = l.Visible and l.Text ~= ""
	end
	place()
	for _, prop in ipairs({ "Text", "TextSize", "Position", "Size", "AnchorPoint", "Visible" }) do
		l:GetPropertyChangedSignal(prop):Connect(place)
	end
	return holder
end

-- every SopUI section header (Header > In > HeaderText) becomes a ribbon
local HEADER_PALS = { "pink", "blue", "orange", "green", "purple" }
function S.ribbonHeaders(root, pal)
	local n = 0
	local function one(d)
		if d.Name == "HeaderText" and d:IsA("TextLabel") and d.Parent and d.Parent.Name == "In" then
			n += 1
			S.ribbon(d, pal or HEADER_PALS[(n - 1) % #HEADER_PALS + 1], { stroke = 4, drop = 4 })
		end
	end
	for _, d in ipairs(root:GetDescendants()) do one(d) end
	root.DescendantAdded:Connect(function(d) task.defer(function() if d.Parent then one(d) end end) end)
end

S.PAL.slate = { "C9D0DE", "A9B2C6", "8E98AE" } -- Common ribbons (the grey card is too pale behind white text)
local RIBBON_RARITY = { COMMON = "slate", RARE = "blue", EPIC = "purple", LEGENDARY = "gold", MYTHICAL = "pink", MYTHIC = "pink",
	CELESTIAL = "teal", SECRET = "red", STARTER = "slate" }
S.RIBBON_RARITY = RIBBON_RARITY

-- rarity group headers ("Common! 2/3", "Rare (4)") -> rarity ribbons
function S.groupRibbons(root)
	local function one(d)
		if d.Name == "GroupText" and d:IsA("TextLabel") and d.Parent then
			local key = string.match(d.Parent.Name, "^Group_(.+)$") or string.match(d.Parent.Name, "^ItemGroup_(.+)$")
			if key then S.ribbon(d, RIBBON_RARITY[string.upper(key)] or "blue", { stroke = 3, drop = 3, padX = 12 }) end
		end
	end
	for _, d in ipairs(root:GetDescendants()) do one(d) end
	root.DescendantAdded:Connect(function(d) task.defer(function() if d.Parent then one(d) end end) end)
end

-- ===== per-menu passes (gui2 owns RollUI, IndexGUI, DailyRewardsGUI, BrainrotUI) =====
S.PER = {}
S.PER.RollUI = function(gui, main)
	S.lightTracks(main)
	local function rib(nm, pal)
		local l = main:FindFirstChild(nm, true)
		if l then S.ribbon(l, pal, { stroke = 3, drop = 2, padX = 10 }) end
	end
	rib("LegendaryPityLabel", "gold")
	rib("MythicPityLabel", "pink")
	rib("PityTitle", "purple")
	rib("OddsTitle", "purple")
	-- the reel window: the dark navy glass becomes the Shop hero's bright blue with slow white rays behind the tiles
	local reel = main:FindFirstChild("Reel", true)
	if reel and reel:IsA("Frame") then
		local g = child(reel, "UIGradient")
		if g then
			g.Rotation = 0
			g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, hex("1B5FD8")), ColorSequenceKeypoint.new(0.5, hex("2CA6F6")),
				ColorSequenceKeypoint.new(1, hex("1B5FD8")) })
		end
		for _, side in ipairs({ "FadeL", "FadeR" }) do
			local f = reel:FindFirstChild(side)
			if f then f.BackgroundColor3 = hex("1B5FD8") end
		end
		local strip = reel:FindFirstChild("Strip")
		S.rays(reel, { name = "SkinReelRays", image = S.ART.rays_hero, size = 1.25, alpha = 0.78, z = strip and math.max(1, strip.ZIndex - 1) or 7, speed = 12 })
	end

	-- the machine: a big Shop card (indigo "codes" gradient, ink outline, hard drop, gloss, spinning rays) framing the gold bezel
	local bez = main:FindFirstChild("ReelBezel", true)
	if bez and bez.Parent and not bez.Parent:FindFirstChild("SkinMachine") then
		local par, M = bez.Parent, 12
		local holder = mk("Frame", { Name = "SkinMachine", BackgroundTransparency = 1, ZIndex = 4, Active = false }, par)
		local md = mk("Frame", { Name = "Drop", BackgroundColor3 = S.DROP, BackgroundTransparency = 0.6, BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, 6), ZIndex = 1 }, holder)
		mk("UICorner", { CornerRadius = UDim.new(0, 38) }, md)
		local face = mk("Frame", { Name = "Face", BackgroundColor3 = S.WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 2,
			ClipsDescendants = true }, holder)
		mk("UICorner", { CornerRadius = UDim.new(0, 38) }, face)
		mk("UIStroke", { Color = S.INK, Thickness = 5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, face)
		S.cardFace(face, "codes", { stroke = 5 })
		local gl = face:FindFirstChild("SkinGloss") if gl then gl.ZIndex = 4 end
		S.rays(face, { name = "Rays", image = S.ART.rays_card, size = 1.15, alpha = 0.7, z = 3, speed = 14 })
		S.shine(face, { z = 5, alpha = 0.7 })
		local function sync()
			local p, s = bez.Position, bez.Size
			holder.AnchorPoint = bez.AnchorPoint
			holder.Position = UDim2.new(p.X.Scale, p.X.Offset - M * (1 - 2 * bez.AnchorPoint.X), p.Y.Scale, p.Y.Offset - M * (1 - 2 * bez.AnchorPoint.Y))
			holder.Size = UDim2.new(s.X.Scale, s.X.Offset + 2 * M, s.Y.Scale, s.Y.Offset + 2 * M)
			holder.Visible = bez.Visible
		end
		sync()
		for _, prop in ipairs({ "Position", "Size", "AnchorPoint", "Visible" }) do bez:GetPropertyChangedSignal(prop):Connect(sync) end
	end
	-- the result box: a light sky gradient card (rarity-coloured result text keeps its ink outline)
	local rp = main:FindFirstChild("ResultPlate", true)
	if rp and rp:IsA("Frame") then S.cardFace(rp, { "F2FAFF", "D6EEFF", "B8E0FF" }, { stroke = 4 }) end
end
S.PER.IndexGUI = function(gui, main)
	S.lightTracks(main)
	S.ribbonHeaders(main, "blue")
	S.groupRibbons(main)
end
S.PER.DailyRewardsGUI = function(gui, main)
	S.lightTracks(main)
	S.ribbonHeaders(main, "orange")
end
S.PER.BrainrotUI = function(gui, main)
	S.lightTracks(main)
	S.ribbonHeaders(main, "green")
end

-- entry point for the per-menu ShopSkin LocalScripts
function S.skin(gui)
	if not gui:IsA("ScreenGui") then return end
	local done = setmetatable({}, { __mode = "k" })
	local function try(main)
		if not (main and main.Parent == gui) or done[main] then return end
		if main.Name == "Main" then
			done[main] = true
			S.fixHeadersUnderTitle(gui, main)
			local per = S.PER and S.PER[gui.Name]
			if per then
				local ok, err = pcall(per, gui, main)
				if not ok then warn("[ShopStyle] " .. gui.Name .. ": " .. tostring(err)) end
			end
		elseif main.Name == "Container" then
			done[main] = true
		end
	end
	gui.ChildAdded:Connect(function(c) if c.Name == "Main" or c.Name == "Container" then task.defer(try, c) end end)
	for _, n in ipairs({ "Main", "Container" }) do
		local m0 = gui:FindFirstChild(n)
		if m0 then task.defer(try, m0) end
	end
	if gui.Name == "QuestsGUI" then S.whitePaper(gui) end
end

return S
````

## s0099-part-1

Path: `ReplicatedStorage/SopUI.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `d3d7c9c8445eb021d3d9b82295ec52a269b9e7a901e5692e359d655b3053e053`.

````lua
-- SopUI (Tab, Oct 10 2026, SOP Test v17+): the shop's look as ONE shared kit for every panel (battle pass, blessings, items,
-- settings, daily rewards, index, profile, invite, quests, ...). Extracted from StarterGui.ShopGui.ShopView (the approved
-- v4m shop) so every GUI gets the same: white panel with the faint tiled pattern + thick ink outline + drop, a chunky
-- glossy title icon hanging off the top-left, a white Fredoka title with a thick black outline ending in "!", the red-pink
-- X, saturated 3-stop gradient cards with gloss / bottom shade / drop / shine sweep, hover 1.04 + gold ring, press squish +
-- tap ripple + sparkle burst, lime CTA pills, open pop + card cascade.
-- Layout rule (the owner, Oct 10 12:29 AM): every panel is laid out ONCE on open (and on a viewport change), centred in the
-- screen below Roblox's top bar with 16 pt margins; nothing moves or rescales it per frame. While a panel is open every
-- other game GUI is off (ReplicatedStorage.PanelHud).
-- Effects: SopUI.FX (a copy of ShopGui.ShopFX: one RenderStepped loop while open, lite on phones, off with ReducedMotion).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
-- GuiCenterNov11 (task d36691c9): the shared centring rule (ReplicatedStorage.GuiCenter); off = exactly the old fit
local GCm = nil
local function gcOn()
	if not GCm then
		local ok, m = pcall(function() local x = ReplicatedStorage:FindFirstChild("GuiCenter") return x and require(x) end)
		GCm = (ok and type(m) == "table") and m or nil
	end
	return GCm ~= nil and GCm.on() or false
end

local K = {}
local FX = require(script:WaitForChild("FX"))
K.FX = FX
local rgb = Color3.fromRGB
local function hex(s) return Color3.fromHex(s) end
K.hex = hex
K.INK = rgb(21, 19, 31)
K.NAVY = rgb(27, 31, 59)
K.WHITE = Color3.new(1, 1, 1)
K.GOLD = hex("FFE23A")
K.FONT = Enum.Font.FredokaOne
local INK, NAVY, WHITE, GOLD, FONT = K.INK, K.NAVY, K.WHITE, K.GOLD, K.FONT
-- palettes (top, 55 %, bottom), the shop's
K.PAL = {
	gold = { "FFD43B", "FFAE1F", "FF8A0A" }, green = { "A8F04A", "5FD23A", "2FB53A" }, red = { "FF8A78", "F2423C", "C8172E" },
	purple = { "D98CFF", "A95CF5", "8240E8" }, blue = { "8FD3FF", "4FAAF8", "3386D3" }, mint = { "65D07B", "3FC45A", "37AC4F" },
	sky = { "85C9FF", "67BBFF", "5BA5E0" }, pink = { "FFA3D2", "FF6FB5", "E2408F" }, orange = { "FFC56B", "FF9A2E", "F0700F" },
	grey = { "F4F6FB", "DCE1EC", "B9C0D0" }, dark = { "6E6A8F", "4B4770", "34305A" }, teal = { "7FF0E0", "2FD4C0", "16A99A" },
	lime = { "D8FF6A", "8EE83A", "4DC22B" },
}
-- rarity -> palette (blessings / kits)
K.RARITY = { COMMON = "grey", RARE = "blue", EPIC = "purple", LEGENDARY = "gold", MYTHICAL = "pink", CELESTIAL = "teal", SECRET = "dark" }

-- shared art: the shop's uploaded set (ShopConfig.Art) + the overnight GUI set (K.ArtGui)
local okCfg, ShopConfig = pcall(function() return require(ReplicatedStorage:WaitForChild("ShopConfig", 5)) end)
local SHOPART = okCfg and ShopConfig and ShopConfig.Art or {}
K.ArtGui = {
	-- uploaded Oct 10 2026 by Tab for owner user <owner user id> (files/game/gui_art/asset_ids.json, all Approved)
	ic_pass = "rbxassetid://88602607648597",
	ic_blessings = "rbxassetid://123533359910688",
	ic_items = "rbxassetid://88558820020120",
	ic_settings = "rbxassetid://138665578550810",
	ic_daily = "rbxassetid://119020849548033",
	ic_index = "rbxassetid://84549031263268",
	ic_profile = "rbxassetid://127426215489118",
	ic_invite = "rbxassetid://89124723229311",
	ic_quests = "rbxassetid://92628888951814",
	ic_lock = "rbxassetid://136460706180065",
	ic_check = "rbxassetid://93133864357986",
	ic_star = "rbxassetid://86069541142639",
	ic_swords = "rbxassetid://105542328560003",
}
K.Art = setmetatable({}, { __index = function(_, k) return K.ArtGui[k] or SHOPART[k] end })
local ART = K.Art
-- real in-game HUD icons
K.Icon = { shop = "rbxassetid://114395480108146", cash = "rbxassetid://106254793390209", roll = "rbxassetid://85069773014362" }

local okSM, SoundManager = pcall(function() return require(ReplicatedStorage:WaitForChild("SoundManager", 5)) end)
-- v252: panel sounds obey the Settings "UI Sounds" switch (SoundManager:playUI; older SoundManager = as before)
function K.sfx(n, v) if okSM and SoundManager then pcall(function() if SoundManager.playUI then SoundManager:playUI(n, v) else SoundManager:playSFX(n, v) end end) end end
local player = Players.LocalPlayer
function K.reduced() return player:GetAttribute("ReducedMotion") == true end
function K.lowGfx()
	local ok, q = pcall(function() return UserSettings().GameSettings.SavedQualityLevel.Value end)
	return ok and q ~= nil and q > 0 and q <= 3
end
K.tween = FX.tween
local tween = FX.tween

-- ===== primitives =====
function K.new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local new = K.new
function K.frame(parent, props)
	props.BackgroundTransparency = props.BackgroundTransparency or (props.BackgroundColor3 and 0 or 1)
	props.BorderSizePixel = 0
	return new("Frame", props, parent)
end
local frame = K.frame
function K.corner(p, r) return new("UICorner", { CornerRadius = UDim.new(0, r) }, p) end
local corner = K.corner
function K.stroke(p, t, col, mode)
	return new("UIStroke", { Thickness = t, Color = col or INK, LineJoinMode = Enum.LineJoinMode.Round,
		ApplyStrokeMode = mode or Enum.ApplyStrokeMode.Border }, p)
end
local stroke = K.stroke
function K.seq(cols, stops)
	local kp = {}
	for i, c in ipairs(cols) do table.insert(kp, ColorSequenceKeypoint.new(stops[i], c)) end
	return ColorSequence.new(kp)
end
function K.cols3(name) local t = type(name) == "table" and name or K.PAL[name] or K.PAL.blue return { hex(t[1]), hex(t[2]), hex(t[3]) } end
function K.grad(o, pal, rot)
	return new("UIGradient", { Rotation = rot or 90, Color = K.seq(K.cols3(pal), { 0, 0.55, 1 }) }, o)
end
function K.img(parent, asset, props)
	props.BackgroundTransparency = 1
	props.Image = asset or ""
	props.ScaleType = props.ScaleType or Enum.ScaleType.Fit
	return new("ImageLabel", props, parent)
end
local img = K.img
function K.textW(s, size) return TextService:GetTextSize(s, size, FONT, Vector2.new(4000, 400)).X end
local textW = K.textW
-- white text, thick ink outline + a hard drop copy (the shop's .o class). sw = CSS stroke width (outline = sw/2),
-- sh = drop. Returns label, setter(text, color), drop. NB: never name a label coin/roll/cash/count/currency (UIPolishVide).
function K.otext(parent, p)
	local z = p.z or 6
	local base = { BackgroundTransparency = 1, Font = FONT, Text = p.text or "", TextSize = p.size,
		Size = UDim2.fromOffset(p.w, p.h), Position = UDim2.fromOffset(p.x, p.y), AnchorPoint = p.anchor or Vector2.zero,
		TextXAlignment = p.alignX or Enum.TextXAlignment.Center, TextYAlignment = p.alignY or Enum.TextYAlignment.Center,
		LineHeight = p.lineH or 1, Name = p.name or "Label", TextWrapped = p.wrap or false }
	local sh
	if (p.sh or 3) > 0 then
		sh = new("TextLabel", base, parent)
		sh.Name = base.Name .. "Drop"
		sh.TextColor3 = INK
		sh.Position = base.Position + UDim2.fromOffset(0, p.sh or 3)
		sh.ZIndex = z
		stroke(sh, (p.sw or 8) / 2, INK, Enum.ApplyStrokeMode.Contextual)
	end
	local l = new("TextLabel", base, parent)
	l.TextColor3 = p.color or WHITE
	l.ZIndex = z + 1
	if (p.sw or 8) > 0 then stroke(l, (p.sw or 8) / 2, INK, Enum.ApplyStrokeMode.Contextual) end
	local function set(txt, col)
		l.Text = txt
		if sh then sh.Text = txt end
		if col then l.TextColor3 = col end
	end
	return l, set, sh
end
local otext = K.otext
-- plain navy text (descriptions / small labels on white)
function K.ptext(parent, p)
	return new("TextLabel", { Name = p.name or "Text", BackgroundTransparency = 1, Font = FONT, Text = p.text or "", TextSize = p.size or 20,
		TextColor3 = p.color or NAVY, Size = UDim2.fromOffset(p.w, p.h), Position = UDim2.fromOffset(p.x, p.y), AnchorPoint = p.anchor or Vector2.zero,
		TextXAlignment = p.alignX or Enum.TextXAlignment.Center, TextYAlignment = p.alignY or Enum.TextYAlignment.Center,
		TextWrapped = p.wrap or false, LineHeight = p.lineH or 1, ZIndex = p.z or 6, TextTransparency = p.transp or 0 }, parent)
end
function K.gloss(parent, h, r, z, lip)
	local f = frame(parent, { Name = "Gloss", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z })
	corner(f, r)
	local a = math.clamp((lip or 3) / h, 0.005, 0.2)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(a, 0.55), NumberSequenceKeypoint.new(a + 0.004, 0.78),
		NumberSequenceKeypoint.new(0.45, 1), NumberSequenceKeypoint.new(1, 1) }) }, f)
	return f
end
local gloss = K.gloss
function K.shade(parent, h, r, z, px, alpha)
	local f = frame(parent, { Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = z })
	corner(f, r)
	local a = 1 - math.clamp((px or 5) / h, 0.005, 0.3)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(a - 0.004, 1), NumberSequenceKeypoint.new(a, 1 - (alpha or 0.12)),
		NumberSequenceKeypoint.new(1, 1 - (alpha or 0.12)) }) }, f)
	return f
end
local shade = K.shade
function K.hit(parent, name, z)
	return new("TextButton", { Name = name or "Hit", BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
		Size = UDim2.fromScale(1, 1), ZIndex = z or 30, Selectable = true }, parent)
end
local hit = K.hit
function K.shadowedImg(parent, asset, x, y, w, h, z, drop, alpha, name)
	local wrap = frame(parent, { Name = name or "IconWrap", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + w / 2, y + h / 2),
		Size = UDim2.fromOffset(w, h), ZIndex = z })
	local s = img(wrap, asset, { Name = "Drop", Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, drop or 5),
		ImageColor3 = rgb(10, 10, 25), ImageTransparency = alpha or 0.72, ZIndex = z })
	local i = img(wrap, asset, { Name = "Art", Size = UDim2.fromScale(1, 1), ZIndex = z + 1 })
	return wrap, i, s
end
local shadowedImg = K.shadowedImg
function K.format(n)
	n = math.floor(tonumber(n) or 0)
	local s = tostring(math.abs(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then out = out:sub(2) end
	return (n < 0 and "-" or "") .. out
end

-- ===== a panel =====
-- opts: W, H (design px incl. the 5 px border), phoneH, title, icon (asset), iconSize (150), OV {L,R,T,B} overhang,
--       displayOrder, name ("Main"), lobbyOnly (bool), patternTile (150), onOpen(ctx), onClose(ctx)
function K.panel(gui, opts)
	local DP = require(ReplicatedStorage:WaitForChild("DeviceProfile"))
	local ctx = { gui = gui, opts = opts, DP = DP, cascade = {}, hooks = {} }
	local W, H = opts.W or 1004, opts.H or 660
	local PH = opts.phoneH or math.min(H, 370)
	local OV = opts.OV or { L = 36, R = 24, T = 76, B = 10 }
	ctx.W, ctx.H = W, H
	ctx.LITE = DP.IsPhone or K.lowGfx()
	local fx = FX.new({ lite = ctx.LITE, reduced = K.reduced })
	ctx.fx = fx
	gui.IgnoreGuiInset = true
	pcall(function() gui.ScreenInsets = Enum.ScreenInsets.None end)
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	if opts.displayOrder then gui.DisplayOrder = opts.displayOrder end
	local backdrop = new("TextButton", { Name = "Backdrop", Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(15, 20, 40),
		BackgroundTransparency = 1, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Selectable = false, ZIndex = 1 }, gui)
	local dimF = frame(backdrop, { Name = "DimMain", Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(15, 20, 40), BackgroundTransparency = 1, ZIndex = 1 })
	dimF.Active = false
	local main = frame(gui, { Name = opts.name or "Main", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W, H), ZIndex = 2 })
	if gcOn() then main:SetAttribute("GuiCenterManaged", true) end -- SopUI centres its own panels (measured, below)
	local fitScale = new("UIScale", { Name = "Fit", Scale = 1 }, main)
	local pop = frame(main, { Name = "Pop", Size = UDim2.fromScale(1, 1), ZIndex = 2 })
	local popScale = new("UIScale", { Name = "PopScale", Scale = 1 }, pop)
	local drop = frame(pop, { Name = "PanelDrop", Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, 7), BackgroundColor3 = rgb(10, 10, 25), BackgroundTransparency = 0.45, ZIndex = 2 })
	corner(drop, 34)
	local panel = frame(pop, { Name = "Panel", Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = 3 })
	corner(panel, 29) stroke(panel, 5)
	-- v509 (bug sweep Oct 26, real client v508): a click on an empty spot INSIDE the panel (a gap between tabs, rows or cards)
	-- fell through the panel's plain frames to the Backdrop button underneath and closed the panel. An invisible button at the
	-- very back of the panel now takes those clicks (every real button sits in front of it); a click outside still closes.
	local clickCatcher = new("TextButton", { Name = "ClickCatcher", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "",
		AutoButtonColor = false, Selectable = false, ZIndex = 1 }, panel)
	clickCatcher.Active = true
	-- v262 (the owner 10:37 PM "the background icon thing was only for the shop"): panels are plain white; the pattern only on opts.pattern
	if opts.pattern then
		img(panel, ART.pattern, { Name = "Pattern", Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(opts.patternTile or 150, opts.patternTile or 150), ZIndex = 3 })
	end
	local overlay = frame(gui, { Name = "TapFX", Size = UDim2.fromScale(1, 1), ZIndex = 50 })
	ctx.backdrop, ctx.main, ctx.fitScale, ctx.pop, ctx.popScale, ctx.panel, ctx.overlay = backdrop, main, fitScale, pop, popScale, panel, overlay
	-- header: icon (rotated -10, bobbing) + title + X
	-- v49: header icon at ~68% of its old size, pulled in onto the top-left corner (it used to overhang and cover the first row)
	local iconSize0 = opts.iconSize or 150
	local iconSize = math.floor(iconSize0 * 0.68 + 0.5)
	local iconX = opts.iconX2 or 0
	local iconY = opts.iconY2 or math.floor(-14 - iconSize / 2 + 0.5)
	local titleX = opts.titleX or 128
	if opts.icon then
		-- keep the old gap between the icon and the title
		local oldRight = (opts.iconX or -30) + 5 + iconSize0
		titleX = titleX - (oldRight - (iconX + iconSize))
	end
	if opts.icon then
		local iw = shadowedImg(pop, opts.icon, iconX, iconY, iconSize, iconSize, 20, 3, 0.5, "TitleIcon")
		iw.Rotation = opts.iconRot or -10
		ctx.iconScale = new("UIScale", { Scale = 1 }, iw)
		ctx.icon = iw
		fx:bob(iw, nil, { ay = 2.5, py = 2.6, ar = 3, pr = 3.4, rot0 = opts.iconRot or -10 })
	end
	local title, setTitle = otext(pop, { name = "Title", text = opts.title or "", x = titleX + 5, y = -58 + 5, w = 700, h = 90,
		size = opts.titleSize or 90, sw = 15, sh = 6, z = 21, alignX = Enum.TextXAlignment.Left })
	ctx.title, ctx.setTitle = title, setTitle
	local closeWrap = shadowedImg(pop, ART.close_x, W - 70 - 5, -30 + 5, 86, 86, 28, 5, 0.5, "CloseX")
	local closeScale = new("UIScale", { Scale = 1 }, closeWrap)
	local closeBtn = hit(closeWrap, "Close", 31)
	ctx.closeBtn = closeBtn
	-- v(Nov 9 layout pass): on touch screens a scaled-down panel left the X about 24-28 px wide on phones (too small to tap).
	-- The X picture is unchanged; only its invisible tap area grows to at least 48 px on screen, centred on the X.
	-- Not on the locked Shop panel. (Nov 9 phone pass 2: the owner unlocked Battle Pass + Roll for the phone fix, 10:21 AM:
	-- "Alr bet yeah unlock those js off those", so their X gets the same 48 px tap area.)
	local LOCKED_PANELS = { ShopGui = true }
	function ctx.padClose()
		if LOCKED_PANELS[gui.Name] or not closeBtn.Parent then return end
		local touch = DP.IsPhone or DP.IsTablet or DP.IsTouch
		local a = closeWrap.AbsoluteSize.X
		if touch and a > 2 and a < 48 then
			local k = math.min(2.2, 48 / a)
			closeBtn.AnchorPoint = Vector2.new(0.5, 0.5)
			closeBtn.Position = UDim2.fromScale(0.5, 0.5)
			closeBtn.Size = UDim2.fromScale(k, k)
		elseif closeBtn.Size ~= UDim2.fromScale(1, 1) then
			closeBtn.AnchorPoint = Vector2.new(0, 0)
			closeBtn.Position = UDim2.fromScale(0, 0)
			closeBtn.Size = UDim2.fromScale(1, 1)
		end
	end
	gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		if gui.Enabled then task.delay(0.4, function() pcall(ctx.padClose) end) end
	end)
	-- toast
	local toast = frame(pop, { Name = "Toast", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -26), Size = UDim2.fromOffset(520, 60),
		BackgroundColor3 = WHITE, Visible = false, ZIndex = 60 })
	corner(toast, 18) stroke(toast, 4)
	local toastT = new("TextLabel", { Name = "Msg", BackgroundTransparency = 1, Font = FONT, TextSize = 26, TextColor3 = NAVY, Text = "",
		Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(12, 0), TextWrapped = true, ZIndex = 61 }, toast)
	local toastScale = new("UIScale", { Scale = 1 }, toast)
	local toastToken = 0
	-- v244 (Tab, lane A, Oct 14 2026): the shared toast in the Shop family, built on first use (a panel that never toasts keeps
	-- its old tree): white face + ink outline + hard drop, a gold check chip on the left, a shine sweep, a timer bar that runs
	-- down over the 2.6 s, signature = it pops in with a little tilt wobble and pops out. Same name (Toast / Msg), same call.
	local tdec
	local function toastDecor()
		if tdec then return tdec end
		tdec = {}
		toast.BackgroundTransparency = 1
		for _, c in ipairs(toast:GetChildren()) do if c:IsA("UIStroke") then c.Enabled = false end end
		local drop = frame(toast, { Name = "ToastDrop", Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(10, 10, 25),
			BackgroundTransparency = 0.45, ZIndex = 58 })
		corner(drop, 30)
		local face = frame(toast, { Name = "ToastFace", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = 59 })
		corner(face, 30) stroke(face, 4)
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, rgb(236, 240, 248)) }, face)
		local shine = frame(face, { Name = "ToastShine", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 60 })
		tdec.shineG = new("UIGradient", { Rotation = 20, Offset = Vector2.new(-1.3, 0), Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.5, 0.55),
			NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1) }) }, shine)
		local barBg = frame(face, { Name = "ToastTimerBg", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 6),
			BackgroundColor3 = rgb(220, 226, 238), ZIndex = 60 })
		tdec.bar = frame(barBg, { Name = "ToastTimer", Size = UDim2.fromScale(1, 1), BackgroundColor3 = K.GOLD or rgb(255, 226, 58), ZIndex = 61 })
		local chip = frame(toast, { Name = "ToastChip", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 9, 0.5, -1), Size = UDim2.fromOffset(42, 42),
			BackgroundColor3 = WHITE, ZIndex = 62 })
		corner(chip, 21) stroke(chip, 3)
		tdec.chipG = new("UIGradient", { Rotation = 90, Color = K.seq(K.cols3("gold"), { 0, 0.55, 1 }) }, chip)
		img(chip, ART.ic_check, { Name = "ToastIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.72, 0.72), ZIndex = 63 })
		toastT.Position = UDim2.fromOffset(58, -2)
		toastT.Size = UDim2.new(1, -70, 1, 0)
		toastT.ZIndex = 62
		return tdec
	end
	function ctx.toast(msg, col)
		toastToken += 1
		local my = toastToken
		local dcr = toastDecor()
		toastT.Text = msg
		toastT.TextColor3 = col or NAVY
		toast.Size = UDim2.fromOffset(math.clamp(textW(msg, 26) + 110, 340, W - 80), 62)
		toast.Visible = true
		dcr.chipG.Color = K.seq(K.cols3((col and col ~= NAVY) and "green" or "gold"), { 0, 0.55, 1 })
		dcr.bar.Size = UDim2.fromScale(1, 1)
		if K.reduced() then
			toastScale.Scale = 1 toast.Rotation = 0
		else
			toastScale.Scale = 0.6
			toast.Rotation = -5
			tween(toastScale, 0.15, { Scale = 1 }, Enum.EasingStyle.Back)
			tween(toast, 0.3, { Rotation = 0 }, Enum.EasingStyle.Back)
			dcr.shineG.Offset = Vector2.new(-1.3, 0)
			tween(dcr.shineG, 0.55, { Offset = Vector2.new(1.3, 0) }, Enum.EasingStyle.Quad)
			tween(dcr.bar, 2.45, { Size = UDim2.fromScale(0, 1) }, Enum.EasingStyle.Linear)
		end
		task.delay(2.45, function()
			if my ~= toastToken then return end
			if not K.reduced() then tween(toastScale, 0.12, { Scale = 0.75 }, Enum.EasingStyle.Quad) end
			task.delay(0.13, function() if my == toastToken then toast.Visible = false toastScale.Scale = 1 end end)
		end)
	end

	-- ===== cards =====
	local isTouchOnly = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
	local cardIndex = 0
	-- opts: name, hero, radius (18), z (5), noShine, noDrop, strokeW (4)
	function ctx.card(parent, x, y, w, h, pal, o)
		o = o or {}
		cardIndex += 1
		local idx = cardIndex
		local R = o.radius or 18
		local z = o.z or 5
		local slot = frame(parent, { Name = o.name or "Card", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), ZIndex = z })
		local popF = frame(slot, { Name = "In", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = z })
		local inScale = new("UIScale", { Scale = 1 }, popF)
		local hov = frame(popF, { Name = "Hov", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = z })
		local hovScale = new("UIScale", { Scale = 1 }, hov)
		if not o.noDrop then
			local d = frame(hov, { Name = "Drop", Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(10, 10, 25), BackgroundTransparency = 0.65, ZIndex = z })
			corner(d, R + 4)
		end
		local ring = frame(hov, { Name = "Ring", Size = UDim2.fromScale(1, 1), ZIndex = z + 1 })
		corner(ring, R + 4)
		local ringStroke = stroke(ring, 0, GOLD)
		ringStroke.Transparency = 1
		local card = frame(hov, { Name = "Face", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundColor3 = WHITE,
			ClipsDescendants = true, ZIndex = z + 2 })
		corner(card, R)
		local cardStroke = stroke(card, o.strokeW or 4)
		local grad = new("UIGradient", { Rotation = o.rot or 90, Color = K.seq(K.cols3(pal), { 0, 0.55, 1 }) }, card)
		local ih = h - 8
		gloss(card, ih, R, 1)
		shade(card, ih, R, 20, 5, 0.12)
		local bright = frame(card, { Name = "Brighten", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 21 })
		corner(bright, R)
		local g = fx:group(slot)
		if not o.noShine then
			local shineF = frame(card, { Name = "Shine", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 22 })
			corner(shineF, R)
			local shineG = new("UIGradient", { Rotation = 20, Offset = Vector2.new(-1.4, 0), Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.40, 0.9), NumberSequenceKeypoint.new(0.50, 0.45),
				NumberSequenceKeypoint.new(0.60, 0.9), NumberSequenceKeypoint.new(1, 1) }) }, shineF)
			fx:shine(shineG, g, o.hero and 2.4 or 3.6, o.hero and 0.85 or 0.75, o.hero and 0.3 or ((0.6 + (idx - 1) * 0.29) % 3.6))
		end
		local c = { slot = slot, pop = popF, inScale = inScale, hovScale = hovScale, ring = ringStroke, stroke = cardStroke,
			bright = bright, face = card, g = g, idx = idx, grad = grad, w = w, h = h }
		if not o.noCascade then table.insert(ctx.cascade, c) end
		return c
	end
	function ctx.setPal(c, pal) c.grad.Color = K.seq(K.cols3(pal), { 0, 0.55, 1 }) end
	-- sunburst rays + soft glow behind an icon inside a card face; returns iconWrap, art, rays
	function ctx.art(c, cx, cy, raySize, rayAlpha, glowSize, icRect, asset, o)
		o = o or {}
		local rays = img(c.face, o.rays or ART.rays_card, { Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy),
			Size = UDim2.fromOffset(raySize, raySize), ImageTransparency = 1 - rayAlpha, ScaleType = Enum.ScaleType.Stretch,
			Rotation = (c.idx - 1) * 13, ZIndex = 2 })
		fx:spin(rays, c.g, o.raySpeed or 9, (c.idx - 1) * 13)
		local gl = img(c.face, ART.fx_softglow, { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy),
			Size = UDim2.fromOffset(glowSize, glowSize), ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 0.1, ZIndex = 4 })
		fx:breathe(gl, c.g, c.idx)
		local wrap, artImg = shadowedImg(c.face, asset, icRect[1], icRect[2], icRect[3], icRect[4], 5, 5, 0.72)
		if not o.noBob then fx:bob(wrap, c.g, { ay = 3, py = 2.4 + (c.idx % 3) * 0.3, ar = 4, pr = 3.1, ph1 = c.idx, ph2 = c.idx * 0.7 }) end
		return wrap, artImg, rays, gl
	end
	-- hover / press / tap wiring (UIScales live on frames, never on the button: UIPolishVide owns button scales)
	function ctx.wire(c, btn, onClick)
		local over, down = false, false
		local function setHover(on)
			over = on
			local s = on and 1.04 or 1
			tween(c.hovScale, 0.16, { Scale = down and s * 0.95 or s })
			tween(c.ring, 0.16, { Thickness = on and 5 or 0, Transparency = on and 0 or 1 })
			tween(c.stroke, 0.16, { Color = on and hex("33304A") or INK })
			tween(c.bright, 0.16, { BackgroundTransparency = on and 0.9 or 1 })
			c.slot.ZIndex = on and (c.slot.ZIndex + 1) or math.max(1, c.slot.ZIndex - 1)
		end
		if not isTouchOnly then
			btn.MouseEnter:Connect(function() if not over then setHover(true) end end)
			btn.MouseLeave:Connect(function() down = false if over then setHover(false) end end)
		end
		btn.SelectionGained:Connect(function() if not over then setHover(true) end end)
		btn.SelectionLost:Connect(function() if over then setHover(false) end end)
		btn.MouseButton1Down:Connect(function()
			down = true
			tween(c.hovScale, 0.08, { Scale = (over and 1.04 or 1) * 0.95 })
		end)
		btn.MouseButton1Up:Connect(function()
			if down then down = false tween(c.hovScale, 0.14, { Scale = over and 1.04 or 1 }, Enum.EasingStyle.Back) end
		end)
		btn.Activated:Connect(function(input)
			down = false
			tween(c.hovScale, 0.14, { Scale = over and 1.04 or 1 }, Enum.EasingStyle.Back)
			K.sfx("Click", 0.5)
			local ap, as = c.slot.AbsolutePosition, c.slot.AbsoluteSize
			local p = ap + as / 2
			if input and input.Position and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
				local q = Vector2.new(input.Position.X, input.Position.Y) + GuiService:GetGuiInset()
				if q.X >= ap.X - 20 and q.X <= ap.X + as.X + 20 and q.Y >= ap.Y - 20 and q.Y <= ap.Y + as.Y + 20 then p = q end
			end
			if not K.reduced() then
				local s = fitScale.Scale
				fx:ripple(overlay, ART.fx_ripple, p, s)
				fx:burst(overlay, ART.fx_sparkle, p, s)
			end
			if onClick then onClick() end
		end)
	end
	-- a pill button (lime = main CTA): returns { slot, btn, set(text), setPal(pal) }
	function ctx.pill(parent, x, y, w, h, text, o)
		o = o or {}
		local c = ctx.card(parent, x, y, w, h, o.pal or "lime", { name = o.name or "Pill", radius = math.floor((h - 8) / 2), z = o.z or 8,
			noShine = o.noShine, noCascade = o.noCascade, strokeW = o.strokeW or 4 }) -- v262: o.strokeW (Roll! hero = 6)
		local l, set = otext(c.face, { name = "PillText", text = text, x = 0, y = -2, w = w - 8, h = h - 8, size = o.size or math.floor(h * 0.48),
			sw = o.sw or 7, sh = 3, z = 23 })
		local b = hit(c.slot, o.btnName or "Button", 40)
		-- GuiLayoutNov11: on touch screens a short pill (Index rarity filters: 31-37 px tall on a 667x375 phone, emulator)
		-- gets a taller INVISIBLE tap area (nothing drawn changes): at least 64 design px, i.e. ~42 px at the phone fit.
		do
			local glP = ReplicatedStorage:FindFirstChild("GuiLayoutNov11")
			if glP and glP.Value == true and DP.IsTouch and h < 64 then
				local pad = 64 - h
				b.Size = UDim2.new(1, 0, 1, pad)
				b.Position = UDim2.fromOffset(0, -math.floor(pad / 2))
			end
		end
		c.btn, c.set, c.label = b, set, l
		ctx.wire(c, b, o.onClick)
		if o.pulse and not K.reduced() then
			local ps = new("UIScale", { Scale = 1 }, c.pop)
			fx:pillPulse(ps, nil, nil, c.g)
		end
		return c
	end
	-- a section header ("Free!" with two bobbing icons), the shop's
	function ctx.header(parent, x, y, w, text, icon)
		local slot = frame(parent, { Name = "Header", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 62), ZIndex = 5 })
		local inF = frame(slot, { Name = "In", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 5 })
		local inScale = new("UIScale", { Scale = 1 }, inF)
		local tw = textW(text, 32)
		local lbl = new("TextLabel", { Name = "HeaderText", BackgroundTransparency = 1, Font = FONT, TextSize = 32, TextColor3 = WHITE, Text = text,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(w / 2, 31), Size = UDim2.fromOffset(tw + 8, 40), ZIndex = 6 }, inF)
		local gr = new("UIGradient", { Offset = Vector2.new(-1, 0), Color = K.seq({ hex("24233A"), hex("24233A"), hex("8F8CC4"), hex("24233A"), hex("24233A") },
			{ 0, 0.42, 0.5, 0.58, 1 }) }, lbl)
		local g = fx:group(slot)
		fx:shimmer(gr, g, (#ctx.cascade % 4) * 0.5)
		if icon then
			for side = -1, 1, 2 do
				local ix = w / 2 + side * (tw / 2 + 12 + 20)
				local wf = frame(inF, { Name = "HeaderIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(ix, 31), Size = UDim2.fromOffset(40, 40), ZIndex = 6 })
				img(wf, icon, { Size = UDim2.fromScale(1, 1), ZIndex = 6 })
				fx:bob(wf, g, { ay = 2.5, py = 2.2, ar = 5, pr = 2.9, ph1 = side * 1.3, ph2 = side })
			end
		end
		table.insert(ctx.cascade, { slot = slot, pop = inF, inScale = inScale })
		return slot, lbl
	end
	-- a progress bar: dark track + lime fill + centred white text
	function ctx.bar(parent, x, y, w, h, o)
		o = o or {}
		local tr = frame(parent, { Name = o.name or "Bar", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = hex("2A2747"), ZIndex = o.z or 8 })
		corner(tr, h / 2) stroke(tr, 4)
		local fill = frame(tr, { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, ZIndex = (o.z or 8) + 1 })
		corner(fill, h / 2)
		K.grad(fill, o.pal or "lime")
		gloss(fill, h, h / 2, (o.z or 8) + 1)
		local l, set = otext(tr, { name = "BarText", text = "", x = 0, y = -1, w = w, h = h, size = o.size or math.floor(h * 0.62), sw = 6, sh = 2, z = (o.z or 8) + 3 })
		local function setv(frac, text)
			frac = math.clamp(frac or 0, 0, 1)
			if frac > 0 and frac < h / w then frac = h / w end
			fill.Size = UDim2.fromScale(frac, 1)
			fill.Visible = frac > 0
			if text then set(text) end
		end
		return { track = tr, fill = fill, set = setv, label = l }
	end

	-- ===== fit: ONCE on open + on a viewport change, centred below the top bar =====
	local GAP = 16
	local function topbarBottom()
		local yb = DP.TopInset or 0
		pcall(function() local tl = GuiService:GetGuiInset() if tl then yb = math.max(yb, tl.Y) end end)
		pcall(function() local r = GuiService.TopbarInset if r and r.Height > 0 then yb = math.max(yb, r.Max.Y) end end)
		return yb
	end
	function ctx.computeFit()
		local phone = DP.IsPhone
		local h = phone and PH or H
		local vp = DP.Viewport
		local s = DP.Safe
		local m = phone and math.max(6, DP.Margin or 6) or (DP.IsConsole and (DP.Margin or 54) or GAP)
		local EH = h + OV.T + OV.B
		local WX = W + 2 * math.max(OV.L, OV.R)
		-- v(Nov 9 console pass): on a TV the panel may grow to 1.45x (was 1.15x, text read small from a couch) but stays
		-- inside the TV-safe area: 5% of the width each side, and above the controller hint strip at the bottom.
		local mx = DP.IsConsole and math.max(m, math.floor(vp.X * 0.05)) or m
		local left = s.Left + mx
		local right = vp.X - s.Right - mx
		local top = math.max(s.Top, topbarBottom()) + m
		local bottom = vp.Y - s.Bottom - m - (DP.IsConsole and 56 or 0)
		-- GuiCenterNov11: the biggest box centred on the SCREEN inside that area (centred = on the screen's middle,
		-- clear of the top bar / notch / home bar on both sides), so the panel below is centred on screen, not 29 px low
		if gcOn() then left, top, right, bottom = GCm.symmetric(left, top, right, bottom, vp) end
		local cap = DP.IsConsole and 1.45 or (DP.IsTablet and (DP.PanelBoost or 1) or 1)
		-- GuiLayoutNov11: on big PC screens (1440p, ultrawide) panels stayed at their 1080p pixel size and read tiny
		-- (Settings 1040 px wide in a 2560 x 1440 window). The cap now follows screen height: 1 at 1080 p and below
		-- (unchanged), 1.33 at 1440 p, never above 1.35. Still clamped to the usable area like before.
		local glb = ReplicatedStorage:FindFirstChild("GuiLayoutNov11")
		if glb and glb.Value == true and not phone and not DP.IsTablet and not DP.IsConsole then
			cap = math.max(cap, math.clamp(vp.Y / 1080, 1, 1.35))
		end
		local f = math.max(0.3, math.min(cap, (right - left) / WX, (bottom - top) / EH))
		ctx.fitCap = cap * (DP.UserScale or 1)
		-- v947 Settings "UI Size": multiplied in, then clamped to the room on screen (Normal = 1 = unchanged)
		local us = DP.UserScale or 1
		if us ~= 1 then f = math.max(0.3, math.min(f * us, (right - left) / WX, (bottom - top) / EH)) end
		local cx = (left + right) / 2
		local cy = (top + bottom) / 2
		ctx.area = { top = top, bottom = bottom, left = left, right = right }
		return f, cx, cy - EH * f / 2 + (OV.T + h / 2) * f, h
	end
	-- ===== GuiLayoutNov11 (task 082312e6): MEASURED centring =====
	-- The fit above centres a box of design size W x (h + OV.T + OV.B). The drawn content is not that box (the header medallion
	-- overhangs less than OV.T, shadows hang below), so panels sat 7-18 px low on every device and touched the bottom edge on
	-- phones (measured on v1015). Instead of tuning OV by eye, the panel is measured after it opens: the union of every drawn
	-- object's AbsolutePosition / AbsoluteSize (what the engine actually laid out, clipped by ClipsDescendants parents, shadows
	-- excluded) is centred in the usable area (screen minus top bar / notch / home bar / margins, ctx.area), and scaled down
	-- if it is taller or wider than that area. The correction is kept in design px, so later screen-size changes stay exact.
	ctx.adj = Vector2.new(0, 0)
	ctx.adjK = 1
	local function glOn() local b = ReplicatedStorage:FindFirstChild("GuiLayoutNov11") return b ~= nil and b.Value == true end
	function ctx.visibleBounds()
		local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
		local function drawn(o)
			local nm = string.lower(o.Name)
			if string.find(nm, "drop", 1, true) or string.find(nm, "shadow", 1, true) then return false end
			if o.BackgroundTransparency < 0.95 then return true end
			if (o:IsA("ImageLabel") or o:IsA("ImageButton")) and o.Image ~= "" and o.ImageTransparency < 0.95 then return true end
			if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text ~= "" and o.TextTransparency < 0.9 then return true end
			return false
		end
		local function walk(o, cx0, cy0, cx1, cy1)
			for _, c in ipairs(o:GetChildren()) do
				if c:IsA("GuiObject") and c.Visible then
					local nm = string.lower(c.Name)
					if not (string.find(nm, "drop", 1, true) or string.find(nm, "shadow", 1, true)) then
						local p, sz = c.AbsolutePosition, c.AbsoluteSize
						local ax0, ay0 = math.max(p.X, cx0), math.max(p.Y, cy0)
						local ax1, ay1 = math.min(p.X + sz.X, cx1), math.min(p.Y + sz.Y, cy1)
						if ax1 - ax0 >= 2 and ay1 - ay0 >= 2 and drawn(c) then
							x0, y0, x1, y1 = math.min(x0, ax0), math.min(y0, ay0), math.max(x1, ax1), math.max(y1, ay1)
						end
						if c.ClipsDescendants or c:IsA("ScrollingFrame") then
							walk(c, math.max(cx0, p.X), math.max(cy0, p.Y), math.min(cx1, p.X + sz.X), math.min(cy1, p.Y + sz.Y))
						else
							walk(c, cx0, cy0, cx1, cy1)
						end
					end
				end
			end
		end
		walk(pop, -math.huge, -math.huge, math.huge, math.huge)
		if x0 == math.huge then return nil end
		-- AbsolutePosition is measured from the top-left of the area BELOW Roblox's top bar (real client, measured Nov 11:
		-- a ScreenInsets=None gui reports AbsolutePosition (0,-58)); ctx.area is in screen px, so add GetGuiInset's top-left
		local tl = Vector2.new(0, 0)
		pcall(function() tl = GuiService:GetGuiInset() end)
		return x0 + tl.X, y0 + tl.Y, x1 + tl.X, y1 + tl.Y
	end
	function ctx.recentre()
		if not (glOn() or gcOn()) or not gui.Enabled or popScale.Scale ~= 1 then return end
		local ok, x0, y0, x1, y1 = pcall(ctx.visibleBounds)
		-- GuiCenterNov11: the shared body rule (GuiCenter.drawn): corner X buttons / badges hang over, they do not
		-- pull the panel off-centre
		if gcOn() then
			local okB, bb = pcall(GCm.drawn, pop, false, true)
			if okB and bb then ok, x0, y0, x1, y1 = true, bb.x0, bb.y0, bb.x1, bb.y1 end
		end
		if not ok or not x0 or not ctx.area then return end
		local a = ctx.area
		local f = fitScale.Scale
		if f <= 0 then return end
		-- too big for the usable area: shrink once (kept as a factor on the fit)
		local bw, bh = x1 - x0, y1 - y0
		local aw, ah = a.right - a.left, a.bottom - a.top
		local k = 1
		if bw > aw + 1 or bh > ah + 1 then k = math.min(aw / bw, ah / bh) end
		if k < 0.995 then ctx.adjK = math.max(0.5, ctx.adjK * k) ctx.fit() task.defer(ctx.recentre) return end
		-- GuiCenterNov11: the fit sizes a design box with its overhang allowance, so what is drawn is often ~10 % smaller
		-- than the room; grow into the room (never past the size cap: phones never above their design size)
		if gcOn() and ctx.fitCap and f > 0 then
			local g2 = math.min(aw / bw, ah / bh, ctx.fitCap / f) * 0.995
			if g2 > 1.01 and ctx.adjK < 1.6 then ctx.adjK = math.min(1.6, ctx.adjK * g2) ctx.fit() task.defer(ctx.recentre) return end
		end
		local ex = (x0 + x1) / 2 - (a.left + a.right) / 2
		local ey = (y0 + y1) / 2 - (a.top + a.bottom) / 2
		if math.abs(ex) < 1 and math.abs(ey) < 1 then return end
		ctx.adj = ctx.adj + Vector2.new(ex, ey) / f
		local p0 = main.Position
		local p1 = UDim2.fromOffset(math.floor(p0.X.Offset - ex + 0.5), math.floor(p0.Y.Offset - ey + 0.5))
		if K.reduced() then main.Position = p1 else tween(main, 0.1, { Position = p1 }) end
		gui:SetAttribute("GL_Centred", string.format("%.0f,%.0f", ex, ey))
	end
	function ctx.fit()
		local f, x, y, h = ctx.computeFit()
		if glOn() or gcOn() then
			f = f * (ctx.adjK or 1)
			-- computeFit placed the design box for its own f; keep its centre, then take off the measured correction
			x = x - ctx.adj.X * f
			y = y - ctx.adj.Y * f
		end
		if main.Size.Y.Offset ~= h then main.Size = UDim2.fromOffset(W, h) if opts.onHeight then opts.onHeight(h) end end
		if fitScale.Scale ~= f then fitScale.Scale = f end
		local p = UDim2.fromOffset(x, y)
		if main.Position ~= p then main.Position = p end
		if ctx.padClose then task.delay(0.4, function() pcall(ctx.padClose) end) end
	end
	-- v263 (lane A): a panel can take the tallest box the screen allows (between minH and maxH design px). Chosen ONCE (the
	-- caller lays its rows out from the returned height); later viewport changes only rescale. Panels that never call it are
	-- unchanged.
	function ctx.fillHeight(minH, maxH)
		local ok, nh = pcall(function()
			ctx.computeFit()
			local a = ctx.area
			if not a or (a.right - a.left) < 300 or (a.bottom - a.top) < 150 then return nil end
			local cap = DP.IsConsole and 1.45 or (DP.IsTablet and (DP.PanelBoost or 1) or 1)
			local fW = math.max(0.3, math.min(cap, (a.right - a.left) / (W + 2 * math.max(OV.L, OV.R))))
			return math.clamp(math.floor((a.bottom - a.top) / fW - OV.T - OV.B), minH, maxH)
		end)
		if ok and nh then
			H, PH = nh, nh
			ctx.H = nh
			main.Size = UDim2.fromOffset(W, nh)
			ctx.fit()
			return nh
		end
		return DP.IsPhone and PH or H
	end
	DP.onChange(function() ctx.fit() task.delay(0.2, function() pcall(ctx.recentre) end) end)
	pcall(function()
		local cam = workspace.CurrentCamera
		if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(function() if gui.Enabled then task.defer(ctx.fit) end end) end
	end)

	-- ===== open / close =====
	local PanelHud = ReplicatedStorage:FindFirstChild("PanelHud") and require(ReplicatedStorage.PanelHud)
	local hudHider = PanelHud and PanelHud.new(gui, { reduced = K.reduced }) or { hide = function() end, show = function() end }
	ctx.hud = hudHider
	local closing = false
	local cascadeToken = 0
	local function dim(on, t)
		local a = on and 0.58 or 1
		if t and t > 0 then tween(dimF, t, { BackgroundTransparency = a }) else dimF.BackgroundTransparency = a end
	end
	function ctx.close()
		if closing or not gui.Enabled then return end
		closing = true
		K.sfx("Click", 0.4)
		cascadeToken += 1
		hudHider:show()
		if K.reduced() then gui.Enabled = false closing = false return end
		tween(popScale, 0.12, { Scale = 0.85 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		dim(false, 0.12)
		task.delay(0.13, function() gui.Enabled = false closing = false end)
	end
	-- cards inside a ScrollingFrame / clip that are on screen pop in 40 ms apart
	function ctx.runCascade(limitY)
		cascadeToken += 1
		local my = cascadeToken
		local n = 0
		for _, c in ipairs(ctx.cascade) do
			local onScreen = c.slot.Visible and c.slot.AbsolutePosition.Y < (limitY or math.huge) and c.slot.AbsolutePosition.X < (DP.Viewport.X + 40)
			if onScreen and n < 16 and not K.reduced() then
				local d = 0.06 + n * 0.025
				n += 1
				c.pop.Visible = false
				c.inScale.Scale = 0.85
				c.pop.Position = UDim2.new(0.5, 0, 0.5, 26)
				task.delay(d, function()
					c.pop.Visible = true
					if my ~= cascadeToken then c.inScale.Scale = 1 c.pop.Position = UDim2.fromScale(0.5, 0.5) return end
					tween(c.inScale, 0.15, { Scale = 1 }, Enum.EasingStyle.Back)
					tween(c.pop, 0.15, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Back)
				end)
			else
				c.pop.Visible = true
				c.inScale.Scale = 1
				c.pop.Position = UDim2.fromScale(0.5, 0.5)
			end
		end
	end
	local function onOpen()
		ctx.fit()
		task.delay(K.reduced() and 0.05 or 0.4, function() pcall(ctx.recentre) end)
		if opts.onOpen then opts.onOpen(ctx) end
		if K.reduced() then
			popScale.Scale = 1
			dim(true)
			ctx.runCascade()
			fx:Stop()
			return
		end
		popScale.Scale = 0.8
		dim(false)
		tween(popScale, 0.15, { Scale = 1 }, Enum.EasingStyle.Back)
		dim(true, 0.12)
		if ctx.iconScale then
			ctx.iconScale.Scale = 0.5
			tween(ctx.iconScale, 0.15, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.08)
		end
		task.defer(function() ctx.runCascade(opts.cascadeLimitY and opts.cascadeLimitY(ctx) or nil) end)
		fx:Start()
	end
	backdrop.MouseButton1Click:Connect(ctx.close)
	local function xHover(on)
		tween(closeWrap, on and 0.12 or 0.1, { Rotation = on and 14 or 0 }, on and Enum.EasingStyle.Back or Enum.EasingStyle.Quad)
		tween(closeScale, on and 0.12 or 0.1, { Scale = on and 1.08 or 1 }, on and Enum.EasingStyle.Back or Enum.EasingStyle.Quad)
	end
	if not isTouchOnly then
		closeBtn.MouseEnter:Connect(function() xHover(true) end)
		closeBtn.MouseLeave:Connect(function() xHover(false) end)
	end
	closeBtn.SelectionGained:Connect(function() xHover(true) end)
	closeBtn.SelectionLost:Connect(function() xHover(false) end)
	closeBtn.MouseButton1Down:Connect(function() tween(closeScale, 0.08, { Scale = 0.9 }) end)
	closeBtn.Activated:Connect(function() xHover(false) ctx.close() end)
	gui:SetAttribute("DP_CloseHook", true)
	-- v950: a panel with a popup inside it (the Roll screen's Stop-on picker) can take console B first: when
	-- opts.onBack(ctx) returns true it closed only its popup and the panel stays open. No onBack = same as before.
	gui:GetAttributeChangedSignal("DP_Close"):Connect(function()
		if opts.onBack then
			local ok, took = pcall(opts.onBack, ctx)
			if ok and took == true then return end
		end
		ctx.close()
	end)
	local function blocked() return opts.lobbyOnly == true and player:GetAttribute("InRound") == true end
	gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		if gui.Enabled then
			if blocked() then
				gui.Enabled = false
				return
			end
			hudHider:hide()
			onOpen()
		else
			hudHider:show()
			closing = false
			fx:Stop()
			cascadeToken += 1
			if opts.onClose then opts.onClose(ctx) end
		end
	end)
	player:GetAttributeChangedSignal("InRound"):Connect(function() if gui.Enabled and blocked() then ctx.close() end end)
	local function bindChar(char)
		local hum = char and char:WaitForChild("Humanoid", 10)
		if hum then hum.Died:Connect(function() if gui.Enabled then ctx.close() end end) end
	end
	if player.Character then task.spawn(bindChar, player.Character) end
	player.CharacterAdded:Connect(function(char)
		if gui.Enabled then gui.Enabled = false end
		task.spawn(bindChar, char)
	end)
	player:GetAttributeChangedSignal("ReducedMotion"):Connect(function()
		if gui.Enabled then if K.reduced() then fx:Stop() else fx:Start() end end
	end)
	-- call once everything is built: opens now if the gui is already enabled
	function ctx.ready()
		ctx.fit()
		if gui.Enabled then
			if blocked() then gui.Enabled = false else hudHider:hide() onOpen() end
		end
	end
	return ctx
end

return K
````

## s0100-part-1

Path: `ReplicatedStorage/SopUI/FX.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `a41f35b50eebadc41f44f135f9d1adcff2e0b68669d9406e89c3d81f91d2e957`.

````lua
-- SopUI.FX = ShopGui.ShopFX (Tab, Oct 10 2026) copied for every panel; pillPulse ring optional.
-- ShopFX (Tab, Oct 10 2026): the idle + interaction effects of the v4m shop look (ShopGui.ShopView builds the
-- frames, this module moves them). Spec: work/shopmock/v4/EFFECTS-NOTES.md sections 0-11 and CLOVER-ANIM-NOTES.md.
-- Rules: nothing runs while the shop is closed (Start on open, Stop on close); every looping effect is driven
-- from ONE RenderStepped connection with t = os.clock() - openedAt (cheaper than hundreds of looping tweens);
-- cards outside the scroll window are skipped; "lite" (phones / low graphics) = fewer clovers + sparkles, no ray
-- spin; ReducedMotion (player attribute) = no loops at all, only open/hover/press feedback.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local FX = {}
FX.__index = FX

local TAU = math.pi * 2
local sin, cos, floor, abs, min, max = math.sin, math.cos, math.floor, math.abs, math.min, math.max

-- same hash as the mockup (fr), so sparkle spots follow the preview's pattern
local function fr(n)
	local x = sin(n * 127.1 + 311.7) * 43758.5453
	return x - floor(x)
end
FX.fr = fr

local function easeInOut(u) return (1 - cos(math.pi * u)) / 2 end

local function placeClovers(list, t)
	for _, cl in ipairs(list) do
		local c, e = cl.c, cl.e
		local fall = c[3]
		local tt = (t - c[4]) % fall
		local p = tt / fall
		local y = -70 + 376 * p
		local su = ((t - c[7]) % (2 * c[6])) / c[6]
		if su > 1 then su = 2 - su end
		local sway = -c[5] + 2 * c[5] * easeInOut(su)
		local fu = ((t - c[10]) % (2 * c[9])) / c[9]
		if fu > 1 then fu = 2 - fu end
		local sx = abs(1 + (c[11] - 1) * easeInOut(fu))
		e.Position = UDim2.fromOffset(c[1] + sway, y + c[2] * 0.5445)
		e.Size = UDim2.fromOffset(c[2] * sx, c[2] * 1.089)
		e.Rotation = c[8] * p
	end
end


function FX.tween(o, t, props, style, dir, rep, rev, delay)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out,
		rep or 0, rev or false, delay or 0), props)
	tw:Play()
	return tw
end

-- Hero clovers (v4l_clover_params.json, 38 clovers, stratified in 12 columns, weighted to the occluded left).
-- {centre x, size, fall s, delay s, sway amp, sway half-period, sway delay, spin deg, flip s, flip delay, flipMin,
--  opacity, keepOnLite}. Units are px of the 948 x 228 hero inner box.
FX.CLOVERS = {
	{199.7, 36.5, 8.57, -4.97, 16.5, 1.77, -0.56, 703, 1.20, -0.52, 0.30, 0.94, 1},
	{109.3, 42.0, 8.53, -7.42, 27.8, 2.14, -0.33, 406, 1.02, -0.43, -1.00, 0.81, 1},
	{574.8, 36.2, 6.25, -3.45, 20.7, 2.54, -1.49, -365, 1.27, -0.61, 0.35, 0.89, 1},
	{180.9, 34.8, 6.69, -2.12, 28.4, 2.30, -1.18, -650, 1.31, -0.81, 0.35, 0.83, 0},
	{22.8, 18.7, 6.76, -1.31, 23.8, 2.20, -0.86, -397, 1.19, -0.21, 0.30, 0.89, 1},
	{227.1, 19.6, 6.34, -5.17, 16.8, 1.63, -0.51, 532, 1.25, -0.57, 0.35, 0.96, 1},
	{644.2, 24.4, 5.05, -1.45, 15.1, 1.97, -0.49, 448, 1.38, -0.34, 0.45, 0.83, 1},
	{457.5, 44.5, 8.65, -1.21, 35.0, 2.02, -0.73, -418, 1.12, -0.57, 0.45, 0.87, 1},
	{919.0, 44.9, 5.54, -0.66, 24.8, 2.11, -0.18, -472, 0.94, -0.52, 0.45, 0.88, 1},
	{803.4, 34.5, 7.59, -6.43, 16.6, 1.85, -1.09, -443, 1.22, -0.51, -1.00, 0.81, 1},
	{691.7, 44.0, 4.27, -4.25, 33.5, 2.06, -0.08, 673, 1.24, -0.31, 0.35, 0.92, 0},
	{35.5, 35.8, 4.52, -4.47, 23.9, 2.57, -0.19, -587, 1.19, -0.07, -1.00, 0.81, 0},
	{115.4, 25.0, 6.73, -1.23, 32.2, 2.62, -0.42, 715, 1.24, -0.42, 0.35, 0.83, 0},
	{412.7, 27.4, 4.76, -3.96, 16.5, 1.81, -0.11, 642, 1.35, -0.17, 0.45, 0.82, 0},
	{300.5, 39.9, 8.07, -7.58, 28.7, 2.54, -0.13, -687, 1.29, -0.83, -1.00, 0.95, 1},
	{272.5, 42.8, 7.12, -1.02, 34.9, 2.44, -0.69, -620, 0.99, -0.14, 0.35, 0.90, 0},
	{99.1, 34.7, 5.27, -1.87, 25.2, 2.27, -0.39, -412, 1.17, -0.67, 0.45, 0.96, 1},
	{826.6, 24.4, 4.43, -1.41, 26.2, 1.82, -0.40, 647, 1.27, -0.55, 0.30, 0.91, 0},
	{27.5, 37.9, 6.48, -4.01, 24.4, 2.29, -0.11, 419, 1.07, -1.03, -1.00, 0.81, 1},
	{488.9, 20.3, 4.46, -2.80, 23.9, 1.59, -1.41, -648, 0.94, -0.94, 0.30, 0.84, 1},
	{490.8, 45.0, 4.25, -4.24, 23.8, 2.69, -0.93, -549, 1.02, -0.12, 0.35, 0.84, 0},
	{371.1, 39.2, 8.40, -8.03, 27.9, 2.16, -0.77, 522, 1.17, -0.53, 0.35, 0.92, 1},
	{345.1, 45.2, 6.58, -4.74, 31.5, 1.64, -0.84, -428, 0.92, -0.11, -1.00, 0.90, 0},
	{917.1, 20.9, 4.56, -2.62, 20.3, 2.47, -0.46, -364, 0.93, -0.30, 0.30, 0.92, 0},
	{199.2, 21.4, 4.87, -0.35, 15.6, 2.19, -1.47, -610, 1.03, -0.40, 0.35, 0.86, 0},
	{129.9, 24.5, 6.57, -4.28, 29.2, 1.57, -1.35, 503, 1.10, -0.53, -1.00, 0.81, 0},
	{274.4, 25.9, 7.22, -3.29, 27.5, 2.12, -1.41, -557, 0.97, -0.02, 0.30, 0.89, 1},
	{425.9, 20.6, 4.62, -2.27, 22.1, 2.10, -1.05, 479, 1.21, -0.56, 0.30, 0.82, 1},
	{661.6, 25.1, 4.59, -2.85, 28.8, 1.82, -1.16, -455, 0.94, -0.44, 0.30, 0.87, 1},
	{13.2, 23.4, 4.47, -1.80, 29.3, 2.06, -0.47, 490, 1.02, -0.20, 0.35, 0.81, 0},
	{378.2, 26.3, 4.80, -2.02, 25.7, 2.63, -1.16, -639, 0.97, -0.16, 0.30, 0.89, 1},
	{49.6, 24.5, 7.72, -6.53, 33.4, 1.91, -1.04, 568, 1.13, -0.92, 0.45, 0.88, 1},
	{770.6, 37.6, 8.30, -0.84, 30.4, 2.56, -0.21, -657, 1.19, -0.98, 0.35, 0.81, 1},
	{303.9, 27.9, 6.26, -4.66, 35.7, 2.74, -0.55, -396, 1.14, -0.37, -1.00, 0.91, 0},
	{537.9, 26.8, 5.04, -1.52, 32.2, 2.60, -1.01, 506, 1.17, -0.57, -1.00, 0.92, 1},
	{355.6, 26.7, 7.71, -1.48, 26.4, 2.58, -0.09, 683, 1.23, -0.90, -1.00, 0.94, 0},
	{577.2, 27.3, 6.26, -0.31, 28.7, 2.35, -0.82, 709, 1.05, -0.24, 0.35, 0.86, 0},
	{752.3, 24.3, 7.65, -4.63, 30.0, 2.64, -0.58, 619, 1.15, -0.31, 0.35, 0.81, 0},
}
FX.CLOVER_BOX = Vector2.new(948, 228)

function FX.new(opts)
	local self = setmetatable({}, FX)
	self.lite = opts and opts.lite or false
	self.reduced = opts and opts.reduced or function() return false end
	self.clip = opts and opts.clip -- GuiObject whose on-screen rect decides which groups are visible (the scroll)
	self.groups = {}
	self.items = {}
	self.conn = nil
	self.t0 = 0
	self.ripplePool, self.burstPool = {}, {}
	return self
end

-- A group is one card (or the header strip): its items only update while it is on screen.
function FX:group(frame)
	local g = { frame = frame, on = true }
	table.insert(self.groups, g)
	return g
end

local function add(self, item)
	table.insert(self.items, item)
	return item
end

-- icon bob + tilt (+ optional breathing scale). obj's Position/Rotation are written directly, so pass a wrapper
-- frame that nothing else positions.
function FX:bob(obj, g, p)
	return add(self, { k = "bob", obj = obj, g = g, base = obj.Position, rot0 = p.rot0 or obj.Rotation,
		ay = p.ay or 3, py = p.py or 2.4, ar = p.ar or 4, pr = p.pr or 3.2, ph1 = p.ph1 or 0, ph2 = p.ph2 or 0,
		scale = p.scale, as = p.as or 0, ps = p.ps or 2.5 })
end
function FX:spin(obj, g, speed, offset)
	return add(self, { k = "spin", obj = obj, g = g, speed = speed, off = offset or 0, heavy = true })
end
function FX:breathe(obj, g, phase)
	return add(self, { k = "breathe", obj = obj, g = g, ph = phase or 0 })
end
-- shine band: UIGradient on a white frame, Offset.X -1.4 -> 1.4 over dur, every per seconds, starting at off
function FX:shine(grad, g, per, dur, off)
	return add(self, { k = "shine", obj = grad, g = g, per = per, dur = dur, off = off })
end
function FX:shimmer(grad, g, off)
	return add(self, { k = "shimmer", obj = grad, g = g, off = off })
end
function FX:pillPulse(scale, ring, ringScale, g)
	return add(self, { k = "pill", obj = scale, ring = ring, ringScale = ringScale, g = g })
end
function FX:wiggle(obj, scale, g)
	return add(self, { k = "wiggle", obj = obj, scale = scale, g = g })
end
-- n twinkles inside area {x,y,w,h} (container px); avoid = list of {x,y,w,h} the sparkle may not land in
function FX:sparkles(container, g, area, n, per, size, seed, image, z, avoid)
	if self.lite then n = math.max(1, math.floor(n / 2 + 0.5)) end
	size = math.floor(size * 1.3 + 0.5)
	for k = 0, n - 1 do
		local e = Instance.new("ImageLabel")
		e.Name = "Twinkle"
		e.BackgroundTransparency = 1
		e.Image = image
		e.AnchorPoint = Vector2.new(0.5, 0.5)
		e.Size = UDim2.fromOffset(size, size)
		e.ImageTransparency = 1
		e.Visible = false
		e.ZIndex = z or 9
		e.Parent = container
		add(self, { k = "spark", obj = e, g = g, area = area, per = per * (0.85 + 0.3 * fr(seed + k)),
			ph = fr(seed * 7 + k * 3.3), seed = seed * 100 + k, size = size, avoid = avoid })
	end
end
function FX:clovers(layer, g, image)
	local list = {}
	for _, c in ipairs(FX.CLOVERS) do
		if not self.lite or c[13] == 1 then
			local e = Instance.new("ImageLabel")
			e.Name = "Clover"
			e.BackgroundTransparency = 1
			e.Image = image
			e.ScaleType = Enum.ScaleType.Stretch
			e.AnchorPoint = Vector2.new(0.5, 0.5)
			e.ImageTransparency = 1 - c[12]
			e.Size = UDim2.fromOffset(c[2], c[2] * 1.089)
			e.ZIndex = 1
			e.Parent = layer
			table.insert(list, { e = e, c = c })
		end
	end
	placeClovers(list, 2.0) -- a natural scattered frame (also what reduced-motion players see)
	return add(self, { k = "clovers", g = g, list = list, heavy = true })
end

local function inside(x, y, r) return x >= r[1] and x <= r[1] + r[3] and y >= r[2] and y <= r[2] + r[4] end

local function step(self)
	local t = os.clock() - self.t0
	-- which groups are on screen (scroll window + 100 px margin)
	local clip = self.clip
	if clip then
		local cy0 = clip.AbsolutePosition.Y - 100
		local cy1 = clip.AbsolutePosition.Y + clip.AbsoluteSize.Y + 100
		for _, g in ipairs(self.groups) do
			local f = g.frame
			local y0 = f.AbsolutePosition.Y
			g.on = (y0 + f.AbsoluteSize.Y >= cy0) and (y0 <= cy1)
		end
	end
	local lite = self.lite
	for _, it in ipairs(self.items) do
		if it.g and not it.g.on then continue end
		local k = it.k
		if k == "bob" then
			local y = it.ay * sin(t * TAU / it.py + it.ph1)
			local r = it.ar * sin(t * TAU / it.pr + it.ph2)
			it.obj.Position = it.base + UDim2.fromOffset(0, y)
			it.obj.Rotation = it.rot0 + r
			if it.scale then it.scale.Scale = 1 + it.as * sin(t * TAU / it.ps) end
		elseif k == "spin" then
			if not lite then it.obj.Rotation = (t * it.speed + it.off) % 360 end
		elseif k == "breathe" then
			it.obj.ImageTransparency = 1 - (0.82 + 0.18 * sin(t * TAU / 2.0 + it.ph))
		elseif k == "shine" then
			local ph = (t - it.off) % it.per
			local x = ph < it.dur and (-1.4 + 2.8 * (ph / it.dur)) or -1.4
			it.obj.Offset = Vector2.new(x, 0)
		elseif k == "shimmer" then
			local ph = (t - it.off) % 3.2
			local v = ph < 1.1 and ph / 1.1 or 1
			it.obj.Offset = Vector2.new(-1 + 2 * v, 0)
		elseif k == "pill" then
			local kk = (1 - cos(t * TAU / 1.4)) / 2
			it.obj.Scale = 1 + 0.05 * kk
			local gg = (t % 1.4) / 1.4
			if it.ring then it.ring.ImageTransparency = 1 - 0.9 * (1 - gg) * min(1, gg * 6) end
			if it.ringScale then it.ringScale.Scale = 0.92 + 0.22 * gg end
		elseif k == "wiggle" then
			local ph = (t - 1.0) % 3
			local r, s = 8, 1
			if ph < 0.7 then
				local w = ph / 0.7
				r = 8 + 14 * sin(w * 4 * math.pi) * (1 - w)
				s = 1 + 0.12 * sin(w * math.pi)
			end
			it.obj.Rotation = r
			it.scale.Scale = s
		elseif k == "spark" then
			local v = t / it.per + it.ph
			local c = floor(v)
			local ph = v - c
			local e = it.obj
			if ph > 0.5 then
				if e.Visible then e.Visible = false end
			else
				if it.cyc ~= c then
					it.cyc = c
					local a = it.area
					local px, py
					for j = 0, 4 do
						px = a[1] + fr(it.seed + c * 1.7 + j * 0.37) * a[3]
						py = a[2] + fr(it.seed * 3 + c * 2.3 + j * 0.53) * a[4]
						local bad = false
						if it.avoid then for _, r in ipairs(it.avoid) do if inside(px, py, r) then bad = true break end end end
						if not bad then break end
						if j == 4 then px = nil end
					end
					it.skip = px == nil
					if px then e.Position = UDim2.fromOffset(px, py) end
				end
				if it.skip then
					if e.Visible then e.Visible = false end
				else
					local w = ph / 0.5
					local sc = sin(w * math.pi)
					local sz = it.size * (0.2 + 0.9 * sc)
					e.Visible = true
					e.Size = UDim2.fromOffset(sz, sz)
					e.ImageTransparency = 1 - min(1, sc * 1.4)
					e.Rotation = w * 90
				end
			end
		elseif k == "clovers" then
			placeClovers(it.list, t)
		end
	end
end

function FX:Start()
	self:Stop()
	if self.reduced() then return end
	self.t0 = os.clock()
	for _, it in ipairs(self.items) do
		if it.k == "spark" then it.cyc = nil end
	end
	step(self)
	self.conn = RunService.RenderStepped:Connect(function() step(self) end)
end

function FX:Stop()
	if self.conn then self.conn:Disconnect() self.conn = nil end
	-- park everything at rest so a reduced-motion open looks static and clean
	for _, it in ipairs(self.items) do
		if it.k == "spark" then it.obj.Visible = false
		elseif it.k == "bob" then it.obj.Position = it.base it.obj.Rotation = it.rot0 if it.scale then it.scale.Scale = 1 end
		elseif it.k == "shine" then it.obj.Offset = Vector2.new(-1.4, 0)
		elseif it.k == "shimmer" then it.obj.Offset = Vector2.new(-1, 0)
		elseif it.k == "pill" then it.obj.Scale = 1 if it.ring then it.ring.ImageTransparency = 1 end
		elseif it.k == "wiggle" then it.obj.Rotation = 8 it.scale.Scale = 1
		elseif it.k == "breathe" then it.obj.ImageTransparency = 0.1
		elseif it.k == "clovers" then placeClovers(it.list, 2.0)
		end
	end
end

function FX:running() return self.conn ~= nil end

-- ===== one-shots (screen space; overlay is a full-screen Frame in an IgnoreGuiInset ScreenGui) =====
local function pooled(pool, overlay, image, z)
	for _, e in ipairs(pool) do if not e.Visible then return e end end
	if #pool >= 16 then return nil end
	local e = Instance.new("ImageLabel")
	e.BackgroundTransparency = 1
	e.Image = image
	e.AnchorPoint = Vector2.new(0.5, 0.5)
	e.Visible = false
	e.ZIndex = z
	e.Parent = overlay
	table.insert(pool, e)
	return e
end

-- white tap ring: 40 -> 144 px (x scale), transparency 0.1 -> 1, 0.5 s Quad Out
function FX:ripple(overlay, image, pos, scale)
	local e = pooled(self.ripplePool, overlay, image, 50)
	if not e then return end
	local s = scale or 1
	e.Position = UDim2.fromOffset(pos.X, pos.Y)
	e.Size = UDim2.fromOffset(20 * s, 20 * s)
	e.ImageTransparency = 0.1
	e.Visible = true
	local tw = FX.tween(e, 0.5, { Size = UDim2.fromOffset(124 * s, 124 * s), ImageTransparency = 1 })
	tw.Completed:Connect(function() e.Visible = false end)
end

-- 10 sparkles flying 20 -> 90 px outward on evenly spread angles, shrinking, rotating 120 deg, fading over 0.55 s
function FX:burst(overlay, image, pos, scale, n)
	local s = scale or 1
	n = n or (self.lite and 6 or 10)
	task.delay(0.1, function()
		for k = 0, n - 1 do
			local e = pooled(self.burstPool, overlay, image, 51)
			if not e then return end
			local ang = k / n * TAU + 0.3
			local sz = 34 * s
			e.Position = UDim2.fromOffset(pos.X + cos(ang) * 20 * s, pos.Y + sin(ang) * 20 * s)
			e.Size = UDim2.fromOffset(sz, sz)
			e.Rotation = 0
			e.ImageTransparency = 0
			e.Visible = true
			local tw = FX.tween(e, 0.55, { Position = UDim2.fromOffset(pos.X + cos(ang) * 90 * s, pos.Y + sin(ang) * 90 * s),
				Size = UDim2.fromOffset(sz * 0.5, sz * 0.5), Rotation = 120, ImageTransparency = 1 })
			tw.Completed:Connect(function() e.Visible = false end)
		end
	end)
end

return FX
````

## s0101-part-1

Path: `ReplicatedStorage/SoundManager.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `9082a8bf13b73cf9d2fce51d4a63d7cd9fd8050a60afdc3057d85085c7e76fcd`.

````lua
-- SoundManager: handles all music and SFX playback
-- Respects player volume attributes set in Settings

local SoundManager = {}
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

-- v287 (Tab, whole-game sound pass): every SoundManager sound goes through ReplicatedStorage.SOPAudio's SoundGroups
-- (menu sounds -> SOP_UI, round / game sounds -> SOP_Round, the music player -> SOP_Music, all under SOPMaster's
-- compressor) and repeated sounds get a small pitch variation (VARY) so they never sound robotic. Optional: without
-- SOPAudio everything plays exactly as before.
local SOPA = nil
pcall(function()
	local m = game:GetService("ReplicatedStorage"):FindFirstChild("SOPAudio")
	if m and RunService:IsClient() then SOPA = require(m) end
end)
-- pitch +- per sound name (0 = stingers / beeps keep their exact pitch)
SoundManager.VARY = { Click = 0.05, Hit = 0.07, KO = 0.06, Whoosh = 0.07, Splash = 0.06, Claim = 0.04, Unlock = 0.04, Equip = 0.05,
	Roll = 0.03, PanelOpen = 0.03, PanelClose = 0.03, Beep = 0, Success = 0, Rare = 0, Victory = 0 }
local HIT_BODY = "rbxassetid://9113524237" -- v287: a soft body impact under the damage "Hit" (verified, ProSoundEffects library)

-- ===== STATE =====
local currentMusic = nil
local musicTween = nil
local pendingMusicId = nil -- nil = settled, asset string = changing tracks, false = stopping
local musicGen = 0
local sfxFolder = nil
local musicFolder = nil

-- ===== MUSIC TRACKS (asset IDs - will be set up by SoundSystem) =====
SoundManager.Tracks = {
	Lobby = "rbxassetid://15689444712",
	Battle = "rbxassetid://9047131592", -- v407: the owner's pick (Oct 22, 3:32 PM directive): Track 2 of the 5 sent Oct 17 = "Omotenashi A" (APM, Roblox-licensed music, free); was rbxassetid://105105608518242
	Victory = "rbxassetid://1837762472", -- v288: "Victory Dance (sting a)" (APM, Roblox-licensed music, 10.8 s, verified live); was the lobby track
	-- v224: Intermission (rbxassetid://132319769870114) removed: the asset is gone from Roblox and nothing ever played it.
}

SoundManager.SFX = {
	Click    = "rbxassetid://87437544236708",
	Roll     = "rbxassetid://78639523732426",
	Whoosh   = "rbxassetid://9126229255",
	Equip    = "rbxassetid://105224765745546",
	Claim    = "rbxassetid://93529351909119",
	Unlock   = "rbxassetid://93529351909119",
	Success  = "rbxassetid://83905358972606",
	Rare     = "rbxassetid://134464238316794",
	Hit      = "rbxassetid://96359585058783",
	KO       = "rbxassetid://79476956608476",
	Beep     = "rbxassetid://7743999789",
	Victory  = "rbxassetid://3454671965",
	Splash   = "rbxassetid://126105529228330",
	-- v252 (Tab, lane A, Oct 14): panel open / close. Roblox's own free UI library sounds (creator: Roblox), short + soft,
	-- checked to load on the live server (Roblox_UI_Whoosh_04 0.35 s, Roblox_UI_Cute_Goodbye 0.28 s).
	PanelOpen  = "rbxassetid://15675012262",
	PanelClose = "rbxassetid://15675081158",
}

-- v252: the Settings "UI Sounds" switch (player attribute UISounds; nil = on). Menu sounds (clicks, panel open/close,
-- claims, roll reveal) ask SoundManager:uiOn() first; round / item / music sounds never do.
function SoundManager:uiOn()
	local p = Players.LocalPlayer
	return not (p and p:GetAttribute("UISounds") == false)
end
function SoundManager:playUI(sfxName, volume, speed)
	if not self:uiOn() then return nil end
	local s = self:playSFX(sfxName, volume, true) -- v266: the UI Volume slider scales menu sounds
	if s and speed then s.PlaybackSpeed = speed end
	return s
end
-- v252: one click per press. Every button got the global click from SoundSystem AND most panels play their own click
-- on the same press, so a tap played two clicks on top of each other. A second "Click" inside 60 ms is dropped.
local lastClickAt = -1

-- ===== INIT =====
function SoundManager:init(player)
	sfxFolder = Instance.new("Folder")
	sfxFolder.Name = "SFX"
	sfxFolder.Parent = player:WaitForChild("PlayerGui", 5) or player

	musicFolder = Instance.new("Folder")
	musicFolder.Name = "Music"
	musicFolder.Parent = sfxFolder.Parent

	-- Create music player
	local music = Instance.new("Sound")
	music.Name = "MusicPlayer"
	music.Looped = true
	music.Volume = player:GetAttribute("MusicVolume") or 1
	if SOPA then pcall(function() music.SoundGroup = SOPA.group("Music") end) end -- v287
	music.Parent = musicFolder
	currentMusic = music
end

-- ===== MUSIC CONTROLS =====
function SoundManager:playMusic(trackName, fadeTime)
	if not currentMusic then return end
	fadeTime = fadeTime or 1.5
	local assetId = self.Tracks[trackName]
	if not assetId then return end
	
	if currentMusic.IsPlaying and currentMusic.SoundId == assetId then
		-- A newer request for the audible track cancels an unfinished change or stop.
		if pendingMusicId ~= nil then
			musicGen += 1
			pendingMusicId = nil
			self:setMusicVolume(Players.LocalPlayer:GetAttribute("MusicVolume") or 1)
		end
		return
	end
	-- v271: RoundSystem asks for "Battle" every second; a second ask while the first is still fading the old track out
	-- stacked another fade and restarted the Battle track once. An ask for the track already on its way is dropped, and
	-- an older ask that a newer one superseded during its fade gives way.
	if pendingMusicId == assetId then return end
	musicGen += 1
	local gen = musicGen
	pendingMusicId = assetId
	
	if currentMusic.IsPlaying then
		-- Fade out current
		musicTween = TweenService:Create(currentMusic, TweenInfo.new(fadeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Volume = 0})
		musicTween:Play()
		musicTween.Completed:Wait()
		if gen ~= musicGen then return end
		currentMusic:Stop()
	end
	pendingMusicId = nil
	
	currentMusic.SoundId = assetId
	currentMusic.Volume = 0
	local player = Players.LocalPlayer
	local targetVol = player:GetAttribute("MusicVolume") or 1
	currentMusic:Play()
	musicTween = TweenService:Create(currentMusic, TweenInfo.new(fadeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Volume = targetVol})
	musicTween:Play()
end

function SoundManager:stopMusic(fadeTime)
	if not currentMusic or not currentMusic.IsPlaying then return end
	musicGen += 1; pendingMusicId = false -- a stop supersedes a fade in progress
	fadeTime = fadeTime or 1
	musicTween = TweenService:Create(currentMusic, TweenInfo.new(fadeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Volume = 0})
	musicTween:Play()
	-- v290: a track started during this fade (it bumps musicGen) is not stopped by this old timer
	local gen = musicGen
	task.delay(fadeTime, function() if gen == musicGen then pendingMusicId = nil; currentMusic:Stop() end end)
end

function SoundManager:setMusicVolume(v)
	if currentMusic then
		if musicTween then musicTween:Cancel() end
		musicTween = TweenService:Create(currentMusic, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Volume = v})
		musicTween:Play()
	end
end

-- ===== SFX CONTROLS =====
-- v266 (lane A, Oct 15): Settings "Effects Volume" (SFXVolume) scales game sounds, "UI Volume" (UIVolume) scales menu
-- sounds; both 0..1, nil = 1 (older saves), on top of the master GameVolume as before.
local function catVol(ui)
	local p = Players.LocalPlayer
	local v = p and p:GetAttribute(ui and "UIVolume" or "SFXVolume")
	if type(v) ~= "number" then return 1 end
	return math.clamp(v, 0, 1)
end
SoundManager.catVol = catVol
-- v271: cleanup used to rely on Sound.Ended only. A sound whose asset fails to load (deleted/moderated, as happened to
-- the Intermission track in v224) never fires Ended, so each play leaked a Sound. Safety net: 30 s after playing, a
-- one-shot that never loaded or is no longer playing is destroyed. Looped or still-playing loaded sounds are left alone.
local function reapLater(sfx)
	task.delay(30, function()
		if sfx.Parent and not sfx.Looped and (not sfx.IsLoaded or not sfx.IsPlaying) then sfx:Destroy() end
	end)
end
function SoundManager:playSFX(sfxName, volume, _ui)
	if not sfxFolder then return end
	local assetId = self.SFX[sfxName]
	if not assetId then return end
	if sfxName == "Click" then
		local now = os.clock()
		if now - lastClickAt < 0.06 then return nil end
		lastClickAt = now
	end
	local player = Players.LocalPlayer
	local masterVol = player:GetAttribute("GameVolume") or 1
	local sfx = Instance.new("Sound")
	sfx.Name = sfxName
	sfx.SoundId = assetId
	sfx.Volume = (volume or 1) * masterVol * catVol(_ui)
	if _ui then sfx:SetAttribute("SOPUISound", true) end
	if SOPA then -- v287: mix group + pitch variation
		pcall(function() sfx.SoundGroup = SOPA.group(_ui and "UI" or "Round") end)
		local v = self.VARY[sfxName]
		if v and v > 0 then sfx.PlaybackSpeed = 1 + (math.random() * 2 - 1) * v end
	end
	sfx.Parent = sfxFolder
	sfx:Play()
	sfx.Ended:Connect(function() sfx:Destroy() end)
	reapLater(sfx)
	if SOPA and sfxName == "Hit" then -- v287: damage taken = the hit + a soft body thump under it
		pcall(function() SOPA.play(HIT_BODY, { kind = "Round", vol = 0.25 * (volume or 1), var = 0.07 }) end)
	end
	return sfx
end

function SoundManager:playSFXFromId(assetId, volume)
	if not sfxFolder then return end
	local player = Players.LocalPlayer
	local masterVol = player:GetAttribute("GameVolume") or 1
	local sfx = Instance.new("Sound")
	sfx.SoundId = assetId
	sfx.Volume = (volume or 1) * masterVol * catVol(false)
	sfx.Parent = sfxFolder
	sfx:Play()
	sfx.Ended:Connect(function() sfx:Destroy() end)
	reapLater(sfx)
	return sfx
end

return SoundManager
````

## s0102-part-1

Path: `ReplicatedStorage/StarterPickLayout.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `e5dbbdf6044747dc7871ce31ca9872bfd99468df3e4163328a7fa291cd3b1290`.

````lua
-- StarterPickLayout (v293 lab, shipped v294; Tab, Oct 15-16 2026): the cards' words and the picker's layout math for StarterPickClient.
-- v295: on long landscape phones (width >= 1.9 x height: iPhone X and newer) the panel keeps 5% clear at each side, so
-- the notch / camera cut-out can't cover the first card; landscape cards: bigger art, art + name + line centred in the card.
-- Pure (no services), so the test can check every phone and tablet size for squish, overlap and tap-target size.
local L = {}

L.TITLE = "Pick your first blessing!"
L.SUBTITLE = "It's yours forever."
L.FIRST_ROUND_LINE = "Last one on a pillar wins!"
L.DONE_BUTTON = "IT'S YOURS!"
L.DONE_LINE = "Yours forever! Switch in Blessings."
L.RETRY_LINE = "Try again in a sec!"

-- THE ONE FLAG (the owner, Oct 15: the Flash avatar isn't made yet, no rush). false = the picker shows only Kangaroo + Tank and
-- the server refuses a Flash pick. When the Flash avatar is in, set this to true: Flash becomes the first card. Nothing else
-- changes (StarterPickServer reads this same flag; a saved Flash pick is always honoured).
-- v294 (Oct 16, root's call): ON. Flash plays in the player's own avatar until the Flash avatar is made; that's fine.
L.STARTER_FLASH_READY = true

-- art = the same blessing art the Roll and Blessings screens use
L.ALL_CARDS = {
	{ name = "Flash",    line = "Super fast. Dash away!", art = "rbxassetid://97114264630066" },
	{ name = "Kangaroo", line = "Jumps super high!",      art = "rbxassetid://105227867047922" },
	{ name = "Tank",     line = "Hard to knock off!",     art = "rbxassetid://138243221736016" },
}
function L.cardsFor(flashReady)
	local t = {}
	for _, c in L.ALL_CARDS do
		if c.name ~= "Flash" or flashReady == true then table.insert(t, c) end
	end
	return t
end
L.CARDS = L.cardsFor(L.STARTER_FLASH_READY)

local function clamp(v, a, b) return math.max(a, math.min(b, v)) end

-- vw, vh = the viewport in px; inset = the top bar height (GuiService:GetGuiInset().Y). The ScreenGui uses
-- IgnoreGuiInset = true, so every rect below is in full-screen pixels.
-- cards = the card list (default L.CARDS, i.e. 2 or 3 cards by the flag).
-- Returns { panel, title, subtitle, cards = {n rects}, button, art = {3 rects, relative to their card},
--          nameRect/lineRect = {3 rects relative to card}, text = {title, subtitle, name, line, button}, portrait }
function L.compute(vw, vh, inset, cards)
	inset = inset or 36
	cards = cards or L.CARDS
	local n = #cards
	local m = clamp(math.floor(math.min(vw, vh) * 0.03), 8, 24)
	local mx = m
	if vw >= vh * 1.9 then mx = math.max(m, math.floor(vw * 0.05)) end -- v295: notch side margin on long phones
	local safeX, safeY = mx, inset + 4
	local safeW, safeH = vw - 2 * mx, vh - safeY - m
	local portrait = vw < vh * 1.15
	local pw = math.floor(math.min(safeW, portrait and 560 or 920))
	local ph = math.floor(math.min(safeH, portrait and 860 or 600))
	local px = math.floor(safeX + (safeW - pw) / 2)
	local py = math.floor(safeY + (safeH - ph) / 2)
	local pad = clamp(math.floor(math.min(pw, ph) * 0.04), 8, 22)
	local gap = clamp(math.floor(math.min(pw, ph) * 0.03), 6, 18)
	local th = math.floor(clamp(ph * 0.11, 26, 54))
	local sh = math.floor(clamp(th * 0.6, 16, 30))
	local bh = math.floor(clamp(ph * 0.14, 48, 72))
	local bw = math.floor(clamp(pw * 0.42, 180, 380))
	-- v295: short landscape screens (phones): the PICK button goes to the RIGHT of the cards instead of under them, so the
	-- cards get the panel's whole height (v294 phone cards were ~200x160 with ~90 px art; now ~175x240 with ~150 px art)
	local side = (not portrait) and vh <= 480 and vw >= 640
	if side then
		bw = math.floor(clamp(pw * 0.27, 210, 260))
		bh = math.floor(clamp(ph * 0.22, 52, 76))
	end
	local r = {}
	r.portrait = portrait
	r.panel = { x = px, y = py, w = pw, h = ph }
	r.title = { x = px + pad, y = py + pad, w = pw - 2 * pad, h = th }
	r.subtitle = { x = px + pad, y = r.title.y + th, w = pw - 2 * pad, h = sh }
	r.side = side
	r.button = { x = math.floor(px + (pw - bw) / 2), y = py + ph - pad - bh, w = bw, h = bh }
	-- v295: room above the cards for half of the chosen card's "PICKED!" tag (it sits on the card's top edge)
	r.tagH = math.floor(clamp(math.min(pw, ph) * 0.06, 20, 30))
	local ay = r.subtitle.y + sh + gap + math.ceil(r.tagH / 2)
	local ah = r.button.y - gap - ay
	local aw = pw - 2 * pad
	if side then
		ah = py + ph - pad - ay
		aw = pw - 2 * pad - bw - gap * 2
		r.button = { x = px + pw - pad - bw, y = math.floor(ay + (ah - bh) / 2), w = bw, h = bh }
	end
	r.cards, r.art, r.nameRect, r.lineRect = {}, {}, {}, {}
	local cw, ch
	if not portrait then
		cw = math.floor((aw - (n - 1) * gap) / n)
		ch = ah
		if ch > cw * 1.5 then ch = math.floor(cw * 1.5) end -- too tall: shorter, not stretched
		if ch < cw * 0.8 then cw = math.floor(ch / 0.8) end -- too wide: narrower, not squashed
		local rowW = n * cw + (n - 1) * gap
		local x0 = math.floor(px + pad + (aw - rowW) / 2)
		local y0 = math.floor(ay + (ah - ch) / 2)
		for i = 1, n do
			r.cards[i] = { x = x0 + (i - 1) * (cw + gap), y = y0, w = cw, h = ch }
			-- v295: bigger art, the art + name + line block centred in the card (v294 left a blank strip at the bottom)
			local ip = math.floor(cw * 0.05)
			local nh = math.floor(clamp(ch * 0.14, 20, 40))
			local lh = math.floor(clamp(ch * 0.17, 34, 56))
			local s = math.floor(math.min(cw - 2 * ip, ch - nh - lh - 2.5 * ip))
			local top = math.floor(math.max(ip, (ch - (s + ip / 2 + nh + lh)) / 2))
			r.art[i] = { x = math.floor((cw - s) / 2), y = top, w = s, h = s }
			r.nameRect[i] = { x = ip, y = math.floor(top + s + ip / 2), w = cw - 2 * ip, h = nh }
			r.lineRect[i] = { x = ip, y = math.floor(top + s + ip / 2 + nh), w = cw - 2 * ip, h = lh }
		end
	else
		cw = aw
		ch = math.floor((ah - (n - 1) * gap) / n)
		if ch > cw * 0.5 then ch = math.floor(cw * 0.5) end
		local colH = n * ch + (n - 1) * gap
		local y0 = math.floor(ay + (ah - colH) / 2)
		for i = 1, n do
			r.cards[i] = { x = px + pad, y = y0 + (i - 1) * (ch + gap), w = cw, h = ch }
			local ip = math.floor(ch * 0.08)
			local s = ch - 2 * ip
			r.art[i] = { x = ip, y = ip, w = s, h = s }
			local tx = ip + s + ip
			local nh = math.floor(ch * 0.36)
			r.nameRect[i] = { x = tx, y = ip, w = cw - tx - ip, h = nh }
			r.lineRect[i] = { x = tx, y = ip + nh, w = cw - tx - ip, h = ch - 2 * ip - nh }
		end
	end
	-- text sizes: the design size, shrunk until the longest string fits its box (FredokaOne em widths measured with the real
	-- font: mixed case <= 0.51 em per char, CAPS <= 0.64), never under the minimum
	local function fit(texts, want, lo, w, h, em)
		local size = math.floor(want)
		while size > lo do
			local ok = true
			for _, t in texts do
				local lines = math.max(1, math.floor(h / (size * 1.15)))
				if #t * size * em > (w - 8) * lines then ok = false break end
			end
			if ok then break end
			size -= 1
		end
		return size
	end
	local lines, names, btns = {}, {}, { L.DONE_BUTTON, "TAP ONE" }
	for _, c in cards do
		table.insert(lines, c.line)
		table.insert(names, c.name)
		table.insert(btns, "PICK " .. string.upper(c.name))
	end
	local nr, lr = r.nameRect[1], r.lineRect[1]
	r.text = {
		title = fit({ L.TITLE }, clamp(th * 0.8, 22, 44), 22, r.title.w, r.title.h, 0.46),
		subtitle = fit({ L.SUBTITLE, L.DONE_LINE, L.RETRY_LINE }, clamp(sh * 0.8, 14, 24), 14, r.subtitle.w, r.subtitle.h, 0.5),
		name = fit(names, clamp(nr.h * 0.85, 16, 34), 16, nr.w, nr.h, 0.58),
		line = fit(lines, clamp(math.min(lr.h * 0.5, cw * 0.09), 14, 22), 14, lr.w, lr.h, 0.51),
		button = fit(btns, clamp(bh * 0.45, 20, 32), 20, r.button.w, r.button.h * 0.8, 0.72), -- v295: 0.72 = real width of "PICK KANGAROO"
	}
	return r
end

return L
````

## s0103-part-1

Path: `ReplicatedStorage/TemporalStasisConfig.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `fd1b7f094595ede37715bd03ca08a7215bd43115df8dd3edcae4a5c7b92dec18`.

````lua
-- v407 CHRONOS PASS 3 (Tab, Oct 22; the owner's 3:32 PM "Poke" directive): the apex is TargetCFrame = Torso.CFrame * CFrame.new(0, 18, -10)
-- (18 studs up, 10 forward along his LookVector), the hand casts it: an R6 right-arm keyframe track on the Right Shoulder Motor6D (reach
-- back to the spine relic 0-0.25 s, thrust up 0.25-0.4 s as the hourglass leaves the hand, locked finger-snap pose at chest height
-- 0.5-0.75 s, the snap lands at 0.75 s with the flip + freeze). The hourglass leaves the hand at 0.25 s and glides spawn -> apex over
-- 0.5 s (Quad/Out, 0.25-0.75 s); the 180-degree flip is its last 0.25 s (0.5-0.75 s, Back/Out). The 25 s cooldown now starts when the
-- stasis ends (7.75 s): 7 s freeze + 25 s = a 32 s cycle between casts.
-- TemporalStasisConfig (Tab, SOP Test v391 candidate, Oct 22 2026): CHRONOS's Q blessing "TEMPORAL STASIS" v2 - numbers + pure logic.
-- v397 (Tab, Oct 22; the owner 10:12 AM: "make the time stop 7 seconds not 4.5", no "CHRONOS HAS FROZEN TIME" banner, a custom hourglass
-- countdown everyone sees): DURATION 4.5 -> 7, BANNER removed, + Config.countdown() for the hourglass number.
-- the owner's spec (Oct 21, 11:15 PM; replaces the v390 35-stud dial): 0.6 s windup (he rises 6 studs and snaps his fingers), then time
-- stops for EVERYONE else (global) for 7 s (v397; was 4.5) while he keeps moving and attacking. 25 s cooldown. No interrupt (the spec has none).
-- Shared by ServerScriptService.TemporalStasisServer (authority) and StarterPlayerScripts.TemporalStasis (looks only). No Roblox
-- services are used here, so the state machine and the helpers are tested off-line (tests/test_config.luau).
-- v400 SKY HOURGLASS (Tab, Oct 22; the owner 11:05 AM + his "Poke" directive): the HUD badge is gone. Chronos's own hourglass relic
-- leaves his spine, launches 28 studs straight up while it grows to 14 studs tall (0.0-0.6 s), snaps a 180-degree flip at the apex
-- (0.6-0.8 s, Back/Out) and time freezes the moment the flip lands (0.8 s). The giant hourglass drains its neon-cyan sand over exactly
-- 7.0 s (0.8-7.8 s, Linear) with a clock tick every second, then shatters and the relic is back on his spine. CAST_TIME 0.6 -> 0.8.
-- v405 HOURGLASS POLISH (Tab, Oct 22; the owner's 12:45 PM "Poke" overhaul directive + 12:47 PM "make the sand more noticeable and good ...
-- Not too bright or neon though"): launch 0.0-0.5 s from Torso + (0, 4, 0) to Torso + (0, 32, 0) while it grows to 12 studs (Quad/Out),
-- a 180-degree local-Z snap flip 0.5-0.75 s (Back/Out), and the freeze fires the moment the flip lands (CAST_TIME 0.75). The drain is
-- 7.0 s (0.75-7.75 s) with a slow 0.5 rad/s spin and 6 clock ticks (1 per second); the shatter is at 7.75 s. The frozen world's grade is
-- Saturation -0.65, Contrast +0.25, Tint (225, 245, 255).
local Config = {}

Config.KIT = "Chronos"
Config.CAST_TIME = 0.75          -- s windup (v405): launch 0.5 s + flip 0.25 s; time stops the moment the flip lands (v400 0.8, was 0.6)
Config.DURATION = 7              -- s everyone else stays frozen (v397: the owner Oct 22 10:12 AM, was 4.5)
Config.COOLDOWN = 25             -- s, counted from the END of the stasis (v407: 7.75 s after the cast began; 32 s cycle)
Config.LEVITATE = 6              -- studs he rises during the windup
Config.HOVER_AFTER = 0.35        -- s he hangs in the air after the snap before gravity takes him again
Config.SATURATION = -0.65        -- the frozen world's colour (ColorCorrectionEffect.Saturation; v405 Poke directive, was -0.8)
Config.CONTRAST = 0.25           -- v405: ColorCorrectionEffect.Contrast while frozen
Config.TINT = { 225, 245, 255 }  -- v405: ColorCorrectionEffect.TintColor while frozen (crisp, not a heavy blue wash)
Config.RING_RADIUS = 520         -- studs: the shockwave ring sweeps past the whole arena (pillars end ~195 from the centre)
Config.RING_TIME = 0.9           -- s for the ring to reach RING_RADIUS
Config.DOME_RADIUS = 260         -- studs: the inverted time-stop dome (expands, then collapses back into him)
Config.WATER_CLEARANCE = 3       -- studs: a frozen body is kept at least this far above the rising water's kill line
Config.MAX_THAW_HIT = 150        -- studs/s: hits landed on a frozen body are stored and land when time resumes (capped)
Config.CYAN = { 0, 240, 255 }    -- #00F0FF
Config.GOLD = { 212, 175, 55 }   -- #D4AF37
-- v400 the sky hourglass (Poke directive, Oct 22)
Config.UNHOLSTER_AT = 0.25       -- v407: s after the cast began: his hand reaches the relic on his spine and the hourglass leaves the hand
Config.LAUNCH_TIME = 0.5         -- s: spawn -> apex + grow (v407: 0.25-0.75 s, Quad/Out); UNHOLSTER_AT + LAUNCH_TIME == CAST_TIME
Config.FLIP_TIME = 0.25          -- s: the 180-degree flip (v407: 0.5-0.75 s, the last 0.25 s of the glide); ends at CAST_TIME
Config.SKY_SPAWN = 4             -- v405: studs above his Torso where it appears (Torso.Position + (0, 4, 0))
Config.SKY_RISE = 15             -- studs above his Torso (v529: 15 + forward 32 so the whole giant stands in front of his camera; v528 30/14 left it above the screen top; v407 18)
Config.SKY_FORWARD = 32          -- studs forward along his LookVector (v529 32; v528 14; v407 10)
Config.SKY_HEIGHT = 24           -- studs tall at full size (v527: 24, the owner "super super big"; v405 12, v400 14)
Config.SKY_GROW = 1.6            -- v529: it keeps growing through the 7 s freeze to 1.6x (24 -> ~38 studs tall; v528 1.8)
Config.BACK_BLING = { "HourglassBackBling" } -- v527: his back-bling hourglass (the ONE hourglass: grabbed off his back, grows, comes back)
Config.SKY_SPIN = 0.5            -- v405: rad/s slow Y spin while the sand drains (seen from every camera angle)
Config.TICKS = 6                 -- v405: clock ticks during the drain, 1 per second (at 1..6 s; chime at 0, shatter at 7)
Config.RELIC = { "HourglassRelic", "HourglassGlass", "HourglassSand" } -- the relic's parts on his spine (KitRigs.Chronos)

-- one Chronos player's ability state: idle -> casting (0.75 s) -> stasis (7 s) -> idle; v407: the 25 s cooldown runs from the end of the stasis
local State = {}
State.__index = State
function Config.newState()
	return setmetatable({ phase = "idle", castStart = nil, stasisEnd = nil, readyAt = 0, cooldown = Config.COOLDOWN }, State) -- batch 170: the server sets this to the effective cooldown at cast time
end
-- press: start a cast if ready (not while casting or while his own stasis is still running)
function State:begin(now)
	if self.phase ~= "idle" then return false, "busy" end
	if now < self.readyAt then return false, "cooldown" end
	self.phase = "casting"
	self.castStart = now
	return true
end
-- per-frame: "fire" exactly once when the windup completes, "release" exactly once when the 7 s are up
function State:tick(now)
	if self.phase == "casting" and now - self.castStart >= Config.CAST_TIME then
		self.phase = "stasis"
		self.stasisEnd = self.castStart + Config.CAST_TIME + Config.DURATION
		self.readyAt = self.stasisEnd + (self.cooldown or Config.COOLDOWN) -- v407: the cooldown starts when the stasis ends (7.75 s); batch 170: mastery/swift discount
		self.castStart = nil
		return "fire"
	end
	if self.phase == "stasis" and now >= self.stasisEnd then
		self.phase = "idle"
		self.readyAt = self.stasisEnd + (self.cooldown or Config.COOLDOWN) -- v407: 25 s from the end of the stasis; batch 170: mastery/swift discount
		self.stasisEnd = nil
		return "release"
	end
	return nil
end
-- death / leaving / morph / round end: a cast is dropped with no cooldown; a running stasis ends NOW (v407: and its 25 s cooldown starts
-- now, when `now` is given) - returns "cast", "stasis" or nil (what was running)
function State:cancel(now)
	local was = (self.phase == "casting" and "cast") or (self.phase == "stasis" and "stasis") or nil
	if was == "stasis" and type(now) == "number" then self.readyAt = math.min(self.readyAt, now + (self.cooldown or Config.COOLDOWN)) end -- batch 170: a stasis cut short starts the discounted cooldown now
	self.phase = "idle"
	self.castStart = nil
	self.stasisEnd = nil
	return was
end
-- round reset: ready again
function State:reset()
	self:cancel()
	self.readyAt = 0
end
function State:remaining(now)
	return math.max(0, self.readyAt - now)
end

-- the height a frozen body is held at so the rising water can never reach it: killY = the water's kill line (RoundSystem kills
-- when root.Y < killY), y = where the body is frozen. Returns y unchanged when the water is still far enough below.
function Config.safeY(y, killY)
	if type(killY) ~= "number" or killY ~= killY then return y end
	return math.max(y, killY + Config.WATER_CLEARANCE)
end
-- hits stored on a frozen body (velocities of the knockbacks that tried to land), summed and capped
function Config.thawHit(list)
	local x, y, z = 0, 0, 0
	for _, v in ipairs(list or {}) do x += v.X y += v.Y z += v.Z end
	local m = math.sqrt(x * x + y * y + z * z)
	if m > Config.MAX_THAW_HIT then local k = Config.MAX_THAW_HIT / m x *= k y *= k z *= k m = Config.MAX_THAW_HIT end
	return x, y, z, m
end
-- the hourglass sand: 1 = top bulb full (the snap), 0 = empty (time resumes). left = seconds of stasis left.
function Config.sandTop(left)
	if type(left) ~= "number" or left ~= left then return 0 end
	return math.clamp(left / Config.DURATION, 0, 1)
end
-- v397: the whole number the hourglass countdown shows with `left` seconds of stasis left: 7 at the snap, ticking down once a
-- second, 0 when time resumes (never above DURATION, never negative)
function Config.countdown(left)
	if type(left) ~= "number" or left ~= left then return 0 end
	return math.clamp(math.ceil(left - 1e-6), 0, math.ceil(Config.DURATION))
end
-- v400/v405: where the sky hourglass is at time t after the cast began (seconds). Returns rise (0..1 of the spawn -> apex path), scale
-- (accessory size -> 1 = SKY_HEIGHT), flip (0..1 of the 180-degree turn), sand (1 = top bulb full .. 0 = empty; 1 until the freeze
-- starts) and spin (radians of the slow Y turn during the drain). The client plays these as TweenService tracks with the same styles
-- (v405); this pure version is what the tests check. ease(alpha, style, dir) = TweenService:GetValue. s0 = accessory height / SKY_HEIGHT.
function Config.skyPose(t, s0, ease)
	ease = ease or function(a) return a end
	s0 = s0 or 0.13
	local a = math.clamp((t - Config.UNHOLSTER_AT) / Config.LAUNCH_TIME, 0, 1) -- v407: it leaves his hand at 0.25 s
	local rise = ease(a, "Quad", "Out")
	local scale = s0 + (1 - s0) * ease(a, "Quad", "Out")
	local f0 = Config.CAST_TIME - Config.FLIP_TIME -- 0.5 s
	local f = math.clamp((t - f0) / Config.FLIP_TIME, 0, 1)
	local flip = (t <= f0) and 0 or ease(f, "Back", "Out")
	local d = math.clamp((t - Config.CAST_TIME) / Config.DURATION, 0, 1)
	local sand = 1 - d -- Linear over exactly DURATION
	local spin = Config.SKY_SPIN * Config.DURATION * d
	return rise, scale, flip, sand, spin
end
-- v407: the apex in his Torso's frame: Torso.CFrame * CFrame.new(0, SKY_RISE, -SKY_FORWARD) (Roblox: -Z = his LookVector)
function Config.apexOffset()
	return 0, Config.SKY_RISE, -Config.SKY_FORWARD
end
-- v407 THE HAND: the R6 right-arm cast track. Each key = { t, ax, ay, az }: CFrame.Angles(ax, ay, az) on the Right Shoulder Motor6D's
-- Transform (its joint frame: az raises the arm forward - pi/2 = straight forward, pi = straight up, past pi = up and back over the
-- shoulder; ax / ay swing and twist it). Keys from the owner's 3:32 PM directive: 0.0-0.25 s the arm sweeps up and the hand reaches
-- back over his shoulder to the relic on his spine; 0.25-0.4 s it thrusts straight up at the sky (the cast / flick) as the hourglass
-- leaves the hand; 0.4-0.5 s it comes down into the "finger snap" pose; 0.5-0.75 s locked rigid at chest height; 0.75 s the snap
-- lands (a quick cock + snap, with the flip, the thump and the freeze); held, then handed back to his own animations by 1.3 s.
Config.ARM_KEYS = {
	{ 0.00, 0, 0, 0 },              -- his own pose (blended in over ARM_BLEND_IN)
	{ 0.25, -0.55, -0.8, 4.15 },    -- reach: hand behind his neck, on top of the relic
	{ 0.40, -0.12, 0, 3.1 },        -- thrust: straight up at the sky
	{ 0.50, 1.1, 0.4, 1.2 },        -- the finger-snap pose, hand at chest height in front of him
	{ 0.68, 1.1, 0.4, 1.2 },        -- held rigid
	{ 0.73, 1.2, 0.4, 1.38 },       -- cocks for the snap
	{ 0.75, 1.05, 0.4, 1.08 },      -- SNAP (lands with the flip + freeze)
	{ 1.05, 1.05, 0.4, 1.08 },      -- held
}
Config.ARM_BLEND_IN = 0.06       -- s: from his own pose into the track
Config.ARM_END = 1.3             -- s: back to his own animations (blended out from the last key)
Config.ARM_SNAP = 0.75           -- s: the snap (== CAST_TIME)
-- the arm at time t after the cast began: ax, ay, az (radians) + w (0..1: how much the track overrides his own animation)
local function smooth(a) return a * a * (3 - 2 * a) end
function Config.armPose(t)
	local K = Config.ARM_KEYS
	if type(t) ~= "number" or t ~= t or t < 0 or t >= Config.ARM_END then return 0, 0, 0, 0 end
	local last = K[#K]
	local w = 1
	if t < Config.ARM_BLEND_IN then w = smooth(t / Config.ARM_BLEND_IN) end
	if t > last[1] then
		w = 1 - smooth(math.clamp((t - last[1]) / (Config.ARM_END - last[1]), 0, 1))
		return last[2], last[3], last[4], w
	end
	for i = 1, #K - 1 do
		local k0, k1 = K[i], K[i + 1]
		if t >= k0[1] and t <= k1[1] then
			local span = k1[1] - k0[1]
			local a = span > 0 and (t - k0[1]) / span or 1
			-- the thrust and the snap are fast (ease out); the rest eases in and out
			if k1[1] == 0.40 or k1[1] == 0.75 then a = 1 - (1 - a) * (1 - a) else a = smooth(a) end
			return k0[2] + (k1[2] - k0[2]) * a, k0[3] + (k1[3] - k0[3]) * a, k0[4] + (k1[4] - k0[4]) * a, w
		end
	end
	return last[2], last[3], last[4], w
end
-- v405: the clock ticks (seconds after the freeze began): one every 1.0 s while the sand runs, 6 in all (1 .. 6); the freeze itself
-- starts on the chime (0) and the shatter is at 7
function Config.tickTimes()
	local t = {}
	for k = 1, Config.TICKS do table.insert(t, k) end
	return t
end
-- ring radius at time t after the snap (fast out, eases at the edge)
function Config.ringRadius(t)
	local a = math.clamp(t / Config.RING_TIME, 0, 1)
	return Config.RING_RADIUS * (1 - (1 - a) ^ 3)
end
-- dome radius at time t after the snap: out to DOME_RADIUS in 0.55 s, holds 0.15 s, collapses back by 1.1 s (the anime time-stop beat)
function Config.domeRadius(t)
	if t <= 0 then return 0 end
	if t < 0.55 then local a = t / 0.55 return Config.DOME_RADIUS * (1 - (1 - a) ^ 2) end
	if t < 0.7 then return Config.DOME_RADIUS end
	if t < 1.1 then local a = (t - 0.7) / 0.4 return Config.DOME_RADIUS * (1 - a * a) end
	return 0
end

-- ===== v414 CHRONOS CLASSIC R6 (Tab, Oct 22 2026; the owner's 7:13 PM "Poke" directive) =====
-- The stasis itself is unchanged: CAST_TIME 0.75 s + DURATION 7 s = STASIS_DURATION 7.75 s from the press to the thaw, and the 25 s
-- COOLDOWN starts only when that has fully elapsed (State: readyAt = stasisEnd + COOLDOWN). New: the classic blocky R6 body's poses.
Config.STASIS_DURATION = Config.CAST_TIME + Config.DURATION -- 7.75 s
Config.RELIC = {} -- v414: the hourglass stays on his back for the cast (it spins + bursts there); nothing is hidden any more
Config.HOVER = 0.5               -- studs his HumanoidRootPart floats (the rig's Humanoid.HipHeight)
Config.BOB_AMP = 0.12            -- studs: the gentle floating sine bob on top of the hover (RootJoint, every screen)
Config.BOB_HZ = 0.55             -- bobs per second
Config.IDLE_LEFT_RAISE = 0.55    -- rad: idle, his left arm held slightly raised forward (Left Shoulder; the right arm hangs relaxed)
-- the cast on his R6 joints: CFrame.Angles(ax, ay, az) on each Motor6D.Transform. Shoulders (both sides, checked on the rig's
-- own C0/C1): ax = -pi/2 swings the arm straight out level to the side; az raises it forward (right +, left -). Neck: ax tilts the head (negative = looking up). Keys: { t, rs = {ax, az}, ls = {ax, az}, neck }
Config.CAST_KEYS = {
	{ 0.00, 0, 0, 0, 0, 0 },
	{ 0.30, -1.62, 0, -1.62, 0, -0.42 },   -- arms swing out level to the sides, head tilts up (Back/Out-ish: a little past level)
	{ 0.75, -1.57, 0, -1.57, 0, -0.45 },   -- held through the snap (the freeze lands here)
	{ 1.35, -1.57, 0, -1.57, 0, -0.45 },   -- held
}
Config.CAST_BLEND_IN = 0.05      -- s: from his own pose into the cast pose
Config.CAST_END = 1.75           -- s: back to his own pose (blended out from the last key)
Config.HG_SPIN_TURNS = 2         -- full turns the back hourglass spins on its vertical axis during the cast
Config.HG_SPIN_TIME = Config.CAST_TIME -- s: the spin runs 0 -> CAST_TIME (eases out, lands square with the snap)
local function smooth2(a) return a * a * (3 - 2 * a) end
-- the cast pose at time t after the cast began: w (0..1 how much it overrides his own pose), rs, ls = { ax, ay, az }, neck = { ax, 0, 0 }
function Config.castPose(t)
	local K = Config.CAST_KEYS
	if type(t) ~= "number" or t ~= t or t < 0 or t >= Config.CAST_END then return 0, { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 } end
	local w = 1
	if t < Config.CAST_BLEND_IN then w = smooth2(t / Config.CAST_BLEND_IN) end
	local last = K[#K]
	local k = last
	if t > last[1] then
		w = 1 - smooth2(math.clamp((t - last[1]) / (Config.CAST_END - last[1]), 0, 1))
	else
		for i = 1, #K - 1 do
			local k0, k1 = K[i], K[i + 1]
			if t >= k0[1] and t <= k1[1] then
				local span = k1[1] - k0[1]
				local a = span > 0 and smooth2((t - k0[1]) / span) or 1
				k = {}
				for n = 1, 6 do k[n] = k0[n] + (k1[n] - k0[n]) * a end
				break
			end
		end
	end
	return w, { k[2], 0, k[3] }, { k[4], 0, k[5] }, { k[6], 0, 0 }
end
-- the back hourglass's spin (radians about his Torso's up axis) at time t after the cast began: HG_SPIN_TURNS turns, eased out, then square
function Config.hourglassSpin(t)
	if type(t) ~= "number" or t ~= t or t <= 0 then return 0 end
	local a = math.clamp(t / Config.HG_SPIN_TIME, 0, 1)
	return 2 * math.pi * Config.HG_SPIN_TURNS * (1 - (1 - a) * (1 - a))
end
-- the hover bob (studs, added to the RootJoint) at clock time t
function Config.bob(t)
	if type(t) ~= "number" or t ~= t then return 0 end
	return Config.BOB_AMP * math.sin(2 * math.pi * Config.BOB_HZ * t)
end

return Config
````

## s0104-part-1

Path: `ReplicatedStorage/Vide.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `0d365989d0a383f233e336137b0c4d388c4e72867540f3ab9802e99c569e78e8`.

````lua
assert(game, "when using vide outside of Roblox, require lib.luau instead")

local vide = require(script.lib)

export type source<T> = vide.source<T>
export type Source<T> = vide.Source<T>
export type context<T> = vide.context<T>
export type Context<T> = vide.Context<T>

return vide
````

## s0105-part-1

Path: `ReplicatedStorage/Vide/action.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `4c3bc8a60998264a53089a5ad742cdc48882736bdde659db81689ff066828511`.

````lua
type Action = {
    priority: number,
    callback: (Instance) -> ()
}

local ActionMT = table.freeze {}

local function is_action(v: any)
    return getmetatable(v) == ActionMT
end

local function action(callback: (Instance) -> (), priority: number?): Action
    local a = {
        priority = priority or 1,
        callback = callback
    }

    setmetatable(a :: any, ActionMT)

    return table.freeze(a)
end

return function()
    return action, is_action
end
````

## s0106-part-1

Path: `ReplicatedStorage/Vide/apply.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `dd93d5971df9435f18e0485ed98c92451bb662c382f6448db2baa9faf9dc7d64`.

````lua
local typeof = game and typeof or require "../test/mock".typeof :: never

local flags = require "./flags"
local implicit_effect = require "./implicit_effect"
local _, is_action = require "./action"()
local graph = require "./graph"
type Node<T> = graph.Node<T>

type Array<V> = { V }
type ArrayOrV<V> = {ArrayOrV<V>} | V
type Map<K, V> = { [K]: V }

type Cache = {
    -- event listeners to connect after properties are set
    events: Array<
        | string -- 1. event name
        | () -> () -- 2. listener
    >,

    -- actions to run after events are connected
    actions: Map<
        number, -- priority
        Array<(Instance) -> ()> -- action callbacks
    >,

    -- what to parent the instance to after running actions
    parent: unknown,

    -- cache to detect duplicate property setting at same nesting depth
    nested_debug: Map<
        number, -- depth
        Map<string, true> -- set of property names
    >,

    -- each nested layer occupies two indexes: 1. table ref 2. nested depth
    -- e.g. { t1 = { t3 = {} }, t2 = {} } -> { t1, 1, t2, 1, t3, 2 }
    nested_stack: { {} | number }
}

local free_cache: Cache?

local function borrow_cache(): Cache
    if free_cache then
        local cache = free_cache
        free_cache = nil
        return cache
    else
        return {
            events = {},
            actions = setmetatable({} :: any, { -- lazy init
                __index = function(self, i) self[i] = {}; return self[i] end
            }),
            parent = nil,
            nested_debug = setmetatable({} :: any, {
                __index = function(self, i: number) self[i] = {}; return self[i] end
            }),
            nested_stack = {}
        }
    end
end

local function return_cache(cache: Cache )
    free_cache = cache
end

local function process_properties(properties: Map<unknown, unknown>, instance: Instance, cache: Cache, depth: number)
    for property, value in properties do
        if type(property) == "string" then
            if flags.strict then -- check for duplicate property assignment at nesting depth
                if cache.nested_debug[depth][property] then
                    error(`duplicate property {property} at depth {depth}`, 0)
                end
                cache.nested_debug[depth][property] = true
            end

            if property == "Parent" then
                cache.parent = value
                continue
            end

            if type(value) == "function" then 
                if typeof((instance :: any)[property]) == "RBXScriptSignal" then
                    table.insert(cache.events, property) -- add event name to buffer
                    table.insert(cache.events, value :: () -> ()) -- add event listener to buffer
                else
                    implicit_effect.property(instance, property, value :: () -> ()) -- create implicit effect for property
                end
            else
                (instance :: any)[property] = value -- set property
            end    
        elseif type(property) == "number" then
            if type(value) == "function" then
                implicit_effect.children(instance, value :: () -> ArrayOrV<Instance>) -- bind children
            elseif type(value) == "table" then
                if is_action(value) then
                    table.insert(cache.actions[(value :: any).priority], (value :: any).callback :: () -> ()) -- add action to buffer
                elseif flags.defer_nested_properties then
                    table.insert(cache.nested_stack, value :: {})
                    table.insert(cache.nested_stack, depth + 1) -- push table to stack for later processing
                else
                    process_properties(value :: Map<unknown, unknown>, instance, cache, depth + 1)
                end
            elseif type(value) == "userdata" then
                (value :: Instance).Parent = instance -- parent child
            end
        end
    end
end

-- applies table of nested properties to an instance using full vide semantics
local function apply<T>(instance: T & Instance, properties: { [unknown]: unknown }): T
    if not properties then
        error "attempt to call a constructor returned by create() with no properties"
    end

    local caches = borrow_cache()
    local events = caches.events
    local actions = caches.actions
    local nested_debug = caches.nested_debug
    local nested_stack = caches.nested_stack

    -- process all properties
    local depth = 1
    repeat
        process_properties(properties, instance, caches, depth)
        depth = table.remove(nested_stack) :: number
        properties = table.remove(nested_stack) :: {}
    until not properties

    for i = 1, #events, 2 do
        local event_name = events[i]
        local event_listener = events[i + 1]
        ;(instance :: any)[event_name]:Connect(event_listener)
    end

    for _, queued in actions do
        for _, callback in queued do
            callback(instance)
        end
    end

    local parent = caches.parent
    if parent then
        if type(parent) == "function" then
            implicit_effect.parent(instance, parent :: () -> Instance)
        else
            instance.Parent = parent :: Instance
        end
    end

    table.clear(events)
    for _, queued in actions do table.clear(queued) end
    caches.parent = nil
    if flags.strict then table.clear(nested_debug) end
    table.clear(nested_stack)

    return_cache(caches)

    return instance
end

return apply
````

## s0107-part-1

Path: `ReplicatedStorage/Vide/batch.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `9b954a6ab00bce01e44632b88edb1748defcd5d02927b77215baf0df7c1407d6`.

````lua
local flags = require "./flags"
local graph = require "./graph"

local function batch(setter: () -> ())
    local already_batching = flags.batch
    local from

    if not already_batching then
        flags.batch = true
        from = graph.get_update_queue_length()
    end

    local ok, err: string? = xpcall(setter, debug.traceback)

    if not already_batching then
        flags.batch = false
        graph.flush_update_queue(from)
    end

    if not ok then error(`error occured while batching updates: {err}`, 0) end
end

return batch
````

## s0108-part-1

Path: `ReplicatedStorage/Vide/branch.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `49ce52a1d36866fd836907550000793a3ddc21446c4d909f4f196eded6f66240`.

````lua
local graph = require "./graph"
type Node<T> = graph.Node<T>
local create_node = graph.create_node
local push_scope = graph.push_scope
local pop_scope = graph.pop_scope
local destroy = graph.destroy
local get_scope = graph.get_scope

local function branch<T>(fn: () -> T): (() -> (), T)
    local current = get_scope()
    if not current then
        error(`cannot use branch() outside a stable or reactive scope`, 0)
    end

    local parent = current.owner
    if not parent or parent.effect then
        error(`current scope is not owned by a stable scope`, 0)
    end

    local node = create_node(parent, false, false)

    local destroy = function()
        destroy(node)
    end

    push_scope(node)

    local ok, result = xpcall(fn, debug.traceback)

    pop_scope()

    if not ok then
        destroy()
        error(`error while running branch():\n\n{result}`, 0)
    end

    return destroy, result
end

return branch
````

## s0109-part-1

Path: `ReplicatedStorage/Vide/changed.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `9635059760e163a40c6b4ac0ce04a465e8774937ddaff773f4754c0db44de6bf`.

````lua
local action = require "./action"()
local cleanup = require "./cleanup"

local function changed<T>(property: string, callback: (T) -> ())
    return action(function(instance)
        local con = instance:GetPropertyChangedSignal(property):Connect(function()
            callback((instance :: any)[property])
        end)

        cleanup(function()
            con:Disconnect()
        end)

        callback((instance :: any)[property])
    end)
end

return changed
````

## s0110-part-1

Path: `ReplicatedStorage/Vide/cleanup.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `dba9dc2cbdbcd5c52d5dddd91a33ccccd0957a0c2452edb5c7d20a188e2fb694`.

````lua
local typeof = game and typeof or require "../test/mock".typeof :: never

local graph = require "./graph"
local get_scope = graph.get_scope
local push_cleanup = graph.push_cleanup

local function helper(obj: any)
    return
        if typeof(obj) == "RBXScriptConnection" then function() obj:Disconnect() end
        elseif type(obj) == "thread" then function() task.cancel(obj) end
        elseif typeof(obj) == "Instance" then function() obj:Destroy() end
        elseif obj.destroy then function() obj:destroy() end
        elseif obj.disconnect then function() obj:disconnect() end
        elseif obj.Destroy then function() obj:Destroy() end
        elseif obj.Disconnect then function() obj:Disconnect() end
        else error "cannot cleanup given object"
end

local function cleanup(value: unknown)
    local scope = get_scope()

    if not scope then
        error "cannot cleanup outside a stable or reactive scope"
    end; assert(scope)

    if type(value) == "function" then
        push_cleanup(scope, value :: () -> ())
    else
        push_cleanup(scope, helper(value))
    end
end

type Destroyable = { destroy: (any) -> () } | { Destroy: (any) -> () }
type Disconnectable = { disconnect: (any) -> () } | { Disconnect: (any) -> () }

return cleanup ::
    ( (callback: () -> ()) -> () ) &
    ( (thread: thread) -> () ) &
    ( (instance: Destroyable) -> () ) &
    ( (connection: Disconnectable) -> () ) &
    ( (instance: Instance) -> () ) &
    ( (connection: RBXScriptConnection) -> () )

````

## s0111-part-1

Path: `ReplicatedStorage/Vide/context.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `f5278029a0c9e360aac5df9688fb5fb74c4d8c240739da2467fd8839334e7153`.

````lua
local graph = require "./graph"
type Node<T> = graph.Node<T>
local create_node = graph.create_node
local get_scope = graph.get_scope
local push_scope = graph.push_scope
local pop_scope = graph.pop_scope
local set_context = graph.set_context

export type Context<T> = (() -> T) & (<U>(T, () -> U) -> U)

local nil_symbol = {}
local count = 0

local function context<T>(...: T): Context<T>
    count += 1
    local id = count

    local has_default = select("#", ...) > 0
    local default_value = ...

    return function<T>(...): any -- todo: fix type error
        local scope: Node<unknown>? | false = get_scope()

        if select("#", ...) == 0 then -- get
            while scope do
                local ctx = scope.context
    
                if not ctx then
                    scope = scope.owner
                    continue
                end

                local value = (ctx :: { unknown })[id]

                if value == nil then
                    scope = scope.owner
                    continue
                end
                
                return (if value ~= nil_symbol then value else nil) :: T
            end

            if has_default ~= nil then
                return default_value
            else
                error("attempt to get context when no context is set and no default context is set", 0)
            end
        else -- set
            if not scope then return error("attempt to set context outside of a vide scope", 0) end

            local value, component = ...
            
            local new_scope = create_node(scope, false, false)
            set_context(new_scope, id, if value == nil then nil_symbol else value)

            push_scope(new_scope)

            local function efn(err: string) return debug.traceback(err, 3) end
            local ok, result = xpcall(component, efn)

            pop_scope()

            if not ok then
                error(`error while running context:\n\n{result}`, 0)
            end

            return result
        end

        return nil :: any
    end
end

return context
````

## s0112-part-1

Path: `ReplicatedStorage/Vide/create.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `7c7a5fcdc9ab9064463b118ee5b8b98bce47010dbdc3ba9ec8bb1b52db16d979`.

````lua
local typeof = game and typeof or require "../test/mock".typeof :: never
local Instance = game and Instance or require "../test/mock".Instance :: never

local defaults = require "./defaults"
local apply = require "./apply"
local flags = require "./flags"

local ctor_cache = {} :: { [string]: (AnyProps) -> Instance }
local function lazy_init(_, class: string)
    local function ctor(properties: AnyProps): Instance
        local ok, instance: Instance = pcall(Instance.new, class :: any)
        if not ok then error(`invalid class name { class }`, 0) end

        if flags.defaults then
            local default: { [string]: unknown }? = defaults[class]
            if default then
                for i, v in default do
                    (instance :: any)[i] = v
                end
            end
        end

        return apply(instance, properties)
    end

    ctor_cache[class] = ctor
    return ctor
end
setmetatable(ctor_cache, { __index = lazy_init })

-- todo: remove support for different overloads
local function create(class_or_instance: string|Instance, properties: AnyProps?): ((AnyProps) -> Instance) | Instance
    if type(class_or_instance) ~= "string" and typeof(class_or_instance) ~= "Instance" then
        error("bad argument #1, expected string or instance, got " .. typeof(class_or_instance), 0)
    end

    local ctor = if type(class_or_instance) == "string"
        then ctor_cache[class_or_instance]
        else function(properties)
            local clone = class_or_instance:Clone()
            if not clone then error "attempt to clone a non-archivable instance" end
            return apply(clone, properties)
        end

    return if properties
        then ctor(properties)
        else ctor
end

type Instances = {
    Folder: Folder,
    BillboardGui: BillboardGui,
    CanvasGroup: CanvasGroup,
    Frame: Frame,
    ImageButton: ImageButton,
    ImageLabel: ImageLabel,
    ScreenGui: ScreenGui,
    ScrollingFrame: ScrollingFrame,
    SurfaceGui: SurfaceGui,
    TextBox: TextBox,
    TextButton: TextButton,
    TextLabel: TextLabel,
    UIAspectRatioConstraint: UIAspectRatioConstraint,
    UICorner: UICorner,
    UIGradient: UIGradient,
    UIGridLayout: UIGridLayout,
    UIListLayout: UIListLayout,
    Camera: Camera,
    WorldModel: WorldModel,
}

type function Properties(instance: type?)
    local properties = types.newtable()

    while instance do
        for i, v in instance:properties() do
            local connector = v.read and v.read.tag == "table" and v.read:readproperty(types.singleton("Connect"))
            if connector then
                if not connector then continue end
                local params = connector:parameters().head
                if not params then continue end
                local listener = params[2]
                if not listener then continue end
                properties:setproperty(i, types.optional(listener))
            elseif v.write then
                properties:setproperty(i, types.optional(types.unionof(
                    v.write,
                    types.newfunction({}, { head = { v.write } })
                )))
            end
        end

        instance = instance:readparent()
    end

    properties:setindexer(types.number, types.any)

    return properties
end

type AnyProps = { [any]: any }
type Create = (
    (Instance) -> (AnyProps) -> Instance
) & (
    (string, AnyProps) -> Instance
) & (
    <Name>(Name|keyof<Instances>) -> (Properties<index<Instances, Name>>) -> index<Instances, Name>
)

return (create :: any) :: Create
````

## s0113-part-1

Path: `ReplicatedStorage/Vide/defaults.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `cfd43aab16cf49fa49a35dffbf154fc803785707faceab7b4cdcca6bca0a7d5d`.

````lua
local Enum = game and Enum or require "../test/mock".Enum :: never
local Color3 = game and Color3 or require "../test/mock".Color3 :: never

return {
    Part = {
        Material = Enum.Material.SmoothPlastic,
        Size = vector.create(1, 1, 1),
        Anchored = true
    },

    BillboardGui = {
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    },

    CanvasGroup = nil,

    Frame = {
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderColor3 = Color3.new(0, 0, 0),
        BorderSizePixel = 0
    },

    ImageButton = {
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderColor3 = Color3.new(0, 0, 0),
        BorderSizePixel = 0,
        AutoButtonColor = false
    },

    ImageLabel = {
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderColor3 = Color3.new(0, 0, 0),
        BorderSizePixel = 0,
    },

    ScreenGui = {
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    },

    ScrollingFrame = {
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderColor3 = Color3.new(0, 0, 0),
        BorderSizePixel = 0,
        ScrollBarImageColor3 = Color3.new(0, 0, 0)
    },
    
    SurfaceGui = {
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,

        PixelsPerStud = 50,
        SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
    },
    
    TextBox = {
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderColor3 = Color3.new(0, 0, 0),
        BorderSizePixel = 0,
        ClearTextOnFocus = false,
        Font = Enum.Font.FredokaOne,
        Text = "",
        TextColor3 = Color3.new(0, 0, 0)
    },

    TextButton = {
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderColor3 = Color3.new(0, 0, 0),
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Font = Enum.Font.FredokaOne,
        Text = "",
        TextColor3 = Color3.new(0, 0, 0)
    },
    
    TextLabel = {
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderColor3 = Color3.new(0, 0, 0),
        BorderSizePixel = 0,
        Font = Enum.Font.FredokaOne,
        Text = "",
        TextColor3 = Color3.new(0, 0, 0)
    },
    
    UIListLayout = {
        SortOrder = Enum.SortOrder.LayoutOrder
    },
   
    UIGridLayout = {
        SortOrder = Enum.SortOrder.LayoutOrder
    },

    UITableLayout = {
        SortOrder = Enum.SortOrder.LayoutOrder
    },

    UIPageLayout = {
        SortOrder = Enum.SortOrder.LayoutOrder
    },
    
    VideoFrame = {
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderColor3 = Color3.new(0, 0, 0),
        BorderSizePixel = 0
    },
    
    ViewportFrame = {
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderColor3 = Color3.new(0, 0, 0),
        BorderSizePixel = 0
    }
}
````

## s0114-part-1

Path: `ReplicatedStorage/Vide/derive.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `6441fe4cc4a8b344b75c660061b5d17ad5087c5bfc5698301aedd6f4a588c9c7`.

````lua
local graph = require "./graph"
local create_node = graph.create_node
local push_scope_as_child_of = graph.push_scope_as_child_of
local assert_stable_scope = graph.assert_stable_scope
local evaluate_node = graph.evaluate_node

local function derive<T>(source: () -> T): () -> T
    local node = create_node(assert_stable_scope(), source, false :: any)

    evaluate_node(node)

    return function()
        push_scope_as_child_of(node)
        return node.cache
    end
end

return derive
````

## s0115-part-1

Path: `ReplicatedStorage/Vide/effect.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `4f0308f021066adaa058ddafa1346acbb13163b0e45cd7c1e6dff3f49de32f83`.

````lua
local graph = require "./graph"
local create_node = graph.create_node
local assert_stable_scope = graph.assert_stable_scope
local evaluate_node = graph.evaluate_node

local function effect<T>(callback: (T) -> T, initial_value: T)
    local node = create_node(assert_stable_scope(), callback, initial_value)

    evaluate_node(node)
end

return effect :: (<T>(callback: (T) -> T, initial_value: T) -> ()) & ((callback: () -> ()) -> ())
````

## s0116-part-1

Path: `ReplicatedStorage/Vide/flags.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `d2bf495f5c90aaefbec0c0bb6a81697de8596414fffc336fdd325b754f7d9ce8`.

````lua
local function inline_test(): string
    return debug.info(1, "n")
end

local is_O2 = inline_test() ~= "inline_test"

return {
    strict = not is_O2,
    defaults = true,
    defer_nested_properties = true,
    batch = false,
}
````

## s0117-part-1

Path: `ReplicatedStorage/Vide/graph.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `9222846848b68cbe247ebb1b02b3999a590cb85194f70c7b8ebebd7a533fc62a`.

````lua
local flags = require "./flags"

export type SourceNode<T> = {
    cache: T,
    [number]: Node<T>
}

export type Node<T> =  {
    cache: T,
    effect:  ((T) -> T) | false,
    cleanups: { () -> () } | false,

    context: { [number]: unknown } | false,

    owned: { Node<T> } | false,
    owner: Node<T> | false,

    parents: { SourceNode<T> },
    [number]: Node<T> -- children
}

local scopes = { n = 0 } :: { [number]: Node<any>, n: number } -- scopes stack

local function efn(err: string)
    local trace = debug.traceback(err, 2)

    if string.find(err, "^effect error stacktrace") then -- if effect error is nested
        trace = string.gsub("    " .. trace, "\n", function() -- indent entire error
            return "\n    "
        end)
    end

    trace ..= "\nsource update stacktrace:"
return trace
end

local function ycall<T, U>(fn: (T) -> U, arg: T): (boolean, string|U)

    local thread = coroutine.create(xpcall)
    --local function efn(err: string) return debug.traceback(err, 3) end
    local resume_ok, run_ok, result = coroutine.resume(thread, fn, efn, arg)

    assert(resume_ok)
        
    if coroutine.status(thread) ~= "dead" then
        return false, debug.traceback(thread, "attempt to yield in reactive scope")
    end

    return run_ok, result
end

local function get_scope(): Node<unknown>?
    return scopes[scopes.n]
end

local function assert_stable_scope(): Node<unknown>
    local scope = get_scope()

    if not scope then
        local caller_name = debug.info(2, "n")
        return error(`cannot use {caller_name}() outside a stable or reactive scope`, 0)
    elseif scope.effect then
        error("cannot create a new reactive scope inside another reactive scope", 0)
    end

    return scope
end

local function push_child<T>(parent: SourceNode<any>, child: Node<any>)
    table.insert(parent, child)
    table.insert(child.parents, parent)
end

local function push_scope<T>(node: Node<T>)
    local n = scopes.n + 1
    scopes.n = n
    scopes[n] = node
end

local function pop_scope()
    local n = scopes.n
    scopes.n = n - 1
    scopes[n] = nil
end

local function push_cleanup<T>(node: Node<T>, cleanup: () -> ())
    if node.cleanups then
        table.insert(node.cleanups, cleanup)
    else
        node.cleanups = { cleanup }
    end
end

local function flush_cleanups<T>(node: Node<T>)
    if node.cleanups then
        for _, fn in node.cleanups do
            local ok, err: string? = xpcall(fn, debug.traceback)
            if not ok then error(`cleanup error: {err}`, 0) end
        end

        table.clear(node.cleanups)
    end
end

local function find_and_swap_pop<T>(t: { T }, v: T)
    local i = table.find(t, v) :: number
    local n = #t
    t[i] = t[n]
    t[n] = nil
end

local function unparent<T>(node: Node<T>)
    local parents = node.parents

    for i, parent in parents do
        find_and_swap_pop(parent, node)
        parents[i] = nil
    end
end

local function destroy<T>(node: Node<T>)
    if flags.strict and table.find(scopes, node) then
        error("attempt to destroy an active scope", 0)
    end

    flush_cleanups(node)
    unparent(node)
    
    if node.owner then
        find_and_swap_pop(node.owner.owned :: { Node<T> }, node)
        node.owner = false
    end

    if node.owned then
        local owned = node.owned
        while owned[1] do destroy(owned[1]) end
    end
end

local function destroy_owned<T>(node: Node<T>)
    if node.owned then
        local owned = node.owned
        while owned[1] do destroy(owned[1]) end
    end
end

local update_queue = { n = 0 } :: { n: number, [number]: Node<any> }

local function evaluate_node<T>(node: Node<T>)
    if flags.strict then
        if table.find(scopes, node) then
            error("a scope, that should rerun due to the update of a source, is already active", 0)
        end

        local initial_value = node.cache

        for i = 1, 2 do
            local cur_value = node.cache

            flush_cleanups(node)
            destroy_owned(node)
    
            push_scope(node)
            local ok, new_value = ycall(node.effect :: (T) -> T, cur_value)
            pop_scope()
            
            if not ok then
                table.clear(update_queue)
                update_queue.n = 0
                error(`effect error stacktrace\n{new_value :: string}`, 0)
            end

            node.cache = new_value :: T
        end

        return initial_value ~= node.cache
    else
        local cur_value = node.cache

        flush_cleanups(node)
        destroy_owned(node)

        push_scope(node)
        local ok, new_value = pcall(node.effect :: (T) -> T, node.cache)
        pop_scope()

        if not ok then
            table.clear(update_queue)
            update_queue.n = 0
            error(`effect error:\n{new_value}\n`, 0)
        end
    
        node.cache = new_value
        return cur_value ~= new_value
    end
end

local function queue_children_for_update<T>(node: SourceNode<T>)
    local i = update_queue.n
    while node[1] do
        i += 1
        update_queue[i] = node[1]
        unparent(node[1])
    end
    update_queue.n = i
end

local function get_update_queue_length()
    return update_queue.n
end

local function flush_update_queue(from: number)
    local i = from + 1
    while i <= update_queue.n do
        local node = update_queue[i]
        --assert(node.effect)

        if node.owner and evaluate_node(node) then
            queue_children_for_update(node)
        end

        update_queue[i] = false :: any
        i += 1
    end
    
    update_queue.n = from
end

local function update_descendants<T>(root: SourceNode<T>)
    local n0 = update_queue.n
    queue_children_for_update(root)

    if flags.batch then return end

    local i = n0 + 1
    while i <= update_queue.n do
        local node = update_queue[i]
        --assert(node.effect)

        -- check if node is still owned in case destroyed after queued
        if node.owner and evaluate_node(node) then
            queue_children_for_update(node)
        end

        update_queue[i] = false :: any -- false instead of nil to avoid sparse
        i += 1
    end

    update_queue.n = n0
end

local function push_scope_as_child_of<T>(node: SourceNode<T>)
    local scope = get_scope()
    if scope and scope.effect then -- do not track nodes with no effect
        push_child(node, scope)
    end
end

local function create_node<T>(owner: false | Node<any>, effect: false | (T) -> T, value: T): Node<T>
    local node: Node<T> = {
        cache = value,
        effect = effect,
        cleanups = false,

        context = false,

        owner = owner,
        owned = false,

        parents = {},
    }

    if owner then
        if owner.owned then
            table.insert(owner.owned, node)
        else
            owner.owned = { node }
        end
    end

    return node
end

local function create_source_node<T>(value: T): SourceNode<T>
    return { cache = value }
end

local function get_children<T>(node: Node<T>): { Node<unknown> }
    -- v1385 (batch 84, code-quality lane): unpack is the deprecated global alias
    -- of table.unpack in Luau — same function, same results, current standard.
    return { table.unpack(node) } :: { Node<any> }
end

local function set_context<T>(node: Node<T>, key: number, value: unknown)
    if node.context then
        node.context[key] = value
    else
        node.context = { [key] = value }
    end
end

return table.freeze {
    push_scope = push_scope,
    pop_scope = pop_scope,
    evaluate_node = evaluate_node,
    get_scope = get_scope,
    assert_stable_scope = assert_stable_scope,
    push_cleanup = push_cleanup,
    destroy = destroy,
    flush_cleanups = flush_cleanups,
    push_scope_as_child_of = push_scope_as_child_of,
    update_descendants = update_descendants,
    push_child = push_child,
    create_node = create_node,
    create_source_node = create_source_node,
    get_children = get_children,
    flush_update_queue = flush_update_queue,
    get_update_queue_length = get_update_queue_length,
    set_context = set_context,
    scopes = scopes,

    q = update_queue
}
````

## s0118-part-1

Path: `ReplicatedStorage/Vide/implicit_effect.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `70e2ff3a5f2936acdee79318e9e9d3add8eb0b63e0c3a822f8d70e32a76f6387`.

````lua
local graph = require "./graph"
type Node<T> = graph.Node<T>
local create_node = graph.create_node
local assert_stable_scope = graph.assert_stable_scope
local get_scope = graph.get_scope
local evaluate_node = graph.evaluate_node
local push_cleanup = graph.push_cleanup

local function update_property_effect(p: {
    instance: Instance,
    property: string,
    source: () -> unknown  
})
    (p.instance :: any)[p.property] = p.source()
    return p
end

local function update_parent_effect(p: {
    instance: Instance,
    source: () -> Instance
})
    p.instance.Parent = p.source()
    return p
end

-- todo: investigate if "count" method used in indexes() and values() can improve performance here
local function update_children_effect(p: {
    instance: Instance,
    cur_children_set: { [Instance]: true },
    new_children_set: { [Instance]: true },
    source: () -> Instance | { Instance }
})
    local cur_children_set: { [Instance]: true } = p.cur_children_set -- cache of all children parented before update
    local new_children_set: { [Instance]: true } = p.new_children_set -- cache of all children parented after update

    local new_children = p.source() -- all (and only) children that should be parented after this update
    
    local function process_child(child: Instance | { Instance })
        if type(child) == "userdata" then
            if new_children_set[child] then return end -- stops redundant reparenting

            new_children_set[child] = true -- record child set from this update
            
            if not cur_children_set[child] then
                child.Parent = p.instance -- if child wasn't already parented then parent it
            else 
                cur_children_set[child] = nil -- remove child from cache if it was already in cache
            end  
        elseif type(child) == "table" then
            for _, child in child do
                process_child(child)
            end
        elseif type(child) == "function" then
            local node = create_node(assert(get_scope()), update_children_effect, {
                instance = p.instance,
                cur_children_set = {},
                new_children_set = {},
                source = child   
            })
    
            evaluate_node(node)

            push_cleanup(assert(get_scope()), function()
                for child in node.cache.cur_children_set do
                    child.Parent = nil
                end
            end)
        end
    end

    process_child(new_children)

    for child in cur_children_set do
        child.Parent = nil -- unparent all children that weren't in the new children set
    end

    table.clear(cur_children_set) -- clear cache, preserve capacity
    p.cur_children_set, p.new_children_set = new_children_set, cur_children_set

    return p
end

return {
    property = function(instance, property, source)
        local node = create_node(assert_stable_scope(), update_property_effect, {
            instance = instance,
            property = property,
            source = source
        })

        evaluate_node(node)

        return node
    end,

    parent = function(instance, parent)
        local node = create_node(assert_stable_scope(), update_parent_effect, {
            instance = instance,
            source = parent
        })

        evaluate_node(node)
        
        return node
    end,

    children = function(instance, children)
        local node = create_node(assert_stable_scope(), update_children_effect, {
            instance = instance,
            cur_children_set = {},
            new_children_set = {},
            source = children
        })

        evaluate_node(node)

        push_cleanup(assert_stable_scope(), function()
            for child in node.cache.cur_children_set do
                child.Parent = nil
            end
        end)

        return node
    end
}
````

## s0119-part-1

Path: `ReplicatedStorage/Vide/indexes.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `c1837c95ee6113fd67c560d713945cfb0d2d2082aaf1278306536983256e4852`.

````lua
local flags = require "./flags"
local branch = require "./branch"
local source = require "./source"
local effect = require "./effect"
local timeout = require "./timeout" ()

type Array<T> = { T }
type Map<K, V> = { [K]: V }
type Source<T> = () -> T

local function indexes<K, V, Obj>(
    input: Source<Map<K, V>>,
    component: (Source<V>, K, Source<boolean>) -> (Obj, ...number)
): Source<Array<Obj>>
    local update_count = 0
    local scopes = {} :: Map<K, {
        destroy: () -> (),
        object: Obj,
        value: V?,
        value_source: (V?) -> V,
        count: number,
        delay: number,
        present: (boolean?) -> boolean,
        timeout: { cancel: boolean }?,
    }>

    local output = source({} :: Array<Obj>)
    local function update_output()
        local objects = table.create(4)

        for _, scope in scopes do
            table.insert(objects, scope.object)
        end

        output(objects)
    end

    effect(function()
        local data = input()

        local count = update_count
        update_count += 1

        local children_need_update = false -- set to true if a scope is created or destroyed

        -- create or update scopes
        for i, v in data do
            local scope = scopes[i]

            if scope == nil then -- create new scope and create component
                local value_source = source(v)
                local present = source(false)

                local delay = nil :: number?
                local destroy, object = branch(function()
                    local object, t = component(value_source, i, present)
                    delay = t
                    return object
                end)

                present(true)
                
                children_need_update = true

                scopes[i] = {
                    destroy = destroy,
                    object = object,
                    value = v,
                    value_source = value_source,
                    count = count,
                    delay = delay or 0,
                    present = present,
                    timeout = nil,
                }
            else -- update scope
                scope.count = count

                if scope.value ~= v then
                    if scope.timeout then -- index is in input table again; cancel destruction
                        scope.timeout.cancel = true
                        scope.timeout = nil
                        scope.present(true)
                    end
                    
                    scope.value = v
                    scope.value_source(v)
                end
            end
        end

        -- destroy scopes
        for i, scope in scopes do
            if scope.count < count then -- if count is not latest then index is no longer in the input table
                scope.present(false)

                if scope.delay == 0 then
                    scope.destroy()
                    scopes[i] = nil
                    children_need_update = true
                else
                    scope.value = nil -- set to nil for the `scope.value ~= v` check
                    if scope.timeout == nil then
                        scope.timeout = timeout(scope.delay, function() -- todo: possible redundant updates
                            scope.destroy()
                            scopes[i] = nil
                            update_output()
                        end)
                    end
                end
            end
        end

        if children_need_update then
            update_output()
        end
    end)

    return output
end

return indexes
````

## s0120-part-1

Path: `ReplicatedStorage/Vide/lib.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `3319d7eed79961e1df6ebceb553508455aeb6cb039c0583e14a82eb44fc53d31`.

````lua
local version = { major = 0, minor = 4, patch = 0 }

local root = require "./root"
local branch = require "./branch"
local mount = require "./mount"
local create = require "./create"
local apply = require "./apply"
local source = require "./source"
local effect = require "./effect"
local derive = require "./derive"
local cleanup = require "./cleanup"
local untrack = require "./untrack"
local read = require "./read"
local batch = require "./batch"
local context = require "./context"
local switch = require "./switch"
local show = require "./show"
local indexes = require "./indexes"
local values = require "./values"
local spring, update_springs = require "./spring"()
local action = require "./action"()
local changed = require "./changed"
local timeout, update_timeouts = require "./timeout"()
local flags = require "./flags"

export type Source<T> = source.Source<T>
export type source<T> = Source<T>
export type Context<T> = context.Context<T>
export type context<T> = Context<T>

local function step(dt: number)
    if game then debug.profilebegin("VIDE STEP") end

    if game then debug.profilebegin("VIDE SPRING") end
    update_springs(dt)
    if game then debug.profileend() end

    if game then debug.profilebegin("VIDE SCHEDULER") end
    update_timeouts(dt)
    if game then debug.profileend() end

    if game then debug.profileend() end
end

local stepped = game and game:GetService("RunService").Heartbeat:Connect(function(dt: number)
    task.defer(step, dt)
end)

local vide = {
    version = version,

    -- core
    root = root,
    --branch = branch,
    mount = mount,
    create = create,
    source = source,
    effect = effect,
    derive = derive,
    switch = switch,
    show = show,
    indexes = indexes,
    values = values,

    -- util
    cleanup = cleanup,
    untrack = untrack,
    read = read,
    batch = batch,
    context = context,

    -- animations
    spring = spring,

    -- actions
    action = action,
    changed = changed,

    -- flags
    strict = (nil :: any) :: boolean,
    defaults = (nil :: any) :: boolean,
    defer_nested_properties = (nil :: any) :: boolean,

    -- temporary
    apply = function(instance: Instance)
        return function(props: { [any]: any })
            apply(instance, props)
            return instance
        end
    end,

    -- runtime
    step = function(dt: number)
        if stepped then
            stepped:Disconnect()
            stepped = nil
        end
        step(dt)
    end
}

setmetatable(vide :: any, {
    __index = function(_, index: unknown): ()
        if flags[index] == nil then
            error(`{tostring(index)} is not a valid member of vide`, 0)
        else
            return flags[index]
        end
    end,

    __newindex = function(_, index: unknown, value: unknown)
        if flags[index] == nil then
            error(`{tostring(index)} is not a valid member of vide, 0`)
        else
            flags[index] = value
        end
    end
})

return vide
````

## s0121-part-1

Path: `ReplicatedStorage/Vide/mount.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `c65eabaf51c6b305f36bf72cecca95a4bc3aa6828f7b4999a88b417a913e5c64`.

````lua
local root = require "./root"
local apply = require "./apply"

local function mount<T>(component: () -> T, target: Instance?): () -> ()
    return root(function()
        local result = component()
        if target then apply(target, { result }) end
    end)
end

return mount :: (<T>(component: () -> T, target: Instance) -> () -> ()) & ((component: () -> ()) -> () -> ())
````

## s0122-part-1

Path: `ReplicatedStorage/Vide/read.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `72d709d1e1b0689f23864b618c9095910eec40d1d4bee0aebc9bb74c64db6e11`.

````lua
local function read<T>(value: T | () -> T): T
    return if type(value) == "function" then value() else value
end

return read
````

## s0123-part-1

Path: `ReplicatedStorage/Vide/root.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `48e787fe9881db81f811262b22c1570db9158775db3af652b858ffce9d380223`.

````lua
local graph = require "./graph"
type Node<T> = graph.Node<T>
local create_node = graph.create_node
local push_scope = graph.push_scope
local pop_scope = graph.pop_scope
local destroy = graph.destroy

local refs = {}

local function root<T...>(fn: (destroy: () -> ()) -> T...): (() -> (), T...)
    local node = create_node(false, false, false)

    refs[node] = true -- prevent gc of root node

    local destroy = function()
        if not refs[node] then error "root already destroyed" end
        refs[node] = nil
        destroy(node)
    end

    push_scope(node)

    local result = { xpcall(fn, debug.traceback, destroy) }

    pop_scope()

    if not result[1] then
        destroy()
        error(`error while running root():\n\n{result[2]}`, 0)
    end

    -- v1385 (batch 84, code-quality lane): unpack is the deprecated global alias
    -- of table.unpack in Luau — same function, same results, current standard.
    return destroy, table.unpack(result :: any, 2)
end

return root :: <T...>(fn: (destroy: () -> ()) -> T...) -> (() -> (), T...)
````

## s0124-part-1

Path: `ReplicatedStorage/Vide/show.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `78560e45d588b03402099744cac70e5b3869cb8b2995c169ec1d91e6f35737d0`.

````lua
local source = require "./source"
local derive = require "./derive"
local effect = require "./effect"
local untrack = require "./untrack"
local switch = require "./switch"

type Array<T> = { T }
type Source<T> = () -> T

local function show<T, Obj>(
    input: Source<T?>,
    component: (Source<T>, Source<boolean>) -> (Obj, ...number),
    fallback: ((Source<boolean>) -> (Obj, ...number))?
): Source<nil | Obj | Array<Obj>>
    local filtered_input = source()

    effect(function()
        local v = input() 
        if v then
            filtered_input(v)
        end
    end)

    local input_is_truthy = derive(function()
        return not not input()
    end)

    return switch(input_is_truthy) {
        [true] = function(present)
            return component(filtered_input, present)
        end,
        [false] = fallback
    }
end

return show
````

## s0125-part-1

Path: `ReplicatedStorage/Vide/source.lua`

Class: ModuleScript. Source line 1; part 1 of 1. Full script SHA-256: `bc7b01900ef800dc6ec947b20883bffd70cd8ac5473dd779041a7c5a0e370fb5`.

````lua
local graph = require "./graph"
type Node<T> = graph.Node<T>
local create_source_node = graph.create_source_node
local push_scope_as_child_of = graph.push_scope_as_child_of
local update_descendants = graph.update_descendants

export type Source<T> = (() -> T) & ((value: T) -> T)

local function source<T>(initial_value: T): Source<T>
    local node = create_source_node(initial_value)

    local function update_source(...): T
        if select("#", ...) == 0 then -- no args were given
            push_scope_as_child_of(node)
            return node.cache
        end

        local v = ... :: T
        if node.cache == v and (type(v) ~= "table" or table.isfrozen(v)) then 
            return v
        end

        node.cache = v
        update_descendants(node)
        return v
    end

    return update_source
end

return source :: (<T>(initial_value: T) -> Source<T>) & (<T>() -> Source<T>)
````
