-- Berserker (Tab, Nov 3 2026, cutscenes v4): MYTHICAL, 10.6 s. INK + MANGA ENERGY. Font: Permanent Marker (heavy brush).
-- Palette: crimson + black (+ white impact frames). Built from UI primitives: manga speed lines, halftone dot fields, abstract ink
-- splashes (dot clusters + tapered strokes), a segmented RAGE meter, a silhouette made of rounded shapes, impact frames; plus the approved
-- axe + helmet line-art sprites. TOS-safe: no blood, no wounds, no weapons touching anyone. Rage is red energy, ink and cracks.
-- Beats: heartbeat in the dark ("THEY PUSHED TOO FAR") -> second heartbeat, the RAGE meter appears -> it fills, heartbeats speed up,
-- speed lines + ink bursts, the shake escalates, a horned silhouette rises -> RAGE MAX, the screen floods crimson -> silence: only two red
-- eyes in the dark -> HIT: the axe emblem slams, impact frames, the screen cracks, "BERSERK" -> crimson energy -> reveal.
-- (The approved track already thumps at 0.6 and 2.2, builds 3.8-5.7, is silent 6.0-7.1 and slams at 7.2.)
local S = { mode = "2D", key = "Berserker", blessing = "Berserker", rarity = "MYTHICAL", T = 10.6 }
local CR = { 0.9, 0.04, 0.1 }
local CR2 = { 1, 0.22, 0.2 }
local INK = { 0.02, 0.0, 0.01 }
local PAPER = { 1, 0.96, 0.92 }
local BG = { 0.02, 0.0, 0.005 }
S.hue = { 1, 0.15, 0.2 }
local E = {}
local HB1, HB2, ESC, MAX, SIL, HIT = 0.6, 2.2, 3.8, 5.4, 5.85, 7.2
local function clamp(x, a, b) if x < a then return a elseif x > b then return b end return x end

