--!strict
-- R416 hero avatar redesign v2 (Claude, 2026-10-24). For Codex Roblox Developer: for each hero, replace the
-- `palette` and `gear` tables in src/shared/Data/Heroes/<Id>.luau with the ones below (aura kept as it is today).
-- Same Types.Gear format HeroLook.apply builds; parts only, no asset ids; neon <= 2 thin parts per hero (R287 rule).
-- Concept renders: vault Design/hero-avatar-redesign-2026-10-24/. Spec + IP notes: Design/Claude - Hero Avatar Redesign 2026-10-24.md
local Looks = {}

-- Shieldwright (homage: Steve Rogers)
Looks.Shield = {
	palette = {
		primary = { 36, 54, 98 },
		secondary = { 40, 44, 58 },
		trim = { 176, 184, 196 },
		glow = { 255, 212, 92 },
		skin = { 224, 178, 142 },
		aura = { 255, 243, 196 },
	},
	gear = {
		{ attach = "LeftLowerArm", shape = "Cylinder", size = { 0.3, 3.4, 3.4 }, offset = { -0.66, 0, 0 }, color = "trim" },
		{ attach = "LeftLowerArm", shape = "Cylinder", size = { 0.32, 2.3, 2.3 }, offset = { -0.7, 0, 0 }, color = "primary" },
		{ attach = "LeftLowerArm", shape = "Ball", size = { 0.9, 0.9, 0.9 }, offset = { -0.78, 0, 0 }, color = "glow" },
		{ attach = "LeftLowerArm", shape = "Block", size = { 0.1, 1.5, 0.12 }, offset = { -0.84, 0, 0 }, color = "glow", neon = true },
		{ attach = "LeftLowerArm", shape = "Block", size = { 0.1, 0.12, 1.5 }, offset = { -0.84, 0, 0 }, color = "glow" },
		{ attach = "Head", shape = "Block", size = { 1.32, 0.5, 1.32 }, offset = { 0, 0.42, 0.04 }, color = "primary" },
		{ attach = "Head", shape = "Block", size = { 0.14, 0.55, 0.62 }, offset = { 0.63, 0.02, 0.02 }, color = "trim" },
		{ attach = "Head", shape = "Block", size = { 0.14, 0.55, 0.62 }, offset = { -0.63, 0.02, 0.02 }, color = "trim" },
		{ attach = "UpperTorso", shape = "Block", size = { 1.3, 0.55, 0.1 }, offset = { 0, 0.3, -0.53 }, color = "trim" },
		{ attach = "UpperTorso", shape = "Block", size = { 0.24, 1.6, 0.08 }, offset = { 0.55, 0, -0.53 }, color = "secondary" },
		{ attach = "UpperTorso", shape = "Block", size = { 0.24, 1.6, 0.08 }, offset = { -0.55, 0, -0.53 }, color = "secondary" },
		{ attach = "LowerTorso", shape = "Block", size = { 2.08, 0.26, 1.08 }, offset = { 0, 0.06, 0 }, color = "trim" },
		{ attach = "RightHand", shape = "Block", size = { 1.06, 0.46, 1.06 }, offset = { 0, 0, 0 }, color = "secondary" },
		{ attach = "LeftHand", shape = "Block", size = { 1.06, 0.46, 1.06 }, offset = { 0, 0, 0 }, color = "secondary" },
	},
}

