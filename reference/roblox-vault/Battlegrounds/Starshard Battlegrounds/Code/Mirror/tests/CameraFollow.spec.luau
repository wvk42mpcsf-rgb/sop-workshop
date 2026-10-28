-- R205 camera-follow (Lead Dev's v15 playtest: the camera stayed put and the avatar walked away from it).
-- A fake engine camera with the two Roblox behaviours that caused it (a fresh camera is Fixed until the engine
-- flips it to Custom after the first spawn; a Scriptable camera does NOT take the new Humanoid as its subject on a
-- respawn), driven through the picker's real paths: join, PLAY another hero, BACK, re-pick, KO respawn and Surge.
-- Rules: Shared/Logic/CameraFollowLogic; owner: Controllers/CameraFollow (the only CameraType / CameraSubject writer).
local fs = require("@lune/fs")

local Config = require("../src/shared/Config")
local Logic = require("../src/shared/Logic/CameraFollowLogic")
local Surge = require("../src/shared/Logic/SurgeCameraLogic")
local expect = require("./lib/expect")

local BASE = Config.Camera.BaseFov
local cases = {}

type Humanoid = { id: number, alive: boolean }
type Cam = { id: number, cameraType: string, subject: Humanoid?, fov: number, cframe: string }
type Engine = {
	cam: Cam?, -- workspace.CurrentCamera
	cameraType: string, -- mirrors of the current camera (read-only for the cases; see sync)
	subject: Humanoid?,
	fov: number,
	humanoid: Humanoid?, -- the current character's Humanoid (nil while it hasn't loaded)
	nextId: number,
	fovWrites: number,
	now: number,
	timers: { { at: number, seq: number, fn: () -> () } },
	seq: number,
	warnings: { string },
}

local function newCam(id: number): Cam
	return { id = id, cameraType = "Fixed", subject = nil, fov = BASE, cframe = "default" }
end

local function engine(): Engine
	local e: Engine = {
		cam = newCam(1),
		cameraType = "Fixed",
		subject = nil,
		fov = BASE,
		humanoid = nil,
		nextId = 0,
		fovWrites = 0,
		now = 0,
		timers = {},
		seq = 0,
		warnings = {},
	}
	return e
end

-- The cases read e.cameraType / e.subject / e.fov; these keep them in step with the live camera.
local function sync(e: Engine)
	local c = e.cam
	if c then
		e.cameraType, e.subject, e.fov = c.cameraType, c.subject, c.fov
	end
end

local function push(e: Engine)
	local c = e.cam
	if c then
		c.cameraType, c.subject, c.fov = e.cameraType, e.subject, e.fov
	end
end

-- task.defer / task.delay on a fake clock: `run(e, seconds)` fires everything due, in order.
local function schedule(e: Engine, at: number, fn: () -> ())
	e.seq += 1
	table.insert(e.timers, { at = at, seq = e.seq, fn = fn })
end

local function run(e: Engine, seconds: number?)
	local stop = e.now + (seconds or 0)
	while true do
		table.sort(e.timers, function(a, b)
			return if a.at == b.at then a.seq < b.seq else a.at < b.at
		end)
		local nextTimer = e.timers[1]
		if not nextTimer or nextTimer.at > stop then
			break
		end
		table.remove(e.timers, 1)
		e.now = math.max(e.now, nextTimer.at)
		push(e)
		nextTimer.fn()
		sync(e)
	end
	e.now = stop
end

-- LoadCharacterAsync on the client side: the old character (and Humanoid) is destroyed, a new one appears, and the
-- engine re-subjects the camera only when it is not Scriptable (devforum-confirmed engine behaviour).
local function spawn(e: Engine)
	if e.humanoid then
		e.humanoid.alive = false
	end
	e.nextId += 1
	local h = { id = e.nextId, alive = true }
	e.humanoid = h
	if e.cameraType ~= "Scriptable" then
		e.subject = h
	end
	push(e)
end

-- The engine's late first-spawn flip (a fresh Fixed camera becomes Custom some frames after the first spawn).
local function engineFlip(e: Engine)
	if e.cameraType == "Fixed" then
		e.cameraType = "Custom"
	end
	push(e)
end

