--!strict
-- The Surge camera (R177, Lead Dev's Codex surge-camera drop + Claude's R171 §2d), the pure half. One owner
-- (Controllers/SurgeCamera) writes FieldOfView = BaseFov + offset(t) while a Surge cinematic plays; tests run here.
--   * The base is Config.Camera.BaseFov, never the camera's current FOV (the old CombatFx tween captured a
--     mid-tween FOV, so overlapping Surges drifted). Every end path writes the base back exactly.
--   * A generation token per play: a duplicate start while one plays is ignored (no queue, no restart), a cancel
--     (death, respawn, hero change, camera replaced, picker opened, Reduced Effects on) bumps the generation so
--     stale callbacks do nothing, and a frame that arrives after the last beat returns the base.
--   * Reduced Effects: no FOV change and no shake. Low tier and Reduced Shake: half amplitude, no shake.
local SurgeCameraLogic = {}

export type Beat = { number }
export type SurgeConfig = {
	Beats: { Beat },
	RevealAt: number,
	RevealShake: number,
	LowScale: number,
	ReducedShakeScale: number,
}

export type Channel = { gen: number, startedAt: number? }

export type Settings = { tier: string, reducedEffects: boolean, reducedShake: boolean }

local function smoothstep(x: number): number
	local t = math.clamp(x, 0, 1)
	return t * t * (3 - 2 * t)
end

function SurgeCameraLogic.total(beats: { Beat }): number
	local last = beats[#beats]
	return if last then last[2] else 0
end

-- FOV offset in degrees `elapsed` seconds into the cinematic; exactly 0 before it starts and from the end on.
function SurgeCameraLogic.offsetAt(beats: { Beat }, elapsed: number): number
	if elapsed <= 0 or elapsed >= SurgeCameraLogic.total(beats) then
		return 0
	end
	for _, beat in beats do
		local from, to = beat[1], beat[2]
		if elapsed < to then
			local alpha = if to > from then (elapsed - from) / (to - from) else 1
			return beat[3] + (beat[4] - beat[3]) * smoothstep(alpha)
		end
	end
	return 0
end

-- 0 = the camera never moves (Reduced Effects); 0.5 on Low or Reduced Shake; 1 otherwise.
function SurgeCameraLogic.amplitude(settings: Settings, config: SurgeConfig): number
	if settings.reducedEffects then
		return 0
	end
	local amp = 1
	if settings.tier == "Low" then
		amp *= config.LowScale
	end
	if settings.reducedShake then
		amp *= config.ReducedShakeScale
	end
	return amp
end

-- Degrees of reveal rotation (capped at the drop's 0.6°); 0 on Low, Reduced Shake or Reduced Effects.
function SurgeCameraLogic.revealShake(settings: Settings, config: SurgeConfig): number
	if settings.reducedEffects or settings.reducedShake or settings.tier == "Low" then
		return 0
	end
	return math.clamp(config.RevealShake, 0, 0.6)
end

function SurgeCameraLogic.newChannel(): Channel
	return { gen = 0, startedAt = nil }
end

function SurgeCameraLogic.active(channel: Channel): boolean
	return channel.startedAt ~= nil
end

-- The new generation, or nil when a cinematic is already playing (duplicate notification: ignored).
function SurgeCameraLogic.start(channel: Channel, now: number): number?
	if channel.startedAt ~= nil then
		return nil
	end
	channel.gen += 1
	channel.startedAt = now
	return channel.gen
end

function SurgeCameraLogic.isCurrent(channel: Channel, gen: number): boolean
	return channel.startedAt ~= nil and channel.gen == gen
end

-- The FOV to write this frame and whether the cinematic is over (then the channel is idle and fov == base).
function SurgeCameraLogic.sample(
	channel: Channel,
	now: number,
	base: number,
	amplitude: number,
	config: SurgeConfig
): (number, boolean)
	local startedAt = channel.startedAt
	if startedAt == nil then
		return base, true
	end
	local elapsed = now - startedAt
	if elapsed >= SurgeCameraLogic.total(config.Beats) then
		channel.startedAt = nil
		return base, true
	end
	return base + SurgeCameraLogic.offsetAt(config.Beats, elapsed) * amplitude, false
end

-- Stops the cinematic; true when one was playing (the owner then writes the base back).
function SurgeCameraLogic.cancel(channel: Channel): boolean
	if channel.startedAt == nil then
		return false
	end
	channel.startedAt = nil
	channel.gen += 1
	return true
end

return SurgeCameraLogic