-- Cinderstreak (homage: Human Torch)
Looks.Ember = {
	palette = {
		primary = { 236, 104, 34 },
		secondary = { 150, 46, 24 },
		trim = { 255, 226, 120 },
		glow = { 255, 104, 61 },
		skin = { 255, 178, 92 },
		aura = { 255, 194, 122 },
	},
	gear = {
		{ attach = "Head", shape = "Wedge", size = { 0.6, 1.3, 1.1 }, offset = { 0, 1.15, 0.15 }, color = "trim" },
		{ attach = "Head", shape = "Wedge", size = { 0.5, 1, 0.9 }, offset = { 0.38, 1, 0.25 }, rotation = { 0, 0, -20 }, color = "glow" },
		{ attach = "Head", shape = "Wedge", size = { 0.5, 1, 0.9 }, offset = { -0.38, 1, 0.25 }, rotation = { 0, 0, 20 }, color = "glow" },
		{ attach = "UpperTorso", shape = "Block", size = { 0.14, 1.3, 0.06 }, offset = { 0.35, 0.05, -0.52 }, rotation = { 0, 0, 18 }, color = "trim", neon = true },
		{ attach = "UpperTorso", shape = "Block", size = { 0.14, 1, 0.06 }, offset = { -0.4, -0.1, -0.52 }, rotation = { 0, 0, -22 }, color = "trim", neon = true },
		{ attach = "RightLowerArm", shape = "Wedge", size = { 0.5, 0.9, 0.7 }, offset = { 0.1, 0.1, 0.55 }, rotation = { -20, 0, 0 }, color = "glow" },
		{ attach = "LeftLowerArm", shape = "Wedge", size = { 0.5, 0.9, 0.7 }, offset = { -0.1, 0.1, 0.55 }, rotation = { -20, 0, 0 }, color = "glow" },
		{ attach = "RightUpperArm", shape = "Wedge", size = { 0.9, 0.6, 0.6 }, offset = { 0.1, 0.6, 0.25 }, rotation = { -30, 0, 0 }, color = "trim" },
		{ attach = "LeftUpperArm", shape = "Wedge", size = { 0.9, 0.6, 0.6 }, offset = { -0.1, 0.6, 0.25 }, rotation = { -30, 0, 0 }, color = "trim" },
		{ attach = "LowerTorso", shape = "Block", size = { 2.06, 0.28, 1.06 }, offset = { 0, 0.06, 0 }, color = "secondary" },
		{ attach = "RightLowerLeg", shape = "Wedge", size = { 0.6, 0.8, 0.6 }, offset = { 0, -0.1, 0.5 }, rotation = { -25, 0, 0 }, color = "glow" },
		{ attach = "LeftLowerLeg", shape = "Wedge", size = { 0.6, 0.8, 0.6 }, offset = { 0, -0.1, 0.5 }, rotation = { -25, 0, 0 }, color = "glow" },
	},
}

-- Rubblefist (homage: The Thing)
Looks.Stone = {
	palette = {
		primary = { 206, 110, 56 },
		secondary = { 58, 60, 70 },
		trim = { 168, 82, 40 },
		glow = { 255, 176, 84 },
		skin = { 206, 110, 56 },
		aura = { 201, 180, 138 },
	},
	gear = {
		{ attach = "Head", shape = "Block", size = { 1.36, 0.3, 0.5 }, offset = { 0, 0.28, -0.45 }, color = "primary" },
		{ attach = "Head", shape = "Block", size = { 1.3, 0.35, 1.3 }, offset = { 0, 0.6, 0.02 }, color = "primary" },
		{ attach = "UpperTorso", shape = "Block", size = { 0.9, 0.6, 0.14 }, offset = { -0.45, 0.4, -0.55 }, rotation = { 0, 0, 6 }, color = "trim" },
		{ attach = "UpperTorso", shape = "Block", size = { 0.9, 0.6, 0.14 }, offset = { 0.47, 0.36, -0.55 }, rotation = { 0, 0, -5 }, color = "trim" },
		{ attach = "UpperTorso", shape = "Block", size = { 1, 0.55, 0.14 }, offset = { 0, -0.3, -0.55 }, rotation = { 0, 0, 3 }, color = "trim" },
		{ attach = "UpperTorso", shape = "Block", size = { 2.4, 0.7, 1.3 }, offset = { 0, 0.55, 0.05 }, color = "primary" },
		{ attach = "RightUpperArm", shape = "Block", size = { 1.3, 0.7, 1.3 }, offset = { 0.1, 0.35, 0 }, color = "trim" },
		{ attach = "LeftUpperArm", shape = "Block", size = { 1.3, 0.7, 1.3 }, offset = { -0.1, 0.35, 0 }, color = "trim" },
		{ attach = "RightHand", shape = "Block", size = { 1.5, 0.9, 1.5 }, offset = { 0, -0.2, 0 }, color = "primary" },
		{ attach = "LeftHand", shape = "Block", size = { 1.5, 0.9, 1.5 }, offset = { 0, -0.2, 0 }, color = "primary" },
		{ attach = "RightLowerArm", shape = "Block", size = { 1.08, 0.18, 1.08 }, offset = { 0, 0.1, 0 }, color = "glow", neon = true },
		{ attach = "LeftLowerArm", shape = "Block", size = { 1.08, 0.18, 1.08 }, offset = { 0, 0.1, 0 }, color = "glow", neon = true },
		{ attach = "LowerTorso", shape = "Block", size = { 2.1, 0.6, 1.1 }, offset = { 0, -0.1, 0 }, color = "secondary" },
		{ attach = "RightLowerArm", shape = "Block", size = { 1.1, 0.45, 0.2 }, offset = { 0, 0.15, -0.48 }, rotation = { 0, 0, 8 }, color = "trim" },
		{ attach = "LeftLowerArm", shape = "Block", size = { 1.1, 0.45, 0.2 }, offset = { 0, 0.15, -0.48 }, rotation = { 0, 0, -8 }, color = "trim" },
		{ attach = "RightUpperLeg", shape = "Block", size = { 1.06, 0.5, 0.16 }, offset = { 0, 0.1, -0.5 }, rotation = { 0, 0, -6 }, color = "trim" },
		{ attach = "LeftUpperLeg", shape = "Block", size = { 1.06, 0.5, 0.16 }, offset = { 0, -0.1, -0.5 }, rotation = { 0, 0, 6 }, color = "trim" },
	},
}

