-- Judas (Tab, Nov 3 2026, cutscenes v4): LEGENDARY, 7.5 s. STAINED GLASS + GOLD. Font: Fondamento (antique calligraphy).
-- Palette: gold + blood red (never silver). Built from UI primitives: a rose window (rings with dark leading, coloured glass discs, spokes),
-- lancet panes, candle glows, backlit silhouettes made of rounded shapes, a jagged crack of red light; plus the approved coin + dagger
-- sprites (the dagger only ever as a glowing emblem). No figures are harmed: the betrayal is symbolic (the kiss, the crack, the emblem).
-- Beats: thirty gold coins cascade and spin ("THIRTY PIECES OF GOLD") -> two silhouettes embrace before the glowing window
-- ("...WITH A KISS") -> everything freezes (silence) -> a blood-red crack splits the glass -> HIT: the dagger emblem flashes, a red slash
-- cuts the screen, the coins blast out, "BETRAYED" -> gold-white -> reveal. (The approved track already cracks at 3.8 and slashes at 4.4.)
local S = { mode = "2D", key = "Judas", blessing = "Judas", rarity = "LEGENDARY", T = 7.5 }
local GO = { 1, 0.78, 0.25 }
local GL = { 1, 0.9, 0.55 }
local AM = { 0.95, 0.55, 0.12 }
local RED = { 0.85, 0.04, 0.08 }
local RD2 = { 1, 0.2, 0.18 }
local LEAD = { 0.06, 0.03, 0.02 }
local BG = { 0.03, 0.012, 0.008 }
S.hue = { 1, 0.72, 0.18 }
local E = {}
local KISS, FREEZE, CRACK, HIT = 1.9, 3.55, 3.8, 4.4
local function clamp(x, a, b) if x < a then return a elseif x > b then return b end return x end

