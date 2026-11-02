--!strict
-- R205 camera-follow (Lead Dev's v15 playtest: "my camera is stuck so my avatar just walks away from me").
-- Pure rules for the one place that decides CameraType and CameraSubject (owner: Controllers/CameraFollow).
-- FOV and shake are NOT here: SurgeCamera owns them (base FOV Config.Camera.BaseFov, restored exactly).
--
-- Why the camera got stuck (28dd3dc): the picker saved CameraType on open and wrote it back on close.
--   1. Roblox's camera is Fixed until the engine flips it to Custom some frames after the first character spawns,
--      and the picker opens on the first Profile, so it could save Fixed and later "restore" a parked camera.
--   2. While the camera is Scriptable the engine does NOT move CameraSubject to a new character's Humanoid. Every
--      PLAY on another hero (and a KO respawn behind the open picker) loads a new character, so the close put the
--      camera back to Custom still aimed at the destroyed Humanoid: it stays where it was, the avatar walks off.
-- The fix: nobody saves and restores a camera type. Holders (the picker) ask for a held camera; with no holder the
-- camera is always Custom on the current Humanoid, and the subject is re-pointed whenever it is not that Humanoid.
local Logic = {}

export type Kind = "Custom" | "Scriptable" | "Other"

export type Snapshot = {
	held: boolean, -- some holder (the picker showcase) wants a scripted camera
	cameraType: Kind, -- the live camera's type ("Other" = Fixed, Follow, Track, ...)
	hasHumanoid: boolean, -- the local character exists and has a Humanoid
	subjectIsHumanoid: boolean, -- CameraSubject is exactly that Humanoid
}

export type Plan = {
	subject: boolean, -- set CameraSubject to the current Humanoid (always before the type)
	cameraType: Kind?, -- the type to write, nil = leave it
}

function Logic.plan(s: Snapshot): Plan
	-- The subject is fixed even while held, so a respawn behind the picker can't leave a stale one for the close.
	local subject = s.hasHumanoid and not s.subjectIsHumanoid
	local want: Kind? = nil
	if s.held then
		want = "Scriptable"
	elseif s.hasHumanoid then
		want = "Custom" -- never a saved Fixed / Scriptable
	end
	return {
		subject = subject,
		cameraType = if want ~= nil and want ~= s.cameraType then want else nil,
	}
end

-- The follow state a playable (no holder) camera must end in.
function Logic.following(s: Snapshot): boolean
	return not s.held and s.hasHumanoid and s.cameraType == "Custom" and s.subjectIsHumanoid
end

-- Holder bookkeeping: a set of reasons, so two holders can't release each other.
export type Holds = { [string]: boolean }

function Logic.hold(holds: Holds, reason: string)
	holds[reason] = true
end

function Logic.release(holds: Holds, reason: string)
	holds[reason] = nil
end

function Logic.held(holds: Holds): boolean
	return next(holds) ~= nil
end

-- R206 (Lead Dev's Codex review of a4ff3de, non-blocking notes): the controller core, engine-free so the spec drives the
-- same code the client runs. Controllers/CameraFollow only wires Roblox signals and handles into it.
--   * A Humanoid that shows up late (after the old 5 s WaitForChild gave up) still gets the camera: the client calls
--     `humanoidAdded` from the character's ChildAdded for as long as that character is the current one.
--   * A replaced CurrentCamera while a holder is active is re-held and re-framed (`frame(camera, true)`).
--   * Race checks: after a release or a new character the core re-checks at +0.25 s and +1 s, and `warn`s (Studio)
--     if the camera still isn't following although a Humanoid exists.
-- Camera / Humanoid handles are opaque (`any`): the env reads and writes them, the core never touches FOV.
export type Frame = (camera: any, replaced: boolean) -> ()

export type Env = {
	camera: () -> any, -- workspace.CurrentCamera (nil while the engine swaps it)
	humanoid: () -> any, -- the CURRENT character's live Humanoid, or nil
	getType: (camera: any) -> Kind,
	setType: (camera: any, kind: Kind) -> (),
	getSubject: (camera: any) -> any,
	setSubject: (camera: any, humanoid: any) -> (),
	defer: (fn: () -> ()) -> (),
	delay: (seconds: number, fn: () -> ()) -> (),
	warn: (message: string) -> (),
}

export type Status = { held: boolean, cameraType: Kind?, hasHumanoid: boolean, following: boolean }

export type Core = {
	refresh: () -> (),
	hold: (reason: string, frame: Frame?) -> (),
	release: (reason: string) -> (),
	held: () -> boolean,
	characterAdded: () -> (),
	humanoidAdded: () -> (),
	cameraChanged: () -> (),
	propertyChanged: () -> (),
	status: () -> Status,
}

Logic.VerifyAfter = { 0.25, 1 } -- seconds; the last one warns if still not following

function Logic.core(env: Env): Core
	local holds: Holds = {}
	local frames: { [string]: Frame } = {}
	local lastCamera: any = env.camera()
	local core = {} :: Core

	local function snapshot(): (any, any, Snapshot?)
		local camera = env.camera()
		if camera == nil then
			return nil, nil, nil
		end
		local humanoid = env.humanoid()
		return camera,
			humanoid,
			{
				held = Logic.held(holds),
				cameraType = env.getType(camera),
				hasHumanoid = humanoid ~= nil,
				subjectIsHumanoid = humanoid ~= nil and env.getSubject(camera) == humanoid,
			}
	end

	function core.refresh()
		local camera, humanoid, s = snapshot()
		if s == nil then
			return
		end
		local plan = Logic.plan(s)
		if plan.subject and humanoid ~= nil then
			env.setSubject(camera, humanoid) -- before the type, so a Scriptable camera keeps it through a respawn
		end
		if plan.cameraType ~= nil then
			env.setType(camera, plan.cameraType)
		end
	end

	function core.status(): Status
		local _, _, s = snapshot()
		if s == nil then
			return { held = Logic.held(holds), cameraType = nil, hasHumanoid = env.humanoid() ~= nil, following = false }
		end
		return { held = s.held, cameraType = s.cameraType, hasHumanoid = s.hasHumanoid, following = Logic.following(s) }
	end

	local function verify()
		for index, seconds in Logic.VerifyAfter do
			env.delay(seconds, function()
				core.refresh()
				local status = core.status()
				if index == #Logic.VerifyAfter and not status.held and status.hasHumanoid and not status.following then
					env.warn(
						`CameraFollow: camera not following after {seconds} s ({status.cameraType or "no camera"})`
					)
				end
			end)
		end
	end

	local function reframe(replaced: boolean)
		local camera = env.camera()
		if camera == nil then
			return
		end
		local reasons = {}
		for reason in frames do
			table.insert(reasons, reason)
		end
		table.sort(reasons)
		for _, reason in reasons do
			frames[reason](camera, replaced)
		end
	end

	function core.hold(reason: string, frame: Frame?)
		Logic.hold(holds, reason)
		if frame then
			frames[reason] = frame
		else
			frames[reason] = nil
		end
		core.refresh()
		if frame then
			local camera = env.camera()
			if camera ~= nil then
				frame(camera, false)
			end
		end
	end

	function core.release(reason: string)
		Logic.release(holds, reason)
		frames[reason] = nil
		core.refresh()
		verify()
	end

	function core.held(): boolean
		return Logic.held(holds)
	end

	function core.characterAdded()
		core.refresh()
		env.defer(core.refresh)
		verify()
	end

	function core.humanoidAdded()
		core.refresh()
		env.defer(core.refresh)
	end

	function core.cameraChanged()
		local camera = env.camera()
		if camera == lastCamera then
			return
		end
		lastCamera = camera
		core.refresh()
		if camera ~= nil and Logic.held(holds) then
			reframe(true)
		end
		env.defer(core.refresh)
	end

	function core.propertyChanged()
		env.defer(core.refresh)
	end

	return core
end

-- v26 phone framing. Pure: the controller passes the viewport, touch and the place defaults; the plan says what the
-- player's zoom floor, the Humanoid's CameraOffset and the occlusion mode should be. Static values (no motion), so
-- Reduced Motion and the Low tier need no special case; FOV is never part of it (SurgeCamera owns FOV).
export type FrameFeet = { FeetBelowRoot: number, FocusAboveRoot: number, Margin: number, MinOffsetY: number }
export type PhoneConfig = {
	MaxShortSide: number,
	MinZoom: number,
	ShoulderOffset: { number },
	Invisicam: boolean,
	FrameFeet: FrameFeet?,
}
export type Framing = {
	phone: boolean,
	minZoom: number, -- Player.CameraMinZoomDistance
	offset: { number }, -- Humanoid.CameraOffset {x, y, z}
	invisicam: boolean, -- Player.DevCameraOcclusionMode = Invisicam (else the place default)
}

function Logic.isPhoneLandscape(width: number, height: number, touch: boolean, cfg: PhoneConfig): boolean
	return touch and width > height and height > 0 and height <= cfg.MaxShortSide
end

-- codex/release-fixes-r1 (release test 5.2): on phones the Surge bar and hotbar covered the hero's legs. The bottom
-- HUD stack starts at `stackTop` px (HudLayout.hud bars.y); the feet sit (FocusAboveRoot + offsetY + FeetBelowRoot)
-- studs below the camera focus, which at zoom Z and vertical FOV f lands at screen fraction
-- 0.5 + (drop / Z) / tan(f / 2) / 2 (level pitch). Pick the highest CameraOffset.Y (never above the shoulder value,
-- never under MinOffsetY) that keeps the feet Margin px above the stack at the closest zoom (MinZoom); zooming out
-- only raises them further. FOV is read, never written (SurgeCamera owns it).
function Logic.feetFraction(offsetY: number, zoom: number, fovDeg: number, feet: FrameFeet): number
	local drop = feet.FocusAboveRoot + offsetY + feet.FeetBelowRoot
	return 0.5 + (drop / zoom) / math.tan(math.rad(fovDeg) / 2) / 2
end

function Logic.phoneOffsetY(height: number, stackTop: number?, fovDeg: number?, cfg: PhoneConfig): number
	local shoulder = cfg.ShoulderOffset[2]
	local feet = cfg.FrameFeet
	if not feet or not stackTop or not fovDeg or height <= 0 then
		return shoulder
	end
	local f = math.clamp((stackTop - feet.Margin) / height, 0.5, 1)
	local allowedDrop = cfg.MinZoom * math.tan(math.rad(fovDeg) / 2) * (2 * f - 1)
	local y = allowedDrop - feet.FocusAboveRoot - feet.FeetBelowRoot
	return math.clamp(math.floor(y * 100) / 100, feet.MinOffsetY, shoulder)
end

function Logic.framing(
	width: number,
	height: number,
	touch: boolean,
	defaultMinZoom: number,
	cfg: PhoneConfig,
	stackTop: number?,
	fovDeg: number?
): Framing
	if Logic.isPhoneLandscape(width, height, touch, cfg) then
		return {
			phone = true,
			minZoom = math.max(defaultMinZoom, cfg.MinZoom),
			offset = { cfg.ShoulderOffset[1], Logic.phoneOffsetY(height, stackTop, fovDeg, cfg), cfg.ShoulderOffset[3] },
			invisicam = cfg.Invisicam,
		}
	end
	return { phone = false, minZoom = defaultMinZoom, offset = { 0, 0, 0 }, invisicam = false }
end

return Logic
