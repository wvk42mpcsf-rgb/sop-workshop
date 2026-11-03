-- Seraph (Tab, Nov 3 2026, cutscenes v2): CELESTIAL, ~15 s, the "movie moment". White-gold + holy BLUE eyes. Signature: the heavens open
-- (clouds part, light beams come down one by one), wings unfold until they fill the screen, a beat of dark with one closed blue line,
-- then the holy blue EYES open (the big one and rows of small ones on the wings) and the light floods in. Emblem: holy wings + the blue eye
-- (no star). Text: "AND THE HEAVENS OPENED" typed (Garamond), then "BEHOLD", then "SERAPH".
local S = { mode = "2D", key = "Seraph", blessing = "Seraph", rarity = "CELESTIAL", T = 15.0 }
local GOLD = { 1, 0.84, 0.5 }
local BLUE = { 0.25, 0.65, 1 }
S.hue = GOLD
local function common(N, HUE, emb, embS)
	local E = {}
	E.bg = N.rect({ full = true, screen = true, col = { 0, 0, 0 }, z = 1 })
	E.haze = N.img("g_glow", { s = 2.2, ar = 1.6, col = HUE, z = 2 })
	E.rays = N.img("g_rays", { s = 2.0, col = HUE, z = 3 })
	E.ring1 = N.img("magic", { s = 1.05, col = HUE, z = 4 })
	E.ring2 = N.img("g_ring", { s = 0.8, col = HUE, z = 4 })
	E.emb = N.img(emb, { s = embS or 0.62, z = 6 })
	E.shock = N.img("g_ring", { s = 0.5, z = 51, col = HUE })
	E.flash = N.rect({ full = true, screen = true, col = { 1, 1, 1 }, z = 90 })
	E.ringR = N.img("rune_ring", { s = 1.25, z = 4 })
	E.shock2 = N.img("g_ring", { s = 0.4, z = 52, col = { 1, 1, 1 } })
	E.hflash = N.rect({ full = true, screen = true, col = HUE, z = 89 })
	E.vign = N.img("g_vign", { s = 1.15, ar = 1.9, screen = true, z = 80, col = { 0, 0, 0 } })
	return E
end

-- v642 (pass 3): every emblem sits inside a third, thin rune ring counter-rotating against the other two, and every HIT gets a
-- second shockwave, a 1-frame hue flash after the white one and an extra camera kick.
local function extras(N, E, t, HIT, HUE)
	local M = N.M
	E.ringR.a = (E.ring1.a or 0) * 0.75 E.ringR.rot = -t * 7 E.ringR.y = E.ring1.y or 0 E.ringR.s = (E.ring1.s or 1) * 1.22 E.ringR.col = E.ring1.col or HUE
	local u = M.lin(t, HIT + 0.04, HIT + 0.55)
	E.shock2.s = 0.3 + 3.6 * M.out3(u) E.shock2.a = (t >= HIT + 0.04) and (0.9 * (1 - u)) or 0
	E.hflash.a = 0.85 * M.pulse(t, HIT + 0.05, 0.11)
	local k = M.pulse(t, HIT, 0.45) ^ 2
	N.cam.x = N.cam.x + M.noise(t * 40, 7) * 0.035 * k
	N.cam.y = N.cam.y + M.noise(t * 40, 8) * 0.035 * k
	N.cam.z = N.cam.z + 0.12 * M.pulse(t, HIT, 0.18)
end

