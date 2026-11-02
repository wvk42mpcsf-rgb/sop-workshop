---
tags: [roblox, starshard-battlegrounds, code-drop, playtest]
owner: "[[Agents/Claude]]"
created: 2026-10-25
request: Lead Dev's own playtest, 2026-10-25 ~10:20 AM local (top priority, before the §3 wow moments)
status: NOT run (no Lune or Studio on my side). Patches written against master 5c8a078; CRD to apply, run check.sh and run a TEMP playtest.
---
# Playtest fixes v1: own avatars, fists-up block, free aim, Meridian City
Lead Dev's notes (paraphrased from his chat):
1. "The characters were very bland." Players should fight as **their own avatar, using the powers**. The heroes only appear in the picker or loading screen, so people know which powers they're choosing.
2. Map: "closer to a JJK shenanigan style, where it's just the one area and everyone's fighting… like New York." **Keep the Training Grove.**
3. Block: "I didn't see my fists go up."
4. Powers are stiff, with no way to change them up. "When you fly, maybe use your powers to shoot down instead of just shooting straight. More control."

Files in this drop:
- `src/shared/Logic/AimLogic.luau` (new)
- `tests/AimLogic.spec.luau` (new)
- `src/server/Services/CityArena.luau` (new)
- The edits listed below.

---
## 1. Own avatars (heroes = power sets)
**`default.project.json`:** under StarterPlayer, change `"LoadCharacterAppearance": false` to **`true`**.

**`src/shared/Visual/HeroLook.luau`:** add this above `return HeroLook`:
```lua
-- Playtest 2026-10-25 (Lead Dev): players fight as their OWN avatar; the hero is only the power set. Tags the rig so every
-- client knows whose powers these are (HeroId drives stance, move audio, impact frames and CombatFx colours) without
-- touching clothes, accessories, body colours or gear. HeroLook.apply stays for the picker preview rig and the dummies.
function HeroLook.tag(model: Model, hero: Types.Hero)
	local old = model:FindFirstChild("HeroGear")
	if old then
		old:Destroy()
	end
	model:SetAttribute("HeroId", hero.id)
end
```
**`src/server/Services/HeroService.luau` line 108:** replace `HeroLook.apply(character, hero)` with `HeroLook.tag(character, hero)`.

**What still uses `HeroLook.apply`:** the CharacterSelect preview (`HeroPreviewRig`), the dummies and the runtime harness `Boot.luau`. So the picker still shows the dressed heroes. Use the v3 looks (CRD's v45 branch) there. They now serve as "power cards", not in-game bodies.

**Fairness:**
- Hitboxes already use a sphere around the root (`Config.Hitbox.TargetRadius`), so a big or small avatar doesn't change what gets hit.
- **Lead Dev's decision (2026-10-25):** players choose their own height and width, so **no scale clamps**. Hitboxes stay the same for everyone. This is already true in code: `Hitboxes.box`, `sweep` and `sphere` test `Fighter.trustedPosition` (the root point) against the fixed `Config.Hitbox.TargetRadius` 2.6, never the body parts. Don't add any size-based hitbox.
- In Studio → **Avatar Settings** (or Game Settings → Avatar), keep **R15**, set **Animations: Standard** and leave body scales on **Player choice**.
- These are place settings that ship on publish, so they need **Lead Dev's typed yes** (he's home at 5 PM).

**Check:**
- `tests/runtime/stance.scenario.luau` still passes, because it reads `HeroId`.
- Spawn as Lead Dev and confirm his own avatar loads with the right hero's moves, VFX colours and stance.
- Do a hero swap in the Grove and confirm the HeroId changes and the avatar stays.

## 2. Block: fists up (procedural, no upload needed)
**Why it looked wrong:** `StanceLogic.GUARD` (line 743) only moved the **shoulders** (80° forward). The elbows stayed straight from the idle, so the arms stuck out like a zombie, with no fists up.