-- Prismshade (homage: Invisible Woman)
Looks.Prism = {
	palette = {
		primary = { 60, 112, 190 },
		secondary = { 24, 32, 58 },
		trim = { 238, 222, 170 },
		glow = { 150, 236, 255 },
		skin = { 238, 196, 170 },
		aura = { 217, 184, 255 },
	},
	gear = {
		{ attach = "Head", shape = "Block", size = { 1.3, 0.42, 1.3 }, offset = { 0, 0.45, 0.06 }, color = "trim" },
		{ attach = "Head", shape = "Block", size = { 1.28, 1.5, 0.32 }, offset = { 0, -0.25, 0.56 }, color = "trim" },
		{ attach = "Head", shape = "Block", size = { 0.22, 1, 0.6 }, offset = { 0.62, -0.05, 0.15 }, color = "trim" },
		{ attach = "Head", shape = "Block", size = { 0.22, 1, 0.6 }, offset = { -0.62, -0.05, 0.15 }, color = "trim" },
		{ attach = "UpperTorso", shape = "Block", size = { 2.04, 0.3, 1.04 }, offset = { 0, 0.62, 0 }, color = "secondary" },
		{ attach = "UpperTorso", shape = "Block", size = { 0.28, 1.3, 0.06 }, offset = { 0.55, -0.05, -0.52 }, color = "glow" },
		{ attach = "UpperTorso", shape = "Block", size = { 0.28, 1.3, 0.06 }, offset = { -0.55, -0.05, -0.52 }, color = "glow" },
		{ attach = "LowerTorso", shape = "Block", size = { 2.06, 0.3, 1.06 }, offset = { 0, 0.06, 0 }, color = "secondary" },
		{ attach = "RightLowerArm", shape = "Cylinder", size = { 0.16, 1.15, 1.15 }, offset = { 0, -0.35, 0 }, rotation = { 0, 0, 90 }, color = "glow", neon = true },
		{ attach = "LeftLowerArm", shape = "Cylinder", size = { 0.16, 1.15, 1.15 }, offset = { 0, -0.35, 0 }, rotation = { 0, 0, 90 }, color = "glow", neon = true },
		{ attach = "RightHand", shape = "Ball", size = { 1.7, 1.7, 1.7 }, offset = { 0, -0.1, 0 }, color = "glow", transparency = 0.75 },
		{ attach = "RightLowerLeg", shape = "Block", size = { 1.04, 0.5, 1.04 }, offset = { 0, -0.3, 0 }, color = "primary" },
		{ attach = "LeftLowerLeg", shape = "Block", size = { 1.04, 0.5, 1.04 }, offset = { 0, -0.3, 0 }, color = "primary" },
	},
}

-- Jadewind (homage: Shang-Chi)
Looks.Tenfold = {
	palette = {
		primary = { 236, 246, 248 },
		secondary = { 34, 160, 160 },
		trim = { 196, 206, 216 },
		glow = { 70, 232, 214 },
		skin = { 214, 170, 132 },
		aura = { 236, 255, 252 },
	},
	gear = {
		{ attach = "Head", shape = "Block", size = { 1.26, 0.4, 1.26 }, offset = { 0, 0.45, 0.05 }, color = "secondary" },
		{ attach = "UpperTorso", shape = "Block", size = { 1, 0.35, 1.1 }, offset = { 0, 0.72, 0 }, color = "secondary" },
		{ attach = "UpperTorso", shape = "Block", size = { 0.25, 1.65, 0.08 }, offset = { 0.3, 0, -0.53 }, rotation = { 0, 0, -20 }, color = "secondary" },
		{ attach = "LowerTorso", shape = "Block", size = { 2.06, 0.34, 1.06 }, offset = { 0, 0.04, 0 }, color = "secondary" },
		{ attach = "LowerTorso", shape = "Block", size = { 0.5, 1.1, 0.12 }, offset = { 0.6, -0.6, -0.5 }, color = "secondary" },
		{ attach = "RightHand", shape = "Cylinder", size = { 6.2, 0.22, 0.22 }, offset = { 0, 1.2, -0.45 }, rotation = { 0, 0, 90 }, color = "trim" },
		{ attach = "RightHand", shape = "Block", size = { 0.18, 0.8, 0.18 }, offset = { 0, 4.6, -0.45 }, color = "glow", neon = true },
	},
}