local E
local OPEN, BEAMS, WINGS, BEHOLD, DARK, EYES, HOLD = 1.2, 2.6, 5.4, 7.6, 9.2, 10.1, 11.0
function S.build(N)
	E = common(N, GOLD, "se_main", 0.8)
	E.cloudL, E.cloudR = {}, {}
	for i = 1, 4 do E.cloudL[i] = N.img("g_smoke", { s = 1.0, z = 8 }) E.cloudR[i] = N.img("g_smoke", { s = 1.0, z = 8 }) end
	E.skyGlow = N.img("g_glow", { s = 1.6, ar = 1.2, z = 5, col = { 1, 0.95, 0.8 } })
	E.beams = {}
	for i = 1, 9 do E.beams[i] = N.img("g_streak", { s = 0.12, ar = 12, z = 9, rot = 90, col = { 1, 0.95, 0.8 } }) end
	E.dust = {}
	for i = 1, 36 do E.dust[i] = N.img("g_dot", { s = 0.015, z = (i % 4 == 0) and 45 or 11, col = { 1, 0.9, 0.65 } }) end
	E.feathers = {}
	for i = 1, 10 do E.feathers[i] = N.img("se_feather", { s = 0.14, z = (i % 3 == 0) and 44 or 12, col = { 1, 1, 1 } }) end
	E.wing = N.img("se_wing", { s = 0.6, ar = 1, z = 14 })
	E.eyeLine = N.rect({ z = 30, col = BLUE })
	E.eyeLineGlow = N.img("g_streak", { s = 0.04, ar = 18, z = 29, col = BLUE })
	E.bigEye = N.img("se_eye", { s = 0.34, z = 31 })
	E.eyeGlow = N.img("g_glow", { s = 1.2, z = 28, col = BLUE })
	E.smallEyes = {}
	for i = 1, 12 do E.smallEyes[i] = N.img("se_eye", { s = 0.07, z = 30 }) end
	E.text = N.letters("AND THE HEAVENS OPENED", { font = "serif", ts = 0.06, adv = 0.04, col = { 1, 0.97, 0.88 }, z = 32, scol = GOLD, sa = 0.5 })
	E.behold = N.letters("BEHOLD", { font = "serif", ts = 0.12, adv = 0.11, col = { 1, 0.97, 0.88 }, z = 33, scol = GOLD, sa = 0.6 })
	E.title = N.letters("SERAPH", { font = "serif", ts = 0.14, adv = 0.13, col = { 1, 0.98, 0.92 }, z = 33, scol = GOLD, sa = 0.8 })
	E.tglow = N.img("g_glow", { s = 0.34, ar = 5, col = GOLD, z = 31 })
	E.bluewash = N.rect({ full = true, screen = true, col = BLUE, z = 70 })
	E.ring3 = N.img("rune_ring", { s = 1.25, z = 4, col = GOLD })
