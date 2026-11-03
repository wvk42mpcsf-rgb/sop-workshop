-- Necromancer (Tab, Nov 3 2026, cutscenes v4): MYTHICAL, 10.8 s. GOTHIC LINE ART. Font: Creepster. Palette: toxic green + black.
-- Built from UI primitives (fog bands, a crescent moon, tombstone silhouettes, femur bones made of rounded shapes, cursed sigils =
-- rings + triangles + rim text, jagged cracks of green light, light columns, eyes in the dark) plus the approved skull / hand /
-- ribcage / staff line-art sprites. Stylized, not gory: bones are clean line art, nothing is hurt.
-- Beats: a graveyard in green fog ("THE DEAD ANSWER") -> the staff strikes the ground -> green cracks race across it, a sigil burns
-- open -> skeletal hands rise out of the cracks, bones and skulls drift up -> the army rises in rows in green light, sigils multiply
-- -> silence: dozens of green eyes open in the dark -> HIT: the skull and staff burst up, bones blast out, "RISE" -> reveal.
-- (The approved track swells 0.2-2.4, builds 4.2-5.7, is silent 5.8-7.1 and hits at 7.2.)
local S = { mode = "2D", key = "Necromancer", blessing = "Necromancer", rarity = "MYTHICAL", T = 10.8 }
local GR = { 0.35, 1, 0.25 }
local G2 = { 0.6, 1, 0.45 }
local DG = { 0.05, 0.35, 0.08 }
local PALE = { 0.85, 1, 0.8 }
local BG = { 0.005, 0.02, 0.008 }
S.hue = { 0.35, 1, 0.3 }
local E = {}
local STRIKE, HANDS, ARMY, SIL, HIT = 0.9, 2.3, 4.2, 5.8, 7.2
local GY = 0.33 -- ground line
local function clamp(x, a, b) if x < a then return a elseif x > b then return b end return x end