local function kind(t: string): Logic.Kind
	return if t == "Custom" or t == "Scriptable" then t :: Logic.Kind else "Other"
end

-- The REAL controller core (Shared/Logic/CameraFollowLogic.core, the same code Controllers/CameraFollow runs),
-- wired to the fake engine. open/close mirror CharacterSelect: hold with a frame callback, release, write base FOV.
local function newFollow(e: Engine)
	local core = Logic.core({
		camera = function(): any
			return e.cam
		end,
		humanoid = function(): any
			local h = e.humanoid
			return if h and h.alive then h else nil
		end,
		getType = function(c: any): Logic.Kind
			return kind((c :: Cam).cameraType)
		end,
		setType = function(c: any, want: Logic.Kind)
			(c :: Cam).cameraType = want
			sync(e)
		end,
		getSubject = function(c: any): any
			return (c :: Cam).subject
		end,
		setSubject = function(c: any, h: any)
			(c :: Cam).subject = h
			sync(e)
		end,
		defer = function(fn: () -> ())
			schedule(e, e.now, fn)
		end,
		delay = function(seconds: number, fn: () -> ())
			schedule(e, e.now + seconds, fn)
		end,
		warn = function(message: string)
			table.insert(e.warnings, message)
		end,
	})
	local self = { core = core, frames = 0, replacedFrames = 0 }
	function self.refresh()
		push(e)
		core.propertyChanged()
		run(e)
	end
	function self.open()
		push(e)
		core.hold("picker", function(c: any, replaced: boolean)
			local cam = c :: Cam
			cam.cframe = "stage"
			cam.fov = 50 -- the picker's showcase zoom (tween or snap)
			self.frames += 1
			if replaced then
				self.replacedFrames += 1
			end
			sync(e)
		end)
		sync(e)
	end
	function self.close()
		push(e)
		core.release("picker")
		local cam = e.cam
		if cam then
			cam.fov = BASE -- CharacterSelect's close: the CURRENT camera back to base
		end
		e.fovWrites += 1
		sync(e)
		run(e)
	end
	-- CharacterAdded with the Humanoid already there (the usual case).
	function self.respawn()
		spawn(e)
		core.characterAdded()
		run(e)
	end
	-- CharacterAdded first, the Humanoid `late` seconds later (ChildAdded on the current character).
	function self.respawnLate(late: number)
		if e.humanoid then
			e.humanoid.alive = false
		end
		e.humanoid = nil
		core.characterAdded()
		run(e, late)
		e.nextId += 1
		local h = { id = e.nextId, alive = true }
		e.humanoid = h
		if e.cameraType ~= "Scriptable" then
			e.subject = h
			push(e)
		end
		core.humanoidAdded()
		run(e)
	end
	-- workspace.CurrentCamera replaced by a fresh Fixed camera (the engine or a stray script).
	function self.replaceCamera()
		e.nextId += 1
		e.cam = newCam(100 + e.nextId)
		sync(e)
		core.cameraChanged()
		run(e)
	end
	return self
end

-- 28dd3dc's picker: save CameraType on open, write it back on close; nothing re-subjects the camera.
local function oldPicker(e: Engine)
	local saved: string? = nil
	local self = {}
	function self.open()
		saved = e.cameraType
		e.cameraType = "Scriptable"
		e.fov = 50
	end
	function self.close()
		if saved then
			e.cameraType = saved
			e.fov = BASE
			saved = nil
		end
	end
	function self.respawn()
		spawn(e)
	end
	return self
end

local function follows(e: Engine): boolean
	return e.cameraType == "Custom" and e.humanoid ~= nil and e.humanoid.alive and e.subject == e.humanoid
end

local function describe(e: Engine): string
	local s = e.subject
	return `type {e.cameraType}, subject {if s then s.id else "nil"} (alive {if s then tostring(s.alive) else "-"}), `
		.. `humanoid {if e.humanoid then e.humanoid.id else "nil"}`
end