-- Talonix (homage: Black Panther (Shuri))
Looks.Talonix = {
	palette = {
		primary = { 26, 26, 34 },
		secondary = { 18, 18, 26 },
		trim = { 186, 190, 204 },
		glow = { 170, 110, 255 },
		skin = { 150, 104, 80 },
		aura = { 114, 238, 232 },
	},
	gear = {
		{ attach = "Head", shape = "Block", size = { 1.3, 1.3, 1.3 }, offset = { 0, 0.02, 0.02 }, color = "primary" },
		{ attach = "Head", shape = "Block", size = { 0.95, 0.14, 0.06 }, offset = { 0, 0.12, -0.66 }, color = "glow", neon = true },
		{ attach = "UpperTorso", shape = "Block", size = { 1.5, 0.22, 1.2 }, offset = { 0, 0.72, 0 }, color = "trim" },
		{ attach = "UpperTorso", shape = "Wedge", size = { 0.9, 0.7, 0.1 }, offset = { 0.42, 0.25, -0.54 }, rotation = { 0, 0, 30 }, color = "trim" },
		{ attach = "UpperTorso", shape = "Wedge", size = { 0.9, 0.7, 0.1 }, offset = { -0.42, 0.25, -0.54 }, rotation = { 0, 180, -30 }, color = "trim" },
		{ attach = "UpperTorso", shape = "Block", size = { 0.1, 1.1, 0.06 }, offset = { 0, -0.2, -0.53 }, color = "glow", neon = true },
		{ attach = "RightLowerArm", shape = "Block", size = { 1.06, 0.7, 1.06 }, offset = { 0, -0.1, 0 }, color = "trim" },
		{ attach = "LeftLowerArm", shape = "Block", size = { 1.06, 0.7, 1.06 }, offset = { 0, -0.1, 0 }, color = "trim" },
		{ attach = "RightLowerLeg", shape = "Block", size = { 0.08, 0.8, 0.06 }, offset = { 0.3, 0, -0.52 }, color = "glow" },
		{ attach = "LeftLowerLeg", shape = "Block", size = { 0.08, 0.8, 0.06 }, offset = { -0.3, 0, -0.52 }, color = "glow" },
	},
}

-- Ferrovane (homage: Magneto)
Looks.Ferrovane = {
	palette = {
		primary = { 122, 30, 44 },
		secondary = { 60, 34, 84 },
		trim = { 128, 136, 150 },
		glow = { 206, 120, 255 },
		skin = { 214, 180, 160 },
		aura = { 176, 218, 241 },
	},
	gear = {
		{ attach = "Head", shape = "Block", size = { 1.36, 0.5, 1.36 }, offset = { 0, 0.42, 0.03 }, color = "trim" },
		{ attach = "Head", shape = "Block", size = { 1.36, 0.22, 0.16 }, offset = { 0, 0.28, -0.66 }, color = "trim" },
		{ attach = "Head", shape = "Block", size = { 1.36, 0.9, 0.16 }, offset = { 0, 0.05, 0.66 }, color = "trim" },
		{ attach = "Head", shape = "Block", size = { 0.16, 0.7, 0.7 }, offset = { 0.64, -0.05, -0.15 }, color = "trim" },
		{ attach = "Head", shape = "Block", size = { 0.16, 0.7, 0.7 }, offset = { -0.64, -0.05, -0.15 }, color = "trim" },
		{ attach = "UpperTorso", shape = "Block", size = { 2.6, 0.45, 1.3 }, offset = { 0, 0.62, 0.05 }, color = "secondary" },
		{ attach = "LowerTorso", shape = "Block", size = { 2.05, 1.8, 0.12 }, offset = { 0, -0.95, 0.55 }, color = "primary" },
		{ attach = "LowerTorso", shape = "Block", size = { 0.12, 1.6, 0.95 }, offset = { 1.03, -0.85, 0.02 }, color = "primary" },
		{ attach = "LowerTorso", shape = "Block", size = { 0.12, 1.6, 0.95 }, offset = { -1.03, -0.85, 0.02 }, color = "primary" },
		{ attach = "HumanoidRootPart", shape = "Block", size = { 3.6, 0.2, 3 }, offset = { 0, -3.3, 0 }, color = "trim" },
		{ attach = "HumanoidRootPart", shape = "Block", size = { 3, 0.12, 0.12 }, offset = { 0, -3.38, -1.3 }, color = "glow", neon = true },
		{ attach = "RightHand", shape = "Block", size = { 1.06, 0.46, 1.06 }, offset = { 0, 0, 0 }, color = "secondary" },
		{ attach = "LeftHand", shape = "Block", size = { 1.06, 0.46, 1.06 }, offset = { 0, 0, 0 }, color = "secondary" },
		{ attach = "LeftHand", shape = "Block", size = { 0.5, 0.5, 0.5 }, offset = { -0.9, 0.6, -0.8 }, rotation = { 20, 30, 10 }, color = "trim" },
	},
}