function S.build(N)
	local M = N.M
	local h = M.hash
	E.bg = N.rect({ full = true, screen = true, col = BG, z = 1 })
	E.sky = N.img("g_glow", { s = 2.0, ar = 1.8, col = DG, z = 2, screen = true })
	E.moon = N.dot({ s = 0.16, col = PALE, z = 2, screen = true }) E.moonC = N.dot({ s = 0.15, col = BG, z = 2, screen = true }) E.moonG = N.img("g_glow", { s = 0.5, col = GR, z = 2, screen = true })
	-- fog bands
	E.fog = {}
	for i = 1, 8 do E.fog[i] = N.img("g_smoke", { s = 0.7 + 0.5 * h(i), ar = 2.4, col = GR, z = (i % 2 == 0) and 3 or 25, screen = true, y0 = 0.1 + 0.35 * h(i * 3.3), ph = h(i * 5.5), sp = 0.03 + 0.05 * h(i * 2.2) }) end
	-- the big cursed sigil in the sky
	E.sig = { r = {}, tri = {}, L = {} }
	for i, f in ipairs({ 1.0, 0.92, 0.6, 0.3 }) do E.sig.r[i] = N.ring({ s = 0.9 * f, th = (i % 2 == 1) and 0.005 or 0.002, col = GR, z = 4, f = f }) end
	for i = 1, 6 do E.sig.tri[i] = N.rect({ w = 0.5, h = 0.004, col = GR, z = 4 }) end
	local str = string.rep("MORS VINCIT OMNIA  ", 3)
	for i = 1, 48 do E.sig.L[i] = N.text(string.sub(str, i, i), { font = "creep", ts = 0.03, col = G2, z = 4, ang = (i - 1) / 48 * math.pi * 2 }) end
	-- tombstones
	E.tomb = {}
	for i = 1, 9 do
		local x = -0.85 + (i - 1) / 8 * 1.7 + (h(i) - 0.5) * 0.08
		local w = 0.08 + 0.05 * h(i * 2.3)
		local ht = 0.12 + 0.08 * h(i * 4.1)
		E.tomb[i] = { x = x, w = w, ht = ht, b = N.rect({ w = w, h = ht, col = { 0.01, 0.04, 0.015 }, z = 8, screen = true }), t = N.dot({ s = w, col = { 0.01, 0.04, 0.015 }, z = 8, screen = true }), rim = N.dot({ s = w * 1.08, col = DG, z = 7, screen = true }) }
	end
	E.ground = N.rect({ w = 2.0, h = 0.3, col = { 0.005, 0.02, 0.008 }, z = 9, screen = true })
	E.gline = N.rect({ w = 2.0, h = 0.004, col = DG, z = 9, screen = true })
	-- staff + strike
	E.staffG = N.img("g_glow", { s = 0.5, ar = 0.5, col = GR, z = 10 })
	E.staff = N.img("necro_staff", { s = 0.75, ar = 0.21, col = G2, z = 11 })
	E.gsw = {}
	for i = 1, 3 do E.gsw[i] = N.ring({ s = 0.2, ar = 3.2, th = 0.008, col = GR, z = 10 }) end
	-- ground sigil (flat ellipse)
	E.gs = {}
	for i, f in ipairs({ 1.0, 0.85, 0.55 }) do E.gs[i] = N.ring({ s = 0.2 * f, ar = 4, th = 0.005, col = GR, z = 10, f = f }) end
	-- cracks (3 jagged branches from the strike point)
	E.crk = {}
	for b = 1, 4 do
		local br = { seg = {}, dir = ({ -1, 1, -0.5, 0.6 })[b], dy = ({ 0.03, 0.02, 0.08, 0.09 })[b] }
		for i = 1, 10 do br.seg[i] = N.rect({ w = 0.1, h = 0.008, col = G2, z = 12 }) end
		E.crk[b] = br
	end
	E.crkG = N.img("g_glow", { s = 1.2, ar = 3, col = GR, z = 9 })
	-- rising hands, bones, skulls, ribcages
	E.hands = {}
	for i = 1, 8 do E.hands[i] = N.img((i % 2 == 0) and "necro_hand" or "ne_hand", { s = 0.22 + 0.1 * h(i * 3.1), ar = (i % 2 == 0) and 0.62 or 1, col = (i % 2 == 0) and PALE or GR, z = 13,
		x0 = -0.75 + (i - 1) / 7 * 1.5 + (h(i * 7) - 0.5) * 0.1, t0 = HANDS + h(i * 5.9) * 0.9, rr = (h(i * 2.2) - 0.5) * 30 }) end
	E.bones = {}
	for i = 1, 12 do
		local b = { x0 = (h(i * 1.3) - 0.5) * 1.8, ph = h(i * 3.9), sp = 0.08 + 0.1 * h(i * 6.6), rs = (h(i * 8.1) - 0.5) * 120, sz = 0.6 + 0.6 * h(i * 2.8) }
		b.shaft = N.rect({ w = 0.12, h = 0.016, col = PALE, z = 14 })
		b.k = {}
		for j = 1, 4 do b.k[j] = N.dot({ s = 0.024, col = PALE, z = 14 }) end
		E.bones[i] = b
	end
	E.drift = {}
	local DK = { "necro_skull", "ne_skull", "necro_ribcage", "ne_rib", "necro_skull", "ne_rib" }
	for i = 1, 14 do
		local k = DK[(i - 1) % #DK + 1]
		E.drift[i] = N.img(k, { s = 0.08 + 0.12 * h(i * 4.4), ar = (k == "necro_skull") and 0.73 or ((k == "necro_ribcage") and 0.72 or 1), col = (i % 3 == 0) and PALE or GR, z = 6,
			x0 = (h(i * 2.7) - 0.5) * 1.8, ph = h(i * 9.3), sp = 0.05 + 0.08 * h(i * 1.1), rs = (h(i * 7.4) - 0.5) * 60 })
	end
	-- the army: 3 rows of skull-over-ribcage line-art soldiers
	E.army = {}
	for r = 1, 3 do
		for c = 1, 9 do
			local sc = ({ 0.08, 0.11, 0.15 })[r]
			table.insert(E.army, { r = r, x = -0.88 + (c - 1) / 8 * 1.76 + (r % 2) * 0.1, sc = sc,
				sk = N.img((c % 2 == 0) and "necro_skull" or "ne_skull", { s = sc, ar = (c % 2 == 0) and 0.73 or 1, col = (r == 3) and PALE or GR, z = 15 + r }),
				rb = N.img("necro_ribcage", { s = sc * 1.3, ar = 0.72, col = GR, z = 15 + r }) })
		end
	end
	E.col = {}
	for i = 1, 14 do E.col[i] = N.rect({ w = 0.05 + 0.06 * h(i * 3.3), h = 1.2, col = GR, z = 5, screen = true, grad = "y1", x0 = (h(i * 5.1) - 0.5) * 1.8, ph = h(i * 2.6) }) end
	E.sigs = {}
	for i = 1, 8 do
		local o = { x = (h(i * 6.1) - 0.5) * 1.6, y = (h(i * 3.7) - 0.5) * 0.7, s = 0.12 + 0.12 * h(i * 8.8), r1 = N.ring({ s = 0.1, th = 0.003, col = G2, z = 7 }), r2 = N.ring({ s = 0.1, th = 0.002, col = GR, z = 7 }), tri = {} }
		for j = 1, 3 do o.tri[j] = N.rect({ w = 0.1, h = 0.003, col = G2, z = 7 }) end
		E.sigs[i] = o
	end
	-- eyes in the dark
	E.eyes = {}
	for i = 1, 36 do
		local o = { x = (h(i * 4.7) - 0.5) * 1.7, y = (h(i * 2.1) - 0.5) * 0.85, t0 = SIL + 0.15 + h(i * 6.3) * 0.9, sz = 0.01 + 0.012 * h(i * 3.9), bl = h(i * 8.7) * 3 }
		o.l = N.dot({ s = 0.012, ar = 1.4, col = G2, z = 30, screen = true }) o.r = N.dot({ s = 0.012, ar = 1.4, col = G2, z = 30, screen = true })
		E.eyes[i] = o
	end
	E.t1 = N.letters("THE DEAD ANSWER", { font = "creep", ts = 0.09, adv = 0.058, col = G2, z = 40, screen = true, scol = { 0, 0.1, 0 }, sa = 0.9 })
	-- HIT
	E.burst = N.img("g_burst", { s = 1.6, col = GR, z = 20 })
	E.eG = N.img("g_glow", { s = 1.5, ar = 1.2, col = GR, z = 21 })
	E.eStaff = N.img("necro_staff", { s = 1.15, ar = 0.21, col = G2, z = 22 })
	E.eStaff2 = N.img("necro_staff", { s = 1.15, ar = 0.21, col = G2, z = 22 })
	E.eSkullB = N.img("ne_skull", { s = 0.72, col = GR, z = 23 })
	E.eSkull = N.img("necro_skull", { s = 0.6, ar = 0.73, col = PALE, z = 24 })
	E.sw = {}
	for i = 1, 3 do E.sw[i] = N.ring({ s = 0.2, th = 0.014, col = (i == 2) and PALE or GR, z = 25 }) end
	E.ex = {}
	for i = 1, 22 do E.ex[i] = N.img(({ "necro_hand", "ne_rib", "necro_ribcage", "ne_hand" })[(i - 1) % 4 + 1], { s = 0.06 + 0.1 * h(i * 3.7), col = (i % 2 == 0) and GR or PALE, z = 26,
		ang = h(i * 9.7) * 6.283, sp = 0.5 + 1.1 * h(i * 2.3), rs = (h(i * 5.9) - 0.5) * 500 }) end
	E.t2 = N.letters("RISE", { font = "creep", ts = 0.25, adv = 0.16, col = G2, z = 42, screen = true, scol = { 0, 0.12, 0 }, sa = 1 })
	E.white = N.rect({ full = true, screen = true, col = { 0.85, 1, 0.85 }, z = 85 })
	E.flash = N.rect({ full = true, screen = true, col = { 1, 1, 1 }, z = 90 })
	E.vign = N.img("g_vign", { s = 1.15, ar = 1.9, screen = true, z = 80, col = { 0, 0, 0 } })
end

function S.frame(N, t)
	local M = N.M
	local h = M.hash
	local cam = N.cam
	cam.x, cam.y, cam.z, cam.rot = 0, 0, 1, 0
	local pre = (t < SIL) and 1 or 0
	local sil = (t >= SIL and t < HIT) and 1 or 0
	local post = (t >= HIT) and 1 or 0
	local scene = M.smooth(M.lin(t, 0.0, 0.6)) * pre
	local st = (t >= STRIKE) and 1 or 0
	local hands = M.smooth(M.lin(t, HANDS, HANDS + 1.0))
	local army = M.smooth(M.lin(t, ARMY, SIL - 0.2))
	E.bg.a = 1
	E.sky.a = (0.35 + 0.3 * st + 0.3 * army) * pre + 0.6 * post
	E.moon.a = scene E.moon.x = 0.62 E.moon.y = -0.33 E.moonC.a = scene E.moonC.x = 0.66 E.moonC.y = -0.35 E.moonG.a = scene * 0.6 E.moonG.x = 0.62 E.moonG.y = -0.33
	for i, f in ipairs(E.fog) do
		local u = (f.ph + t * f.sp) % 1
		f.x = -1.3 + u * 2.6 f.y = f.y0 f.a = (0.35 + 0.2 * army) * (pre * scene + post * 0.6) * math.sin(u * math.pi)
	end
	-- sky sigil draws after the strike
	local sg = M.smooth(M.lin(t, STRIKE + 0.3, HANDS + 0.8)) * pre * (1 - 0.3 * army) + post * M.smooth(M.lin(t, HIT + 0.1, HIT + 0.6)) * (1 - M.lin(t, S.T - 0.7, S.T))
	local sy = (post > 0) and -0.04 or -0.12
	if post > 0 then army = 1 + 0.4 * M.out3(M.lin(t, HIT, HIT + 0.6)) end
	for i, r in ipairs(E.sig.r) do r.y = sy r.s = 0.9 * r.f * (1 + 0.1 * army) r.a = sg * 0.75 end
	for i, l in ipairs(E.sig.tri) do
		-- one triangle (lines 1-3) + three spokes from the centre to its edge midpoints (lines 4-6); no star shapes
		local rr = 0.42 * (1 + 0.1 * army)
		local rot = t * 0.15
		local x1, y1, x2, y2
		if i <= 3 then
			local a1 = rot + (i - 1) / 3 * 2 * math.pi - math.pi / 2
			local a2 = a1 + 2 * math.pi / 3
			x1, y1, x2, y2 = math.cos(a1) * rr, sy + math.sin(a1) * rr, math.cos(a2) * rr, sy + math.sin(a2) * rr
		else
			local am = rot + (i - 4) / 3 * 2 * math.pi - math.pi / 2 + math.pi / 3
			x1, y1, x2, y2 = 0, sy, math.cos(am) * rr * 0.5, sy + math.sin(am) * rr * 0.5
		end
		l.x = (x1 + x2) / 2 l.y = (y1 + y2) / 2 l.w = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) l.rot = math.deg(math.atan2(y2 - y1, x2 - x1)) l.a = sg * 0.6
	end
	for i, L in ipairs(E.sig.L) do
		local an = L.ang - t * 0.2
		local rr = 0.435 * (1 + 0.1 * army)
		L.x = math.cos(an) * rr L.y = sy + math.sin(an) * rr L.rot = math.deg(an) + 90 L.a = sg * 0.9
	end
	-- graveyard
	for i, tb in ipairs(E.tomb) do
		local x = tb.x
		local by = GY - tb.ht / 2
		tb.b.x = x tb.b.y = by tb.b.a = scene tb.t.x = x tb.t.y = GY - tb.ht tb.t.a = scene tb.rim.x = x tb.rim.y = GY - tb.ht - 0.003 tb.rim.a = scene * (0.5 + 0.5 * st)
	end
	E.ground.y = GY + 0.15 E.ground.a = scene E.gline.y = GY E.gline.a = scene E.gline.col = (st > 0) and GR or DG
	-- the staff strikes
	local sd = M.in3(M.lin(t, 0.35, STRIKE))
	E.staff.a = scene * (1 - M.lin(t, HANDS, HANDS + 0.5)) E.staff.y = GY - 0.37 - 0.5 * (1 - sd) E.staff.x = 0 E.staff.rot = 8 * (1 - sd)
	E.staffG.a = E.staff.a * (0.3 + 0.7 * M.pulse(t, STRIKE, 0.8)) E.staffG.y = GY - 0.1
	for i, s in ipairs(E.gsw) do
		local w = M.lin(t, STRIKE + i * 0.08, STRIKE + 0.9 + i * 0.1)
		s.y = GY s.s = 0.05 + (0.5 + i * 0.15) * M.out3(w) s.ar = 3.2 s.a = (t >= STRIKE + i * 0.08 and w < 1) and (1 - w) * pre or 0 s.th = 0.01 * (1 - w) + 0.002
	end
	local gsA = M.smooth(M.lin(t, STRIKE, STRIKE + 0.5)) * pre
	for i, r in ipairs(E.gs) do r.y = GY r.s = (0.22 + 0.1 * army) * r.f r.ar = 4 r.a = gsA * 0.8 end
	-- cracks race out along the ground
	local cg = M.out3(M.lin(t, STRIKE, STRIKE + 0.8))
	for b, br in ipairs(E.crk) do
		local px, py = 0, GY
		for i, sgm in ipairs(br.seg) do
			local nx = px + br.dir * 0.09
			local ny = GY + br.dy * (i / 10) + (h(b * 13 + i) - 0.5) * 0.04
			local vis = (i / 10 <= cg) and 1 or 0
			sgm.x = (px + nx) / 2 sgm.y = (py + ny) / 2 sgm.w = math.sqrt((nx - px) ^ 2 + (ny - py) ^ 2) + 0.006 sgm.rot = math.deg(math.atan2(ny - py, nx - px))
			sgm.a = vis * pre * (0.7 + 0.3 * math.sin(t * 12 + i)) sgm.h = 0.006 + 0.006 * M.pulse(t, STRIKE, 0.6)
			px, py = nx, ny
		end
	end
	E.crkG.a = cg * pre * (0.5 + 0.2 * math.sin(t * 6)) E.crkG.y = GY
	-- hands rise
	for i, hd in ipairs(E.hands) do
		local u = M.out3(M.lin(t, hd.t0, hd.t0 + 0.8))
		hd.x = hd.x0 + math.sin(t * 2 + i) * 0.02 hd.y = GY + 0.1 - 0.25 * u + 0.25 * army * 0 hd.rot = hd.rr + math.sin(t * 3 + i) * 6
		hd.a = u * pre * (1 - 0.6 * army)
	end
	-- bones + drifting skulls/ribcages
	local dA = (0.6 * hands + 0.4 * army) * pre
	for i, b in ipairs(E.bones) do
		local u = (b.ph + t * b.sp) % 1
		local x, y = b.x0 + math.sin(t + i) * 0.04, GY - u * 0.9
		local rot = b.rs * t + i * 30
		local L = 0.12 * b.sz
		b.shaft.x = x b.shaft.y = y b.shaft.rot = rot b.shaft.w = L b.shaft.h = 0.016 * b.sz b.shaft.a = dA * math.sin(u * math.pi)
		local c, s = math.cos(math.rad(rot)), math.sin(math.rad(rot))
		local off = { { -L / 2, -0.01 }, { -L / 2, 0.01 }, { L / 2, -0.01 }, { L / 2, 0.01 } }
		for j, k in ipairs(b.k) do
			local ox, oy = off[j][1], off[j][2] * b.sz
			k.x = x + ox * c - oy * s k.y = y + ox * s + oy * c k.s = 0.024 * b.sz k.a = b.shaft.a
		end
	end
	for i, d in ipairs(E.drift) do
		local u = (d.ph + t * d.sp) % 1
		d.x = d.x0 + math.sin(t * 0.7 + i) * 0.05 d.y = 0.35 - u * 0.9 d.rot = d.rs * math.sin(t * 0.5 + i) d.a = (0.5 * hands + 0.4 * army) * pre * math.sin(u * math.pi)
	end
	-- the army rises (3 rows, back row first)
	for _, s in ipairs(E.army) do
		local u = M.out3(M.lin(t, ARMY + (3 - s.r) * 0.25, ARMY + 0.9 + (3 - s.r) * 0.25))
		local base = GY + 0.02 + (s.r - 1) * 0.06
		local y = base + 0.4 * (1 - u) - s.sc * 0.9
		local sway = math.sin(t * 2 + s.x * 5) * 0.01
		s.sk.x = s.x + sway s.sk.y = y - s.sc * 0.6 s.sk.a = u * pre
		s.rb.x = s.x + sway s.rb.y = y + s.sc * 0.35 s.rb.a = u * pre * 0.85
		s.sk.col = (s.r == 3) and PALE or GR
	end
	for i, c in ipairs(E.col) do
		c.x = c.x0 + math.sin(t + i) * 0.02 c.y = GY - 0.6 c.h = 1.2 * army c.y = GY - 0.6 * army c.a = army * pre * (0.25 + 0.2 * math.sin(t * 5 + c.ph * 9))
	end
	local sgA = army * pre
	for i, o in ipairs(E.sigs) do
		local rot = t * (0.6 + i * 0.1) * ((i % 2 == 0) and 1 or -1)
		local sc = o.s * (0.6 + 0.4 * army)
		o.r1.x = o.x o.r1.y = o.y o.r1.s = sc o.r1.a = sgA * 0.8 o.r2.x = o.x o.r2.y = o.y o.r2.s = sc * 0.8 o.r2.a = sgA * 0.6
		for j, l in ipairs(o.tri) do
			local a1 = rot + (j - 1) / 3 * 2 * math.pi local a2 = a1 + 2 * math.pi / 3 local rr = sc * 0.4
			local x1, y1, x2, y2 = o.x + math.cos(a1) * rr, o.y + math.sin(a1) * rr, o.x + math.cos(a2) * rr, o.y + math.sin(a2) * rr
			l.x = (x1 + x2) / 2 l.y = (y1 + y2) / 2 l.w = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) l.rot = math.deg(math.atan2(y2 - y1, x2 - x1)) l.a = sgA * 0.8
		end
	end
	-- eyes in the dark (silence)
	for i, o in ipairs(E.eyes) do
		local on = M.smooth(M.lin(t, o.t0, o.t0 + 0.15)) * sil
		local blink = ((t + o.bl) % 2.2 < 0.08) and 0.15 or 1
		local gap = o.sz * 1.8
		o.l.x = o.x - gap o.l.y = o.y o.l.s = o.sz o.l.a = on * blink o.r.x = o.x + gap o.r.y = o.y o.r.s = o.sz o.r.a = on * blink
	end
	N.typeLine(E.t1, t, 0, -0.4, 0.35, 14, nil, M.win(t, 0.35, ARMY, 0.01, 0.4))
	-- HIT
	local e = M.outBack(M.lin(t, HIT, HIT + 0.4))
	E.eSkull.a = post * (1 - M.lin(t, S.T - 0.7, S.T)) E.eSkull.s = 0.2 + 0.4 * e E.eSkull.y = -0.04 + 0.3 * (1 - M.out3(M.lin(t, HIT, HIT + 0.35)))
	E.eSkullB.a = post * 0.8 * (1 - M.lin(t, S.T - 0.7, S.T)) E.eSkullB.s = 0.25 + 0.5 * e E.eSkullB.y = E.eSkull.y
	E.eStaff.a = post * (1 - M.lin(t, S.T - 0.7, S.T)) E.eStaff.s = 1.1 * M.out3(M.lin(t, HIT, HIT + 0.3)) E.eStaff.rot = 32 E.eStaff.y = 0.02
	E.eStaff2.a = E.eStaff.a E.eStaff2.s = E.eStaff.s E.eStaff2.rot = -32 E.eStaff2.y = 0.02
	E.eG.a = post * (0.7 + 0.2 * math.sin(t * 7)) E.eG.y = -0.04
	E.burst.a = post * (1 - M.lin(t, HIT, HIT + 1.3)) * 0.9 E.burst.s = 0.9 + 1.8 * M.out3(M.lin(t, HIT, HIT + 0.7)) E.burst.rot = t * 25
	for i, s in ipairs(E.sw) do
		local w = M.lin(t, HIT + i * 0.06, HIT + 0.8 + i * 0.1)
		s.s = 0.1 + (2.2 + i * 0.5) * M.out3(w) s.a = (t >= HIT + i * 0.06 and w < 1) and (1 - w) or 0 s.th = 0.018 * (1 - w) + 0.002
	end
	for i, x in ipairs(E.ex) do
		local u = M.lin(t, HIT, S.T)
		local d = (0.1 + x.sp) * M.out3(u)
		x.x = math.cos(x.ang) * d * 1.3 x.y = math.sin(x.ang) * d * 0.8 + 0.25 * u * u x.rot = x.rs * u x.a = post * (1 - M.lin(t, HIT + 1.5, S.T))
	end
	N.typeLine(E.t2, t, 0, 0.37, HIT + 0.3, 14, nil, post * (1 - M.lin(t, S.T - 0.5, S.T)))
	for i, l in ipairs(E.t2) do l.ts = 0.25 * (1 + 0.8 * M.pulse(t, HIT + 0.3 + (i - 1) / 14, 0.15)) end
	E.white.a = M.smooth(M.lin(t, S.T - 0.8, S.T))
	E.flash.a = math.max(0.7 * M.pulse(t, STRIKE, 0.15), 1.0 * M.pulse(t, HIT, 0.32))
	E.vign.a = 0.65
	local k = math.max(0.5 * M.pulse(t, STRIKE, 0.4), M.pulse(t, HIT, 0.5)) ^ 2 + 0.15 * army * pre
	cam.x = M.noise(t * 45, 1) * 0.04 * k cam.y = M.noise(t * 45, 2) * 0.04 * k
	cam.z = 1 + 0.05 * M.lin(t, 0, SIL) + 0.15 * M.pulse(t, HIT, 0.3)
end

function S.play2D(C) local Neo = require(script.Parent:WaitForChild("Neo", 5)) return Neo.play(C, S) end
return S