function S.build(N)
	local M = N.M
	local h = M.hash
	E.bg = N.rect({ full = true, screen = true, col = BG, z = 1 })
	E.red = N.rect({ full = true, screen = true, col = CR, z = 2 })
	E.haze = N.img("g_glow", { s = 2.2, ar = 1.7, col = CR, z = 3, screen = true })
	-- halftone field (corners)
	E.ht = {}
	for gx = 1, 14 do for gy = 1, 8 do
		table.insert(E.ht, N.dot({ s = 0.02, col = CR, z = 4, screen = true, gx = -0.9 + (gx - 1) / 13 * 1.8, gy = -0.47 + (gy - 1) / 7 * 0.94 }))
	end end
	-- speed lines (radial, re-jittered every frame)
	E.sp = {}
	for i = 1, 56 do E.sp[i] = N.rect({ w = 0.6, h = 0.006, col = INK, z = 5, screen = true, grad = "x1", ang = (i - 1) / 56 * 6.283 }) end
	-- the silhouette (shoulders, head, horns) + helmet line art + the eyes
	E.aura = N.img("g_glow", { s = 1.3, ar = 1.1, col = CR, z = 6 })
	E.sh = N.dot({ s = 0.5, ar = 1.9, col = INK, z = 7 })
	E.hd = N.dot({ s = 0.27, ar = 0.9, col = INK, z = 7 })
	E.hornL = N.dot({ s = 0.06, ar = 3.4, col = INK, z = 7 })
	E.hornR = N.dot({ s = 0.06, ar = 3.4, col = INK, z = 7 })
	E.helm = N.img("bers_helm", { s = 0.5, ar = 1.1, col = CR2, z = 8 })
	E.eyeL = N.rect({ w = 0.06, h = 0.014, col = CR2, z = 9 })
	E.eyeR = N.rect({ w = 0.06, h = 0.014, col = CR2, z = 9 })
	E.eGL = N.img("g_glint", { s = 0.2, col = CR2, z = 10 })
	E.eGR = N.img("g_glint", { s = 0.2, col = CR2, z = 10 })
	E.eSL = N.rect({ w = 0.5, h = 0.008, col = CR2, z = 9, grad = "x1" })
	E.eSR = N.rect({ w = 0.5, h = 0.008, col = CR2, z = 9, grad = "x1" })
	-- ink splashes (abstract): 6 bursts, each 9 blobs + 5 strokes
	E.ink = {}
	local cx = { -0.55, 0.6, -0.2, 0.35, -0.7, 0.05 }
	local cy = { -0.2, 0.15, 0.3, -0.3, 0.25, -0.05 }
	local at = { HB1, HB2, ESC + 0.3, ESC + 0.9, ESC + 1.4, HIT }
	for b = 1, 6 do
		local B = { x = cx[b], y = cy[b], t0 = at[b], blobs = {}, st = {} }
		for i = 1, 9 do B.blobs[i] = N.dot({ s = 0.02, col = (b % 2 == 0) and INK or CR, z = 11, screen = true, ang = h(b * 31 + i) * 6.283, d = h(b * 17 + i * 3), sz = 0.02 + 0.07 * h(b * 7 + i * 5) ^ 2 }) end
		for i = 1, 5 do B.st[i] = N.rect({ w = 0.1, h = 0.02, col = (b % 2 == 0) and INK or CR, z = 11, screen = true, grad = "x1", ang = h(b * 13 + i * 7) * 6.283, d = 0.6 + 0.4 * h(b + i) }) end
		E.ink[b] = B
	end
	E.br = {}
	for i = 1, 8 do E.br[i] = N.rect({ w = 1.4, h = 0.08, col = { 0.35, 0.0, 0.04 }, z = 4, screen = true, grad = "x1", y0 = (h(i * 3.7) - 0.5) * 0.9, rr = -25 + 50 * h(i * 5.3), ph = h(i * 9.1), sp = 0.15 + 0.2 * h(i) }) end
	E.pr = {}
	for i = 1, 4 do E.pr[i] = N.ring({ s = 0.3, th = 0.012, col = CR, z = 5, screen = true }) end
	-- the RAGE meter
	E.mFrame = {}
	for i = 1, 4 do E.mFrame[i] = N.rect({ w = 1.0, h = 0.008, col = PAPER, z = 20, screen = true }) end
	E.mSeg = {}
	for i = 1, 20 do E.mSeg[i] = N.rect({ w = 0.03, h = 0.05, col = CR, z = 21, screen = true, rot = -12 }) end
	E.mLab = N.text("RAGE", { font = "marker", ts = 0.07, col = PAPER, z = 22, screen = true, scol = INK, sa = 0.9 })
	E.mPct = N.text("0%", { font = "marker", ts = 0.06, col = CR2, z = 22, screen = true, scol = INK, sa = 0.9 })
	E.t1 = N.letters("THEY PUSHED TOO FAR", { font = "marker", ts = 0.08, adv = 0.05, col = PAPER, z = 40, screen = true, scol = CR, sa = 0.8 })
	E.t2 = N.letters("RAGE MAX", { font = "marker", ts = 0.15, adv = 0.095, col = PAPER, z = 41, screen = true, scol = INK, sa = 1 })
	-- crimson flood (strips rising with a ragged edge)
	E.fl = {}
	for i = 1, 30 do E.fl[i] = N.rect({ w = 2.0 / 30 + 0.004, h = 0.1, col = CR, z = 30, screen = true, x = -1 + (i - 0.5) / 30 * 2, ph = h(i * 3.3) }) end
	-- HIT: impact frames, the axe emblem, cracks, shockwaves, "BERSERK"
	E.imp = N.rect({ full = true, screen = true, col = PAPER, z = 50 })
	E.impAxe = N.img("bers_axe", { s = 1.1, ar = 0.48, col = INK, z = 51, screen = true })
	E.axG = N.img("g_glow", { s = 1.4, ar = 0.8, col = CR, z = 33 })
	E.axeB = N.img("be_axe", { s = 1.0, col = CR2, z = 34 })
	E.axe = N.img("bers_axe", { s = 0.95, ar = 0.48, col = PAPER, z = 35 })
	E.crk = N.img("cracks", { s = 1.6, col = PAPER, z = 36, screen = true })
	E.crk2 = N.img("cracks", { s = 1.0, col = CR2, z = 36, screen = true })
	E.sw = {}
	for i = 1, 3 do E.sw[i] = N.ring({ s = 0.2, th = 0.02, col = (i == 2) and PAPER or CR2, z = 37, screen = true }) end
	E.aur = {}
	for i = 1, 30 do E.aur[i] = N.rect({ w = 0.012, h = 0.3, col = (i % 3 == 0) and PAPER or CR2, z = 32, screen = true, grad = "y", x0 = (h(i * 4.3) - 0.5) * 1.9, ph = h(i * 7.9), sp = 0.8 + 0.8 * h(i * 2.1) }) end
	E.t3 = N.letters("BERSERK", { font = "marker", ts = 0.22, adv = 0.14, col = PAPER, z = 42, screen = true, scol = CR, sa = 1 })
	E.white = N.rect({ full = true, screen = true, col = { 1, 0.85, 0.85 }, z = 85 })
	E.flash = N.rect({ full = true, screen = true, col = { 1, 1, 1 }, z = 90 })
	E.vign = N.img("g_vign", { s = 1.15, ar = 1.9, screen = true, z = 80, col = { 0, 0, 0 } })