-- Lead Dev's v15 path: join (first spawn, picker greets), PLAY another hero (server reloads the character), close.
local function joinAndPickAnother(e: Engine, p: any)
	p.respawn() -- DataService.loaded -> HeroService.spawn
	p.open() -- first Profile -> the showcase (the engine has not flipped Fixed -> Custom yet)
	engineFlip(e) -- the engine's late flip happens behind the picker
	if p.refresh then
		p.refresh() -- CameraFollow's CameraType watcher
	end
	p.respawn() -- PLAY on another hero: LoadCharacterAsync while the camera is Scriptable
	p.close() -- HeroSelected Ok closes the picker
end

cases["repro: 28dd3dc's save/restore leaves the camera off the avatar after join + PLAY (the v15 bug)"] = function()
	local e = engine()
	joinAndPickAnother(e, oldPicker(e))
	expect.equal(follows(e), false, "the old flow should reproduce the stuck camera")
	-- Both causes show up: a saved Fixed type and a subject still on the destroyed Humanoid.
	expect.equal(e.cameraType, "Fixed")
	expect.truthy(e.subject ~= nil and not (e.subject :: Humanoid).alive, describe(e))
end

cases["repro: even with a Custom saved type, a PLAY behind a Scriptable picker strands the subject"] = function()
	local e = engine()
	local p = oldPicker(e)
	p.respawn()
	engineFlip(e)
	p.open()
	p.respawn()
	p.close()
	expect.equal(e.cameraType, "Custom")
	expect.equal(follows(e), false, "subject is the destroyed Humanoid")
end

cases["join + PLAY another hero: the camera follows the new avatar after the picker closes"] = function()
	local e = engine()
	joinAndPickAnother(e, newFollow(e))
	expect.truthy(follows(e), describe(e))
	expect.equal(e.fov, BASE)
end

cases["join before the first spawn: the picker never captures the engine's Fixed camera"] = function()
	local e = engine()
	local f = newFollow(e)
	f.open() -- first Profile arrives before the character
	expect.equal(e.cameraType, "Scriptable")
	f.respawn()
	expect.equal(e.cameraType, "Scriptable", "the showcase stays scripted while open")
	expect.truthy(e.subject == e.humanoid, "but the subject already tracks the new Humanoid")
	f.close()
	expect.truthy(follows(e), describe(e))
end

cases["BACK without picking (no respawn): Custom on the same Humanoid, FOV exactly 70"] = function()
	local e = engine()
	local f = newFollow(e)
	f.respawn()
	engineFlip(e)
	f.open()
	f.close()
	expect.truthy(follows(e), describe(e))
	expect.equal(e.fov, 70)
end