function S.build(N)
	local M = N.M
	local h = M.hash
	E.bg = N.rect({ full = true, screen = true, col = BG, z = 1 })
	E.haze = N.img("g_glow", { s = 2.2, ar = 1.7, col = AM, z = 2 })
	-- lancet panes left/right (tall windows with arched tops)
	E.lan = {}
	for i = 1, 6 do
		local side = (i <= 3) and -1 or 1
		local k = (i - 1) % 3
		local x = side * (0.95 + k * 0.22)
		local o = { x = x, side = side,
			glass = N.rect({ w = 0.16, h = 0.62, col = (k == 1) and RED or GO, z = 3 }), top = N.dot({ s = 0.16, col = (k == 1) and RED or GO, z = 3 }),
			l1 = N.rect({ w = 0.012, h = 0.66, col = LEAD, z = 4 }), l2 = N.rect({ w = 0.16, h = 0.012, col = LEAD, z = 4 }), l3 = N.rect({ w = 0.16, h = 0.012, col = LEAD, z = 4 }),
			fr = N.ring({ s = 0.17, th = 0.01, col = LEAD, z = 4 }) }
		E.lan[i] = o
	end
	-- the rose window (two halves so the crack can split it)
	E.rose = { L = {}, R = {} }
	local function addPiece(list, el, ang, r, kind) el.ang = ang el.r = r el.kind = kind table.insert(list, el) end
	E.glow = N.img("g_glow", { s = 1.6, col = GO, z = 5 })
	for half = 1, 2 do
		local list = (half == 1) and E.rose.L or E.rose.R
		for i = 1, 6 do
			local ang = (half == 1) and (math.pi / 2 + (i - 0.5) / 6 * math.pi) or (-math.pi / 2 + (i - 0.5) / 6 * math.pi)
			addPiece(list, N.dot({ s = 0.2, col = (i % 2 == 0) and RED or GO, z = 6 }), ang, 0.3, "petal")
			addPiece(list, N.ring({ s = 0.2, th = 0.012, col = LEAD, z = 7 }), ang, 0.3, "petalR")
			addPiece(list, N.dot({ s = 0.085, col = (i % 2 == 0) and GO or AM, z = 6 }), ang + math.pi / 12, 0.47, "bead")
			addPiece(list, N.ring({ s = 0.085, th = 0.008, col = LEAD, z = 7 }), ang + math.pi / 12, 0.47, "beadR")
			addPiece(list, N.dot({ s = 0.06, col = RD2, z = 6 }), ang - math.pi / 12, 0.47, "bead")
			addPiece(list, N.rect({ w = 0.4, h = 0.012, col = LEAD, z = 7 }), ang + math.pi / 12, 0.24, "spoke")
		end
	end
	E.roseC = N.dot({ s = 0.14, col = GL, z = 6 })
	E.roseCR = N.ring({ s = 0.14, th = 0.012, col = LEAD, z = 7 })
	E.roseO = {}
	for i, f in ipairs({ 1.18, 1.12, 0.62, 0.36 }) do E.roseO[i] = N.ring({ s = f, th = (i % 2 == 1) and 0.016 or 0.006, col = (i == 2) and GO or LEAD, z = 7, f = f }) end
	-- rim text (antique) on the window
	E.rim = {}
	local str = string.rep("TRIGINTA ARGENTEI  ", 3)
	str = string.rep("XXX AURI  PRETIUM SANGUINIS  ", 2)
	for i = 1, 50 do E.rim[i] = N.text(string.sub(str, i, i), { font = "fond", ts = 0.03, col = GL, z = 8, ang = (i - 1) / 50 * math.pi * 2 }) end
	-- candles (glows + flames) along the bottom
	E.cand = {}
	for i = 1, 8 do
		local x = -0.8 + (i - 1) / 7 * 1.6
		E.cand[i] = { x = x, g = N.img("g_glow", { s = 0.22, col = AM, z = 9, screen = true }), f = N.dot({ s = 0.02, ar = 0.6, col = GL, z = 10, screen = true }), b = N.rect({ w = 0.025, h = 0.09, col = { 0.25, 0.12, 0.05 }, z = 10, screen = true }) }
	end
	-- the silhouettes (backlit): rim layer (gold) + body layer (near black)
	E.sil = {}
	local function fig(side)
		local f = { side = side }
		f.rimH = N.dot({ s = 0.12, col = GL, z = 12 }) f.rimB = N.dot({ s = 0.2, ar = 0.62, col = GL, z = 12 })
		f.head = N.dot({ s = 0.105, col = LEAD, z = 13 }) f.body = N.dot({ s = 0.19, ar = 0.6, col = LEAD, z = 13 }) f.robe = N.rect({ w = 0.2, h = 0.3, col = LEAD, z = 13 })
		f.arm = N.dot({ s = 0.06, ar = 3.2, col = LEAD, z = 14 })
		return f
	end
	E.sil[1] = fig(-1) E.sil[2] = fig(1)
	-- coins (30 of them)
	E.coin = {}
	for i = 1, 30 do E.coin[i] = N.img((i % 3 == 0) and "ju_coin" or "judas_coin", { s = 0.07 + 0.06 * h(i * 3.1), col = (i % 4 == 0) and GL or GO, z = 15,
		x0 = (h(i * 1.7) - 0.5) * 1.6, t0 = h(i * 2.9) * 1.4, sp = 0.6 + 0.6 * h(i * 5.3), spin = 3 + 6 * h(i * 7.7), ang = h(i * 4.1) * 6.283, d = h(i * 6.6) }) end
	E.cg = {}
	for i = 1, 12 do E.cg[i] = N.img("g_glint", { s = 0.06, col = GL, z = 16 }) end
	-- text
	E.t1 = N.letters("THIRTY PIECES OF GOLD", { font = "fond", ts = 0.075, adv = 0.045, col = GL, z = 40, screen = true, scol = { 0.3, 0.12, 0 }, sa = 0.9 })
	E.t2 = N.letters("...WITH A KISS", { font = "fond", ts = 0.075, adv = 0.045, col = GL, z = 40, screen = true, scol = { 0.3, 0.12, 0 }, sa = 0.9 })
	-- the crack + the dagger emblem + the slash
	E.crk = {}
	for i = 1, 14 do E.crk[i] = N.rect({ w = 0.1, h = 0.012, col = RD2, z = 30, grad = nil }) end
	E.crkG = N.img("cracks", { s = 1.3, col = RED, z = 29 })
	E.redG = N.img("g_glow", { s = 2.0, ar = 1.6, col = RED, z = 28, screen = true })
	E.dagG = N.img("g_glow", { s = 0.9, ar = 0.6, col = RED, z = 31 })
	E.dag = N.img("judas_dagger", { s = 0.75, ar = 0.415, col = GL, z = 32 })
	E.slash = N.rect({ w = 2.6, h = 0.03, col = { 1, 0.85, 0.8 }, z = 33, screen = true, grad = "x" })
	E.slashR = N.rect({ w = 2.6, h = 0.09, col = RED, z = 33, screen = true, grad = "x" })
	E.sh = {}
	for i = 1, 24 do E.sh[i] = N.img(({ "shard1", "shard2", "shard3" })[(i - 1) % 3 + 1], { s = 0.05 + 0.12 * h(i * 2.7), col = (i % 3 == 0) and RED or ((i % 3 == 1) and GO or AM), z = 34,
		ang = h(i * 9.1) * 6.283, sp = 0.5 + 1.2 * h(i * 3.3), rs = (h(i * 4.9) - 0.5) * 700 }) end
	E.sw = {}
	for i = 1, 3 do E.sw[i] = N.ring({ s = 0.2, th = 0.012, col = (i == 2) and GO or RD2, z = 35, screen = true }) end
	E.t3 = N.letters("BETRAYED", { font = "fond", ts = 0.17, adv = 0.105, col = RD2, z = 42, screen = true, scol = { 0.15, 0, 0 }, sa = 0.95 })
	E.white = N.rect({ full = true, screen = true, col = GL, z = 85 })
	E.flash = N.rect({ full = true, screen = true, col = { 1, 1, 1 }, z = 90 })
	E.vign = N.img("g_vign", { s = 1.15, ar = 1.9, screen = true, z = 80, col = { 0, 0, 0 } })