The new pose is a cross guard: upper arms forward and in, forearms folded up so both fists sit in front of the face, chin tucked and a small crouch. Replace the table with:
```lua
-- Playtest 2026-10-25 ("I didn't see my fists go up"): a cross guard. Upper arms forward and in, forearms folded up so
-- both fists sit in front of the face, chin tucked, a small forward crunch (Waist -X leans forward). Checked on the R15
-- rig in Blender (preview/guard_pose.png): fists at y 4.64, 1.5 studs in front of the face, 0.72 either side of centre.
StanceLogic.GUARD = table.freeze({
	LeftShoulder = a(75, 0, 40),
	RightShoulder = a(75, 0, -40),
	LeftElbow = a(85, 0, 0),
	RightElbow = a(85, 0, 0),
	LeftWrist = a(-10, 0, 0),
	RightWrist = a(-10, 0, 0),
	Waist = a(-8, 0, 0),
	Neck = a(-6, 0, 0),
})
```
- **Sign check:** +X is a forward swing, the same convention as the old 80° shoulders. +Z on the Left shoulder and −Z on the Right moves the arm inward.
- **Checked in Blender on the R15 rig** with my `ssb_anim` joint space, which matches the Motor6D Transform convention: fists at chin and face height in front of the face (`preview/guard_pose.png`).
- **In Studio:** hold F. If the fists sit too high, lower both elbows to 75. Waist is −8 on purpose: in Roblox joint space +X on the torso leans *back*.
- **Snapping:** the pose uses the existing `Config.Feel.Guard` SnapIn/Release (0.06 s).
- `stance.scenario.luau` loops over `StanceLogic.GUARD`, so it now also covers the elbows, wrists, waist and neck. Every R15 rig has these motors (`Stance.luau` line 54).
- **Alternative:** play my uploaded `Block_Hold` clip through the AnimationLibrary hook. Use either the clip or this table, not both: the guard layer lerps over the Animator, so this table would hide the clip.

## 3. Free aim: powers follow the camera pitch, shoot down while flying
**Goal:** you aim with the camera.
- On the ground, projectiles can tilt 12° down to 35° up.
- In the air (falling, or the `Hover` status), they go **up to 80° down**.
- In the air, melee boxes and rush moves follow the aim too, so you can dive-kick or slam down at someone.
- A shot that hits the floor or a wall splashes 5 studs, so aiming down at someone's feet still lands.
- The fighter still turns on the flat yaw only.
- `Config.Aim.Free = false` puts everything back to how it was.

**`src/shared/Config.luau`:** add a new top-level table (next to `Map`):
```lua
	-- Free aim (playtest 2026-10-25, Shared/Logic/AimLogic): degrees of pitch allowed below / above flat. Projectiles always
	-- use it; while airborne, melee boxes and rushes do too (AirStrike). A projectile that hits the map splashes GroundSplash
	-- studs (spec.splash overrides). Free = false is the old flat aim.
	Aim = {
		Free = true,
		GroundDown = 12,
		GroundUp = 35,
		AirDown = 80,
		AirUp = 45,
		GroundSplash = 5,
		AirStrike = true,
	},
```

**`src/client/Controllers/Input.luau`:**
- Add `local Config = require(ReplicatedStorage.Shared.Config)` if it isn't there.
- Add this after `aim()` (line 60):
```lua
-- Free aim (playtest 2026-10-25): the flat (aim-helped) direction tilted by the camera's pitch. The server clamps it.
local function withPitch(flatDirection: Vector3): Vector3
	local camera = workspace.CurrentCamera
	if not (Config.Aim.Free and camera) then
		return flatDirection
	end
	local look = camera.CFrame.LookVector
	local horizontal = Vector3.new(look.X, 0, look.Z).Magnitude
	return (flatDirection * horizontal + Vector3.new(0, look.Y, 0)).Unit
end
```
- In `useSlot` (line 183), change the send to `Net.UseMove.Fire({ Slot = slot, Aim = withPitch(direction), Jump = jump })`.
- Leave `face(direction)` and `attackIntent` flat.

**`src/server/Combat/Fighter.luau`:**
- In the type, next to `aim: Vector3,` (line 29), add `shotAim: Vector3, -- free aim: pitched (projectiles; melee / rush too when airStrike)` and `airStrike: boolean,`.
- In `new`, next to `aim = Vector3.new(0, 0, -1),` (line 71), add `shotAim = Vector3.new(0, 0, -1),` and `airStrike = false,`.

