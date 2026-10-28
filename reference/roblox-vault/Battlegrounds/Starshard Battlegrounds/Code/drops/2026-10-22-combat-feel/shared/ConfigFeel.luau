-- Standalone drop wrapper for the Config.Feel snippet.
local Config = {}
Config.Feel = {
	HitStopLight = 0.04,
	HitStopHeavy = 0.09,
	HitStopEnder = 0.14,
	HitStopMax = 0.14,
	HitStopDamageScale = 0.004,
	HitStopHeavyDamage = 12,
	ShakeLight = 0.6,
	ShakeHeavy = 1.6,
	ShakeEnder = 3,
	ShakeFalloff = { near = 20, far = 120 },
	ShakeDuration = 0.22,
	ImpactFrameTime = 0.05,
	ImpactFrameMinDamage = 8,
	ImpactFrameMax = 1,
	ImpactFrameContrastMax = 0.2,
	ImpactFrameBrightnessMax = 0.1,
	DebrisLife = 2.5,
	DebrisCount = { Low = 0, Medium = 6, High = 12 },
}
return Config