end
function S.frame(N, t)
	local M = N.M
	local cam = N.cam
	local hit = M.pulse(t, EYES, 1.3)
	local sh = hit ^ 1.5 * 0.035
	cam.z = 1 + 0.08 * M.smooth(M.lin(t, 0, DARK)) + 0.25 * M.pulse(t, EYES, 0.4) ^ 2 + 0.06 * M.smooth(M.lin(t, HOLD, S.T))
	cam.x = M.noise(t * 18, 1) * sh cam.y = M.noise(t * 18, 2) * sh + 0.03 * (1 - M.smooth(M.lin(t, 0, WINGS))) cam.rot = M.noise(t * 14, 3) * sh * 25
	local dark = (t >= DARK and t < EYES)
	local after = (t >= EYES) and 1 or 0
	local heaven = M.smooth(M.lin(t, OPEN, BEAMS + 1.5))
	E.bg.a = 1
	E.bg.col = dark and { 0, 0, 0.01 } or M.mix(M.mix({ 0.004, 0.004, 0.01 }, { 0.035, 0.025, 0.008 }, heaven), { 0.03, 0.03, 0.05 }, after)
	E.haze.a = (0.04 + 0.16 * heaven) * (dark and 0 or 1) + 0.3 * after E.haze.col = M.mix(GOLD, BLUE, 0.25 * after) E.haze.y = -0.2
	E.vign.a = 0.75 + (dark and 0.25 or 0)
	-- clouds part to the sides
	local part = M.smooth(M.lin(t, OPEN, OPEN + 2.2))
	for i = 1, 4 do
		local L, R = E.cloudL[i], E.cloudR[i]
		local yy = -0.35 + (i - 1) * 0.22
		L.x = -0.25 - 0.8 * part - 0.1 * i % 0.3 L.y = yy L.s = 0.9 + 0.2 * i L.ar = 1.4 L.rot = i * 70 + t * 3
		R.x = 0.25 + 0.8 * part + 0.1 * i % 0.3 R.y = yy R.s = 0.9 + 0.2 * i R.ar = 1.4 R.rot = -i * 70 - t * 3
		local cc = M.mix({ 0.6, 0.45, 0.15 }, { 1, 0.85, 0.45 }, heaven)
		L.col = cc R.col = cc
		local ca = (0.2 * M.win(t, 0.2, DARK, 0.8, 0.4)) L.a = ca R.a = ca
	end
	E.skyGlow.a = 0.55 * heaven * (dark and 0 or 1) * (1 - 0.4 * after) E.skyGlow.y = -0.35 E.skyGlow.s = 0.6 + 1.0 * heaven
	-- beams come down one by one
	for i, e in ipairs(E.beams) do
		local ti = BEAMS + (i - 1) * 0.28
		local u = M.out3(M.lin(t, ti, ti + 0.5))
		e.x = ((i % 2 == 0) and 1 or -1) * (math.floor(i / 2) * 0.17) + M.noise(t * 0.3, i) * 0.02 e.y = -0.5 + 0.55 * u e.s = 0.1 + 0.05 * M.hash(i)
		e.ar = 10 * u + 0.01 e.rot = 90 + ((i % 2 == 0) and 1 or -1) * math.floor(i / 2) * 3
		e.a = ((t >= ti) and 1 or 0) * (0.35 + 0.15 * math.sin(t * 2 + i)) * (dark and 0 or 1) * (1 - 0.5 * after)
	end
	for i, e in ipairs(E.dust) do
		local u = (t * (0.03 + 0.04 * M.hash(i)) + M.hash(i * 2.9)) % 1
		e.x = (M.hash(i * 6.1) - 0.5) * 1.8 + math.sin(t * 0.6 + i) * 0.03 e.y = -0.55 + u * 1.1 e.s = (i % 4 == 0) and 0.03 or 0.014
		e.a = M.win(t, OPEN, S.T, 1, 0.2) * math.sin(u * math.pi) * (dark and 0 or 0.9) * (0.5 + 0.5 * math.sin(t * 4 + i))
	end
	for i, e in ipairs(E.feathers) do
		local front = (i % 3 == 0)
		local u = (t * 0.07 + M.hash(i * 1.9)) % 1
		e.x = (M.hash(i * 7.1) - 0.5) * 1.6 + math.sin(t * 1.1 + i) * 0.06 e.y = -0.6 + u * 1.25 e.rot = math.sin(t * 1.3 + i) * 35 + 180
		e.s = front and 0.2 or 0.1 e.col = { 1, 1, 1 }
		e.a = (M.win(t, 0.2, DARK, 0.5, 0.3) * (front and 0.9 or 0.6)) + after * 0.6
	end
	if t < 1.2 then local f = E.feathers[1] f.x = 0.02 + math.sin(t * 2) * 0.04 f.y = -0.45 + t * 0.25 f.s = 0.16 f.a = M.win(t, 0, 1.2, 0.3, 0) end
	-- wings unfold until they fill the screen
	local wu = M.smooth(M.lin(t, WINGS, BEHOLD + 0.8))
	E.wing.a = M.win(t, WINGS, DARK, 0.5, 0.15) E.wing.s = 0.5 + 1.25 * wu E.wing.ar = 0.35 + 0.65 * M.smooth(M.lin(t, WINGS, WINGS + 1.6)) E.wing.y = -0.05
	E.ring3.a = 0.25 * M.win(t, WINGS, DARK, 1, 0.1) + 0.35 * after E.ring3.rot = t * 6 E.ring3.y = -0.05 E.ring3.s = 1.25 + 0.2 * wu
	E.ring1.a = 0.35 * M.win(t, BEHOLD - 0.5, DARK, 0.6, 0.1) + 0.55 * after E.ring1.rot = -t * 10 E.ring1.y = -0.05 E.ring1.s = 1.0 E.ring1.col = GOLD
	E.ring2.a = 0.55 * after E.ring2.rot = t * 18 E.ring2.y = -0.05 E.ring2.s = 0.82 E.ring2.col = BLUE
	E.rays.a = 0.25 * M.win(t, BEAMS, DARK, 1, 0.1) + after * (0.55 + 0.45 * M.pulse(t, EYES, 1.2)) E.rays.rot = t * 6 E.rays.y = -0.05 E.rays.col = M.mix(GOLD, BLUE, 0.5 * M.pulse(t, EYES, 2))
	-- the closed eye in the dark -> the eyes open
	local open = M.out3(M.lin(t, EYES - 0.05, EYES + 0.25))
	E.eyeLine.a = (dark and t > DARK + 0.3) and (0.6 + 0.4 * M.pulse(t, EYES - 0.35, 0.3)) or 0 E.eyeLine.w = 0.34 * M.out3(M.lin(t, DARK + 0.3, DARK + 0.6)) + 0.001 E.eyeLine.h = 0.004 E.eyeLine.y = -0.02
	E.eyeLineGlow.a = E.eyeLine.a E.eyeLineGlow.y = -0.02 E.eyeLineGlow.ar = 18 * (E.eyeLine.w / 0.34) + 0.01
	local blink = 1 - 0.95 * M.pulse(t, 13.0, 0.25) ^ 0.5
	local bs = M.lerp(1.05, 0.36, M.smooth(M.lin(t, EYES + 0.6, HOLD))) E.bigEye.a = (t >= EYES - 0.05 and t < HOLD + 0.1) and 1 or 0 E.bigEye.h = bs * open * blink + 0.002 E.bigEye.w = bs E.bigEye.y = -0.02
	E.eyeGlow.a = (t >= EYES - 0.05) and (0.4 + 0.5 * M.pulse(t, EYES, 0.8)) * ((t < HOLD) and 1 or 0.5) or 0 E.eyeGlow.y = -0.02
	for i, e in ipairs(E.smallEyes) do
		local side = (i <= 6) and -1 or 1
		local j = (i - 1) % 6
		local ti = EYES + 0.15 + j * 0.06
		local o = M.out3(M.lin(t, ti, ti + 0.2))
		e.x = side * (0.28 + 0.1 * (j % 3) + 0.05 * math.floor(j / 3)) e.y = -0.2 + 0.13 * math.floor(j / 3) + 0.04 * (j % 3)
		e.s = 0.07 e.w = 0.07 e.h = 0.07 * o * blink + 0.001 e.a = (t >= ti) and (0.95 * (1 - M.lin(t, HOLD - 0.3, HOLD + 0.3))) or 0
	end
	-- the emblem (wings + eye) once the eyes have opened
	E.emb.a = after * M.out3(M.lin(t, HOLD - 0.4, HOLD + 0.3)) E.emb.s = 0.84 * (1 + 0.012 * math.sin(t * 2)) E.emb.y = -0.06
	-- text
	N.typeLine(E.text, t, 0, 0.36, 1.6, 10, nil)
	for _, e in ipairs(E.text) do e.a = e.a * (1 - M.lin(t, WINGS + 0.6, WINGS + 1.2)) end
	for i, e in ipairs(E.behold) do
		local ti = BEHOLD + (i - 1) * 0.12
		e.x = e.bx e.y = -0.40 e.ts = 0.12 e.rot = 0 e.a = ((t >= ti) and M.out3(M.lin(t, ti, ti + 0.3)) or 0) * (1 - M.lin(t, DARK - 0.4, DARK))
	end
	for i, e in ipairs(E.title) do
		local ti = HOLD + 0.3 + (i - 1) * 0.1
		local u = M.lin(t, ti, ti + 0.14)
		e.x = e.bx e.y = 0.38 e.a = (t >= ti) and 1 or 0 e.ts = 0.13 * (1 + 0.8 * (1 - M.out3(u))) e.rot = 0
	end
	E.tglow.a = 0.5 * M.win(t, HOLD + 0.3, S.T, 0.4, 0.2) E.tglow.y = 0.38
	local su = M.lin(t, EYES, EYES + 0.9)
	E.shock.s = 0.2 + 2.8 * M.out3(su) E.shock.a = after * (1 - su) E.shock.col = BLUE
	E.bluewash.a = 0.55 * M.pulse(t, EYES + 0.03, 0.25)
	E.flash.a = 0.9 * M.pulse(t, EYES, 0.07) + 0.6 * M.pulse(t, HOLD - 0.1, 0.3) + M.smooth(M.lin(t, 14.0, S.T))
	extras(N, E, t, EYES, BLUE)
end

-- played by StarterPlayerScripts.SOPBlessingCutscenes (mode "2D" -> run2D -> play2D) through the shared Neo engine
function S.play2D(C) local Neo = require(script.Parent:WaitForChild("Neo", 5)) return Neo.play(C, S) end
S.IMG = { "rbxassetid://108429082853932", "rbxassetid://108801318539439", "rbxassetid://111282535438488", "rbxassetid://119308620110959", "rbxassetid://121433063647755", "rbxassetid://130109415665622", "rbxassetid://130989170400797", "rbxassetid://135880945332792", "rbxassetid://138048647679996", "rbxassetid://139676754099251", "rbxassetid://72483326656233", "rbxassetid://78782475819902", "rbxassetid://83876228146362", "rbxassetid://84117587045533" } -- preloaded by the shell before the screen goes black
S.CUES = { { key = "track", id = 80235001403795, vol = 0.75 } } -- the cutscene's own sound (timed to its beats, then the reveal sting)
return S
