-- Infinity (Tab, Nov 3 2026, cutscenes v4): MYTHICAL, 10.5 s. CLEAN GEOMETRIC HOLOGRAM. Font: Michroma. Palette: violet + magenta.
-- Built from UI primitives only (+ the approved visor-with-infinity-lens sprite at the end): square mirror frames (4 thin Frames each),
-- rotating wireframe cubes (12 projected edges each), a kaleidoscope of mirror shards, fractal rings, a perspective grid, scanning
-- hologram lines. No circles-of-runes look: Infinity is squares, lines and cubes.
-- Beats: black -> one mirror line, a figure faces it ("WHICH ONE IS REAL?") -> the reflections multiply into an infinite tunnel of
-- mirrors -> the tunnel twists, violet flips to magenta -> endless zoom, faster and faster -> it all collapses to one point -> silence ->
-- HIT: the point bursts, the visor with the infinity lens flashes open, square shockwaves, cubes fly out ("THERE IS NO END") -> reveal.
-- (The approved track swells 1.0-3.4, dips 3.6-4.4, builds 4.6-6.5, is silent 6.8-7.1 and hits at 7.2.)
local S = { mode = "2D", key = "Infinity", blessing = "Infinity", rarity = "MYTHICAL", T = 10.5 }
local VI = { 0.6, 0.3, 1 }
local MA = { 1, 0.25, 0.85 }
local LI = { 0.88, 0.8, 1 }
local BG = { 0.025, 0.008, 0.05 }
S.hue = { 0.75, 0.35, 1 }
local E = {}
local MIR, TWIST, ZOOM, COL, HIT = 1.0, 3.5, 4.6, 6.55, 7.2
local function clamp(x, a, b) if x < a then return a elseif x > b then return b end return x end

