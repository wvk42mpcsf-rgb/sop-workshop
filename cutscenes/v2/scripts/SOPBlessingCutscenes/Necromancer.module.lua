-- Necromancer (Tab, Nov 3 2026, cutscenes v2): MYTHICAL, ~10.8 s. Toxic green. Signature: two staffs rise and charge, the ground cracks
-- open with green light, skeleton hands claw up out of it, a wave of skeletons (skulls, ribcages, hands) rises in green light, a beat of
-- silence with only their eyes lit, then the emblem bursts up. Emblem: a skull over two crossed necromancer staffs (no star).
-- Text: "THE DEAD ANSWER" typed (Fondamento); "NECROMANCER" after.
local S = { mode = "2D", key = "Necromancer", blessing = "Necromancer", rarity = "MYTHICAL", T = 10.8 }
local GR = { 0.35, 1, 0.25 }
S.hue = GR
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
local STAFF0, CRACK, HANDS, WAVE, SIL0, HIT = 0.8, 3.3, 3.9, 5.0, 6.6, 7.2
function S.build(N)
	E = common(N, GR, "ne_main", 0.74)
	E.fog = {}
	for i = 1, 5 do E.fog[i] = N.img("g_smoke", { s = 0.8, z = 3, col = GR }) end
	E.circle = N.img("magic", { s = 1.0, ar = 3.2, z = 4, col = GR })
	E.staffL = N.img("ne_main", { s = 0.1, z = 1 }) -- placeholder (unused)
	E.cracks = N.img("cracks", { s = 0.75, ar = 2.6, z = 12, col = { 0.6, 1, 0.5 } })
	E.crackGlow = N.img("g_glow", { s = 0.5, ar = 4.5, z = 11, col = GR })
	E.beams = {}
	for i = 1, 6 do E.beams[i] = N.img("g_streak", { s = 0.08, ar = 14, z = 10, rot = 90, col = GR }) end
	E.hands = {}
	for i = 1, 11 do E.hands[i] = N.img("ne_hand", { s = 0.3, z = (i % 3 == 0) and 40 or 14 }) end
	E.wave = {}
	for i = 1, 24 do
		local k = (i % 3 == 0) and "ne_rib" or ((i % 3 == 1) and "ne_skull" or "ne_hand")
		E.wave[i] = N.img(k, { s = 0.15, z = (i % 4 == 0) and 43 or 15 })
	end
	E.eyes = {}
	for i = 1, 16 do E.eyes[i] = N.img("g_glow", { s = 0.03, z = 50, col = GR }) end
	E.orbs = { N.img("g_glow", { s = 0.12, z = 20, col = GR }), N.img("g_glow", { s = 0.12, z = 20, col = GR }) }
	E.text = N.letters("THE DEAD ANSWER", { font = "fond", ts = 0.06, adv = 0.048, col = { 0.85, 1, 0.8 }, z = 32, scol = GR, sa = 0.5 })
	E.title = N.letters("NECROMANCER", { font = "fond", ts = 0.105, adv = 0.083, col = { 0.92, 1, 0.9 }, z = 33, scol = GR, sa = 0.8 })
	E.tglow = N.img("g_glow", { s = 0.3, ar = 6, col = GR, z = 31 })
	E.greenwash = N.rect({ full = true, screen = true, col = GR, z = 70 })