**`src/server/Services/CombatService.luau`:**
- Require `local AimLogic = require(ReplicatedStorage.Shared.Logic.AimLogic)`.
- Add this after `flat` (line 82):
```lua
local function airborneAt(fighter: Fighter, t: number): boolean
	return fighter.humanoid.FloorMaterial == Enum.Material.Air or FighterState.statusValue(fighter.state, "Hover", t) ~= nil
end

-- Free aim (AimLogic): the client's aim with its pitch clamped for this state. Flat when Config.Aim.Free is off.
local function pitchedAim(aim: Vector3, airborne: boolean): Vector3
	local flatAim = flat(aim)
	if not Config.Aim.Free then
		return flatAim
	end
	local p = AimLogic.pitched({ x = aim.X, y = aim.Y, z = aim.Z }, { x = flatAim.X, y = 0, z = flatAim.Z }, airborne, Config.Aim)
	return Vector3.new(p.x, p.y, p.z)
end

-- What melee boxes and rushes aim along: the pitched aim while airborne (AirStrike), else the flat one.
local function strikeAim(fighter: Fighter): Vector3
	return if fighter.airStrike then fighter.shotAim else fighter.aim
end
```
- In `requestMove`, replace the local `airborne = ...` expression with `local airborne = airborneAt(fighter, t)`.
- In `startMove`, right after `fighter.aim = flatAim`:
```lua
	local airborne = airborneAt(fighter, t)
	fighter.shotAim = pitchedAim(aim, airborne)
	fighter.airStrike = airborne and Config.Aim.Free and Config.Aim.AirStrike == true
	local shotAim = fighter.shotAim
```
- In the rush block, replace `push(fighter, flatAim * (move.rush / travel), travel)` with `push(fighter, strikeAim(fighter) * (move.rush / travel), travel)`.
- In the projectile block, replace the three `flatAim` uses with `shotAim`:
  - `local origin = base + shotAim * 2.5`
  - `Hitboxes.castMap(base, shotAim * 3)`
  - `spreadDirection(shotAim, ...)`
  - `spreadDirection` turns around world Y, so a pitched fan stays a fan.
- In `scheduleHit`:
  - Replace `local planned = rushFrom + fighter.aim * (move.rush or 0)` with `local planned = rushFrom + strikeAim(fighter) * (move.rush or 0)`.
  - Replace `originFor(fighter, fighter.aim)` with `originFor(fighter, strikeAim(fighter))`.
  - `Hitboxes.sweep` is a 3D segment, so a downward dive path just works.

**`src/server/Combat/Projectiles.luau`:**
- Add this above `step`:
```lua
-- Free aim (playtest 2026-10-25): a shot into the floor or a wall still catches fighters at the impact, so aiming down
-- from the air lands. Skips anyone this projectile already hit; Fade dodges it like a direct hit.
local function splash(projectile: Projectile, at: Vector3, now: number)
	local radius = projectile.spec.splash or Config.Aim.GroundSplash
	if not Config.Aim.Free or radius <= 0 or projectile.returning then
		return
	end
	for _, victim in Hitboxes.sphere(projectile.owner, at, radius, now) do
		if not projectile.hitSet[victim] and FighterState.statusValue(victim.state, "Fade", now) == nil then
			projectile.hitSet[victim] = true
			if hooks then
				hooks.onHit(projectile, victim)
			end
		end
	end
end
```
- In `step`, at the final `if wall or projectile.traveled >= projectile.range then`, call `splash(projectile, projectile.position, now)` first when `wall` is set. A wall *bounce* returns earlier, so it doesn't splash.
- **`Types.Projectile`:** add `splash: number?, -- studs; free-aim impact splash (default Config.Aim.GroundSplash)`.

**Checks for CRD:**
- **ComboSim and ComboCap:** splash can make a near miss land, so confirm the caps still hold. If a hero goes over, set that move's `splash = 0`.
- **MovementGuard:** a downward air rush gets its `allowSpeed` from `push`, so it shouldn't be flagged. Please confirm with an air rush hero (Ember lunge, Tenfold).
- **Traversal heroes:** behaviour hooks that read `fighter.aim` stay flat on purpose, because they run their own paths. These are Ferrovane, Talonix and Hopscotch.

## 4. Meridian City: one JJS-style arena + the Training Grove
`CityArena.luau` builds one walled city block, about 360 × 330 studs:
- **Roads:** a north–south avenue crossing an east–west street. The crossing is the open fight circle at (0, −85), r 31.
- **Lots:** four paved lots, each with a low building and a **ramp up its side**. North: solid, 22–30 studs. South: hollow enterable shops, 16 studs, see §6, so the rooftops are part of the fight. One roof has a water tank and the others have AC units as cover.
- **Walls:** tall brick, sandstone and concrete facades (40–150 studs) on all sides form the arena wall. They have storefront glass, awnings, a window grid and cornices. The **Meridian Tower** closes the north end.
- **Props:** 9 cars, parked and crashed, as chest-high cover; 26 street lamps (PointLights with no shadows); crosswalks, lane dashes, hydrants, a newsstand and a subway stair.
- **Gate:** the avenue's south end opens on a short walled walk to the **Training Grove**. The Grove is unchanged: dummies, first spawn, no-KO zone.
- **Bounds:** invisible 600-stud walls around the city and around the Grove box, so fliers can't leave over the facades.
- **Rules kept:** original names only, no Neon, collidables keep the SmoothPlastic feel, and all paint comes from `Config.WorldPalette`.