function S.build(N)
	local M = N.M
	local h = M.hash
	local function sq(z, col) local o = {} for i = 1, 4 do o[i] = N.rect({ w = 0.1, h = 0.004, col = col, z = z }) end return o end
	E.sq = sq
	E.bg = N.rect({ full = true, screen = true, col = BG, z = 1 })
	E.haze = N.img("g_glow", { s = 2.2, ar = 1.7, col = VI, z = 2, screen = true })
	-- perspective grid (floor + ceiling)
	E.grid = {}
	for i = 1, 18 do E.grid[i] = N.rect({ w = 1.2, h = 0.003, col = VI, z = 3, screen = true, grad = "x1", k2 = i }) end
	E.hl = {}
	for i = 1, 10 do E.hl[i] = N.rect({ w = 2.0, h = 0.003, col = VI, z = 3, screen = true, grad = "x", ph = (i - 1) / 10 }) end
	-- the mirror tunnel: 14 nested square frames, each with a figure reflection
	E.tun = {}
	for i = 1, 14 do E.tun[i] = { f = sq(5, (i % 2 == 0) and MA or VI), head = N.dot({ s = 0.05, col = LI, z = 6 }), body = N.dot({ s = 0.12, ar = 0.5, col = LI, z = 6 }), k2 = i } end
	E.mline = N.rect({ w = 0.006, h = 1.1, col = LI, z = 7, screen = true, grad = "y" })
	E.figH = N.dot({ s = 0.09, col = LI, z = 8, screen = true }) E.figB = N.dot({ s = 0.24, ar = 0.48, col = LI, z = 8, screen = true })
	E.refH = N.dot({ s = 0.09, col = MA, z = 8, screen = true }) E.refB = N.dot({ s = 0.24, ar = 0.48, col = MA, z = 8, screen = true })
	-- wireframe cubes
	E.cubes = {}
	local V = { { -1, -1, -1 }, { 1, -1, -1 }, { 1, 1, -1 }, { -1, 1, -1 }, { -1, -1, 1 }, { 1, -1, 1 }, { 1, 1, 1 }, { -1, 1, 1 } }
	local ED = { { 1, 2 }, { 2, 3 }, { 3, 4 }, { 4, 1 }, { 5, 6 }, { 6, 7 }, { 7, 8 }, { 8, 5 }, { 1, 5 }, { 2, 6 }, { 3, 7 }, { 4, 8 } }
	E.V, E.ED = V, ED
	local cpos = { { -0.68, -0.18, 0.13 }, { 0.7, 0.12, 0.16 }, { -0.4, 0.32, 0.07 }, { 0.42, -0.33, 0.08 }, { 0.0, -0.4, 0.05 }, { -0.85, 0.3, 0.06 } }
	for c = 1, 6 do
		local cb = { x = cpos[c][1], y = cpos[c][2], sz = cpos[c][3], e = {}, sp = 0.6 + 0.5 * h(c * 3.1), ph = h(c * 7.7) * 6 }
		for i = 1, 12 do cb.e[i] = N.rect({ w = 0.1, h = 0.004, col = (c % 2 == 0) and MA or LI, z = 9 }) end
		E.cubes[c] = cb
	end
	-- kaleidoscope (12-fold mirror shards)
	E.kal = {}
	for i = 1, 36 do E.kal[i] = N.rect({ w = 0.18, h = 0.018, col = (i % 3 == 0) and LI or ((i % 3 == 1) and VI or MA), z = 4, grad = "x", ang = (i - 1) / 12 * 2 * math.pi / 3 * 3 / 3, ring = math.floor((i - 1) / 12), k2 = (i - 1) % 12 }) end
	-- fractal rings: 1 + 6 + 12
	E.fr = {}
	for i = 1, 19 do E.fr[i] = N.ring({ s = 0.1, th = 0.003, col = (i == 1) and LI or ((i <= 7) and MA or VI), z = 4, k2 = i }) end
	-- collapse streaks + the point
	E.st = {}
	for i = 1, 40 do E.st[i] = N.rect({ w = 0.3, h = 0.004, col = (i % 2 == 0) and MA or LI, z = 12, screen = true, grad = "x", ang = h(i * 5.3) * 6.283, ph = h(i * 2.9) }) end
	E.pt = N.dot({ s = 0.02, col = { 1, 1, 1 }, z = 13, screen = true })
	E.ptG = N.img("g_glint", { s = 0.3, col = MA, z = 13, screen = true })
	E.t1 = N.letters("WHICH ONE IS REAL?", { font = "tech", ts = 0.055, adv = 0.045, col = LI, z = 40, screen = true, scol = VI, sa = 0.7 })
	-- HIT: visor opens
	E.vG = N.img("g_glow", { s = 1.4, ar = 1.6, col = MA, z = 20, screen = true })
	E.vis = N.img("in_lock", { s = 0.75, ar = 1, col = { 1, 1, 1 }, z = 22, screen = true })
	E.lens = N.img("g_glint", { s = 0.5, col = LI, z = 23, screen = true })
	E.ssw = {}
	for i = 1, 4 do E.ssw[i] = sq(21, (i % 2 == 0) and MA or LI) end
	E.sh = {}
	for i = 1, 24 do E.sh[i] = N.img(({ "shard1", "shard2", "shard3" })[(i - 1) % 3 + 1], { s = 0.05 + 0.12 * h(i * 2.3), col = (i % 2 == 0) and MA or VI, z = 19, screen = true, ang = h(i * 8.1) * 6.283, sp = 0.5 + 1.2 * h(i * 4.7), rs = (h(i * 6.3) - 0.5) * 600 }) end
	E.t2 = N.letters("THERE IS NO END", { font = "tech", ts = 0.065, adv = 0.052, col = LI, z = 41, screen = true, scol = MA, sa = 0.8 })
	E.white = N.rect({ full = true, screen = true, col = { 0.95, 0.9, 1 }, z = 85 })
	E.flash = N.rect({ full = true, screen = true, col = { 1, 1, 1 }, z = 90 })
	E.vign = N.img("g_vign", { s = 1.15, ar = 1.9, screen = true, z = 80, col = { 0, 0, 0 } })
end

local function setSq(o, x, y, size, rot, a, th)
	local c, s = math.cos(math.rad(rot)), math.sin(math.rad(rot))
	local hs = size / 2
	local P = { { 0, -hs, size, th }, { 0, hs, size, th }, { -hs, 0, th, size }, { hs, 0, th, size } }
	for i, e in ipairs(o) do
		local px, py = P[i][1], P[i][2]
		e.x = x + px * c - py * s e.y = y + px * s + py * c e.w = P[i][3] + th e.h = P[i][4] e.rot = rot e.a = a
	end