end
function S.frame(N, t)
	local M = N.M
	local cam = N.cam
	local hit = M.pulse(t, HIT, 1.2)
	local quake = M.win(t, CRACK, SIL0, 0.1, 0.2) * (0.006 + 0.01 * M.pulse(t, CRACK, 0.6))
	local sh = hit ^ 1.5 * 0.05 + quake
	cam.z = 1 + 0.05 * M.smooth(M.lin(t, 0, SIL0)) + 0.3 * M.pulse(t, HIT, 0.35) ^ 2 - 0.04 * M.lin(t, HIT + 0.4, S.T)
	cam.x = M.noise(t * 22, 1) * sh cam.y = M.noise(t * 22, 2) * sh cam.rot = M.noise(t * 16, 3) * sh * 30
	local after = (t >= HIT) and 1 or 0
	local sil = (t >= SIL0 and t < HIT)
	E.bg.a = 1 E.bg.col = sil and { 0, 0.004, 0 } or M.mix({ 0.0, 0.015, 0.005 }, { 0.02, 0.09, 0.02 }, M.win(t, CRACK, SIL0, 1, 0.2) + after * 0.7)
	E.haze.a = (0.05 + 0.15 * M.win(t, STAFF0, SIL0, 1, 0.1) + 0.25 * M.win(t, WAVE, SIL0, 0.5, 0.1)) + after * 0.4 E.haze.y = 0.3 - 0.3 * after
	E.vign.a = 0.9
	for i, e in ipairs(E.fog) do
		e.x = -1.2 + ((t * 0.06 * (i % 2 == 0 and 1 or -1) + i * 0.45) % 2.4) e.y = 0.42 - 0.04 * i % 0.1 e.s = 0.7 + 0.1 * i e.rot = t * 6 + i * 50
		e.a = 0.22 * M.win(t, 0, SIL0, 1.2, 0.2) + 0.15 * after
	end
	-- the summoning circle on the ground (flat, squashed), lights up as the staffs charge
	E.circle.a = 0.15 + 0.5 * M.win(t, STAFF0, SIL0, 1.5, 0.1) * (0.8 + 0.2 * math.sin(t * 6)) E.circle.y = 0.37 E.circle.s = 0.45 E.circle.ar = 3.2 E.circle.rot = 0
	if sil then E.circle.a = 0 end
	-- staffs (the emblem's own staff orbs at the sides rising): shown as two glowing orbs + the emblem faint
	local rise = M.out3(M.lin(t, STAFF0, STAFF0 + 1.4))
	for k, o in ipairs(E.orbs) do
		local side = (k == 1) and -1 or 1
		o.x = side * 0.55 o.y = M.lerp(0.6, -0.1, rise) o.s = 0.1 + 0.08 * math.sin(t * 7 + k) + 0.15 * M.win(t, 2.4, CRACK, 0.6, 0.1)
		o.a = M.win(t, STAFF0, SIL0, 0.3, 0.1) * 0.9
	end
	E.emb.a = 0.22 * M.win(t, 1.6, CRACK, 0.8, 0.4) + after E.emb.y = (after == 1) and (-0.08) or -0.05
	E.emb.s = (after == 1) and (M.lerp(0.3, 0.8, M.outBack(M.lin(t, HIT, HIT + 0.4))) * (1 + 0.012 * math.sin(t * 3))) or 0.7
	-- ground cracks + light bleeding up
	local cu = M.out3(M.lin(t, CRACK, CRACK + 0.35))
	E.cracks.a = (t >= CRACK and not sil) and 0.95 or 0 E.cracks.s = 0.65 * cu + 0.01 E.cracks.y = 0.36 E.cracks.ar = 2.6
	if after == 1 then E.cracks.a = 0.5 end
	E.crackGlow.a = (t >= CRACK and not sil) and (0.6 + 0.3 * math.sin(t * 9)) or 0 E.crackGlow.y = 0.38 E.crackGlow.s = 0.45 * cu + 0.01
	for i, e in ipairs(E.beams) do
		e.x = (i - 3.5) * 0.22 + M.noise(t * 0.5, i) * 0.05 e.y = 0.1 e.s = 0.12 e.ar = 9 + 3 * M.hash(i) e.rot = 90 + (i - 3.5) * 4
		e.a = M.win(t, CRACK + 0.2 + i * 0.08, SIL0, 0.3, 0.05) * (0.35 + 0.25 * math.sin(t * 5 + i))
	end
	-- skeleton hands claw up out of the cracks (rise, then grasp: a twitchy rotation)
	for i, e in ipairs(E.hands) do
		local front = (i % 3 == 0)
		local ti = HANDS + M.hash(i * 3.3) * 1.2
		local u = M.out3(M.lin(t, ti, ti + 0.45))
		e.x = (i - 6) * 0.15 + (M.hash(i * 7.7) - 0.5) * 0.08 e.s = front and 0.42 or 0.26
		e.y = M.lerp(0.75, front and 0.32 or 0.26, u) - 0.03 * math.sin(t * 3 + i)
		e.rot = (M.hash(i * 2.9) - 0.5) * 30 + M.noise(t * 6, i) * 10 * u
		e.a = ((t >= ti) and 1 or 0) * ((sil and 0) or 1) * (1 - after) * (front and 0.95 or 0.75)
		e.col = { 1, 1, 1 }
	end
	-- the skeleton wave: rows of skulls / ribcages / hands rising from below in green light
	for i, e in ipairs(E.wave) do
		local front = (i % 4 == 0)
		local ti = WAVE + M.hash(i * 5.1) * 1.0
		local u = M.lin(t, ti, ti + 1.6)
		e.x = (M.hash(i * 9.3) - 0.5) * 1.75 e.s = front and 0.24 or (0.12 + 0.06 * M.hash(i))
		e.y = M.lerp(0.8, 0.05 - 0.25 * M.hash(i * 4.4), M.out3(u)) + math.sin(t * 2 + i) * 0.01
		if after == 1 then e.y = e.y - 1.4 * M.in3(M.lin(t, HIT, HIT + 0.9)) end -- blasted up past the camera
		e.rot = (M.hash(i * 1.7) - 0.5) * 30 e.a = ((t >= ti) and 1 or 0) * (sil and 0.06 or 0.85)
	end
	-- the silence: only eyes in the dark
	for i, e in ipairs(E.eyes) do
		local w = E.wave[i]
		e.x = w.x + ((i % 2 == 0) and 0.012 or -0.012) * (w.s / 0.15) e.y = w.y - 0.008 * (w.s / 0.15) e.s = 0.04 * (w.s / 0.15)
		e.a = sil and (0.9 * M.lin(t, SIL0, SIL0 + 0.15)) or 0
	end
	E.rays.a = after * (0.5 + 0.5 * M.pulse(t, HIT, 1)) + 0.2 * M.win(t, WAVE, SIL0, 0.5, 0.1) E.rays.rot = t * 9 E.rays.y = -0.06
	E.ring1.a = after * 0.6 E.ring1.rot = t * 12 E.ring1.y = -0.06 E.ring1.s = 1.1
	E.ring2.a = after * 0.6 E.ring2.rot = -t * 20 E.ring2.y = -0.06 E.ring2.s = 0.9
	N.typeLine(E.text, t, 0, -0.32, 1.4, 11, SIL0 - 0.3)
	for i, e in ipairs(E.title) do
		local ti = HIT + 0.55 + (i - 1) * 0.06
		local u = M.lin(t, ti, ti + 0.12)
		e.x = e.bx e.y = 0.38 e.a = (t >= ti) and 1 or 0 e.ts = 0.095 * (1 + 0.8 * (1 - M.out3(u))) e.rot = 0
	end
	E.tglow.a = 0.5 * M.win(t, HIT + 0.55, S.T, 0.3, 0.2) E.tglow.y = 0.38
	local su = M.lin(t, HIT, HIT + 0.8)
	E.shock.s = 0.2 + 2.6 * M.out3(su) E.shock.a = after * (1 - su)
	E.greenwash.a = 0.5 * M.pulse(t, HIT + 0.05, 0.2) + 0.2 * M.pulse(t, CRACK, 0.2)
	E.flash.a = M.pulse(t, HIT, 0.08) + M.smooth(M.lin(t, 10.1, S.T))
	extras(N, E, t, HIT, GR)
end

-- played by StarterPlayerScripts.SOPBlessingCutscenes (mode "2D" -> run2D -> play2D) through the shared Neo engine
function S.play2D(C) local Neo = require(script.Parent:WaitForChild("Neo", 5)) return Neo.play(C, S) end
S.IMG = { "rbxassetid://108429082853932", "rbxassetid://108801318539439", "rbxassetid://111282535438488", "rbxassetid://130989170400797", "rbxassetid://133284976593155", "rbxassetid://135880945332792", "rbxassetid://136809349067615", "rbxassetid://138048647679996", "rbxassetid://139676754099251", "rbxassetid://72483326656233", "rbxassetid://78782475819902", "rbxassetid://83876228146362", "rbxassetid://84117587045533", "rbxassetid://86357998692900" } -- preloaded by the shell before the screen goes black
S.CUES = { { key = "track", id = 81182753996540, vol = 0.75 } } -- the cutscene's own sound (timed to its beats, then the reveal sting)
return S