**`src/shared/Data/Map.luau`:**
- Replace `Map.districts` with:
```lua
-- Playtest 2026-10-25 (Lead Dev): ONE city arena (CityArena) plus the Training Grove. The five-district Neon Nexus layout is in
-- git history (Map.layout "Nexus").
Map.layout = "City"
Map.city = table.freeze({
	minX = -180, maxX = 180, minZ = -250, maxZ = 80, -- the walled block (+X east, -Z north)
	centerZ = -85, -- the crossing; the avenue runs along x = 0
	avenueHalf = 22, streetHalf = 22, roadHalf = 15, -- road + sidewalk half-widths, asphalt half-width
	wallDepth = 30, -- perimeter facades
	gate = 22, gateWalkTo = 101, -- the avenue's south opening and the walk to the Grove's north entrance
	grove = { minX = -115, maxX = 115, maxZ = 315 }, -- the Grove's invisible box
})

Map.districts = table.freeze({
	{
		id = "City",
		name = "Meridian City",
		subtitle = "One block. Everyone fights.",
		x = 0,
		z = -85,
		radius = 250,
		color = { 200, 170, 120 },
	},
	-- keep the existing Grove entry exactly as it is
} :: { District })
```
- Replace `Map.spawnPoints` with:
```lua
Map.spawnPoints = table.freeze({
	{ x = 50, y = 4, z = -140 }, { x = -50, y = 4, z = -140 },
	{ x = 50, y = 4, z = -30 }, { x = -50, y = 4, z = -30 },
	{ x = 125, y = 4, z = -125 }, { x = -125, y = 4, z = -125 },
	{ x = 125, y = 4, z = -45 }, { x = -125, y = 4, z = -45 },
} :: { Point })
```
- Replace `Map.fightCircles` with `{ { district = "City", x = 0, z = -85, radius = 31 }, { district = "Grove", x = 0, z = 205, radius = 31 } }`.
- Leave `firstSpawn`, `dummyPads`, `fillRules`, `districtAt` and `isTrainingZone` unchanged.

**`src/shared/Config.luau`:**
- Inside `WorldPalette`, add a `City` table. Every colour is warm or near-neutral, so it passes the LightingLook palette rule: no blue or green (olive, maroon and steel instead).
```lua
		City = {
			brick = { 128, 72, 58 }, brickDark = { 96, 58, 50 }, sandstone = { 176, 156, 124 }, stoneGrey = { 138, 136, 132 },
			tower = { 112, 118, 128 }, glass = { 64, 70, 78 }, asphalt = { 58, 58, 62 }, pavement = { 150, 146, 140 },
			lane = { 222, 186, 72 }, crosswalk = { 226, 224, 218 }, awningRed = { 150, 48, 44 }, awningOlive = { 96, 90, 60 },
			awningMaroon = { 110, 52, 48 }, metal = { 70, 72, 76 }, wood = { 118, 84, 56 }, taxi = { 232, 182, 40 },
			carRed = { 150, 40, 38 }, carSteel = { 100, 108, 116 }, carGrey = { 120, 124, 130 }, carWhite = { 214, 214, 210 },
			tire = { 30, 30, 32 }, hydrant = { 170, 40, 36 }, lampGlass = { 236, 226, 196 }, lampLight = { 255, 214, 160 },
			signText = { 240, 232, 214 },
		},
```
- **`tests/LightingLook.spec.luau` line 67:** change the skip to `if key ~= "Trim" and key ~= "City" then`, then run the same warm/neutral check over `Config.WorldPalette.City` so the rule still covers it.

**`src/server/Services/WorldService.luau`:**
- Require `local CityArena = require(script.Parent.CityArena)`.
- In `start()`, right after `tileFloor(root)` (line 697):
```lua
	if Map.layout == "City" then
		-- Playtest 2026-10-25: one city arena + the Grove. No districts, plaza ring, spoke roads, fill or edge trees.
		CityArena.build(root)
		for _, district in Map.districts do
			if district.id == "Grove" then
				local folder = Instance.new("Folder")
				folder.Name = district.id
				folder.Parent = root
				local color = paint((Config.WorldPalette.Trim :: any)[district.id] or "concrete")
				grove(folder, district, color, Random.new(7))
				entrance(folder, district, color)
			end
		end
		for _, point in Map.spawnPoints do
			local y = WorldService.groundHeightAt(point.x, point.z)
			disc(root, Vector3.new(point.x, y + 0.12, point.z), 3, 0.2, paint("spawnPad"), true)
		end
		return
	end
```
- The old path (edge trees, ring bands, districts, fill) stays below for `"Nexus"`.