end

function S.frame(N, t)
	local M = N.M
	local h = M.hash
	local cam = N.cam
	cam.x, cam.y, cam.z, cam.rot = 0, 0, 1, 0
	local winA = M.smooth(M.lin(t, 0.1, 1.2))
	local frz = M.smooth(M.lin(t, FREEZE, FREEZE + 0.15)) * (1 - M.lin(t, CRACK, CRACK + 0.05))
	local cr = (t >= CRACK) and 1 or 0
	local post = (t >= HIT) and 1 or 0
	local drain = 1 - 0.65 * frz -- colours drain in the freeze
	local split = 0.03 * M.out3(M.lin(t, CRACK, CRACK + 0.3)) + 0.5 * M.in3(M.lin(t, HIT, HIT + 1.2))
	local tm = (t < FREEZE) and t or ((t < CRACK) and FREEZE or (FREEZE + (t - CRACK) * 0.6)) -- time freezes in the silence
	E.bg.a = 1
	E.haze.a = (0.3 + 0.2 * winA) * drain E.haze.col = M.mix(AM, RED, cr * 0.7)
	-- lancets
	for i, o in ipairs(E.lan) do
		local x = o.x + o.side * split * 0.6
		local col = o.glass.col
		local a = winA * 0.55 * drain
		o.glass.x = x o.glass.y = 0.05 o.glass.a = a o.top.x = x o.top.y = 0.05 - 0.31 o.top.a = a
		o.l1.x = x o.l1.y = 0.03 o.l1.a = winA o.l2.x = x o.l2.y = -0.05 o.l2.a = winA o.l3.x = x o.l3.y = 0.17 o.l3.a = winA
		o.fr.x = x o.fr.y = 0.05 - 0.31 o.fr.a = winA
	end
	-- rose window
	local rot = tm * 0.08 + 0.6 * M.out3(M.lin(t, HIT, S.T))
	local rs = 1 + 0.05 * M.lin(t, 0, HIT)
	E.glow.a = (0.55 + 0.1 * math.sin(t * 3)) * winA * drain E.glow.col = M.mix(GO, RED, cr * 0.8) E.glow.s = 1.4 + 0.3 * post
	for half = 1, 2 do
		local list = (half == 1) and E.rose.L or E.rose.R
		local ox = ((half == 1) and -1 or 1) * split
		local oy = ((half == 1) and 1 or -1) * split * 0.25
		local hr = ((half == 1) and -1 or 1) * 25 * M.in3(M.lin(t, HIT, HIT + 1.2))
		for _, p in ipairs(list) do
			local an = p.ang + rot + math.rad(hr)
			local r = p.r * rs * (1 + 1.4 * M.out3(M.lin(t, HIT, S.T)))
			p.x = ox + math.cos(an) * r p.y = oy + math.sin(an) * r
			if p.kind == "spoke" then p.rot = math.deg(an) p.w = 0.42 * rs end
			p.a = winA * ((p.kind == "petal" or p.kind == "bead") and 0.8 * drain or 1) * (1 - M.lin(t, HIT + 1.6, S.T - 0.4)) * ((p.kind == "spoke" and t > HIT + 0.4) and 0 or 1)
		end
	end
	E.roseC.a = winA * drain * (1 - post) E.roseCR.a = winA * (1 - post)
	for i, r in ipairs(E.roseO) do r.s = r.f * rs * (1 + 0.25 * M.out3(M.lin(t, HIT, HIT + 1))) r.a = winA * ((i == 2) and 0.8 * drain or 1) * (1 - M.lin(t, S.T - 0.6, S.T)) r.col = (post > 0) and ((i % 2 == 0) and GO or RED) or ((i == 2) and GO or LEAD) end
	for i, L in ipairs(E.rim) do
		local an = L.ang - rot * 1.5
		local rr = 0.575 * rs
		rr = rr * (1 + 0.25 * M.out3(M.lin(t, HIT, HIT + 1)))
		L.x = math.cos(an) * rr L.y = math.sin(an) * rr L.rot = math.deg(an) + 90 L.a = winA * 0.9 * drain * (1 - M.lin(t, S.T - 0.6, S.T)) L.col = (post > 0) and GO or GL
	end
	for i, c in ipairs(E.cand) do
		local fl = 0.7 + 0.3 * M.noise(t * 8, i)
		c.g.x = c.x c.g.y = 0.44 c.g.a = 0.6 * fl * winA * drain c.f.x = c.x c.f.y = 0.36 c.f.a = winA * fl c.b.x = c.x c.b.y = 0.42 c.b.a = winA
		if frz > 0.5 then c.f.a = c.f.a * 0.3 end
	end
	-- the embrace (silhouettes lean in until the heads meet in front of the window's centre)
	local em = M.smooth(M.lin(t, KISS, KISS + 1.1))
	local silA = M.smooth(M.lin(t, KISS - 0.2, KISS + 0.4)) * (1 - M.lin(t, HIT - 0.05, HIT + 0.15))
	for _, f in ipairs(E.sil) do
		local s = f.side
		local x = s * (0.34 - 0.2 * em) - s * split * 0.3
		local lean = -s * 10 * em
		local hy = -0.06
		f.head.x = x - s * 0.04 * em f.head.y = hy f.head.a = silA f.head.s = 0.125
		f.rimH.x = f.head.x + s * 0.006 f.rimH.y = f.head.y - 0.004 f.rimH.a = silA * 0.6 * drain f.rimH.s = 0.135
		f.body.x = x f.body.y = 0.17 f.body.rot = lean f.body.a = silA f.body.s = 0.3
		f.rimB.x = x + s * 0.006 f.rimB.y = 0.165 f.rimB.rot = lean f.rimB.a = silA * 0.45 * drain f.rimB.s = 0.315
		f.robe.x = x f.robe.y = 0.42 f.robe.rot = lean * 0.4 f.robe.a = silA f.robe.w = 0.26 f.robe.h = 0.36
		f.arm.x = x - s * 0.12 * em f.arm.y = 0.1 f.arm.rot = -s * 14 f.arm.a = silA * em f.arm.s = 0.07
	end
	E.roseC.a = E.roseC.a * (1 - silA) E.roseCR.a = E.roseCR.a * (1 - silA)
	-- coins: cascade + spin (freeze in the silence, blast out at the HIT)
	for i, c in ipairs(E.coin) do
		local u = math.max(0, tm - c.t0) * c.sp
		local x, y
		if t < HIT then
			x = c.x0 + math.sin(u * 2 + i) * 0.05 y = -0.65 + u * 0.55 + 0.25 * u * u
			if y > 0.42 then y = 0.42 - ((y - 0.42) % 0.12) * 0.3 end -- they settle on the floor
		else
			local w = M.lin(t, HIT, S.T)
			local bx, by = c.x0, 0.3
			x = bx + math.cos(c.ang) * (0.3 + 1.0 * c.d) * M.out3(w) * 1.3 y = by + math.sin(c.ang) * (0.3 + 1.0 * c.d) * M.out3(w) * 0.8 + 0.4 * w * w
		end
		c.x = x c.y = y
		c.ar = math.abs(math.cos(tm * c.spin + i)) * 0.9 + 0.1 -- spinning coin (width squash)
		c.a = M.smooth(M.lin(tm, c.t0, c.t0 + 0.1)) * (1 - M.lin(t, S.T - 0.8, S.T)) * (0.6 + 0.4 * drain)
	end
	for i, g in ipairs(E.cg) do
		local c = E.coin[(i * 7) % 30 + 1]
		g.x = c.x g.y = c.y g.s = 0.05 + 0.08 * math.max(0, math.sin(t * 9 + i)) g.a = c.a * 0.85 g.rot = t * 60
	end
	N.typeLine(E.t1, t, 0, -0.38, 0.3, 18, nil, M.win(t, 0.3, KISS + 0.1, 0.01, 0.3))
	N.typeLine(E.t2, t, 0, -0.38, KISS + 0.3, 14, nil, M.win(t, KISS + 0.3, CRACK, 0.01, 0.15))
	-- the crack: a jagged line of red light splits the window top to bottom
	local cg = M.out3(M.lin(t, CRACK, CRACK + 0.18))
	local px, py = 0.02, -0.62
	for i, s in ipairs(E.crk) do
		local nx = 0.07 * (h(i * 3.7) - 0.5) * 2
		local ny = py + 1.24 / 14
		local frac = i / 14
		local vis = (frac <= cg + 0.001) and 1 or 0
		s.x = (px + nx) / 2 s.y = (py + ny) / 2 s.w = math.sqrt((nx - px) ^ 2 + (ny - py) ^ 2) + 0.01 s.rot = math.deg(math.atan2(ny - py, nx - px))
		s.h = 0.012 + 0.01 * M.pulse(t, CRACK, 0.4) s.a = cr * vis * (1 - M.lin(t, HIT + 0.3, HIT + 0.8)) s.col = (h(i + math.floor(t * 20)) > 0.5) and RD2 or { 1, 0.7, 0.6 }
		px, py = nx, ny
	end
	E.crkG.a = cr * 0.8 * (1 - M.lin(t, HIT + 0.6, HIT + 1.4)) E.crkG.rot = 80 E.crkG.s = 1.2
	E.redG.a = cr * (0.35 + 0.35 * post) * (1 - M.lin(t, S.T - 1.0, S.T))
	-- HIT: the dagger emblem + slash
	local d = M.outBack(M.lin(t, HIT, HIT + 0.3))
	E.dag.a = post * (1 - M.lin(t, S.T - 0.8, S.T)) E.dag.s = 0.3 + 0.45 * d E.dag.rot = -35 + 10 * M.out3(M.lin(t, HIT, HIT + 0.6)) E.dag.y = -0.02
	E.dagG.a = post * 0.8 E.dagG.s = 0.8 + 0.1 * math.sin(t * 10) E.dagG.rot = E.dag.rot
	local sl = M.lin(t, HIT, HIT + 0.22)
	E.slash.a = post * (1 - M.lin(t, HIT + 0.25, HIT + 0.7)) E.slash.w = 2.6 * M.out3(sl) E.slash.rot = -28 E.slash.h = 0.03 * (1 - 0.5 * M.lin(t, HIT + 0.2, HIT + 0.7))
	E.slashR.a = post * 0.8 * (1 - M.lin(t, HIT + 0.25, HIT + 0.9)) E.slashR.w = 2.6 * M.out3(sl) E.slashR.rot = -28
	for i, s in ipairs(E.sh) do
		local u = M.lin(t, HIT, S.T)
		local dd = (0.1 + s.sp) * M.out3(u)
		s.x = math.cos(s.ang) * dd * 1.3 s.y = math.sin(s.ang) * dd * 0.8 + 0.3 * u * u s.rot = s.rs * u s.a = post * (1 - M.lin(t, HIT + 1.3, S.T))
	end
	for i, s in ipairs(E.sw) do
		local w = M.lin(t, HIT + i * 0.06, HIT + 0.7 + i * 0.1)
		s.s = 0.1 + (2.2 + i * 0.5) * M.out3(w) s.a = (t >= HIT + i * 0.06 and w < 1) and (1 - w) or 0 s.th = 0.014 * (1 - w) + 0.002
	end
	N.typeLine(E.t3, t, 0, 0.36, HIT + 0.3, 16, nil, post * (1 - M.lin(t, S.T - 0.5, S.T)))
	for i, e in ipairs(E.t3) do e.ts = 0.17 * (1 + 0.7 * M.pulse(t, HIT + 0.3 + (i - 1) / 16, 0.15)) end
	E.white.a = M.smooth(M.lin(t, S.T - 0.9, S.T))
	E.flash.a = math.max(0.8 * M.pulse(t, CRACK, 0.15), 1.0 * M.pulse(t, HIT, 0.3))
	E.vign.a = 0.6
	local k = math.max(0.6 * M.pulse(t, CRACK, 0.3), M.pulse(t, HIT, 0.5)) ^ 2
	cam.x = M.noise(t * 45, 1) * 0.045 * k cam.y = M.noise(t * 45, 2) * 0.045 * k
	cam.z = 1 + 0.06 * M.lin(t, 0, FREEZE) + 0.15 * M.pulse(t, HIT, 0.3)
	cam.rot = 2 * M.pulse(t, HIT, 0.4)
end

function S.play2D(C) local Neo = require(script.Parent:WaitForChild("Neo", 5)) return Neo.play(C, S) end
return S
