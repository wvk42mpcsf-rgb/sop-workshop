-- Infinity (Tab, Nov 3 2026, cutscenes v2): MYTHICAL, ~10.5 s. Violet / magenta. Signature: an infinite mirror tunnel of the infinity
-- sign (each layer inside the next, flying at the camera forever), it speeds up, reverses and COLLAPSES to a single point, one beat of
-- silence, then the point explodes into the emblem. Emblem: the infinity sign + its visor (no star). Text: "THERE IS NO END" typed
-- (Michroma), pulled into the collapse; "INFINITY" after.
local S = { mode = "2D", key = "Infinity", blessing = "Infinity", rarity = "MYTHICAL", T = 10.5 }
local VIO = { 0.75, 0.25, 1 }
local MAG = { 1, 0.25, 0.75 }
S.hue = VIO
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
local NL = 14
local TUN0, FAST, COL0, COL1, HIT = 0.9, 4.2, 5.4, 6.5, 7.15
function S.build(N)
	E = common(N, VIO, "in_lock", 0.66)
	E.layers = {}
	for i = 1, NL do E.layers[i] = N.img("in_main", { s = 0.5, z = 5 + i }) end
	E.frames = {}
	for i = 1, NL do E.frames[i] = N.img("g_ring", { s = 0.5, z = 5 + i }) end
	E.visors = {}
	for i = 1, 8 do E.visors[i] = N.img("in_visor", { s = 0.12, z = 30 }) end
	E.streaks = {}
	for i = 1, 24 do E.streaks[i] = N.img("g_streak", { s = 0.02, ar = 14, z = 25 }) end
	E.point = N.img("g_glow", { s = 0.05, z = 40, col = { 1, 1, 1 } })
	E.text = N.letters("THERE IS NO END", { font = "tech", ts = 0.05, adv = 0.045, col = { 0.95, 0.85, 1 }, z = 32, scol = VIO, sa = 0.5 })
	E.title = N.letters("INFINITY", { font = "tech", ts = 0.1, adv = 0.1, col = { 1, 0.95, 1 }, z = 33, scol = MAG, sa = 0.8 })
	E.tglow = N.img("g_glow", { s = 0.3, ar = 5, col = MAG, z = 31 })
	E.visor = N.img("in_visor", { s = 0.4, z = 34 })