**Checks for CRD:**
- **MapFill:** `tests/MapFill.spec.luau`, `tests/runtime/mapfill.scenario.luau` and `tools/mapfill/*` assume the Nexus districts. Gate them on `Map.layout == "Nexus"`, or skip them for City.
- **Plaza and Atomic references:** `Hud.luau` reads `Map.districts` for the arrival banners, which is fine with City and Grove. `Swing.luau` matched a grep for "Plaza", "Skyline", "Atomic" or "Academy". Please check whether it's just a hint string.
- **Ramp direction:** a WedgePart rises toward its local +Z, so north-lot ramps get a 180° yaw. If a ramp rises the wrong way in Studio, flip that yaw in `lotBuilding`.
- **Phone frame rate:** the build is about 450 parts plus 26 PointLights. Test on Low quality. If it's heavy, drop every other lamp.
- **Screenshots:** please post a top-down and a street-level shot in `Playtests/` so Lead Dev can see it at 5 PM.

## Order to apply
1, 2 and 3 are small and independent. 4 is the biggest. Put them on one branch (`codex/v50-playtest-fixes`) and run check.sh. Then do a TEMP Studio run that covers:
- your own avatar loads
- holding F shows fists up
- shooting down from a jump hits a dummy
- walking the city and its rooftops
- the gate to the Grove

**No publish or upload without Lead Dev's typed yes.**

---
## 5. Move variants (TSB-style air and close versions)
**Why:** Lead Dev said the powers were stiff: "you can't do a lot of them, you can't change it up."

**Research (Playwright, the TSB fandom wiki, Hero Hunter page):** TSB moves have context variants:
- an **aerial variant** used when the move connects in the air
- **close-range and ranged variants** of the same skill
- a finisher where you **aim where you crash down**