-- Hexcharge (homage: Gambit)
Looks.Hexcharge = {
	palette = {
		primary = { 122, 86, 54 },
		secondary = { 54, 36, 70 },
		trim = { 74, 50, 34 },
		glow = { 255, 82, 186 },
		skin = { 196, 153, 128 },
		aura = { 255, 151, 105 },
	},
	gear = {
		{ attach = "Head", shape = "Block", size = { 1.28, 0.42, 1.28 }, offset = { 0, 0.45, 0.06 }, color = "trim" },
		{ attach = "Head", shape = "Block", size = { 1.26, 0.9, 0.3 }, offset = { 0, -0.05, 0.56 }, color = "trim" },
		{ attach = "LowerTorso", shape = "Block", size = { 2.05, 2.1, 0.12 }, offset = { 0, -1.1, 0.55 }, color = "primary" },
		{ attach = "LowerTorso", shape = "Block", size = { 0.12, 1.9, 0.95 }, offset = { 1.03, -1, 0.02 }, color = "primary" },
		{ attach = "LowerTorso", shape = "Block", size = { 0.12, 1.9, 0.95 }, offset = { -1.03, -1, 0.02 }, color = "primary" },
		{ attach = "UpperTorso", shape = "Wedge", size = { 0.7, 0.6, 0.5 }, offset = { 0.55, 0.85, -0.1 }, rotation = { 0, 0, -20 }, color = "primary" },
		{ attach = "UpperTorso", shape = "Wedge", size = { 0.7, 0.6, 0.5 }, offset = { -0.55, 0.85, -0.1 }, rotation = { 0, 0, 20 }, color = "primary" },
		{ attach = "UpperTorso", shape = "Block", size = { 1, 1.5, 0.08 }, offset = { 0, 0, -0.53 }, color = "secondary" },
		{ attach = "UpperTorso", shape = "Cylinder", size = { 5, 0.22, 0.22 }, offset = { 0, 0.1, 0.65 }, rotation = { 0, 0, 62 }, color = "trim" },
		{ attach = "RightHand", shape = "Ball", size = { 0.34, 0.34, 0.34 }, offset = { 0, -0.25, -0.55 }, color = "glow", neon = true },
		{ attach = "UpperTorso", shape = "Ball", size = { 0.3, 0.3, 0.3 }, offset = { 1.15, 2.3, 0.65 }, color = "glow", neon = true },
	},
}

-- Skipstep (homage: Nightcrawler)
Looks.Hopscotch = {
	palette = {
		primary = { 40, 30, 62 },
		secondary = { 28, 24, 44 },
		trim = { 190, 40, 64 },
		glow = { 140, 100, 255 },
		skin = { 66, 78, 170 },
		aura = { 153, 200, 255 },
	},
	gear = {
		{ attach = "Head", shape = "Block", size = { 1.28, 0.4, 1.28 }, offset = { 0, 0.46, 0.06 }, color = "secondary" },
		{ attach = "UpperTorso", shape = "Block", size = { 2.04, 0.24, 1.04 }, offset = { 0, 0.68, 0 }, color = "trim" },
		{ attach = "LowerTorso", shape = "Block", size = { 2.06, 0.26, 1.06 }, offset = { 0, 0.06, 0 }, color = "trim" },
		{ attach = "RightLowerArm", shape = "Block", size = { 1.06, 0.3, 1.06 }, offset = { 0, -0.3, 0 }, color = "trim" },
		{ attach = "LeftLowerArm", shape = "Block", size = { 1.06, 0.3, 1.06 }, offset = { 0, -0.3, 0 }, color = "trim" },
		{ attach = "LowerTorso", shape = "Block", size = { 0.3, 0.3, 1.2 }, offset = { 0, -0.2, 1 }, rotation = { 20, 0, 0 }, color = "primary" },
		{ attach = "LowerTorso", shape = "Block", size = { 0.26, 0.26, 1.2 }, offset = { 0, -0.75, 1.9 }, rotation = { 55, 0, 0 }, color = "primary" },
		{ attach = "LowerTorso", shape = "Block", size = { 0.22, 0.22, 1.1 }, offset = { 0, -1.6, 2.25 }, rotation = { 90, 0, 0 }, color = "primary" },
		{ attach = "LowerTorso", shape = "Block", size = { 0.34, 0.34, 0.34 }, offset = { 0, -2.2, 2.05 }, rotation = { 45, 0, 45 }, color = "glow", neon = true },
		{ attach = "RightLowerLeg", shape = "Block", size = { 1.04, 0.55, 1.04 }, offset = { 0, -0.3, 0 }, color = "trim" },
		{ attach = "LeftLowerLeg", shape = "Block", size = { 1.04, 0.55, 1.04 }, offset = { 0, -0.3, 0 }, color = "trim" },
	},
}