end
function S.frame(N, t)
	local M = N.M
	local cam = N.cam
	local hit = M.pulse(t, HIT, 1.2)
	local sh = hit ^ 1.5 * 0.05 + M.win(t, FAST, COL1, 0.5, 0.1) * 0.006
	cam.z = 1 + 0.3 * M.pulse(t, HIT, 0.35) ^ 2 - 0.04 * M.lin(t, HIT + 0.4, S.T)
	cam.x = M.noise(t * 22, 1) * sh cam.y = M.noise(t * 22, 2) * sh
	cam.rot = M.noise(t * 16, 3) * sh * 30 + 6 * M.smooth(M.lin(t, TUN0, COL0)) * math.sin(t * 0.8)
	local after = (t >= HIT) and 1 or 0
	E.bg.a = 1 E.bg.col = M.mix({ 0.02, 0.0, 0.04 }, { 0.07, 0.01, 0.12 }, M.win(t, TUN0, COL1, 1.5, 0.3) + after * 0.8)
	if t >= COL1 and t < HIT then E.bg.col = { 0, 0, 0 } end
	E.haze.a = 0.06 + 0.14 * M.win(t, TUN0, COL1, 1.2, 0.4) + 0.4 * after E.haze.col = M.mix(VIO, MAG, 0.5 + 0.5 * math.sin(t * 1.3))
	E.vign.a = 0.9
	-- the tunnel: layer depth d runs forever (fractional part), speed ramps up, then the whole tunnel shrinks to the point
	local spd = 0.25 + 1.6 * M.smooth(M.lin(t, 2.0, FAST)) + 1.5 * M.smooth(M.lin(t, FAST, COL0))
	local trav = 0.25 * (t - TUN0) + 1.6 * math.max(0, t - 2) * M.smooth(M.lin(t, 2.0, FAST)) * 0.5 + 1.5 * math.max(0, t - FAST) * M.smooth(M.lin(t, FAST, COL0)) * 0.5
	local collapse = M.in3(M.lin(t, COL0, COL1))
	local tunOn = M.win(t, TUN0, COL1, 0.8, 0.01)
	for i = 1, NL do
		local d = ((i - 1) / NL + trav) % 1 -- 0 far .. 1 near
		local sc = 0.06 * (2.8 ^ (d * 4)) -- exponential depth
		sc = sc * (1 - collapse)
		local fade = M.clamp01(d * 4) * M.clamp01((1 - d) * 4) ^ 1.5
		local col = (i % 2 == 0) and VIO or MAG
		local L, F = E.layers[i], E.frames[i]
		L.s = sc L.rot = (d - 0.5) * 50 * math.sin(t * 0.7) L.a = tunOn * fade * 0.6 L.col = M.mix(col, { 1, 1, 1 }, 0.3 * d) L.y = 0
		F.s = sc * 1.25 F.rot = -L.rot F.a = tunOn * fade * 0.25 F.col = col
	end
	-- light streaks rushing past (out of the tunnel), then sucked inward during the collapse
	for i, e in ipairs(E.streaks) do
		local ang = M.hash(i * 3.1) * 360
		local u = (t * (0.6 + spd * 0.5) + M.hash(i * 7.3)) % 1
		local r = (t < COL0) and (0.1 + 1.1 * u ^ 2) or (M.lerp(1.2, 0, M.lin(t, COL0 + M.hash(i) * 0.4, COL1)) )
		e.x = math.cos(math.rad(ang)) * r e.y = math.sin(math.rad(ang)) * r e.rot = ang e.s = 0.012 e.ar = 6 + 18 * (spd / 3)
		e.col = (i % 2 == 0) and VIO or { 1, 0.8, 1 }
		e.a = M.win(t, 2.4, COL1, 0.6, 0.05) * ((t < COL0) and (u * 0.9) or 0.9)
	end
	-- typed line, then pulled into the collapse
	N.typeLine(E.text, t, 0, 0.36, 1.3, 12, nil)
	local pull = M.in3(M.lin(t, COL0 - 0.2, COL0 + 0.6))
	for _, e in ipairs(E.text) do e.x = e.x * (1 - pull) e.y = e.y * (1 - pull) e.ts = 0.05 * (1 - pull) + 0.001 e.a = e.a * (1 - pull) end
	-- the single point in the silence (beats once), then it explodes
	local beat = M.pulse(t, COL1 + 0.25, 0.3)
	E.point.a = (t >= COL1 - 0.2 and t < HIT) and (0.7 + 0.3 * beat) or (after * M.pulse(t, HIT, 0.5))
	E.point.s = (t < HIT) and (0.04 + 0.05 * beat) or (0.3 + 2.5 * M.out3(M.lin(t, HIT, HIT + 0.5)))
	-- emblem after the hit
	E.emb.a = after E.emb.s = M.lerp(0.1, 0.78, M.outBack(M.lin(t, HIT, HIT + 0.4))) * (1 + 0.015 * math.sin(t * 2.5)) E.emb.y = -0.05
	E.emb.col = M.mix({ 1, 1, 1 }, { 1, 0.85, 1 }, 0.5 + 0.5 * math.sin(t * 2))
	E.visor.a = 0 E.visor.s = 0.36 E.visor.y = 0.17
	E.rays.a = after * (0.5 + 0.5 * M.pulse(t, HIT, 1)) E.rays.rot = t * 10 E.rays.y = -0.06 E.rays.col = M.mix(VIO, MAG, 0.5 + 0.5 * math.sin(t))
	E.ring1.a = after * 0.6 E.ring1.rot = t * 14 E.ring1.y = -0.06 E.ring1.s = 1.1 E.ring1.col = MAG
	E.ring2.a = after * 0.6 E.ring2.rot = -t * 22 E.ring2.y = -0.06 E.ring2.s = 0.9 E.ring2.col = VIO
	for i, e in ipairs(E.visors) do
		local ang = i / 8 * math.pi * 2 + t * 0.5
		e.x = math.cos(ang) * 0.75 e.y = math.sin(ang) * 0.38 - 0.06 e.rot = math.deg(ang) * 0.2 e.s = 0.11
		e.a = after * 0.7 * M.out3(M.lin(t, HIT + 0.2 + i * 0.05, HIT + 0.6 + i * 0.05))
	end
	for i, e in ipairs(E.title) do
		local ti = HIT + 0.55 + (i - 1) * 0.07
		local u = M.lin(t, ti, ti + 0.12)
		e.x = e.bx e.y = 0.38 e.a = (t >= ti) and 1 or 0 e.ts = 0.1 * (1 + 0.8 * (1 - M.out3(u))) e.rot = 0
	end
	E.tglow.a = 0.5 * M.win(t, HIT + 0.55, S.T, 0.3, 0.2) E.tglow.y = 0.38
	local su = M.lin(t, HIT, HIT + 0.8)
	E.shock.s = 0.2 + 2.6 * M.out3(su) E.shock.a = after * (1 - su) E.shock.col = MAG
	E.flash.a = M.pulse(t, HIT, 0.08) + M.smooth(M.lin(t, 9.8, S.T))
	E.flash.col = (t < HIT + 0.1) and { 1, 0.9, 1 } or { 1, 1, 1 }
	extras(N, E, t, HIT, S.hue)
end

-- played by StarterPlayerScripts.SOPBlessingCutscenes (mode "2D" -> run2D -> play2D) through the shared Neo engine
function S.play2D(C) local Neo = require(script.Parent:WaitForChild("Neo", 5)) return Neo.play(C, S) end
S.IMG = { "rbxassetid://108429082853932", "rbxassetid://108801318539439", "rbxassetid://111282535438488", "rbxassetid://130989170400797", "rbxassetid://132933546508581", "rbxassetid://133617901858603", "rbxassetid://135880945332792", "rbxassetid://138048647679996", "rbxassetid://139676754099251", "rbxassetid://72483326656233", "rbxassetid://78782475819902", "rbxassetid://83876228146362", "rbxassetid://84117587045533" } -- preloaded by the shell before the screen goes black
S.CUES = { { key = "track", id = 134775930449804, vol = 0.75 } } -- the cutscene's own sound (timed to its beats, then the reveal sting)
return S