end

function S.frame(N, t)
	local M = N.M
	local h = M.hash
	local cam = N.cam
	cam.x, cam.y, cam.z, cam.rot = 0, 0, 1, 0
	local mir = M.smooth(M.lin(t, MIR, TWIST))
	local tw = M.smooth(M.lin(t, TWIST, ZOOM))
	local zm = M.lin(t, ZOOM, COL)
	local col = M.in3(M.lin(t, COL, COL + 0.25))
	local pre = (t < COL + 0.25) and 1 or 0
	local sil = (t >= COL + 0.25 and t < HIT) and 1 or 0
	local post = (t >= HIT) and 1 or 0
	local hueMix = tw
	local C1, C2 = M.mix(VI, MA, hueMix), M.mix(MA, VI, hueMix)
	local shrink = 1 - col
	E.bg.a = 1
	E.haze.a = (0.35 + 0.3 * mir) * pre * shrink + 0.6 * post E.haze.col = C1
	-- grid
	local gA = (0.45 + 0.45 * mir) * pre * shrink * M.smooth(M.lin(t, 0.1, 0.6)) + 0.5 * post * (1 - M.lin(t, HIT + 1, S.T))
	for i, g in ipairs(E.grid) do
		local side = (i <= 9) and 1 or -1
		local k = ((i - 1) % 9) - 4
		local an = math.atan2(1, k * 0.35)
		g.w = 1.0 g.x = math.cos(an) * 0.5 * (k >= 0 and 1 or 1) * 0 + k * 0.17 g.y = side * 0.38 g.rot = side * (90 - math.deg(an)) + 90 * 0
		g.x = k * 0.12 g.y = side * 0.35 g.rot = 90 + side * k * 9 g.w = 0.6 g.a = gA * 0.6 g.col = C1
	end
	for i, l in ipairs(E.hl) do
		local u = (l.ph + t * (0.25 + 1.2 * zm)) % 1
		local y = 0.04 + 0.46 * u ^ 2
		l.y = ((i % 2 == 0) and 1 or -1) * y l.a = gA * 0.7 * u l.col = C1 l.x = 0
	end
	-- the mirror line + figure + reflection (beat 1)
	local b1 = M.smooth(M.lin(t, 0.15, 0.7)) * (1 - M.smooth(M.lin(t, MIR + 0.6, MIR + 1.4)))
	E.mline.a = b1 E.mline.h = 1.1 * M.out3(M.lin(t, 0.15, 0.6)) E.mline.x = 0
	local fx = 0.3 + 0.05 * math.sin(t * 1.3)
	E.figH.x = -fx E.figH.y = -0.13 E.figH.s = 0.075 E.figH.a = b1 * M.lin(t, 0.4, 0.8) E.figB.x = -fx E.figB.y = 0.1 E.figB.s = 0.3 E.figB.ar = 0.55 E.figB.a = E.figH.a
	E.refH.x = fx E.refH.y = -0.13 E.refH.s = 0.075 E.refH.a = E.figH.a * 0.85 E.refB.x = fx E.refB.y = 0.1 E.refB.s = 0.3 E.refB.ar = 0.55 E.refB.a = E.refH.a
	-- the tunnel: nested squares, each with a reflection; infinite zoom loop
	local zoomPh = (t < ZOOM) and (mir * 0.6) or (0.6 + (t - ZOOM) * (0.6 + 1.6 * zm))
	if t >= HIT then zoomPh = -(t - HIT) * 0.9 end -- after the HIT the mirrors flow back OUT behind the visor
	for i, s in ipairs(E.tun) do
		local k = (i - 1 + (zoomPh % 1)) -- 0..14 depth
		local depth = 14 - ((14 - k) % 14)
		local size = 1.7 * (0.78 ^ ((i - 1) - (zoomPh % 1) * 1)) -- outer = big
		size = 1.7 * 0.78 ^ (((i - 1) - zoomPh) % 14)
		local rot = ((i - 1) - zoomPh) % 14 * (4 + 18 * tw) + t * 6
		local vis = M.smooth(M.lin(mir * 14, i - 1, i)) * (pre) * shrink + post * 0.45 * M.smooth(M.lin(t, HIT + 0.4, HIT + 1.2))
		local a = vis * clamp(size * 3, 0, 1) * clamp((2.2 - size) * 2, 0, 1)
		setSq(s.f, 0, 0, size * ((post > 0) and 1 or shrink), rot, a * 0.9, 0.004 + 0.004 * clamp(size, 0, 1))
		for _, e in ipairs(s.f) do e.col = (i % 2 == 0) and C2 or C1 end
		local fs = size * 0.35 * shrink
		s.head.x = 0 s.head.y = -fs * 0.36 s.head.s = fs * 0.16 s.head.a = a * 0.7 * mir * ((i % 3 == 1) and 1 or 0)
		s.body.y = fs * 0.06 s.body.s = fs * 0.55 s.body.ar = 0.55 s.body.a = a * 0.7 * mir * ((i % 3 == 1) and 1 or 0) s.body.x = 0
		s.head.col = (i % 2 == 0) and MA or LI s.body.col = s.head.col
	end
	-- cubes
	local cubeA = M.smooth(M.lin(t, MIR + 0.3, MIR + 1.3)) * pre * shrink
	for c, cb in ipairs(E.cubes) do
		local ax, ay = t * cb.sp + cb.ph, t * cb.sp * 0.7 + cb.ph * 0.5
		local P = {}
		for vi, v in ipairs(E.V) do
			local x, y, z = v[1], v[2], v[3]
			local x1 = x * math.cos(ax) - z * math.sin(ax) local z1 = x * math.sin(ax) + z * math.cos(ax)
			local y1 = y * math.cos(ay) - z1 * math.sin(ay) local z2 = y * math.sin(ay) + z1 * math.cos(ay)
			local pz = 1 / (3 + z2) * 3
			P[vi] = { x1 * pz, y1 * pz }
		end
		local sc = cb.sz * (1 + 0.5 * zm)
		local ox = cb.x * (1 + 0.6 * zm) * shrink + (post > 0 and cb.x * 2.5 * M.out3(M.lin(t, HIT, S.T)) or 0)
		local oy = cb.y * (1 + 0.6 * zm) * shrink + (post > 0 and cb.y * 2.5 * M.out3(M.lin(t, HIT, S.T)) or 0)
		for i, e in ipairs(cb.e) do
			local a, b = P[E.ED[i][1]], P[E.ED[i][2]]
			local x1, y1, x2, y2 = ox + a[1] * sc, oy + a[2] * sc, ox + b[1] * sc, oy + b[2] * sc
			e.x = (x1 + x2) / 2 e.y = (y1 + y2) / 2 e.w = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) + 0.004 e.h = 0.004 e.rot = math.deg(math.atan2(y2 - y1, x2 - x1))
			e.a = cubeA + post * (1 - M.lin(t, HIT, HIT + 1.8))
		end
	end
	-- kaleidoscope
	local kA = (0.5 * mir + 0.5 * tw) * pre * shrink
	for i, k in ipairs(E.kal) do
		local an = k.k2 / 12 * 2 * math.pi + t * ((k.ring % 2 == 0) and 0.4 or -0.6) * (1 + 3 * zm)
		local r = (0.5 + 0.22 * k.ring) * (1 + 0.15 * math.sin(t * 2 + k.ring)) * shrink
		k.x = math.cos(an) * r * 1.25 k.y = math.sin(an) * r k.rot = math.deg(an) + 90 + 30 * k.ring k.w = 0.16 + 0.08 * k.ring k.a = kA * 0.8
		k.col = (k.ring == 1) and LI or ((k.ring == 0) and C1 or C2)
	end
	-- fractal rings
	local fA = (0.6 * tw + 0.4 * zm) * pre * shrink
	for i, r in ipairs(E.fr) do
		local x, y, s
		if i == 1 then x, y, s = 0, 0, 0.32
		elseif i <= 7 then local an = (i - 2) / 6 * 2 * math.pi + t * 0.5 x, y, s = math.cos(an) * 0.32, math.sin(an) * 0.32, 0.32
		else local j = i - 8 local an = j / 12 * 2 * math.pi - t * 0.3 x, y, s = math.cos(an) * 0.6, math.sin(an) * 0.6, 0.16 end
		local g = 1 + 0.4 * zm
		r.x = x * g * shrink r.y = y * g * shrink r.s = s * g * shrink r.a = fA * 0.7
	end
	-- collapse: streaks pull in, the point
	for i, s in ipairs(E.st) do
		local u = (s.ph + t * 2.5) % 1
		local r = 1.2 * (1 - u)
		s.x = math.cos(s.ang) * r * 1.2 s.y = math.sin(s.ang) * r * 0.7 s.rot = math.deg(math.atan2(math.sin(s.ang) * 0.7, math.cos(s.ang) * 1.2))
		s.w = 0.1 + 0.4 * zm s.a = ((zm > 0.3) and 0.7 * zm or 0) * pre * math.sin(u * math.pi)
	end
	local ptA = math.max(col * pre, sil)
	E.pt.a = ptA E.pt.s = 0.012 + 0.012 * math.sin(t * 25) ^ 2 + 0.02 * sil * M.lin(t, COL + 0.25, HIT)
	E.ptG.a = ptA * 0.9 E.ptG.s = 0.25 + 0.2 * sil * M.lin(t, COL + 0.25, HIT) E.ptG.rot = t * 50
	N.typeLine(E.t1, t, 0, -0.4, MIR + 0.15, 16, nil, M.win(t, MIR + 0.15, TWIST + 0.4, 0.01, 0.4))
	-- HIT: the visor opens
	local op = M.out3(M.lin(t, HIT, HIT + 0.35))
	E.vis.a = post * (1 - M.lin(t, S.T - 0.6, S.T)) E.vis.s = 0.82 + 0.03 * math.sin(t * 3) E.vis.ar = 1 E.vis.y = -0.03
	E.vis.s = (0.82) E.vis.ar = 1
	-- open: vertical squash -> full (h via ar trick: keep width, grow height)
	E.vis.s = 0.82 * (0.08 + 0.92 * op) E.vis.ar = 1 / (0.08 + 0.92 * op)
	E.vG.a = post * (0.7 + 0.2 * math.sin(t * 6)) E.vG.col = MA
	E.lens.a = post * (0.6 + 0.4 * M.pulse(t, HIT, 0.6)) E.lens.s = 0.4 + 0.6 * M.pulse(t, HIT, 0.5) E.lens.rot = t * 30 E.lens.y = -0.03
	for i, o in ipairs(E.ssw) do
		local w = (t >= HIT) and ((((t - HIT) - i * 0.07) % 0.9) / 0.9) or 0
		if t - HIT < i * 0.07 then w = 1 end
		setSq(o, 0, -0.03, 0.2 + (1.6 + i * 0.4) * M.out3(w), 45 * (i % 2) + 20 * w, (t >= HIT + i * 0.07 and w < 1) and (1 - w) * (1 - M.lin(t, S.T - 0.8, S.T)) or 0, 0.012 * (1 - w) + 0.003)
	end
	for i, s in ipairs(E.sh) do
		local u = M.lin(t, HIT, S.T)
		local d = (0.1 + s.sp) * M.out3(u)
		s.x = math.cos(s.ang) * d * 1.3 s.y = math.sin(s.ang) * d * 0.8 s.rot = s.rs * u s.a = post * (1 - M.lin(t, HIT + 1.4, S.T))
	end
	N.typeLine(E.t2, t, 0, 0.38, HIT + 0.35, 20, nil, post * (1 - M.lin(t, S.T - 0.5, S.T)))
	E.white.a = M.smooth(M.lin(t, S.T - 0.8, S.T))
	E.flash.a = math.max(0.5 * M.pulse(t, TWIST, 0.15), 1.0 * M.pulse(t, HIT, 0.32))
	E.vign.a = 0.6
	local k = M.pulse(t, HIT, 0.5) ^ 2
	cam.x = M.noise(t * 45, 1) * 0.04 * k cam.y = M.noise(t * 45, 2) * 0.04 * k
	cam.rot = 25 * tw * pre + 40 * zm * pre
	cam.z = 1 + 0.15 * M.pulse(t, HIT, 0.3)
end

function S.play2D(C) local Neo = require(script.Parent:WaitForChild("Neo", 5)) return Neo.play(C, S) end
return S