-- Stormanvil (homage: Thor)
Looks.Storm = {
	palette = {
		primary = { 58, 66, 84 },
		secondary = { 38, 40, 52 },
		trim = { 226, 190, 110 },
		glow = { 176, 206, 255 },
		skin = { 214, 170, 136 },
		aura = { 222, 214, 255 },
	},
	gear = {
		{ attach = "Head", shape = "Block", size = { 1.3, 0.42, 1.3 }, offset = { 0, 0.46, 0.06 }, color = "trim" },
		{ attach = "Head", shape = "Block", size = { 1.28, 1.7, 0.3 }, offset = { 0, -0.35, 0.56 }, color = "trim" },
		{ attach = "Head", shape = "Block", size = { 1, 0.4, 0.24 }, offset = { 0, -0.5, -0.58 }, color = "trim" },
		{ attach = "UpperTorso", shape = "Block", size = { 2.1, 3.4, 0.14 }, offset = { 0, -1.1, 0.62 }, rotation = { 8, 0, 0 }, color = "primary" },
		{ attach = "UpperTorso", shape = "Block", size = { 2.3, 0.45, 1.25 }, offset = { 0, 0.62, 0.02 }, color = "secondary" },
		{ attach = "UpperTorso", shape = "Block", size = { 1.6, 0.16, 0.1 }, offset = { 0, 0.1, -0.53 }, color = "trim" },
		{ attach = "UpperTorso", shape = "Block", size = { 1.6, 0.16, 0.1 }, offset = { 0, -0.25, -0.53 }, color = "trim" },
		{ attach = "RightLowerArm", shape = "Block", size = { 1.08, 0.7, 1.08 }, offset = { 0, -0.1, 0 }, color = "secondary" },
		{ attach = "LeftLowerArm", shape = "Block", size = { 1.08, 0.7, 1.08 }, offset = { 0, -0.1, 0 }, color = "secondary" },
		{ attach = "RightHand", shape = "Cylinder", size = { 2.4, 0.28, 0.28 }, offset = { 0, -0.1, -0.2 }, rotation = { 0, 0, 90 }, color = "secondary" },
		{ attach = "RightHand", shape = "Cylinder", size = { 1.4, 0.95, 0.95 }, offset = { 0, -1.25, -0.2 }, rotation = { 0, 90, 0 }, color = "secondary" },
		{ attach = "RightHand", shape = "Cylinder", size = { 0.14, 1, 1 }, offset = { 0, -1.25, -0.62 }, rotation = { 0, 90, 0 }, color = "glow", neon = true },
		{ attach = "RightHand", shape = "Cylinder", size = { 0.14, 1, 1 }, offset = { 0, -1.25, 0.22 }, rotation = { 0, 90, 0 }, color = "glow", neon = true },
	},
}

-- Steel Genius (homage: Iron Man)
Looks.Steel = {
	palette = {
		primary = { 150, 32, 40 },
		secondary = { 60, 64, 74 },
		trim = { 200, 206, 214 },
		glow = { 120, 226, 255 },
		skin = { 200, 156, 120 },
		aura = { 170, 255, 240 },
	},
	gear = {
		{ attach = "Head", shape = "Block", size = { 1.32, 1.32, 1.32 }, offset = { 0, 0.02, 0.02 }, color = "primary" },
		{ attach = "Head", shape = "Block", size = { 1, 0.9, 0.08 }, offset = { 0, -0.08, -0.68 }, color = "secondary" },
		{ attach = "Head", shape = "Block", size = { 0.8, 0.12, 0.06 }, offset = { 0, 0.12, -0.73 }, color = "glow", neon = true },
		{ attach = "UpperTorso", shape = "Block", size = { 0.62, 0.62, 0.08 }, offset = { 0, 0.25, -0.55 }, color = "glow", neon = true },
		{ attach = "UpperTorso", shape = "Block", size = { 1.4, 1.4, 0.1 }, offset = { 0, 0.1, -0.52 }, color = "secondary" },
		{ attach = "RightUpperArm", shape = "Block", size = { 1.3, 0.8, 1.3 }, offset = { 0.12, 0.3, 0 }, color = "secondary" },
		{ attach = "LeftUpperArm", shape = "Block", size = { 1.3, 0.8, 1.3 }, offset = { -0.12, 0.3, 0 }, color = "secondary" },
		{ attach = "RightLowerArm", shape = "Block", size = { 1.12, 0.85, 1.12 }, offset = { 0, -0.05, 0 }, color = "primary" },
		{ attach = "LeftLowerArm", shape = "Block", size = { 1.12, 0.85, 1.12 }, offset = { 0, -0.05, 0 }, color = "primary" },
		{ attach = "RightHand", shape = "Block", size = { 1.06, 0.46, 1.06 }, offset = { 0, 0, 0 }, color = "secondary" },
		{ attach = "LeftHand", shape = "Block", size = { 1.06, 0.46, 1.06 }, offset = { 0, 0, 0 }, color = "secondary" },
		{ attach = "RightLowerLeg", shape = "Block", size = { 1.08, 0.7, 1.08 }, offset = { 0, -0.15, 0 }, color = "primary" },
		{ attach = "LeftLowerLeg", shape = "Block", size = { 1.08, 0.7, 1.08 }, offset = { 0, -0.15, 0 }, color = "primary" },
	},
}