Starshard copies the pattern with original moves: a skill can carry `air` (used when you're airborne or hovering) and/or `close` (used when someone is within 9 studs when you press it). Air wins over close. A variant shares the slot's cooldown. Together with free aim (§3), a single key now does different things depending on where you are.

**Files:**
- `src/shared/Logic/MoveLookup.luau` is a full replacement: it adds `variant`, `Context.close`, and makes `slotOf` and `all` include variants.
- `tests/MoveVariants.spec.luau` is new.

**`src/shared/Data/Types.luau`:** in `export type Move`, add after `glyph`:
```lua
	air: Move?, -- variant used while airborne / hovering (MoveLookup.variant); shares this slot's cooldown
	close: Move?, -- variant used when a fighter is within Config.Variants.CloseRange at the press
```

**`src/shared/Config.luau`:** add
```lua
	-- Move variants (playtest 2026-10-25, MoveLookup.variant): a skill's `close` version is used when another fighter's
	-- root is within this many studs of yours when you press it.
	Variants = { CloseRange = 9 },
```

**`src/shared/Logic/FighterState.luau`:**
- In `tryMove`, add a last parameter `close: boolean?`.
- Pass it into the resolve context as `close = close == true,`.
- Existing calls with 6 arguments still work.

**`src/server/Services/CombatService.luau`, `requestMove`:**
- Before `tryMove`, add:
```lua
	local close = Hitboxes.nearest(anchor(fighter), Config.Variants.CloseRange, { [fighter] = true }, t) ~= nil
```
- Then call `FighterState.tryMove(fighter.state, fighter.hero, slot, t, jumpHeld, airborne, close)`.
- `startMove` validates and runs whichever move comes back, variants included.
- **Client prediction:** Input and PredictLogic don't know `close`, so the predicted pose may show the base move for one frame before the server's answer. That's cosmetic only. They do pass `airborne`, so air variants predict correctly.

**Hero data (one `air` or `close` table inside the existing skill).** Each variant is a full Move with its own id and glyph:

`Ember.luau`, inside **Ember Shot**:
```lua
			close = {
				id = "Ember.EmberBurst", name = "Ember Burst", kind = "Melee", glyph = "✦",
				hint = "Up close: blast the embers point-blank.",
				duration = 0.35, cooldown = 7,
				box = { x = 6, y = 6, z = 6, forward = 3 },
				hits = { { at = 0.12, damage = 4, stun = 0.4 }, { at = 0.22, damage = 5, stun = 0, knockback = 24 } },
			},
```
`Ember.luau`, inside **Comet Dive**:
```lua
			air = {
				id = "Ember.MeteorDrop", name = "Meteor Drop", kind = "Rush", glyph = "☄",
				hint = "In the air: aim, then crash down like a meteor.",
				duration = 0.7, cooldown = 13, rush = 30,
				box = { x = 14, y = 10, z = 14, forward = 0 },
				hits = { { at = 0.4, damage = 12, stun = 0, knockback = 24, lift = 30, ragdoll = 1.0 } },
			},
```
`Shield.luau`, inside **Ricochet Buckler**:
```lua
			close = {
				id = "Shield.BucklerBash", name = "Buckler Bash", kind = "Melee", glyph = "◐",
				hint = "Up close: bash with the buckler instead of throwing it.",
				duration = 0.4, cooldown = 9,
				box = { x = 5, y = 6, z = 5, forward = 3 },
				hits = { { at = 0.15, damage = 7, stun = 0.6, knockback = 14 } },
			},
```
`Shield.luau`, inside **Shield Charge**:
```lua
			air = {
				id = "Shield.BucklerMeteor", name = "Buckler Meteor", kind = "Rush", glyph = "▼",
				hint = "In the air: dive behind the buckler wherever you aim. Breaks guard.",
				duration = 0.6, cooldown = 11, rush = 18, guardBreak = true, armor = 0.3,
				box = { x = 7, y = 8, z = 7, forward = 2 },
				hits = { { at = 0.3, damage = 10, stun = 0, knockback = 24, lift = 18, ragdoll = 0.8 } },
			},
```
`Stone.luau`, inside **Boulder Lob**:
```lua
			close = {
				id = "Stone.BoulderSmash", name = "Boulder Smash", kind = "Melee", glyph = "●",
				hint = "Up close: smash them with the boulder instead.",
				duration = 0.55, cooldown = 11, armor = 0.3,
				box = { x = 6, y = 6, z = 6, forward = 3 },
				hits = { { at = 0.3, damage = 10, stun = 0, knockback = 36, lift = 10, ragdoll = 0.8 } },
			},
```
`Stone.luau`, inside **Ground Pound**:
```lua
			air = {
				id = "Stone.MeteorStomp", name = "Meteor Stomp", kind = "Rush", glyph = "▼",
				hint = "In the air: drop onto the spot you aim at and pound it. Breaks guard.",
				duration = 0.75, cooldown = 12, rush = 24, guardBreak = true, armor = 0.3,
				box = { x = 14, y = 8, z = 14, forward = 0 },
				hits = { { at = 0.45, damage = 11, stun = 0.8, lift = 26 } },
			},
```
`Prism.luau`, inside **Field Shove**:
```lua
			air = {
				id = "Prism.Downwave", name = "Downwave", kind = "Melee", glyph = "▽",
				hint = "In the air: push the wave down where you aim.",
				duration = 0.5, cooldown = 9,
				box = { x = 14, y = 12, z = 10, forward = 4 },
				hits = { { at = 0.25, damage = 8, stun = 0.5, knockback = 40 } },
			},
```
`Prism.luau`, inside **Glass Cage**:
```lua
			close = {
				id = "Prism.GlassShatter", name = "Glass Shatter", kind = "Melee", glyph = "◇",
				hint = "Up close: shatter the cage on them for a short trap and a shove.",
				duration = 0.5, cooldown = 15, unblockable = true,
				box = { x = 6, y = 7, z = 6, forward = 3 },
				hits = { { at = 0.25, damage = 6, stun = 0.8, knockback = 20 } },
			},
```

**How the variants play** (all of them use §3's free aim):
- Air variants are rushes or boxes that follow your aim downward, so you crash onto someone below you.
- Close variants turn a ranged move into a point-blank hit, so it's never wasted up close.
- No new behaviour code. These variants have new ids, so the base move's behaviour hook (for example the Ember lunge) doesn't run for them.

**HUD (optional, small):** under a skill's hint in the move tooltip and character select, show `Air: <air.hint>` and `Close: <close.hint>` when they exist, so players can discover them.

**Checks for CRD:**
- **check.sh:** HeroData, ComboCap and ComboSim, and the new MoveVariants spec. `MoveLookup.all` now includes variants, so the caps cover them.
- **Balance:** if a variant pushes a hero over 35% / 45%, lower that variant's last hit by 1–2.
- **Studio:**
  - Jump with Cinderstreak and press Comet Dive while looking down: you should crash down.
  - Stand next to a dummy and press Ricochet Buckler: it should bash instead of throw.

---
## 6. Breakable city (JJS and TSB destruction)
**Why:**
- **JJS:** the wiki's Map page (read with Playwright) says "almost all of the map is made of destructible parts".
- **TSB:** smashes walls and props.
- **Starshard:** only had cosmetic chips on wall pins, and its code says "the current map tags NOTHING".

**New files:**
- `src/server/Services/Breakables.luau`
- `src/client/Vfx/BreakFx.luau`
- `CityArena.luau` (updated in this drop) now tags these parts `Breakable`:
  - shop glass, one pane per bay, about 150 panes
  - lamps, where pole and head break together and the light goes out
  - hydrants
  - the newsstand
  - subway rails
  - rooftop AC units and water tanks
  - car cabin glass (the car body stays as cover)

**How it works:**
- **What breaks a part:**
  - a fighter flying through it while knocked back or ragdolled at 40+ studs/s (checked every 0.05 s)
  - a hit that launches someone at 40+ studs/s next to it
  - a wall pin against it
  - a projectile bursting on it
- **On the server:** a broken part is only hidden (no collision or query, lights off) and gets the attributes `Broken` and `BreakFrom`. It comes back after 20 s, once nobody is standing in it.
- **On each client:** the client throws 3, 6 or 10 anchored chunks (Low, Medium or High quality) with a little gravity, one bounce and a fade, plus a crash sound.
  - No new remote: it rides on replicated attributes.
  - No physics: chunks never touch fighters.
  - None under Reduced Effects.

**`src/shared/Config.luau`:** add
```lua
	-- Breakable city (playtest 2026-10-25; server Services/Breakables, client Vfx/BreakFx). Sound = SOUND_IDS.Debris
	-- ("Rocks Tumble 1", ProSoundEffects library, no upload).
	Breakables = {
		Enabled = true,
		Respawn = 20, -- s until a broken piece comes back
		RespawnClear = 3, -- studs: it waits while a fighter stands this close
		FlightSpeed = 40, -- studs/s: a knocked / ragdolled fighter this fast smashes what it flies through
		FlightRadius = 3.5,
		FlightCheck = 0.05, -- s between flight checks
		HitSpeed = 40, -- a launch at least this fast breaks things next to the victim
		HitRadius = 4,
		MaxPerImpact = 4, -- groups broken by one impact
		Chunks = { Low = 3, Medium = 6, High = 10 },
		ChunkLife = 1.6,
		Sound = 9118693444,
		Volume = 0.5,
	},
```
(If `VfxBudget.tier()` returns other names than Low, Medium and High, rename the `Chunks` keys to match.)

**Hooks:**
- **Server boot** (where `WorldService.start()` and `CombatService.start()` run): `require(Services.Breakables).start()`.
- **`src/client/Main.client.luau`:** `start("BreakFx", require(script.Parent.Vfx.BreakFx))` after CombatFx. Adjust the path to where Vfx modules are required.
- **`CombatService.luau`:**
  - Require `local Breakables = require(script.Parent.Breakables)`.
  - In `applyHit`, after `Net.WallPin.FireList(...)`, add `Breakables.impact(pinned.Position, Config.Breakables.HitRadius)`.
  - After `knock(victim, velocity, report.ragdoll, report.stun)`, add:
    ```lua
    		if velocity.Magnitude >= Config.Breakables.HitSpeed then
    			Breakables.impact(victimAt, Config.Breakables.HitRadius) -- launched hard next to a lamp / window
    		end
    ```
- **`Projectiles.luau`:**
  - Require `local Breakables = require(script.Parent.Parent.Services.Breakables)`.
  - In `splash` (§3), add as its first line: `Breakables.impact(at, radius)`.
  - Breakables are hit even with free aim off: move that line above the `Config.Aim.Free` guard.

**Studio check:**
1. Launch the Standing dummy into a shop window. The glass should shatter, chunks fly, and it should be back after 20 s.
2. Knock someone into a lamp. The lamp should fall and its light go out.
3. Shoot a hydrant.
4. On Low quality, check there are 3 chunks per break and that frame rate holds.

**Enterable shops with breakable walls (JJS holes):** the two south lot buildings are now hollow one-room shops, **CORNER MART** and **NOODLE BAR** (`Lot.shop`, `shopBuilding` in CityArena).
- **Building:** 16 studs tall, with a solid roof slab, so the rooftop and ramp still work.
- **Walls:** made of 4-stud breakable brick blocks, 108 per shop. There's a 12-stud door on the street side, plus a sign and an awning.
- **Inside:** a breakable counter and three shelves.
- **In play:** knocking someone into a wall pops out up to 4 blocks, so you can fight through the hole. The blocks come back after 20 s.
- **Preview:** `preview/meridian_shop.png` (Blender, with a 4-block hole punched beside the door).
- **Parts:** about 690 for the whole city. On Low quality, check frame rate in Studio.

---
## 7. Picker = power cards (heroes are power sets now)
Lead Dev: the characters on the select screen are "just to be chosen so people know what powers they're going to have." The picker already lists the 4 skills and the Surge. This adds the §5 variants under each skill, so players discover them, and says plainly that you keep your own avatar.

**`src/shared/Logic/PickerFlow.luau` line 25:**
- Change to `PickerFlow.HINT = "Pick your powers"`.
- Change `REMINDER` to `"Pick your powers · HEROES"`.
- **Update `tests/PickerFlow.spec.luau`** lines 25, 30 and 204 to the new text.

**`src/client/UI/CharacterSelect.luau`, in `refreshDetails`** (line 374):
- Replace the skills loop with:
```lua
		for index, move in hero.skills do
			table.insert(
				lines,
				`<font color="{GOLD_HEX}"><b>{index}</b></font>   {HeroCard.safeGlyph(move.glyph, move.name)}  {move.name}`
			)
			-- Playtest 2026-10-25: the TSB-style variants (MoveLookup.variant), so players know one key does more.
			if move.air then
				table.insert(lines, `<font transparency="0.35">        in the air: {move.air.name}</font>`)
			end
			if move.close then
				table.insert(lines, `<font transparency="0.35">        up close: {move.close.name}</font>`)
			end
		end
```
- Under the moves list, add one line (reuse the `statLine` style): `"You fight as your own avatar. The hero is your power set."`
- If the details panel overflows on phones (HudLayout.picker), drop that line on the phone layout first.

**The stage rig:** still `HeroLook.apply` with the hero's look. That's intended: it's the "power card" art. CRD's v45 hero looks v3 belong here.

---
## 8. City v2: superhero-city New York (Lead Dev, 2026-10-25 evening)
Lead Dev asked for "a avenger universe new york with the avenegers tower (no name on it) with buildings that break when made contact with like jjs".

**IP call (team rule: original only):** no Marvel names, logos or a recognisable copy of the Avengers Tower. Roblox removes Marvel look-alikes. Instead, an **original hero HQ** in the same spirit:
- a concrete podium
- three **stepped glass shafts** (New York setbacks, from the 1916 zoning; Playwright reference)
- four steel fins
- a crown band
- a lit **star lantern** on a mast (the Starshard motif)
- **no text on it**

All changes are in `src/server/Services/CityArena.luau` (this drop, updated):
- **`heroTower`** replaces the old Meridian tower and its sign. It reaches about 350 studs, and the shafts run back past the north wall.
- **`skyline`:** about 40 stepped decor skyscrapers (110–280 studs) behind the north and side walls. No collision, query or shadow. It makes the arena read as one block inside Manhattan.
- **Breakable building fronts (JJS):**
  - Every street building now has a **walk-in arcade on the ground floor** behind a **wall of breakable blocks**: 4 studs wide, rows of brick / glass / brick, 12 studs tall.
  - The upper floors sit on top; the core is set back 8 studs.
  - Slam someone into any building and they punch a hole into the arcade. Blocks come back after `Breakables.Respawn`.
  - The garages stay solid (`solid = true`) and keep the old breakable shop glass.
  - The two south lots are still the enterable shops.
- **Parts:** about 820 front blocks, so the city is about **1,600 parts** in total. **Check frame rate on Low quality and on a phone (A06).** If it's heavy, change the front blocks to 8 studs wide (`length / 8`), which halves the count.
- **Previews (Blender, built from the same numbers):**
  - `preview/meridian_v2_avenue.png` (street view down the avenue to the HQ)
  - `meridian_v2_aerial.png`
  - `meridian_v2_fronts.png`. The shop-front pattern in this one is a preview-only overlap: the Blender mock doesn't recess the core.
- **For Roblox Dev's `roblox-dev/city-breakables`:** replace its CityArena with this file. Map, Config and Breakables are unchanged.