cases["re-pick: open/PLAY/close three times with and without a reload keeps following"] = function()
	local e = engine()
	local f = newFollow(e)
	f.respawn()
	for round = 1, 3 do
		f.open()
		if round ~= 2 then
			f.respawn() -- another hero; round 2 picks the current hero (the server's no-op Ok)
		end
		f.close()
		expect.truthy(follows(e), `round {round}: {describe(e)}`)
	end
end

cases["respawn: a KO respawn with the picker closed, and one behind the open picker, both follow"] = function()
	local e = engine()
	local f = newFollow(e)
	f.respawn()
	engineFlip(e)
	f.respawn() -- KO -> HeroService.spawn, picker closed
	expect.truthy(follows(e), describe(e))
	f.open()
	f.respawn() -- KO'd while browsing
	f.close()
	expect.truthy(follows(e), describe(e))
end

cases["outside writes: a stray Scriptable / Fixed or a stale subject with no holder is put back"] = function()
	local e = engine()
	local f = newFollow(e)
	f.respawn()
	for _, stray in { "Scriptable", "Fixed" } do
		e.cameraType = stray
		f.refresh() -- the CameraType watcher
		expect.truthy(follows(e), `{stray}: {describe(e)}`)
	end
	e.subject = { id = -1, alive = false }
	f.refresh()
	expect.truthy(follows(e), describe(e))
end

cases["plan: converges (a second refresh writes nothing) and only holders get Scriptable"] = function()
	local p = Logic.plan({ held = false, cameraType = "Custom", hasHumanoid = true, subjectIsHumanoid = true })
	expect.equal(p.subject, false)
	expect.equal(p.cameraType, nil)
	p = Logic.plan({ held = true, cameraType = "Scriptable", hasHumanoid = true, subjectIsHumanoid = true })
	expect.equal(p.cameraType, nil)
	p = Logic.plan({ held = false, cameraType = "Other", hasHumanoid = false, subjectIsHumanoid = false })
	expect.equal(p.cameraType, nil, "no Humanoid yet: leave the engine's camera alone")
	expect.equal(p.subject, false)
	local holds: Logic.Holds = {}
	Logic.hold(holds, "picker")
	Logic.hold(holds, "other")
	Logic.release(holds, "picker")
	expect.equal(Logic.held(holds), true, "one holder can't release another")
	Logic.release(holds, "other")
	expect.equal(Logic.held(holds), false)
end

cases["Surge: SurgeCamera still owns FOV; a Surge cut off by the picker ends on base 70, follow writes no FOV"] = function()
	local e = engine()
	local f = newFollow(e)
	f.respawn()
	engineFlip(e)
	local channel = Surge.newChannel()
	expect.truthy(Surge.start(channel, 0) ~= nil, "surge starts")
	e.fov = Surge.sample(channel, 0.4, BASE, 1, Config.Camera.Surge :: Surge.SurgeConfig)
	expect.truthy(e.fov ~= BASE, "mid-Surge FOV is offset")
	local before = e.fov
	f.refresh() -- a follow refresh during the Surge touches no FOV
	expect.equal(e.fov, before)
	expect.truthy(follows(e), "the Surge never takes the camera off the avatar")
	-- The picker opening cancels the Surge (SurgeCamera's selectOpen hook) and writes the base back.
	expect.truthy(Surge.cancel(channel), "cancel")
	e.fov = BASE
	f.open()
	f.close()
	expect.equal(e.fov, 70)
	expect.truthy(follows(e), describe(e))
end

-- R206 race checks (Lead Dev's Codex review notes on a4ff3de).
cases["race: a Humanoid that arrives 6 s late (after the old 5 s WaitForChild gave up) still gets the camera"] = function()
	local e = engine()
	local f = newFollow(e)
	f.respawn()
	engineFlip(e)
	f.respawnLate(6)
	expect.truthy(follows(e), describe(e))
	f.open()
	f.respawnLate(6) -- and behind the open picker
	expect.equal(e.cameraType, "Scriptable")
	expect.truthy(e.subject == e.humanoid, "subject tracks the late Humanoid while held")
	f.close()
	expect.truthy(follows(e), describe(e))
	expect.equal(#e.warnings, 0, table.concat(e.warnings, "; "))
end

cases["race: an obsolete character's late Humanoid never wins over the newest one"] = function()
	local e = engine()
	local f = newFollow(e)
	f.respawn()
	engineFlip(e)
	f.respawn()
	local newest = e.humanoid
	-- The previous character's ChildAdded fires late: the client ignores it (player.Character ~= that character),
	-- and even a stray humanoidAdded call only reads the current character.
	f.core.humanoidAdded()
	run(e)
	expect.truthy(e.subject == newest, describe(e))
	expect.truthy(follows(e), describe(e))
end

cases["race: CurrentCamera replaced while the picker is open is re-held, re-framed (snap), then follows on close"] = function()
	local e = engine()
	local f = newFollow(e)
	f.respawn()
	engineFlip(e)
	f.open()
	expect.equal(f.frames, 1)
	f.replaceCamera()
	expect.equal(e.cameraType, "Scriptable", "the fresh camera is held too")
	expect.equal((e.cam :: Cam).cframe, "stage", "and framed on the stage")
	expect.equal(e.fov, 50)
	expect.equal(f.replacedFrames, 1)
	expect.truthy(e.subject == e.humanoid, "subject set on the new camera")
	f.respawn() -- PLAY another hero on the replaced camera
	f.close()
	expect.truthy(follows(e), describe(e))
	expect.equal(e.fov, 70)
end

cases["race: CurrentCamera replaced with no holder follows at once; no reframe"] = function()
	local e = engine()
	local f = newFollow(e)
	f.respawn()
	engineFlip(e)
	f.replaceCamera()
	expect.truthy(follows(e), describe(e))
	expect.equal(f.frames, 0)
	expect.equal(e.fov, 70)
end

cases["race: BACK 0.1 s after opening, and a stray Fixed write right after release, converge to follow + 70"] = function()
	local e = engine()
	local f = newFollow(e)
	f.respawn()
	engineFlip(e)
	f.open()
	run(e, 0.1)
	f.close()
	expect.truthy(follows(e), describe(e))
	expect.equal(e.fov, 70)
	-- Something writes Fixed after the close without a property signal reaching us: the +0.25 s check fixes it.
	local cam = e.cam :: Cam
	cam.cameraType = "Fixed"
	sync(e)
	run(e, 0.3)
	expect.truthy(follows(e), describe(e))
	run(e, 1)
	expect.equal(#e.warnings, 0, table.concat(e.warnings, "; "))
end

cases["race: the +1 s check warns (Studio) if it truly can't follow, and stays quiet while held"] = function()
	local e = engine()
	local warned: { string } = {}
	local core = Logic.core({
		camera = function(): any
			return e.cam
		end,
		humanoid = function(): any
			return { id = 99, alive = true } -- a Humanoid the env never accepts as the subject
		end,
		getType = function(): Logic.Kind
			return "Other"
		end,
		setType = function() end, -- a broken camera that ignores writes
		getSubject = function(): any
			return nil
		end,
		setSubject = function() end,
		defer = function(fn: () -> ())
			schedule(e, e.now, fn)
		end,
		delay = function(seconds: number, fn: () -> ())
			schedule(e, e.now + seconds, fn)
		end,
		warn = function(message: string)
			table.insert(warned, message)
		end,
	})
	core.hold("picker")
	core.characterAdded()
	run(e, 2)
	expect.equal(#warned, 0, "held: no warning")
	core.release("picker")
	run(e, 2)
	expect.equal(#warned, 1, "one warning after release")
end

cases["race: ten picker swaps with reloads, late Humanoids and a camera swap all end following on 70"] = function()
	local e = engine()
	local f = newFollow(e)
	f.respawn()
	engineFlip(e)
	for round = 1, 10 do
		f.open()
		if round % 3 == 0 then
			f.respawnLate(0.5 * round)
		elseif round % 3 == 1 then
			f.respawn()
		end
		if round == 7 then
			f.replaceCamera()
		end
		f.close()
		expect.truthy(follows(e), `round {round}: {describe(e)}`)
		expect.equal(e.fov, 70)
	end
	run(e, 2)
	expect.equal(#e.warnings, 0, table.concat(e.warnings, "; "))
end

-- Static audit: CameraFollow is the only CameraType / CameraSubject writer in src/client, and the picker no
-- longer saves a type to write back (both are true on this branch and false on 28dd3dc).
cases["audit: only Controllers/CameraFollow writes CameraType / CameraSubject; the picker saves no type"] = function()
	local offenders = {}
	local function walk(dir: string)
		for _, name in fs.readDir(dir) do
			local path = `{dir}/{name}`
			if fs.isDir(path) then
				walk(path)
			elseif
				string.match(name, "%.luau$") and not string.find(path, "Controllers/CameraFollow.luau", 1, true)
			then
				local source = fs.readFile(path)
				if string.find(source, "%.CameraType%s*=[^=]") or string.find(source, "%.CameraSubject%s*=[^=]") then
					table.insert(offenders, path)
				end
			end
		end
	end
	walk("src")
	expect.equal(table.concat(offenders, ", "), "", "CameraType / CameraSubject writers outside CameraFollow")
	local picker = fs.readFile("src/client/UI/CharacterSelect.luau")
	expect.equal(string.find(picker, "savedCamera", 1, true), nil, "the picker must not save/restore CameraType")
	expect.truthy(string.find(picker, 'CameraFollow.hold("picker"', 1, true), "the picker holds via CameraFollow")
	expect.truthy(string.find(picker, 'CameraFollow.release("picker")', 1, true), "and releases via CameraFollow")
	expect.truthy(
		string.find(picker, 'CameraFollow.hold("picker", function', 1, true),
		"the picker frames via the owner"
	)
	-- ui-camera-integration: ui-polish's Reduced Motion snap lives inside the owner's frame callback (and the picker
	-- writes FOV only on the held camera or the base FOV on close).
	local frameAt = string.find(picker, 'CameraFollow.hold("picker", function', 1, true) or 0
	local snapAt = string.find(
		picker,
		'if MotionPolicy.pickerZoom(VfxBudget.motionPrefs(), replaced) == "snap" then',
		1,
		true
	) or 0
	local releaseAt = string.find(picker, 'CameraFollow.release("picker")', 1, true) or 0
	expect.truthy(
		frameAt > 0 and snapAt > frameAt and snapAt < releaseAt,
		"the Reduced Motion snap runs in the hold frame"
	)
	expect.equal(string.find(picker, "camera%.CameraType"), nil)
	for _, path in { "src/client/Controllers/CameraFollow.luau", "src/shared/Logic/CameraFollowLogic.luau" } do
		expect.equal(string.find(fs.readFile(path), "FieldOfView%s*=[^=]"), nil, `{path} must not write FOV`)
	end
	local controller = fs.readFile("src/client/Controllers/CameraFollow.luau")
	expect.equal(string.find(controller, ":WaitForChild(", 1, true), nil, "no WaitForChild timeout for the Humanoid")
	local main = fs.readFile("src/client/Main.client.luau")
	expect.truthy(string.find(main, 'start("CameraFollow", CameraFollow)', 1, true), "Main starts CameraFollow")
end

-- v26 phone framing (Lead Dev's v23 shot 08: on a phone the camera pulled in until it sat inside the hero's head).
local PHONE = Config.Camera.Phone

cases["phone framing: phone landscape gets the 11 stud floor, the shoulder offset and Invisicam"] = function()
	expect.truthy(PHONE.MinZoom >= 10 and PHONE.MinZoom <= 12, "floor in Cozmo's 10-12 stud range")
	for _, size in { { 736, 414 }, { 844, 390 }, { 932, 430 }, { 667, 375 }, { 800, 360 } } do
		local f = Logic.framing(size[1], size[2], true, 6, PHONE)
		expect.truthy(f.phone, `{size[1]}x{size[2]} is a phone`)
		expect.equal(f.minZoom, 11)
		expect.equal(f.offset[1], 1.5)
		expect.equal(f.offset[2], 1.5)
		expect.equal(f.offset[3], 0)
		expect.truthy(f.invisicam, "walls fade instead of pulling the camera in")
	end
	-- a place floor already above the phone floor is kept
	expect.equal(Logic.framing(736, 414, true, 14, PHONE).minZoom, 14)
end

cases["phone framing: desktop, tablets and portrait keep the place defaults"] = function()
	for _, c in
		{
			{ 1920, 1080, false },
			{ 736, 414, false }, -- small desktop window, no touch
			{ 1280, 720, true }, -- tablet / big touch screen
			{ 1024, 768, true },
			{ 414, 736, true }, -- portrait phone
		}
	do
		local f = Logic.framing(c[1], c[2], c[3], 6, PHONE)
		expect.truthy(not f.phone, `{c[1]}x{c[2]} touch={c[3]} is not phone landscape`)
		expect.equal(f.minZoom, 6)
		expect.equal(f.offset[1] + f.offset[2] + f.offset[3], 0)
		expect.truthy(not f.invisicam)
	end
end

cases["phone framing: the floor keeps the camera out of the head at base FOV"] = function()
	-- the follow camera sits at least MinZoom from the focus; the head (2 studs) plus the shoulder offset stays far
	-- outside it, and the framing never carries an FOV (SurgeCamera keeps Config.Camera.BaseFov exactly).
	local f = Logic.framing(844, 390, true, 6, PHONE)
	local offset = math.sqrt(f.offset[1] ^ 2 + f.offset[2] ^ 2 + f.offset[3] ^ 2)
	expect.truthy(f.minZoom - offset > 2 * 2, "camera clears the head with margin")
	expect.equal((f :: any).fov, nil)
	expect.equal(Config.Camera.BaseFov, 70)
	local controller = fs.readFile("src/client/Controllers/CameraFollow.luau")
	expect.truthy(string.find(controller, "Logic.framing(", 1, true), "the controller applies the pure plan")
	expect.truthy(string.find(controller, "defaultMinZoom", 1, true), "and restores the place floor off phone")
	expect.equal(string.find(controller, "CFrame%s*=[^=]"), nil, "CameraFollow still never writes the camera CFrame")
end

cases["phone framing: the occlusion mode is server-owned (a LocalScript write errors in Studio)"] = function()
	local controller = fs.readFile("src/client/Controllers/CameraFollow.luau")
	expect.equal(string.find(controller, "DevCameraOcclusionMode%s*=[^=]"), nil, "the client never writes it")
	expect.truthy(string.find(controller, "Net.SetCameraFraming.Fire(", 1, true), "the client asks the server")
	local service = fs.readFile("src/server/Services/CameraService.luau")
	expect.truthy(string.find(service, "Net.SetCameraFraming.On(", 1, true))
	expect.truthy(string.find(service, "StarterPlayer.DevCameraOcclusionMode", 1, true), "false restores the default")
	expect.truthy(string.find(service, 'typeof(invisicam) ~= "boolean"', 1, true), "bad payloads are ignored")
	local main = fs.readFile("src/server/Main.server.luau")
	expect.truthy(string.find(main, 'start("CameraService", CameraService)', 1, true), "the service boots")
	local schema = fs.readFile("net/game.blink")
	expect.truthy(string.find(schema, "event SetCameraFraming", 1, true))
end

-- codex/release-fixes-r1 (release test 5.2): on phones the Surge bar and hotbar covered the hero's legs. With the
-- real HUD stack top the phone CameraOffset drops just enough that the projected feet clear the bars at the closest
-- zoom (and so at every zoom), on every phone size; FOV stays BaseFov (read, never written).
cases["phone framing: the hero's feet clear the Surge bar and hotbar on phones"] = function()
	local HudLayout = require("../src/shared/Logic/HudLayout")
	local feet = PHONE.FrameFeet :: Logic.FrameFeet
	local fov = Config.Camera.BaseFov
	for _, size in
		{
			{ 568, 300 },
			{ 568, 320 },
			{ 667, 375 },
			{ 706, 339 },
			{ 736, 414 },
			{ 800, 360 },
			{ 844, 320 },
			{ 844, 390 },
			{ 932, 430 },
		}
	do
		local label = `{size[1]}x{size[2]}`
		local hud = HudLayout.hud(size[1], size[2], true, Config.Ui.MinTouch)
		local f = Logic.framing(size[1], size[2], true, 6, PHONE, hud.bars.y, fov)
		expect.truthy(f.phone, label)
		local y = f.offset[2]
		expect.truthy(y <= PHONE.ShoulderOffset[2] and y >= feet.MinOffsetY, `{label}: offset in range ({y})`)
		for _, zoom in { f.minZoom, 12.5, 16, 24 } do
			local feetPx = Logic.feetFraction(y, zoom, fov, feet) * size[2]
			expect.truthy(
				feetPx <= hud.bars.y - feet.Margin + 0.5,
				`{label} zoom {zoom}: feet {feetPx} above bars {hud.bars.y}`
			)
		end
		-- the head stays on screen and the camera still clears it
		local headPx = (0.5 - ((2.5 - (feet.FocusAboveRoot + y)) / f.minZoom) / math.tan(math.rad(fov) / 2) / 2)
			* size[2]
		expect.truthy(headPx > hud.topRow.y + hud.topRow.h, `{label}: head below the top row ({headPx})`)
		expect.equal(f.offset[1], 1.5)
	end
	-- the old shoulder offset really put the feet under the bars on the SE (the bug this fixes)
	local se = HudLayout.hud(568, 300, true, Config.Ui.MinTouch)
	expect.truthy(Logic.feetFraction(1.5, 11, fov, feet) * 300 > se.bars.y, "v34 offset covered the legs on the SE")
	-- without a stack top (old callers) the plan keeps the shoulder value; non-phones are untouched
	expect.equal(Logic.framing(844, 390, true, 6, PHONE).offset[2], 1.5)
	expect.equal(Logic.framing(1920, 1080, false, 6, PHONE, 900, fov).offset[2], 0)
	local controller = fs.readFile("src/client/Controllers/CameraFollow.luau")
	expect.truthy(string.find(controller, "bars.y", 1, true), "the controller passes the HUD stack top")
end

return cases