end

function S.frame(N, t)
	local M = N.M
	local h = M.hash
	local cam = N.cam
	cam.x, cam.y, cam.z, cam.rot = 0, 0, 1, 0
	local q = math.floor(t * 16)
	-- heartbeats (accelerating) -> beat value 0..1
	local beats = { HB1, HB2, 3.2, 3.9, 4.4, 4.8, 5.1, 5.35, 5.55, 5.7 }
	local hb = 0
	for _, b in ipairs(beats) do hb = math.max(hb, M.pulse(t, b, 0.28) ^ 2) end
	local fill = clamp(M.lin(t, HB2, ESC) * 0.3 + M.lin(t, ESC, MAX) * 0.7, 0, 1) ^ 1.2
	local esc = M.smooth(M.lin(t, ESC - 0.4, MAX))
	local pre = (t < SIL) and 1 or 0
	local sil = (t >= SIL and t < HIT) and 1 or 0
	local post = (t >= HIT) and 1 or 0
	local flood = M.smooth(M.lin(t, MAX, SIL - 0.05)) * pre
	E.bg.a = 1
	E.red.a = (0.12 * hb + 0.25 * esc * (0.6 + 0.4 * hb)) * pre + post * (0.55 + 0.25 * math.sin(t * 9)) * (1 - M.lin(t, S.T - 1.0, S.T))
	E.red.col = (post > 0) and M.mix(CR, { 0.5, 0, 0.05 }, 0.5) or CR
	E.haze.a = (0.2 + 0.4 * hb) * pre * (0.4 + 0.6 * esc) + 0.6 * post
	-- halftone: grows from the corners with the rage
	for i, d in ipairs(E.ht) do
		local r = math.sqrt(d.gx * d.gx * 0.6 + d.gy * d.gy * 2)
		local k = clamp((r - 0.75 + 0.6 * (esc + hb * 0.4 + 0.3 * M.lin(t, HB1, ESC))) * 2, 0, 1)
		d.x = d.gx d.y = d.gy d.s = 0.045 * k d.a = k * 0.8 * pre + post * 0.7 * clamp((r - 0.4) * 2, 0, 1) d.col = (post > 0) and INK or CR
		if post > 0 then d.s = 0.05 * clamp((r - 0.4) * 2, 0, 1) end
	end
	-- speed lines
	local spA = (0.35 * hb + 0.3 * M.lin(t, HB1, ESC) + 0.6 * esc) * pre + post * (1 - M.lin(t, S.T - 1.2, S.T))
	for i, l in ipairs(E.sp) do
		local an = l.ang + (h(i + q * 1.3) - 0.5) * 0.06
		local r0 = 0.32 + 0.25 * h(i * 3 + q) - 0.15 * esc
		local L = 0.5 + 0.6 * h(i * 7 + q)
		l.w = L l.h = 0.004 + 0.012 * h(i * 5 + q)
		l.x = math.cos(an) * (r0 + L / 2) * 1.4 l.y = math.sin(an) * (r0 + L / 2) * 0.85 l.rot = math.deg(math.atan2(math.sin(an) * 0.85, math.cos(an) * 1.4)) + 180
		l.a = spA * ((h(i * 11 + q) > 0.3) and 0.9 or 0) l.col = (post > 0) and INK or ((esc > 0.5) and INK or CR)
	end
	-- brush swipes drift, heartbeat rings pulse out
	for i, b in ipairs(E.br) do
		local u = (b.ph + t * b.sp) % 1
		b.x = -1.4 + u * 2.8 b.y = b.y0 b.rot = b.rr b.h = 0.05 + 0.08 * b.ph b.a = (0.5 + 0.4 * hb) * pre * M.smooth(M.lin(t, 0.4, 1.2)) * math.sin(u * math.pi)
	end
	for i, r in ipairs(E.pr) do
		local bt = beats[i] or 99
		local w = M.lin(t, bt, bt + 0.8)
		r.s = 0.2 + 2.4 * M.out3(w) r.a = (t >= bt and w < 1) and (0.8 * (1 - w)) or 0 r.th = 0.02 * (1 - w) + 0.003 r.y = 0.1
	end
	-- the silhouette rises + eyes
	local sy = 0.6 * (1 - M.out3(M.lin(t, HB2 + 0.3, ESC + 0.8)))
	local silA = M.smooth(M.lin(t, HB2 + 0.2, ESC)) * (pre + sil)
	local by = 0.12 + sy
	local breathe = (1 + 0.03 * hb) * 1.35
	E.aura.a = silA * (0.4 + 0.5 * hb) * pre E.aura.y = by - 0.1 E.aura.s = 1.2 * breathe + 0.4 * esc
	E.sh.y = by + 0.28 E.sh.a = silA E.sh.s = 0.5 * breathe
	E.hd.y = by - 0.07 E.hd.a = silA E.hd.s = 0.27 * breathe
	E.hornL.x = -0.2 E.hornL.y = by - 0.22 E.hornL.s = 0.08 E.hornL.rot = -55 E.hornL.a = silA
	E.hornR.x = 0.2 E.hornR.y = by - 0.22 E.hornR.s = 0.08 E.hornR.rot = 55 E.hornR.a = silA
	E.helm.y = by - 0.1 E.helm.a = silA * 0.85 * pre E.helm.s = 0.42 * breathe
	local eyes = math.max(M.smooth(M.lin(t, 4.7, 5.0)) * pre, sil * M.smooth(M.lin(t, 6.15, 6.35)))
	local flick = (sil > 0 and t > 6.6 and t < 6.7) and 0.1 or 1 -- one blink in the silence
	local ey = by - 0.055
	E.eyeL.x = -0.08 E.eyeL.y = ey E.eyeL.rot = 14 E.eyeL.a = eyes * flick
	E.eyeR.x = 0.08 E.eyeR.y = ey E.eyeR.rot = -14 E.eyeR.a = eyes * flick
	E.eGL.x = -0.08 E.eGL.y = ey E.eGL.a = eyes * flick * 0.9 E.eGL.s = 0.16 + 0.08 * math.sin(t * 12) + 0.1 * sil E.eGL.rot = t * 40
	E.eGR.x = 0.08 E.eGR.y = ey E.eGR.a = eyes * flick * 0.9 E.eGR.s = E.eGL.s E.eGR.rot = -t * 40
	E.eSL.x = -0.06 - 0.25 E.eSL.y = ey E.eSL.rot = 180 + 6 E.eSL.a = eyes * flick * 0.6 * sil
	E.eSR.x = 0.06 + 0.25 E.eSR.y = ey E.eSR.rot = -6 E.eSR.a = eyes * flick * 0.6 * sil
	-- ink bursts
	for b, B in ipairs(E.ink) do
		local u = M.lin(t, B.t0, B.t0 + 0.35)
		local live = (t >= B.t0) and (1 - M.lin(t, B.t0 + 1.2, B.t0 + 2.0)) or 0
		if B.t0 < HIT and t >= SIL then live = 0 end
		if b == 6 then B.x, B.y = 0, 0 end
		for i, d in ipairs(B.blobs) do
			local r = (0.04 + 0.25 * d.d) * M.out3(u) * ((b == 6) and 2.4 or 1)
			d.x = B.x + math.cos(d.ang) * r * 1.3 d.y = B.y + math.sin(d.ang) * r + 0.05 * math.max(0, t - B.t0 - 0.35) d.s = d.sz * (0.3 + 0.7 * M.out3(u)) * ((b == 6) and 2 or 1) d.a = live * 0.95
		end
		for i, s in ipairs(B.st) do
			local L = (0.15 + 0.25 * s.d) * M.out3(u) * ((b == 6) and 2.5 or 1)
			s.w = L s.h = 0.012 + 0.02 * s.d s.x = B.x + math.cos(s.ang) * L / 2 * 1.3 s.y = B.y + math.sin(s.ang) * L / 2 s.rot = math.deg(math.atan2(math.sin(s.ang), math.cos(s.ang) * 1.3)) s.a = live * 0.95
		end
	end
	-- RAGE meter
	local mA = M.smooth(M.lin(t, HB2, HB2 + 0.3)) * pre * (1 - flood)
	local mx, my, mw = 0.0, 0.38, 0.72
	local fr = { { mx, my - 0.04, mw, 0.008 }, { mx, my + 0.04, mw, 0.008 }, { mx - mw / 2, my, 0.008, 0.088 }, { mx + mw / 2, my, 0.008, 0.088 } }
	for i, b in ipairs(E.mFrame) do b.x = fr[i][1] + (h(q + i) - 0.5) * 0.01 * esc b.y = fr[i][2] b.w = fr[i][3] b.h = fr[i][4] b.a = mA end
	for i, s in ipairs(E.mSeg) do
		local on = (i / 20) <= fill
		s.x = mx - mw / 2 + (i - 0.5) / 20 * mw s.y = my s.a = mA * (on and 1 or 0.12) s.col = (on and i > 15) and CR2 or CR
		s.h = 0.05 * (1 + 0.3 * hb * (on and 1 or 0))
	end
	E.mLab.x = mx - mw / 2 - 0.11 E.mLab.y = my E.mLab.a = mA E.mLab.rot = -6
	E.mPct.x = mx + mw / 2 + 0.1 E.mPct.y = my E.mPct.a = mA E.mPct.text = tostring(math.floor(fill * 100)) .. "%"
	N.typeLine(E.t1, t, 0, -0.36, 0.7, 16, nil, M.win(t, 0.7, ESC, 0.01, 0.3))
	N.typeLine(E.t2, t, 0, -0.33, MAX - 0.1, 32, nil, M.win(t, MAX, SIL, 0.01, 0.06), 0.01 * esc)
	for i, e in ipairs(E.t2) do e.ts = 0.15 * (1 + 0.5 * M.pulse(t, MAX - 0.1 + (i - 1) / 32, 0.12)) end
	-- the flood
	for i, f in ipairs(E.fl) do
		local top = 0.6 - 1.4 * flood + 0.05 * math.sin(t * 9 + f.ph * 10) * (1 - flood)
		f.h = math.max(0, 0.62 - top) f.y = top + f.h / 2 f.a = (flood > 0.01) and 1 or 0 f.col = CR
	end
	-- HIT
	local ip = t - HIT
	local impWhite = (ip >= 0 and ip < 0.07) and 1 or 0
	local impRed = (ip >= 0.07 and ip < 0.14) and 1 or 0
	E.imp.a = math.max(impWhite, impRed) E.imp.col = (impRed > 0) and CR or PAPER
	E.impAxe.a = (ip >= 0 and ip < 0.14) and 1 or 0 E.impAxe.col = (impRed > 0) and INK or INK E.impAxe.rot = -20
	local sl = M.outBack(M.lin(t, HIT, HIT + 0.2))
	E.axe.a = post * (1 - M.lin(t, S.T - 0.7, S.T)) E.axe.s = 0.95 + 0.6 * (1 - sl) E.axe.y = -0.5 * (1 - sl) - 0.02 E.axe.rot = -20 + 20 * (1 - sl)
	E.axeB.a = post * 0.9 * (1 - M.lin(t, S.T - 0.7, S.T)) E.axeB.s = 1.15 E.axeB.y = E.axe.y E.axeB.rot = E.axe.rot
	E.axG.a = post * (0.6 + 0.3 * math.sin(t * 10)) E.axG.y = E.axe.y E.axG.rot = E.axe.rot
	E.crk.a = post * 0.7 * (1 - M.lin(t, HIT + 0.6, HIT + 1.6)) E.crk.s = 1.5 + 0.2 * M.out3(M.lin(t, HIT, HIT + 0.2)) E.crk.rot = 10
	E.crk2.a = post * 0.9 * (1 - M.lin(t, HIT + 0.6, HIT + 1.6)) E.crk2.rot = -40 E.crk2.s = 1.0
	for i, s in ipairs(E.sw) do
		local w = M.lin(t, HIT + i * 0.06, HIT + 0.7 + i * 0.1)
		s.s = 0.1 + (2.4 + i * 0.5) * M.out3(w) s.a = (t >= HIT + i * 0.06 and w < 1) and (1 - w) or 0 s.th = 0.03 * (1 - w) + 0.003
	end
	for i, a in ipairs(E.aur) do
		local u = (a.ph + t * a.sp) % 1
		a.x = a.x0 + math.sin(t * 4 + i) * 0.02 a.y = 0.6 - u * 1.3 a.h = 0.2 + 0.3 * a.ph a.a = post * 0.8 * math.sin(u * math.pi) * (1 - M.lin(t, S.T - 1.0, S.T))
	end
	N.typeLine(E.t3, t, 0, 0.36, HIT + 0.2, 25, nil, post * (1 - M.lin(t, S.T - 0.5, S.T)))
	for i, e in ipairs(E.t3) do e.ts = 0.22 * (1 + 0.9 * M.pulse(t, HIT + 0.2 + (i - 1) / 25, 0.12)) e.rot = -5 end
	E.white.a = M.smooth(M.lin(t, S.T - 0.8, S.T))
	E.flash.a = math.max(0.5 * M.pulse(t, HB2, 0.12), 0.7 * M.pulse(t, MAX, 0.15))
	E.vign.a = 0.7 * (1 - post * 0.3)
	-- camera: heartbeat zoom pulses, escalating shake, a hard kick at the HIT
	local shake = (0.004 + 0.03 * esc) * pre + M.pulse(t, HIT, 0.7) ^ 2 * 0.07
	cam.x = M.noise(t * 50, 1) * shake cam.y = M.noise(t * 50, 2) * shake
	cam.z = 1 + 0.05 * hb + 0.1 * esc * pre + 0.25 * M.pulse(t, HIT, 0.25) + sil * 0.15 * M.lin(t, SIL, HIT)
	cam.rot = (h(q) - 0.5) * 3 * esc * pre
end

function S.play2D(C) local Neo = require(script.Parent:WaitForChild("Neo", 5)) return Neo.play(C, S) end
return S