-- Rift Sage (homage: Doctor Strange (archetype))
Looks.Rift = {
	palette = {
		primary = { 34, 52, 112 },
		secondary = { 30, 30, 40 },
		trim = { 196, 160, 92 },
		glow = { 160, 170, 255 },
		skin = { 190, 140, 112 },
		aura = { 214, 220, 255 },
	},
	gear = {
		{ attach = "Head", shape = "Block", size = { 1.26, 0.4, 1.26 }, offset = { 0, 0.46, 0.05 }, color = "secondary" },
		{ attach = "UpperTorso", shape = "Wedge", size = { 0.6, 0.9, 0.5 }, offset = { 0.7, 1, 0.2 }, rotation = { 0, 0, -12 }, color = "primary" },
		{ attach = "UpperTorso", shape = "Wedge", size = { 0.6, 0.9, 0.5 }, offset = { -0.7, 1, 0.2 }, rotation = { 0, 0, 12 }, color = "primary" },
		{ attach = "UpperTorso", shape = "Block", size = { 0.3, 1.6, 0.08 }, offset = { 0.3, 0, -0.53 }, rotation = { 0, 0, -12 }, color = "trim" },
		{ attach = "LowerTorso", shape = "Block", size = { 2.06, 0.3, 1.06 }, offset = { 0, 0.06, 0 }, color = "trim" },
		{ attach = "LowerTorso", shape = "Block", size = { 2.05, 1.6, 0.12 }, offset = { 0, -0.85, 0.55 }, color = "primary" },
		{ attach = "LeftHand", shape = "Ball", size = { 0.9, 0.9, 0.9 }, offset = { 0, 0.2, -0.9 }, color = "glow", transparency = 0.35 },
		{ attach = "LeftHand", shape = "Cylinder", size = { 0.08, 1.3, 1.3 }, offset = { 0, 0.2, -0.9 }, rotation = { 0, 0, 90 }, color = "trim" },
		{ attach = "LeftHand", shape = "Cylinder", size = { 0.08, 1.2, 1.2 }, offset = { 0, 0.2, -0.9 }, rotation = { 90, 0, 0 }, color = "glow", neon = true },
	},
}

-- Rune Emperor (homage: Doctor Doom (archetype, NOT the raid boss))
Looks.Rune = {
	palette = {
		primary = { 52, 40, 72 },
		secondary = { 46, 48, 56 },
		trim = { 176, 128, 72 },
		glow = { 255, 176, 64 },
		skin = { 150, 110, 90 },
		aura = { 255, 214, 150 },
	},
	gear = {
		{ attach = "Head", shape = "Block", size = { 1.34, 1.34, 1.34 }, offset = { 0, 0.02, 0.02 }, color = "secondary" },
		{ attach = "Head", shape = "Block", size = { 0.8, 0.12, 0.06 }, offset = { 0, 0.12, -0.69 }, color = "glow", neon = true },
		{ attach = "Head", shape = "Wedge", size = { 0.3, 0.6, 0.3 }, offset = { 0, 0.9, 0 }, color = "trim" },
		{ attach = "Head", shape = "Wedge", size = { 0.25, 0.45, 0.3 }, offset = { 0.45, 0.82, 0 }, rotation = { 0, 0, -15 }, color = "trim" },
		{ attach = "Head", shape = "Wedge", size = { 0.25, 0.45, 0.3 }, offset = { -0.45, 0.82, 0 }, rotation = { 0, 0, 15 }, color = "trim" },
		{ attach = "UpperTorso", shape = "Block", size = { 2.6, 0.5, 1.35 }, offset = { 0, 0.6, 0.05 }, color = "secondary" },
		{ attach = "UpperTorso", shape = "Block", size = { 0.9, 1.5, 0.08 }, offset = { 0, -0.05, -0.53 }, color = "trim" },
		{ attach = "LowerTorso", shape = "Block", size = { 0.9, 1.3, 0.08 }, offset = { 0, -0.75, -0.53 }, color = "primary" },
		{ attach = "LowerTorso", shape = "Block", size = { 0.1, 0.8, 0.06 }, offset = { 0, -0.7, -0.58 }, color = "glow", neon = true },
	},
}

