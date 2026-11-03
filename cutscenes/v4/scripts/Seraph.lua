-- Seraph (Tab, Nov 3 2026, cutscenes v4): CELESTIAL, 15.5 s. "The Eye of the Seraph" (built from the owner's TikTok reference).
-- Stylized graphic VFX only, built from UI primitives (dashes = Frames, rings = UIStroke circles, rays = gradient Frames, typed Bodoni
-- letters) plus a few already-approved tinted sprites (feather, wings, glow, glint). Palette: white-gold + holy blue. No clockwork.
-- Beats: black -> a thin line of holy light (a closed eyelid) -> the eye OPENS, built from hundreds of flowing light-dashes (white-gold
-- lids, holy-blue iris) -> it looks around, wings unfold behind it, a halo forms -> god rays burst from the pupil -> the camera dives
-- into the pupil -> inside: wings + "BEHOLD" -> silence -> blink shut to a line -> HIT -> the eye-shaped opening widens to white (reveal).
local S = { mode = "2D", key = "Seraph", blessing = "Seraph", rarity = "CELESTIAL", T = 15.5 }
local GOLD = { 1, 0.86, 0.52 }
local WG = { 1, 0.96, 0.84 }
local BLUE = { 0.28, 0.66, 1 }
local DEEP = { 0.08, 0.28, 0.85 }
local ICE = { 0.75, 0.93, 1 }
local BG = { 0.012, 0.02, 0.05 }
S.hue = { 0.72, 0.86, 1 } -- the reveal burst: holy ice-blue/white (gold read brown on the opaque backdrop)
-- track re-cut (approved Seraph track): build 0-6.2, impact @10.25, riser 7.5-9.2, silence 9.2-10.2, reveal sting @15.0
S.cues = { { at = 6.8, pos = 10.2 }, { at = 9.05, pos = 1.6 }, { at = 11.6, pos = 7.5 }, { at = 13.7, pos = 10.2 }, { at = 15.4, pos = 14.92 } }
local E = {}
local EW, H0, R, PR = 0.74, 0.31, 0.25, 0.085
local function lid(u, h) if u <= -1 or u >= 1 then return 0 end return h * (1 - u * u) ^ 0.85 end
local function dlid(u, h) if u <= -1 or u >= 1 then return 0 end return h * 0.85 * (1 - u * u) ^ -0.15 * (-2 * u) end
local function clamp(x, a, b) if x < a then return a elseif x > b then return b end return x end

function S.build(N)
	local M = N.M
	local h = M.hash
	E.bg = N.rect({ full = true, screen = true, col = BG, z = 1 })
	E.haze = N.img("g_glow", { s = 2.4, ar = 1.7, col = DEEP, z = 2, screen = true })
	-- far layer: two huge rune circles with rim text + an octagram, the approved rune_ring sprite, faint
	E.rr = N.img("rune_ring", { s = 2.3, col = BLUE, z = 3 })
	E.circ = {}
	local function circle(rad, text, nch, col, z, ts, dir)
		local c = { rad = rad, dir = dir, outer = N.ring({ s = rad * 2.08, th = 0.004, col = col, z = z }), inner = N.ring({ s = rad * 1.9, th = 0.002, col = col, z = z }), L = {} }
		local str = string.rep(text, 20)
		for i = 1, nch do
			local ch = string.sub(str, i, i)
			c.L[i] = N.text(ch, { font = "bodoni", ts = ts, col = col, z = z, ang = (i - 1) / nch * math.pi * 2 })
		end
		table.insert(E.circ, c)
		return c
	end
	circle(0.60, "HOLY  HOLY  HOLY  ", 54, GOLD, 4, 0.03, 1)
	circle(1.02, "SANCTUS  SANCTUS  ", 60, BLUE, 3, 0.04, -1)
	E.oct = {}
	for i = 1, 8 do E.oct[i] = N.rect({ w = 1.0, h = 0.0028, col = GOLD, z = 3 }) end
	E.halos = {}
	for i = 1, 7 do E.halos[i] = N.ring({ s = 0.2, th = 0.003, col = (i % 2 == 0) and GOLD or BLUE, z = 4 }) end
	-- wings behind the eye (six-winged: one big pair up, one pair down)
	E.wingU = N.img("seraph_wings", { s = 1.0, ar = 1.21, col = GOLD, z = 5 })
	E.wingD = N.img("seraph_wings", { s = 0.8, ar = 1.21, col = BLUE, z = 5 })
	E.wingS = N.img("se_wing", { s = 1.2, col = WG, z = 5 })
	-- dust (screen space, swirling)
	E.dust = {}
	for i = 1, 70 do
		E.dust[i] = N.dot({ s = 0.003 + 0.007 * h(i * 3.3), col = (i % 3 == 0) and BLUE or ((i % 3 == 1) and GOLD or WG), z = 6, screen = true,
			r0 = 0.15 + 1.0 * h(i * 1.7), a0 = h(i * 5.1) * 6.283, sp = 0.05 + 0.12 * h(i * 2.9) })
	end
	-- drifting feathers (varied depth)
	E.fth = {}
	for i = 1, 22 do
		local d = h(i * 7.3)
		E.fth[i] = N.img("se_feather", { s = 0.04 + 0.09 * d * d, col = (i % 2 == 0) and WG or GOLD, z = (d > 0.7) and 70 or 7, screen = true, d = d,
			x0 = (h(i * 1.1) - 0.5) * 1.9, y0 = (h(i * 2.2) - 0.5) * 1.2, r0 = h(i * 4.4) * 360 })
	end
	-- the eye: glows, iris rings, tunnel, pupil
	E.eglow = N.img("g_glow", { s = 1.3, ar = 2.2, col = BLUE, z = 8 })
	E.iglow = N.img("g_glow", { s = 0.9, col = BLUE, z = 9 })
	E.iring = {}
	for i, f in ipairs({ 1.0, 0.86, 0.62, 0.42 }) do E.iring[i] = N.ring({ s = R * 2 * f, th = (i == 1) and 0.007 or 0.0025, col = (i == 1) and DEEP or BLUE, z = 10, f = f }) end
	-- iris dashes (radial)
	E.iris = {}
	for i = 1, 190 do
		local rr = PR * 1.15 + (R - PR * 1.15) * h(i * 9.1) ^ 0.8
		E.iris[i] = N.rect({ w = 0.014 + 0.04 * h(i * 3.7), h = 0.0034, z = 11, rr = rr, th0 = h(i * 6.6) * 6.283, tw = h(i * 8.8) })
	end
	E.pupil = N.dot({ s = PR * 2, col = { 0, 0, 0 }, z = 12 })
	E.prim = N.ring({ s = PR * 2.1, th = 0.004, col = WG, z = 13 })
	E.tun = {}
	for i = 1, 8 do E.tun[i] = N.ring({ s = PR * 2 * (0.86 ^ i), th = 0.0018, col = (i % 2 == 0) and GOLD or BLUE, z = 13 }) end
	E.pglint = N.dot({ s = 0.028, col = { 1, 1, 1 }, z = 14 })
	E.pglint2 = N.dot({ s = 0.012, col = { 1, 1, 1 }, z = 14 })
	-- sclera dashes (flowing along the lid curves)
	E.scl = {}
	for i = 1, 290 do
		local v = (h(i * 2.7) * 2 - 1)
		v = (v >= 0 and 1 or -1) * math.abs(v) ^ 0.7
		E.scl[i] = N.rect({ w = 0.01 + 0.04 * h(i * 5.9) ^ 2, h = 0.003 + 0.002 * h(i * 3.1), z = 15, v = v, u0 = h(i * 4.3) * 2, sp = (0.05 + 0.1 * h(i * 1.3)) * ((i % 2 == 0) and 1 or -1),
			col = M.mix(WG, GOLD, h(i * 7.7)) })
	end
	-- lid edges (brighter, thicker)
	E.edge = {}
	for i = 1, 90 do E.edge[i] = N.rect({ w = 0.03, h = 0.006, z = 16, side = (i <= 45) and -1 or 1, u0 = ((i - 1) % 45) / 45 * 2 - 1 + h(i) * 0.04 }) end
	E.lash = {}
	for i = 1, 13 do E.lash[i] = N.img("se_feather", { s = 0.08, col = GOLD, z = 16, u = -0.78 + 1.56 * (i - 1) / 12 }) end
	-- closed-lid line
	E.line = N.rect({ w = 1.6, h = 0.012, col = WG, z = 17, grad = "x" })
	E.lineG = N.img("g_streak", { s = 0.12, ar = 12, col = GOLD, z = 17 })
	E.cglint = N.img("g_glint", { s = 0.3, col = WG, z = 18 })
	-- halo (forms around the iris)
	E.halo = N.ring({ s = R * 2.5, th = 0.009, col = GOLD, z = 18 })
	E.halo2 = N.ring({ s = R * 2.72, th = 0.003, col = WG, z = 18 })
	E.hf = {}
	for i = 1, 18 do E.hf[i] = N.img("se_feather", { s = 0.05, col = WG, z = 18 }) end
	-- god rays from the pupil + shockwaves + flare chain
	E.rays = {}
	for i = 1, 30 do E.rays[i] = N.rect({ w = 1.4, h = 0.01, col = WG, z = 19, grad = "x1", L = 1.0 + 1.2 * h(i * 3.1), th0 = (i - 1) / 30 * 6.283 + h(i) * 0.15, wd = 0.004 + 0.022 * h(i * 5.5) }) end
	E.sw = {}
	for i = 1, 3 do E.sw[i] = N.ring({ s = 0.2, th = 0.01, col = (i == 2) and GOLD or { 1, 1, 1 }, z = 20 }) end
	E.flare = {}
	for i = 1, 6 do E.flare[i] = N.img("g_glint", { s = 0.1, col = (i % 2 == 0) and BLUE or GOLD, z = 21 }) end
	E.pflare = N.img("g_glint", { s = 0.6, col = { 1, 1, 1 }, z = 21 })
	-- typed text (beat 0)
	E.t1 = N.letters("HOLY, HOLY, HOLY", { font = "bodoni", ts = 0.066, adv = 0.052, col = WG, z = 60, screen = true, scol = GOLD, sa = 0.7 })
	E.t1G = N.img("g_streak", { s = 0.09, ar = 10, col = GOLD, z = 59, screen = true })
	-- ===== heaven (inside the pupil; screen space) =====
	E.hbg = N.rect({ full = true, screen = true, col = { 0.02, 0.07, 0.22 }, z = 30 })
	E.hglow = N.img("g_glow", { s = 2.0, ar = 1.6, col = BLUE, z = 31, screen = true })
	E.hcore = N.img("g_glow", { s = 0.9, col = WG, z = 31, screen = true })
	E.hrays = {}
	for i = 1, 24 do E.hrays[i] = N.rect({ w = 1.6, h = 0.02, col = WG, z = 32, grad = "x1", screen = true, th0 = (i - 1) / 24 * 6.283, wd = 0.01 + 0.03 * h(i * 2.2) }) end
	E.hrr = N.img("rune_ring", { s = 1.6, col = GOLD, z = 33, screen = true })
	E.hring = {}
	for i = 1, 6 do E.hring[i] = N.ring({ s = 0.3, th = 0.004, col = (i % 2 == 0) and GOLD or ICE, z = 33, screen = true }) end
	E.hwB = N.img("seraph_wings", { s = 1.35, ar = 1.21, col = BLUE, z = 34, screen = true })
	E.hwA = N.img("seraph_wings", { s = 1.0, ar = 1.21, col = WG, z = 35, screen = true })
	E.hf2 = {}
	for i = 1, 30 do E.hf2[i] = N.img("se_feather", { s = 0.05, col = (i % 3 == 0) and BLUE or WG, z = 36, screen = true, ang = h(i * 3.9) * 6.283, ph = h(i * 1.9), sp = 0.35 + 0.4 * h(i * 6.1) }) end
	E.beh = N.letters("BEHOLD", { font = "bodoni", ts = 0.17, adv = 0.15, col = { 1, 1, 1 }, z = 40, screen = true, scol = GOLD, sa = 0.9 })
	E.behG = N.img("g_streak", { s = 0.14, ar = 9, col = GOLD, z = 39, screen = true })
	-- ===== blink + final opening: an almond mask from vertical strips (screen space) =====
	E.strips = {}
	local NS = 44
	for i = 1, NS do
		local x = -0.98 + (i - 0.5) * (1.96 / NS)
		E.strips[i] = { x = x, top = N.rect({ w = 1.96 / NS + 0.004, h = 0.1, col = BG, z = 50, screen = true }), bot = N.rect({ w = 1.96 / NS + 0.004, h = 0.1, col = BG, z = 50, screen = true }) }
	end
	E.medge = {}
	for i = 1, 88 do E.medge[i] = N.rect({ w = 0.05, h = 0.006, col = WG, z = 51, screen = true, side = (i <= 44) and -1 or 1, u = (((i - 1) % 44) + 0.5) / 44 * 2 - 1 }) end
	E.mline = N.rect({ w = 1.9, h = 0.01, col = WG, z = 52, screen = true, grad = "x" })
	E.mlineG = N.img("g_streak", { s = 0.16, ar = 12, col = GOLD, z = 52, screen = true })
	E.mglint = N.img("g_glint", { s = 0.3, col = WG, z = 53, screen = true })
	E.conv = {}
	for i = 1, 60 do E.conv[i] = N.rect({ w = 0.05, h = 0.006, col = (i % 2 == 0) and GOLD or ICE, z = 53, screen = true, grad = "x", ang = h(i * 2.3) * 6.283, ph = h(i * 7.1) }) end
	E.white = N.rect({ full = true, screen = true, col = WG, z = 49 })
	E.wglow = N.img("g_glow", { s = 1.6, ar = 2.2, col = WG, z = 49, screen = true })
	E.wrays = N.img("g_rays", { s = 2.2, col = { 1, 1, 1 }, z = 49, screen = true })
	E.sw2 = N.ring({ s = 0.2, th = 0.012, col = GOLD, z = 54, screen = true })
	E.flash = N.rect({ full = true, screen = true, col = { 1, 1, 1 }, z = 90 })
	E.vign = N.img("g_vign", { s = 1.15, ar = 1.9, screen = true, z = 80, col = { 0, 0, 0 } })
end

function S.frame(N, t)
	local M = N.M
	local h = M.hash
	local cam = N.cam
	cam.x, cam.y, cam.z, cam.rot = 0, 0, 1, 0
	-- ===== timeline =====
	local open = M.smooth(M.lin(t, 1.8, 4.2)) ^ 1.3 -- eyelid opening 0..1
	local eyeOn = (t < 9.2) and 1 or 0
	local lineA = M.win(t, 0.55, 2.6, 0.9, 0.8) -- the closed-lid line (beat 0)
	local bgA = M.smooth(M.lin(t, 3.4, 5.2)) * (1 - M.smooth(M.lin(t, 8.6, 9.2)))
	local wingA = M.out3(M.lin(t, 4.9, 6.2))
	local haloA = M.out3(M.lin(t, 5.4, 6.5))
	local RAY = 6.8
	local DIVE0, DIVE1 = 7.5, 9.0
	local rayA = M.out3(M.lin(t, RAY, RAY + 0.25)) * (1 - M.smooth(M.lin(t, 8.6, 9.2)))
	local rayW = rayA * (1 - M.smooth(M.lin(t, DIVE0, DIVE0 + 0.5))) -- the long rays fade as the camera dives (they turned into grey slabs at high zoom)
	local dv = M.lin(t, DIVE0, DIVE1)
	local heavA = M.smooth(M.lin(t, 8.55, 9.15)) * (1 - M.lin(t, 12.25, 12.3))
	local quiet = 1 - 0.7 * M.smooth(M.lin(t, 11.1, 11.5)) -- silence before the blink
	-- look around: iris offset
	local lx = 0
	lx = lx + (-0.13) * (M.smooth(M.lin(t, 4.3, 4.6)) - M.smooth(M.lin(t, 4.95, 5.25)))
	lx = lx + (0.13) * (M.smooth(M.lin(t, 5.25, 5.55)) - M.smooth(M.lin(t, 5.95, 6.25)))
	local ly = -0.04 * (M.smooth(M.lin(t, 5.95, 6.25)) - M.smooth(M.lin(t, 6.5, 6.75)))
	local ix, iy = lx, ly + 0.0
	local dil = 1 + 0.25 * M.smooth(M.lin(t, 6.3, 6.8)) - 0.18 * M.pulse(t, 4.3, 0.5)
	local pr = PR * dil
	-- camera: slow push while the eye lives, then the dive into the pupil
	local push = 1 + 0.06 * M.lin(t, 1.8, 7.5)
	local dz = math.exp(math.log(18) * M.in3(dv) ^ 0.8)
	cam.z = push * dz
	cam.x = ix * M.smooth(M.lin(t, DIVE0 - 0.4, DIVE0 + 0.4))
	cam.y = iy * M.smooth(M.lin(t, DIVE0 - 0.4, DIVE0 + 0.4))
	cam.rot = 40 * M.in3(dv)
	-- shakes
	local function kick(at, amp, len)
		local k = M.pulse(t, at, len) ^ 2
		cam.x = cam.x + M.noise(t * 45, 3) * amp * k / cam.z
		cam.y = cam.y + M.noise(t * 45, 4) * amp * k / cam.z
	end
	kick(RAY, 0.03, 0.5)
	local h0 = lid(0, H0 * open)
	-- ===== background =====
	E.bg.a = 1
	E.haze.a = 0.35 * bgA * eyeOn E.haze.x = 0 E.haze.y = 0
	E.rr.a = 0.16 * bgA E.rr.rot = t * 4 E.rr.s = 2.3
	for ci, c in ipairs(E.circ) do
		local a = bgA * ((ci == 1) and 0.75 or 0.5)
		local rot = c.dir * t * ((ci == 1) and 0.18 or 0.1)
		local sc = 1 + 0.08 * (1 - M.out3(M.lin(t, 3.4, 5.2)))
		c.outer.a = a c.inner.a = a * 0.8 c.outer.s = c.rad * 2.08 * sc c.inner.s = c.rad * 1.9 * sc
		for i, L in ipairs(c.L) do
			local an = L.ang + rot
			local rr = c.rad * sc
			L.x = math.cos(an) * rr L.y = math.sin(an) * rr L.rot = math.deg(an) + 90 L.a = a
		end
	end
	for i, l in ipairs(E.oct) do
		local an = (i - 1) / 8 * math.pi * 2 - t * 0.05
		local an2 = an + math.pi * 3 / 8 * 2
		local r0 = 0.97
		local x1, y1, x2, y2 = math.cos(an) * r0, math.sin(an) * r0, math.cos(an2) * r0, math.sin(an2) * r0
		l.x = (x1 + x2) / 2 l.y = (y1 + y2) / 2 l.w = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) l.rot = math.deg(math.atan2(y2 - y1, x2 - x1))
		l.a = 0.32 * bgA
	end
	for i, r in ipairs(E.halos) do
		local f = ((t * 0.12 + i / 7) % 1)
		r.s = 0.6 + 2.6 * f r.a = 0.35 * bgA * math.sin(f * math.pi) r.x = 0 r.y = 0
	end
	-- wings
	local wf = 1 + 0.03 * math.sin(t * 3)
	E.wingU.a = 0.55 * wingA * bgA E.wingU.s = (0.6 + 0.75 * wingA) * wf E.wingU.y = -0.1 - 0.06 * wingA E.wingU.x = 0
	E.wingD.a = 0.38 * wingA * bgA E.wingD.s = (0.5 + 0.55 * wingA) * wf E.wingD.y = 0.22 + 0.04 * wingA E.wingD.rot = 180
	E.wingS.a = 0.18 * wingA * bgA E.wingS.s = 1.5 * wingA E.wingS.rot = t * 6
	-- dust
	local dustA = M.smooth(M.lin(t, 0.2, 1.5)) * (1 - M.lin(t, 12.2, 12.3) * 0) * (1 - heavA * 0.6)
	for i, d in ipairs(E.dust) do
		local an = d.a0 + t * d.sp * ((i % 2 == 0) and 1 or -1)
		local rr = d.r0 * (1 + 0.15 * math.sin(t * 0.7 + i))
		d.x = math.cos(an) * rr * 1.3 d.y = math.sin(an) * rr * 0.75
		d.a = dustA * (0.35 + 0.65 * (0.5 + 0.5 * math.sin(t * (2 + h(i) * 4) + i))) * quiet
	end
	for i, f in ipairs(E.fth) do
		local fa = bgA + heavA * 0.6
		f.x = f.x0 + math.sin(t * 0.4 + i) * 0.05 + t * 0.02 * (f.d + 0.3)
		f.y = ((f.y0 + t * (0.03 + 0.06 * f.d) + 0.6) % 1.2) - 0.6
		f.rot = f.r0 + t * 20 * (f.d - 0.5)
		f.a = clamp(fa, 0, 1) * (0.25 + 0.5 * f.d) * quiet
	end
	-- ===== the eye =====
	local ea = eyeOn
	E.eglow.a = 0.35 * open * ea E.eglow.x = 0 E.eglow.y = 0
	E.iglow.a = 0.28 * open * ea * (1 + 0.8 * rayA) E.iglow.x = ix E.iglow.y = iy E.iglow.s = 0.75 + 0.5 * rayA
	local ringA = M.smooth(M.lin(t, 3.5, 4.3)) * ea
	for i, r in ipairs(E.iring) do r.x = ix r.y = iy r.a = ringA * ((i == 1) and 0.95 or 0.6) r.s = R * 2 * r.f * (1 + 0.02 * math.sin(t * 3 + i)) end
	for i, d in ipairs(E.iris) do
		local an = d.th0 + t * 0.12
		local rr = PR * dil * 1.12 + (d.rr - PR * 1.15) * ((R - pr * 1.12) / (R - PR * 1.15))
		local x, y = ix + math.cos(an) * rr, iy + math.sin(an) * rr
		local inside = math.abs(y) < lid(x / EW, H0 * open) * 0.96
		d.x = x d.y = y d.rot = math.deg(an)
		local k = (rr - PR) / (R - PR)
		d.col = M.mix(ICE, DEEP, clamp(k, 0, 1) ^ 0.8)
		d.a = (inside and 1 or 0) * ea * (0.55 + 0.45 * math.sin(t * 5 + d.tw * 20)) * M.smooth(M.lin(t, 1.9, 2.4))
	end
	local pupA = M.smooth(M.lin(t, 2.2, 3.0)) * ea
	E.pupil.x = ix E.pupil.y = iy E.pupil.s = pr * 2 E.pupil.a = pupA E.pupil.col = M.mix(M.mix({ 0, 0, 0 }, { 0.02, 0.05, 0.16 }, rayA), { 0.03, 0.12, 0.4 }, M.smooth(dv))
	E.prim.x = ix E.prim.y = iy E.prim.s = pr * 2.1 E.prim.a = ringA * 0.8
	for i, r in ipairs(E.tun) do
		local f = ((i / 8) + t * 0.5) % 1
		r.x = ix r.y = iy r.s = pr * 2 * (0.95 - 0.9 * f) r.a = ea * math.max(rayA, M.smooth(dv)) * 0.95 * math.sin(f * math.pi) + ea * 0.25 * ringA * math.sin(f * math.pi)
	end
	E.pglint.x = ix - pr * 0.45 E.pglint.y = iy - pr * 0.45 E.pglint.a = pupA * 0.95 * (1 - M.lin(t, DIVE0, DIVE0 + 0.3))
	E.pglint2.x = ix + pr * 0.35 E.pglint2.y = iy + pr * 0.3 E.pglint2.a = pupA * 0.7 * (1 - M.lin(t, DIVE0, DIVE0 + 0.3))
	-- sclera dashes flow along the lid curves
	local hcur = H0 * open
	for i, d in ipairs(E.scl) do
		local u = ((d.u0 + t * d.sp) % 2) - 1
		local lh = lid(u, hcur)
		local y = d.v * lh * 0.94
		local x = u * EW
		local slope = d.v * dlid(u, hcur) * 0.94 / EW
		d.x = x d.y = y d.rot = math.deg(math.atan(slope))
		local dx, dy = x - ix, y - iy
		local inIris = (dx * dx + dy * dy) < (R * 1.04) ^ 2 and ringA > 0.05
		local edgeFade = 1 - math.abs(u) ^ 6
		d.a = ea * (inIris and 0 or 1) * edgeFade * (0.45 + 0.55 * h(i + math.floor(t * 6) * 0.37)) * M.smooth(M.lin(t, 1.7, 2.2))
	end
	for i, d in ipairs(E.edge) do
		local u = d.u0 + math.sin(t * 2 + i) * 0.01
		local lh = lid(u, hcur)
		d.x = u * EW d.y = d.side * lh
		d.rot = math.deg(math.atan(d.side * dlid(u, hcur) / EW))
		d.col = (i % 4 == 0) and GOLD or WG
		d.w = 0.026 + 0.01 * math.sin(t * 7 + i)
		d.a = ea * M.smooth(M.lin(t, 1.75, 2.1)) * (1 - math.abs(u) ^ 8)
	end
	for i, f in ipairs(E.lash) do
		local u = f.u
		local lh = lid(u, hcur)
		local nx, ny = dlid(u, hcur) / EW, -1
		local nl = math.sqrt(nx * nx + 1)
		local ln = 0.05 * open
		f.x = u * EW + nx / nl * ln f.y = -lh + ny / nl * ln
		f.rot = math.deg(math.atan2(ny, nx)) + 90 + 45
		f.s = 0.07 * (1 - 0.5 * math.abs(u)) * (0.4 + 0.6 * open)
		f.a = ea * open * 0.85
	end
	-- the closed-lid line (beat 0 and the moment it starts to part)
	local grow = M.out3(M.lin(t, 0.6, 1.5))
	E.line.a = lineA * 0.95 E.line.w = 1.6 * grow E.line.h = 0.008 + 0.006 * math.sin(t * 9) ^ 2 E.line.x = 0 E.line.y = 0
	E.lineG.a = lineA * 0.8 * grow E.lineG.s = 0.1 * (0.7 + 0.3 * grow)
	E.cglint.a = lineA * (0.6 + 0.4 * M.pulse(t, 1.75, 0.6)) E.cglint.s = 0.22 + 0.3 * M.pulse(t, 1.75, 0.6) E.cglint.rot = t * 30
	-- halo
	local hs = 1 + 1.8 * (1 - haloA)
	E.halo.x = ix * 0.6 E.halo.y = iy - 0.0 E.halo.s = R * 2.5 * hs E.halo.a = haloA * ea * 0.9
	E.halo2.x = ix * 0.6 E.halo2.y = iy E.halo2.s = R * 2.72 * hs * (1 + 0.01 * math.sin(t * 4)) E.halo2.a = haloA * ea * 0.7
	for i, f in ipairs(E.hf) do
		local an = (i - 1) / 18 * math.pi * 2 + t * 0.6
		local rr = R * 1.42 * (1 + 2.2 * (1 - haloA))
		f.x = ix * 0.6 + math.cos(an) * rr f.y = iy + math.sin(an) * rr f.rot = math.deg(an) f.s = 0.045 f.a = haloA * ea * 0.8
	end
	-- god rays from the pupil
	for i, r in ipairs(E.rays) do
		local an = r.th0 + t * 0.08
		local L = r.L * (0.3 + 0.7 * M.out3(M.lin(t, RAY, RAY + 0.35)))
		r.w = L r.h = r.wd * (1 + 0.4 * math.sin(t * 6 + i))
		r.x = ix + math.cos(an) * (L / 2 + pr * 0.6) r.y = iy + math.sin(an) * (L / 2 + pr * 0.6) r.rot = math.deg(an)
		r.a = rayW * 0.5 * (0.6 + 0.4 * math.sin(t * 3 + i * 1.7))
	end
	for i, s in ipairs(E.sw) do
		local u = M.lin(t, RAY + i * 0.07, RAY + 0.7 + i * 0.12)
		s.x = ix s.y = iy s.s = 0.15 + (2.0 + i * 0.6) * M.out3(u) s.a = (t >= RAY + i * 0.07 and u < 1) and (0.9 * (1 - u)) or 0
		s.th = 0.012 * (1 - u) + 0.002
	end
	for i, f in ipairs(E.flare) do
		local k = (i - 3.2)
		f.x = ix + k * 0.22 f.y = iy + k * 0.12 f.s = 0.05 + 0.1 * h(i * 3.3) f.a = rayW * 0.7 f.rot = t * 20
	end
	E.pflare.x = ix E.pflare.y = iy E.pflare.s = 0.5 + 0.4 * M.pulse(t, RAY, 0.6) + 0.05 * math.sin(t * 8) E.pflare.a = rayA * 0.9 E.pflare.rot = -t * 15
	-- typed line (beat 0)
	N.typeLine(E.t1, t, 0, 0.36, 0.8, 12, nil, M.win(t, 0.8, 3.6, 0.01, 0.6))
	E.t1G.x = 0 E.t1G.y = 0.36 E.t1G.a = 0.5 * M.win(t, 0.8, 3.6, 1.2, 0.6)
	-- ===== heaven (inside the pupil) =====
	local HA = heavA
	local hz = 0.6 + 0.4 * M.out3(M.lin(t, 8.55, 9.4)) + 0.04 * M.lin(t, 9.4, 12.2)
	E.hbg.a = HA
	E.hglow.a = 0.6 * HA * quiet E.hcore.a = 0.5 * HA * quiet E.hcore.s = 0.8 + 0.1 * math.sin(t * 3)
	for i, r in ipairs(E.hrays) do
		local an = r.th0 + t * 0.15
		local L = 1.3 * hz
		r.w = L r.h = r.wd * hz r.x = math.cos(an) * L / 2 r.y = math.sin(an) * L / 2 r.rot = math.deg(an) r.a = HA * 0.35 * quiet
	end
	E.hrr.a = 0.35 * HA * quiet E.hrr.rot = -t * 10 E.hrr.s = 1.5 * hz
	for i, r in ipairs(E.hring) do
		local f = ((t * 0.35 + i / 6) % 1)
		r.s = (0.25 + 1.8 * f) * hz r.a = HA * 0.6 * math.sin(f * math.pi) * quiet r.th = 0.002 + 0.005 * (1 - f)
	end
	local flap = 1 + 0.04 * math.sin(t * 4)
	E.hwB.a = 0.6 * HA * quiet E.hwB.s = 1.4 * hz * flap E.hwB.y = -0.05
	E.hwA.a = 0.95 * HA * (0.5 + 0.5 * quiet) E.hwA.s = 1.05 * hz * (1 + 0.05 * math.sin(t * 4 + 0.6)) E.hwA.y = -0.08
	for i, f in ipairs(E.hf2) do
		local ph = (f.ph + (t - 8.6) * f.sp) % 1
		local rr = 0.05 + 1.1 * ph ^ 1.6
		f.x = math.cos(f.ang) * rr * 1.4 f.y = math.sin(f.ang) * rr f.s = 0.02 + 0.2 * ph ^ 2 f.rot = math.deg(f.ang) + ph * 200
		f.a = HA * math.sin(ph * math.pi) * 0.9 * quiet
	end
	N.typeLine(E.beh, t, 0, 0.18, 9.25, 9, nil, HA)
	for i, e in ipairs(E.beh) do e.ts = 0.17 * (1 + 0.6 * M.pulse(t, 9.25 + (i - 1) / 9, 0.18)) end
	E.behG.a = HA * M.lin(t, 9.25, 10.0) * 0.8 E.behG.y = 0.18 E.behG.s = 0.12
	-- ===== blink (11.8-12.25), the line (12.25-14.0), HIT 14.0, the eye-shaped opening widens to white =====
	local HIT = 13.7
	local mh -- mask half-height at centre (nil = no mask)
	if t >= 11.6 and t < 12.3 then mh = 0.9 * (1 - M.smooth(M.lin(t, 11.6, 12.25)) ^ 0.8)
	elseif t >= 12.3 and t < HIT then mh = 0
	elseif t >= HIT then mh = 3.2 * M.out3(M.lin(t, HIT, HIT + 0.9)) ^ 1.6 end
	local ME = 1.0
	for i, s in ipairs(E.strips) do
		if mh then
			local u = s.x / ME
			local lh = lid(u, mh)
			local top = -0.62
			local hh = math.max(0, -lh - top)
			s.top.x = s.x s.top.y = top + hh / 2 s.top.h = hh s.top.a = (hh > 0.001) and 1 or 0
			s.bot.x = s.x s.bot.y = -top - hh / 2 s.bot.h = hh s.bot.a = (hh > 0.001) and 1 or 0
		else s.top.a = 0 s.bot.a = 0 end
	end
	for i, d in ipairs(E.medge) do
		if mh and mh > 0.0005 then
			local lh = lid(d.u, mh)
			d.x = d.u * ME d.y = d.side * lh d.rot = math.deg(math.atan(d.side * dlid(d.u, mh) / ME))
			d.a = (lh < 0.62) and (0.9 * (1 - math.abs(d.u) ^ 6)) or 0
		else d.a = 0 end
	end
	local lnA = (t >= 12.2 and t < HIT + 0.05) and 1 or 0
	local tense = M.lin(t, 12.3, 13.15)
	local sil = 1 - 0.8 * M.smooth(M.lin(t, 13.2, 13.4))
	E.mline.a = lnA * (0.7 + 0.3 * tense) * sil E.mline.h = 0.006 + 0.01 * tense * sil + 0.004 * math.sin(t * 30) * tense
	E.mline.x = M.noise(t * 40, 9) * 0.006 * tense * sil
	E.mlineG.a = lnA * (0.4 + 0.5 * tense) * sil E.mlineG.s = 0.12 + 0.12 * tense
	E.mglint.a = lnA * (0.5 + 0.5 * tense) * sil * (0.75 + 0.25 * math.sin(t * 22)) E.mglint.s = 0.2 + 0.35 * tense E.mglint.rot = t * 40
	for i, c in ipairs(E.conv) do
		local ph = (c.ph + (t - 12.3) * 1.2) % 1
		local rr = 1.2 * (1 - ph)
		c.x = math.cos(c.ang) * rr * 1.2 c.y = math.sin(c.ang) * rr * 0.6 c.rot = math.deg(math.atan2(math.sin(c.ang) * 0.6, math.cos(c.ang) * 1.2))
		c.w = 0.08 + 0.2 * tense
		c.a = (t >= 12.3 and t < 13.2) and (0.9 * math.sin(ph * math.pi)) or 0
	end
	local wA = (t >= HIT) and 1 or 0
	E.white.a = wA * (0.55 + 0.45 * M.smooth(M.lin(t, HIT, HIT + 1.3)))
	E.white.col = M.mix(ICE, { 1, 1, 1 }, M.lin(t, HIT, HIT + 1.0))
	E.wglow.a = wA * 0.9 E.wrays.a = wA * 0.6 E.wrays.rot = t * 12 E.wrays.s = 1.5 + 1.2 * M.lin(t, HIT, T or 15.5)
	local u2 = M.lin(t, HIT, HIT + 0.8)
	E.sw2.s = 0.1 + 2.6 * M.out3(u2) E.sw2.a = (t >= HIT and u2 < 1) and (1 - u2) or 0 E.sw2.th = 0.014 * (1 - u2) + 0.002
	E.flash.a = math.max(0.95 * M.pulse(t, RAY, 0.22), 1.0 * M.pulse(t, HIT, 0.35), 0.5 * M.pulse(t, 9.0, 0.3))
	if t > 15.0 then E.flash.a = math.max(E.flash.a, M.lin(t, 15.0, 15.45)) end
	E.vign.a = 0.55 * (1 - wA)
	-- hit shake (screen-space elements do not move with the camera; shake the mask + line instead)
	if t >= HIT and t < HIT + 0.5 then
		local k = (1 - (t - HIT) / 0.5) ^ 2
		local sx, sy = M.noise(t * 50, 1) * 0.04 * k, M.noise(t * 50, 2) * 0.04 * k
		for _, s in ipairs(E.strips) do s.top.x += sx s.top.y += sy s.bot.x += sx s.bot.y += sy end
		for _, d in ipairs(E.medge) do d.x += sx d.y += sy end
	end
	-- hide the eye world while heaven is up
	if heavA > 0.98 then
		for _, d in ipairs(E.iris) do d.a = 0 end
		for _, d in ipairs(E.scl) do d.a = 0 end
		for _, d in ipairs(E.edge) do d.a = 0 end
	end
end

-- played by StarterPlayerScripts.SOPBlessingCutscenes (mode "2D" -> run2D -> play2D) through the shared Neo engine
function S.play2D(C) local Neo = require(script.Parent:WaitForChild("Neo", 5)) return Neo.play(C, S) end
return S
