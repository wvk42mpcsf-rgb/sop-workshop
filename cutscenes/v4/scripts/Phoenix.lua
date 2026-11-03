-- Phoenix (Tab, Nov 3 2026, cutscenes v4): LEGENDARY, 7.4 s. FIRE + FEATHERS: ember swarms, flame tongues, heat streaks, a feather
-- mandala, rings of fire. Font: Bangers. Palette: deep orange -> gold -> white-hot (never crimson; that is Berserker's).
-- Beats: an ember falls through a dark ash-storm ("FROM THE ASHES") -> it lands and dies, the words crumble to grey ash -> silence,
-- only ash drifting, one faint heartbeat -> the ash swirls back in and reignites: flame ring, fire rings, the feather mandala, embers
-- spiralling up, the core goes white-hot -> it inhales -> HIT: the firebird bursts up with wings across the screen, feathers and embers
-- explode out, "REBORN" -> white-hot fade -> reveal. Built from UI primitives + the approved phoenix line-art sprites, tinted.
local S = { mode = "2D", key = "Phoenix", blessing = "Phoenix", rarity = "LEGENDARY", T = 7.4 }
local OR = { 1, 0.45, 0.06 }
local GO = { 1, 0.75, 0.2 }
local HOT = { 1, 0.95, 0.75 }
local EMB = { 1, 0.3, 0.02 }
local ASH = { 0.45, 0.43, 0.42 }
local BG = { 0.035, 0.012, 0.004 }
S.hue = { 1, 0.6, 0.15 }
-- track re-cut (approved Phoenix track): bed 0-3.7, silence 3.8-4.5, HIT 4.6, sting 7.4
S.cues = { { at = 1.7, pos = 3.8 }, { at = 2.4, pos = 3.8 }, { at = 3.05, pos = 0.6 }, { at = 4.4, pos = 4.4 } }
local E = {}
local LAND, RE, HIT = 1.55, 3.05, 4.6
local function clamp(x, a, b) if x < a then return a elseif x > b then return b end return x end

function S.build(N)
	local M = N.M
	local h = M.hash
	E.bg = N.rect({ full = true, screen = true, col = BG, z = 1 })
	E.smoke = {}
	for i = 1, 5 do E.smoke[i] = N.img("g_smoke", { s = 1.2 + 0.5 * h(i), ar = 1.6, col = { 0.3, 0.1, 0.03 }, z = 2, screen = true, x0 = (h(i * 3) - 0.5) * 1.4, y0 = (h(i * 7) - 0.5) * 0.8 }) end
	E.haze = N.img("g_glow", { s = 2.3, ar = 1.7, col = OR, z = 2, screen = true })
	-- storm sparks (diagonal falling streaks)
	E.rain = {}
	for i = 1, 40 do E.rain[i] = N.rect({ w = 0.06 + 0.08 * h(i * 2.2), h = 0.003, col = (i % 3 == 0) and GO or OR, z = 3, screen = true, grad = "x", x0 = h(i * 1.3) * 2.2 - 1.1, y0 = h(i * 4.1), sp = 0.8 + 0.8 * h(i * 6.6) }) end
	-- the falling ember + trail
	E.eG = N.img("g_glow", { s = 0.25, col = OR, z = 10 })
	E.e = N.dot({ s = 0.022, col = HOT, z = 11 })
	E.trail = {}
	for i = 1, 22 do E.trail[i] = N.dot({ s = 0.016 * (1 - i / 24), col = (i % 2 == 0) and GO or OR, z = 10, kk = i }) end
	E.t1 = N.letters("FROM THE ASHES", { font = "bang", ts = 0.09, adv = 0.062, col = GO, z = 40, screen = true, scol = EMB, sa = 0.8 })
	-- ash / ember particles (the same particles: grey ash when dead, embers when reborn)
	E.p = {}
	for i = 1, 90 do E.p[i] = N.rect({ w = 0.008 + 0.012 * h(i * 3.3), h = 0.006 + 0.006 * h(i * 1.9), col = ASH, z = 12, ang = h(i * 5.1) * 6.283, r0 = 0.05 + 0.85 * h(i * 2.7) ^ 0.7,
		sp = 0.3 + 0.6 * h(i * 8.3), rs = (h(i * 4.4) - 0.5) * 300, ph = h(i * 9.9) }) end
	-- rings of fire, flame ring, feather mandala, heat streaks, updraft embers
	E.fr = {}
	for i = 1, 6 do E.fr[i] = N.ring({ s = 0.3, th = 0.006, col = (i % 2 == 0) and GO or OR, z = 6 }) end
	E.fl = {}
	for i = 1, 40 do E.fl[i] = N.rect({ w = 0.2, h = 0.02, col = (i % 3 == 0) and GO or OR, z = 7, grad = "x1", ang = (i - 1) / 40 * 6.283 + (h(i * 1.9) - 0.5) * 0.12, ph = h(i * 3.7) }) end
	E.fl2 = {}
	for i = 1, 18 do E.fl2[i] = N.rect({ w = 0.12, h = 0.018, col = HOT, z = 8, grad = "x1", ang = (i - 0.5) / 18 * 6.283, ph = h(i * 6.1) }) end
	E.man = {}
	for i = 1, 16 do E.man[i] = N.img("phoenix_feather", { s = 0.2, ar = 0.89, col = (i % 2 == 0) and GO or OR, z = 9, ang = (i - 1) / 16 * 6.283 }) end
	E.man2 = {}
	for i = 1, 10 do E.man2[i] = N.img("ph_feather", { s = 0.12, ar = 0.6, col = HOT, z = 9, ang = (i - 0.5) / 10 * 6.283 }) end
	E.heat = {}
	for i = 1, 16 do E.heat[i] = N.rect({ w = 0.5 + 0.6 * h(i * 2.9), h = 0.004, col = GO, z = 5, screen = true, grad = "x", y0 = h(i * 7.7), x0 = (h(i * 3.1) - 0.5) * 1.2, sp = 0.15 + 0.2 * h(i) }) end
	E.up = {}
	for i = 1, 60 do E.up[i] = N.dot({ s = 0.004 + 0.008 * h(i * 1.7), col = (i % 3 == 0) and HOT or ((i % 3 == 1) and GO or OR), z = 13, screen = true,
		x0 = (h(i * 2.3) - 0.5) * 1.9, ph = h(i * 5.3), sp = 0.25 + 0.5 * h(i * 7.1), wob = h(i * 9.1) * 6 }) end
	E.core = N.img("g_glow", { s = 0.6, col = GO, z = 14 })
	E.coreW = N.dot({ s = 0.05, col = HOT, z = 15 })
	E.coreR = N.img("g_rays", { s = 1.0, col = GO, z = 5 })
	-- the firebird + its burst
	E.burst = N.img("g_burst", { s = 1.6, col = GO, z = 16 })
	E.birdG = N.img("g_glow", { s = 1.6, ar = 1.3, col = OR, z = 17 })
	E.birdB = N.img("phoenix_bird", { s = 1.0, ar = 0.93, col = OR, z = 18 })
	E.bird = N.img("phoenix_bird", { s = 1.0, ar = 0.93, col = HOT, z = 19 })
	E.sw = {}
	for i = 1, 4 do E.sw[i] = N.ring({ s = 0.2, th = 0.012, col = (i % 2 == 0) and OR or HOT, z = 20 }) end
	E.ex = {}
	for i = 1, 28 do E.ex[i] = N.img((i % 2 == 0) and "phoenix_feather" or "ph_feather", { s = 0.08 + 0.12 * h(i * 3.9), ar = (i % 2 == 0) and 0.89 or 0.6, col = (i % 3 == 0) and HOT or GO, z = 21,
		ang = h(i * 6.7) * 6.283, sp = 0.5 + 1.0 * h(i * 2.1), rs = (h(i * 8.8) - 0.5) * 500 }) end
	E.t2 = N.letters("REBORN", { font = "bang", ts = 0.2, adv = 0.13, col = HOT, z = 42, screen = true, scol = EMB, sa = 0.95 })
	E.white = N.rect({ full = true, screen = true, col = HOT, z = 85 })
	E.flash = N.rect({ full = true, screen = true, col = { 1, 1, 1 }, z = 90 })
	E.vign = N.img("g_vign", { s = 1.15, ar = 1.9, screen = true, z = 80, col = { 0, 0, 0 } })
end

function S.frame(N, t)
	local M = N.M
	local h = M.hash
	local cam = N.cam
	cam.x, cam.y, cam.z, cam.rot = 0, 0, 1, 0
	local dead = M.smooth(M.lin(t, LAND, LAND + 0.7)) * (1 - M.smooth(M.lin(t, RE, RE + 0.6)))
	local re = M.smooth(M.lin(t, RE, HIT - 0.3))
	local inhale = M.smooth(M.lin(t, HIT - 0.3, HIT))
	local post = (t >= HIT) and 1 or 0
	local stormA = (1 - M.smooth(M.lin(t, LAND, LAND + 0.5)))
	E.bg.a = 1
	E.bg.col = M.mix(BG, { 0.08, 0.025, 0.005 }, re)
	for i, s in ipairs(E.smoke) do s.x = s.x0 + math.sin(t * 0.3 + i) * 0.1 s.y = s.y0 - t * 0.02 s.rot = t * 6 * (i % 2 == 0 and 1 or -1) s.a = 0.5 * (stormA + 0.6 * dead + 0.4 * re) s.col = M.mix({ 0.3, 0.1, 0.03 }, { 0.12, 0.12, 0.12 }, dead) end
	E.haze.a = 0.2 * stormA + 0.45 * re * (1 - inhale) + 0.5 * post
	for i, r in ipairs(E.rain) do
		local u = (r.y0 + t * r.sp) % 1
		r.x = r.x0 - u * 0.6 r.y = -0.6 + u * 1.2 r.rot = 62 r.a = 0.8 * stormA
	end
	-- the ember falls (world) from upper right to centre
	local f = M.lin(t, 0.0, LAND)
	local ex, ey = 0.55 * (1 - f) ^ 1.2 + 0.03 * math.sin(t * 9) * (1 - f), -0.55 + 0.55 * f ^ 1.6
	local alive = 1 - M.smooth(M.lin(t, LAND + 0.1, LAND + 0.8))
	E.e.x = ex E.e.y = ey E.e.a = (t < RE) and (0.4 + 0.6 * alive) or 0 E.e.s = 0.022 * (0.5 + 0.5 * alive) E.e.col = M.mix(ASH, HOT, alive)
	E.eG.x = ex E.eG.y = ey E.eG.a = (t < RE) and (0.9 * alive + 0.25 * M.pulse(t, 2.7, 0.35)) or 0 E.eG.s = 0.25 + 0.15 * math.sin(t * 13) * alive + 0.2 * M.pulse(t, LAND, 0.3)
	for i, d in ipairs(E.trail) do
		local tt = math.max(0, t - i * 0.03)
		local ff = M.lin(tt, 0.0, LAND)
		d.x = 0.55 * (1 - ff) ^ 1.2 + 0.03 * math.sin(tt * 9) * (1 - ff) + (h(i + math.floor(t * 20)) - 0.5) * 0.01
		d.y = -0.55 + 0.55 * ff ^ 1.6 d.a = (t < LAND) and (0.9 * (1 - i / 23)) or 0
	end
	N.typeLine(E.t1, t, 0, -0.3, 0.25, 14, LAND + 0.25, 1 - M.lin(t, LAND + 1.0, LAND + 1.3))
	for _, e in ipairs(E.t1) do e.col = M.mix(GO, ASH, M.smooth(M.lin(t, LAND, LAND + 0.4))) end
	-- particles: puff of ash at the landing, drift up in the silence, then spiral in and reignite as embers, then blast out at the HIT
	for i, p in ipairs(E.p) do
		local x, y, a, col
		if t < RE then
			local u = math.max(0, t - LAND)
			local r = p.r0 * M.out3(math.min(1, u / 0.9)) * 0.7
			x = math.cos(p.ang) * r * 1.3 y = math.sin(p.ang) * r * 0.8 - u * 0.05 * p.sp + math.sin(t * 2 + i) * 0.01
			a = (t > LAND) and (0.75 * (0.5 + 0.5 * h(i + math.floor(t * 8)))) or 0
			col = ASH
		elseif t < HIT then
			local u = M.smooth(M.lin(t, RE, HIT - 0.15))
			local r0 = p.r0 * 0.7 * (1 - u) + 0.05 * u
			local an = p.ang + u * (3 + 2 * p.sp)
			x = math.cos(an) * r0 * 1.3 y = math.sin(an) * r0 * 0.8
			a = 0.9
			col = M.mix(ASH, (i % 2 == 0) and GO or OR, M.smooth(M.lin(t, RE + p.ph * 0.6, RE + 0.4 + p.ph * 0.6)))
		else
			local u = M.lin(t, HIT, S.T)
			local r = 0.05 + (0.5 + 1.2 * p.sp) * M.out3(u)
			x = math.cos(p.ang) * r * 1.3 y = math.sin(p.ang) * r * 0.8 - 0.2 * u
			a = 0.95 * (1 - u)
			col = (i % 3 == 0) and HOT or GO
		end
		p.x = x p.y = y p.a = a p.col = col p.rot = p.rs * t
	end
	-- rebirth layers
	local fire = re * (1 - 0.6 * inhale) + post
	for i, r in ipairs(E.fr) do
		local ff = ((t * 0.6 + i / 6) % 1)
		r.s = (0.25 + 1.6 * ff) * (1 + post * 0.6) r.a = fire * 0.7 * math.sin(ff * math.pi) r.th = 0.004 + 0.01 * (1 - ff)
	end
	for i, l in ipairs(E.fl) do
		local L = (0.06 + 0.24 * l.ph * (0.5 + 0.5 * math.sin(t * 14 + l.ph * 20))) * (0.5 + re + post * 1.2) * (1 - 0.5 * inhale)
		local an = l.ang + t * 0.5 + 0.08 * math.sin(t * 11 + i)
		local r0 = 0.16 + 0.02 * math.sin(t * 9 + i)
		l.w = L l.h = 0.01 + 0.025 * l.ph * (1 - 0.3 * math.sin(t * 17 + i)) l.x = math.cos(an) * (r0 + L / 2) l.y = math.sin(an) * (r0 + L / 2) l.rot = math.deg(an) l.a = fire * 0.85
	end
	for i, l in ipairs(E.fl2) do
		local L = (0.08 + 0.1 * (0.5 + 0.5 * math.sin(t * 19 + l.ph * 30))) * (0.5 + re + post)
		local an = l.ang - t * 0.8
		l.w = L l.x = math.cos(an) * (0.1 + L / 2) l.y = math.sin(an) * (0.1 + L / 2) l.rot = math.deg(an) l.a = fire * 0.9
	end
	local manS = M.out3(M.lin(t, RE + 0.3, HIT - 0.3))
	for i, m in ipairs(E.man) do
		local an = m.ang + t * 0.7
		local rr = (0.2 + 0.18 * manS) * (1 - 0.3 * inhale) + 0.5 * M.out3(M.lin(t, HIT, HIT + 0.8))
		m.x = math.cos(an) * rr m.y = math.sin(an) * rr m.rot = math.deg(an) + 90 m.s = 0.12 + 0.1 * manS m.a = (re * manS * (1 - 0.4 * inhale)) + post * (1 - M.lin(t, HIT, HIT + 1.2))
	end
	for i, m in ipairs(E.man2) do
		local an = m.ang - t * 1.1
		local rr = 0.15 * manS
		m.x = math.cos(an) * rr m.y = math.sin(an) * rr m.rot = math.deg(an) + 90 m.a = re * manS * (1 - inhale) * 0.9
	end
	for i, s in ipairs(E.heat) do
		local u = (s.y0 + t * s.sp) % 1
		s.y = 0.55 - u * 1.1 s.x = s.x0 + math.sin(t * 3 + i) * 0.05 s.a = (0.35 * re + 0.3 * post) * math.sin(u * math.pi)
	end
	for i, d in ipairs(E.up) do
		local u = (d.ph + t * d.sp) % 1
		d.x = d.x0 + math.sin(t * 2 + d.wob) * 0.04 d.y = 0.6 - u * 1.2 d.a = (0.9 * re + 0.9 * post + 0.55 * stormA) * math.sin(u * math.pi)
	end
	local beat = M.pulse(t, 2.7, 0.35)
	E.core.a = 0.9 * re * (1 - 0.5 * inhale) + 0.4 * beat * dead E.core.s = (0.4 + 0.6 * re) * (1 - 0.5 * inhale) + 0.08 * math.sin(t * 20) * re E.core.col = M.mix(OR, HOT, re)
	E.coreW.a = re E.coreW.s = 0.04 + 0.12 * re * (1 - 0.7 * inhale)
	E.coreR.a = 0.5 * re * (1 - inhale) E.coreR.rot = t * 20 E.coreR.s = 0.8 + 0.8 * re
	-- HIT: the firebird
	local b = M.outBack(M.lin(t, HIT, HIT + 0.45))
	local flap = 1 + 0.06 * math.sin((t - HIT) * 7)
	E.bird.a = post * (1 - M.lin(t, S.T - 0.5, S.T)) E.bird.s = (0.15 + 0.95 * b) * flap E.bird.ar = 0.93 * (1 + 0.08 * math.sin((t - HIT) * 7))
	E.bird.y = 0.5 * (1 - M.out3(M.lin(t, HIT, HIT + 0.35))) - 0.07
	E.birdB.a = post * 0.7 E.birdB.s = E.bird.s * 1.12 E.birdB.ar = E.bird.ar E.birdB.y = E.bird.y
	E.birdG.a = post * 0.8 E.birdG.s = 1.2 + 0.3 * math.sin(t * 6) E.birdG.y = E.bird.y
	E.burst.a = post * (1 - M.lin(t, HIT, HIT + 1.3)) * 0.9 E.burst.s = 0.8 + 1.8 * M.out3(M.lin(t, HIT, HIT + 0.7)) E.burst.rot = t * 25
	for i, s in ipairs(E.sw) do
		local w = M.lin(t, HIT + i * 0.06, HIT + 0.8 + i * 0.1)
		s.s = 0.1 + (2.2 + i * 0.5) * M.out3(w) s.a = (t >= HIT + i * 0.06 and w < 1) and (1 - w) or 0 s.th = 0.016 * (1 - w) + 0.002
	end
	for i, x in ipairs(E.ex) do
		local u = M.lin(t, HIT, S.T)
		local d = (0.1 + x.sp) * M.out3(u)
		x.x = math.cos(x.ang) * d * 1.3 x.y = math.sin(x.ang) * d * 0.8 + 0.25 * u * u x.rot = x.rs * u x.a = post * (1 - M.lin(t, HIT + 1.4, S.T))
	end
	N.typeLine(E.t2, t, 0, 0.41, HIT + 0.25, 18, nil, post)
	for i, e in ipairs(E.t2) do e.ts = 0.2 * (1 + 0.8 * M.pulse(t, HIT + 0.25 + (i - 1) / 18, 0.15)) end
	E.white.a = M.smooth(M.lin(t, S.T - 0.9, S.T))
	E.flash.a = math.max(0.35 * M.pulse(t, LAND, 0.15), 1.0 * M.pulse(t, HIT, 0.32))
	E.vign.a = 0.6 * (1 - post * 0.5)
	-- camera: rumble during the rebirth build, punch + shake at the HIT
	local rum = re * (1 - inhale) * 0.012 + M.pulse(t, HIT, 0.5) ^ 2 * 0.05
	cam.x = M.noise(t * 40, 1) * rum cam.y = M.noise(t * 40, 2) * rum
	cam.z = 1 + 0.12 * re - 0.08 * inhale + 0.18 * M.pulse(t, HIT, 0.3)
end

function S.play2D(C) local Neo = require(script.Parent:WaitForChild("Neo", 5)) return Neo.play(C, S) end
return S