-- Wild Claw (homage: Wolverine (archetype))
Looks.Claw = {
	palette = {
		primary = { 58, 62, 52 },
		secondary = { 60, 44, 36 },
		trim = { 222, 212, 190 },
		glow = { 120, 255, 170 },
		skin = { 196, 150, 118 },
		aura = { 200, 255, 220 },
	},
	gear = {
		{ attach = "Head", shape = "Wedge", size = { 0.55, 0.75, 1.1 }, offset = { 0.4, 0.8, 0.3 }, rotation = { 0, 180, -28 }, color = "secondary" },
		{ attach = "Head", shape = "Wedge", size = { 0.55, 0.75, 1.1 }, offset = { -0.4, 0.8, 0.3 }, rotation = { 0, 180, 28 }, color = "secondary" },
		{ attach = "Head", shape = "Block", size = { 1.26, 0.35, 1.26 }, offset = { 0, 0.5, 0.06 }, color = "secondary" },
		{ attach = "Head", shape = "Block", size = { 0.18, 0.6, 0.4 }, offset = { 0.62, -0.2, -0.2 }, color = "secondary" },
		{ attach = "Head", shape = "Block", size = { 0.18, 0.6, 0.4 }, offset = { -0.62, -0.2, -0.2 }, color = "secondary" },
		{ attach = "UpperTorso", shape = "Block", size = { 2.3, 0.4, 1.25 }, offset = { 0, 0.65, 0.03 }, color = "secondary" },
		{ attach = "RightLowerArm", shape = "Block", size = { 1.1, 0.8, 1.1 }, offset = { 0, -0.1, 0 }, color = "trim" },
		{ attach = "LeftLowerArm", shape = "Block", size = { 1.1, 0.8, 1.1 }, offset = { 0, -0.1, 0 }, color = "trim" },
		{ attach = "RightHand", shape = "Block", size = { 0.12, 1.4, 0.12 }, offset = { 0.2, -0.9, -0.1 }, color = "glow", neon = true },
		{ attach = "RightHand", shape = "Block", size = { 0.12, 1.4, 0.12 }, offset = { -0.2, -0.9, -0.1 }, color = "glow" },
		{ attach = "LeftHand", shape = "Block", size = { 0.12, 1.4, 0.12 }, offset = { 0.2, -0.9, -0.1 }, color = "glow", neon = true },
		{ attach = "LeftHand", shape = "Block", size = { 0.12, 1.4, 0.12 }, offset = { -0.2, -0.9, -0.1 }, color = "glow" },
	},
}

-- Sky Swinger (homage: Spider-Man (archetype))
Looks.Swing = {
	palette = {
		primary = { 246, 196, 46 },
		secondary = { 40, 42, 50 },
		trim = { 236, 238, 242 },
		glow = { 170, 255, 90 },
		skin = { 222, 170, 130 },
		aura = { 230, 255, 190 },
	},
	gear = {
		{ attach = "Head", shape = "Block", size = { 1.26, 0.4, 1.26 }, offset = { 0, 0.46, 0.06 }, color = "secondary" },
		{ attach = "Head", shape = "Block", size = { 1.3, 0.3, 0.2 }, offset = { 0, 0.12, -0.6 }, color = "secondary" },
		{ attach = "Head", shape = "Block", size = { 0.85, 0.2, 0.08 }, offset = { 0, 0.12, -0.7 }, color = "glow", neon = true },
		{ attach = "UpperTorso", shape = "Block", size = { 0.12, 1.5, 0.06 }, offset = { 0.6, 0, -0.52 }, color = "secondary" },
		{ attach = "UpperTorso", shape = "Block", size = { 0.12, 1.5, 0.06 }, offset = { -0.6, 0, -0.52 }, color = "secondary" },
		{ attach = "UpperTorso", shape = "Cylinder", size = { 0.6, 1.1, 1.1 }, offset = { 0, 0.1, 0.75 }, rotation = { 0, 90, 0 }, color = "trim" },
		{ attach = "RightLowerArm", shape = "Block", size = { 1.1, 0.5, 1.1 }, offset = { 0, -0.2, 0 }, color = "trim" },
		{ attach = "LeftLowerArm", shape = "Block", size = { 1.1, 0.5, 1.1 }, offset = { 0, -0.2, 0 }, color = "trim" },
		{ attach = "RightLowerArm", shape = "Block", size = { 0.3, 0.12, 0.12 }, offset = { 0, -0.2, -0.6 }, color = "glow", neon = true },
	},
}

return Looks
