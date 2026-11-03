-- KeyboardWarrior (Tab, Nov 3 2026, cutscenes v4): LEGENDARY, 7.4 s. Digital GLITCH. Font: Code (monospace). Cyan + electric blue,
-- ACCESS DENIED in red. Built from UI primitives (scanlines, glitch bars, RGB-split text, HUD rings, code columns, binary rain) plus the
-- approved keycap / mouse / keyboard / ENTER line-art sprites and shard sprites, tinted at runtime.
-- Beats: CRT power-on -> terminal: AUTHENTICATE -> ACCESS DENIED (red, RGB split, glitch) -> frantic typing: a code storm, a vortex of
-- keycaps, mice, cursors, brackets and binary, a progress bar racing -> ACCESS GRANTED -> silence: one blinking cursor, the giant ENTER
-- key hovers -> HIT: ENTER slams, the screen shatters into shards -> white -> reveal. (The approved track already slams at 5.0 s.)
local S = { mode = "2D", key = "KeyboardWarrior", blessing = "Keyboard Warrior", rarity = "LEGENDARY", T = 7.4 }
local CY = { 0.16, 0.85, 1 }
local EB = { 0.1, 0.35, 1 }
local WH = { 0.85, 0.98, 1 }
local RED = { 1, 0.16, 0.22 }
local BG = { 0.0, 0.02, 0.045 }
S.hue = { 40 / 255, 200 / 255, 1 }
local E = {}
local HIT = 5.0
local CODE = { "if (blessing.rarity >= LEGENDARY) {", "  sudo override --firewall", "0x7F3A 0x00C1 0xBEEF 0x1337", "for k in keys: spam(k)",
	"ping 127.0.0.1 -t 999ms", "while(true){ type(); }", "decrypt --key=****** ", "rm -rf /limits", "inject payload.lua", "chmod 777 /power",
	"connect :: 10.0.0.42", "wpm = 999", "/* TRY HARDER */", "git push --force", "ssh warrior@pillars", "await bypass(firewall)",
	"01001011 01010111", "local hp = math.huge", "[####------] 41%", "kernel panic? no." }
local GLY = { "{", "}", "</>", ";", "#", "$", "&&", "=>", "[ ]", "()", "!=", "//", "%", "@", "~", "::" }
local function clamp(x, a, b) if x < a then return a elseif x > b then return b end return x end

function S.build(N)
	local M = N.M
	local h = M.hash
	E.bg = N.rect({ full = true, screen = true, col = BG, z = 1 })
	E.haze = N.img("g_glow", { s = 2.2, ar = 1.7, col = EB, z = 2, screen = true })
	-- HUD ring (the "rune circle" of a hacker): rings + hex rim text + dash segments
	E.hud = { r = {}, L = {}, d = {} }
	for i, f in ipairs({ 1.0, 0.94, 0.7, 0.66, 1.25 }) do E.hud.r[i] = N.ring({ s = 0.9 * f, th = (i == 1 or i == 3) and 0.004 or 0.0018, col = (i == 5) and EB or CY, z = 3, f = f }) end
	local hex = string.rep("0x3F A1 7E C0 DE 42 FF 9B ", 4)
	for i = 1, 56 do E.hud.L[i] = N.text(string.sub(hex, i, i), { font = "code", ts = 0.026, col = CY, z = 3, ang = (i - 1) / 56 * math.pi * 2 }) end
	for i = 1, 40 do E.hud.d[i] = N.rect({ w = 0.035, h = 0.006, col = CY, z = 3, ang = (i - 1) / 40 * math.pi * 2, on = h(i * 3.3) > 0.35 }) end
	-- code columns (left + right walls of scrolling code)
	E.code = {}
	for i = 1, 26 do
		local side = (i <= 13) and -1 or 1
		E.code[i] = N.text(CODE[(i * 7) % #CODE + 1], { font = "code", ts = 0.028, col = CY, z = 4, screen = true, side = side, row = (i - 1) % 13, sp = 0.6 + h(i) * 0.5 })
	end
	-- binary rain
	E.bin = {}
	for c = 1, 12 do
		for r = 1, 8 do
			table.insert(E.bin, N.text((h(c * 13 + r) > 0.5) and "1" or "0", { font = "code", ts = 0.03, col = CY, z = 5, screen = true, c = c, r = r,
				x0 = -0.85 + (c - 1) / 11 * 1.7 + (h(c * 2.1) - 0.5) * 0.06, sp = 0.5 + 0.6 * h(c * 7.7) }))
		end
	end
	-- the terminal window
	E.win = N.rect({ w = 0.95, h = 0.46, col = { 0.0, 0.05, 0.09 }, z = 10, screen = true })
	E.winB = {}
	for i = 1, 4 do E.winB[i] = N.rect({ w = 0.95, h = 0.004, col = CY, z = 11, screen = true }) end
	E.winT = N.rect({ w = 0.95, h = 0.04, col = EB, z = 11, screen = true })
	E.winTx = N.text("root@pillars:~", { font = "code", ts = 0.026, col = WH, z = 12, screen = true })
	E.l1 = N.letters("> AUTHENTICATE --user WARRIOR", { font = "code", ts = 0.042, adv = 0.025, col = CY, z = 12, screen = true })
	E.l2 = N.letters("> BYPASSING FIREWALL ...", { font = "code", ts = 0.042, adv = 0.025, col = CY, z = 12, screen = true })
	E.bar = N.rect({ w = 0.7, h = 0.035, col = CY, z = 12, screen = true })
	E.barB = N.rect({ w = 0.72, h = 0.05, col = EB, z = 11, screen = true })
	E.pct = N.text("0%", { font = "code", ts = 0.04, col = WH, z = 13, screen = true })
	-- ACCESS DENIED / GRANTED (RGB split: red + cyan ghosts + core)
	local function split(str, core)
		local o = {}
		o[1] = N.text(str, { font = "code", ts = 0.12, col = { 1, 0, 0.2 }, z = 20, screen = true })
		o[2] = N.text(str, { font = "code", ts = 0.12, col = { 0, 0.9, 1 }, z = 20, screen = true })
		o[3] = N.text(str, { font = "code", ts = 0.12, col = core, z = 21, screen = true, scol = { 0, 0, 0 }, sa = 0.6 })
		return o
	end
	E.den = split("ACCESS DENIED", { 1, 0.35, 0.38 })
	E.denBox = N.rect({ w = 1.25, h = 0.2, col = { 0.03, 0, 0.005 }, z = 19, screen = true })
	E.denB1 = N.rect({ w = 1.25, h = 0.006, col = RED, z = 19, screen = true })
	E.denB2 = N.rect({ w = 1.25, h = 0.006, col = RED, z = 19, screen = true })
	E.gra = split("ACCESS GRANTED", WH)
	E.graBox = N.rect({ w = 1.35, h = 0.2, col = { 0, 0.2, 0.3 }, z = 19, screen = true })
	-- motif vortex: keycaps, mice, keyboards, cursors, glyphs
	E.mot = {}
	local KINDS = { "kw_keycap", "kw_key", "kw_mouse1", "kw_keycap", "kw_mouse", "kw_keyboard", "kw_keycap", "kw_enter1" }
	for i = 1, 46 do
		local k = KINDS[(i - 1) % #KINDS + 1]
		local d = h(i * 5.7)
		E.mot[i] = N.img(k, { s = 0.07 + 0.2 * d * d, ar = (k == "kw_keyboard") and 2.8 or ((k == "kw_mouse1" or k == "kw_mouse") and 0.62 or 1), col = (i % 3 == 0) and WH or CY,
			z = (d > 0.75) and 40 or 7, ang = h(i * 2.9) * 6.283, r0 = 0.15 + 0.95 * h(i * 8.1), sp = 0.7 + 1.2 * h(i * 1.3), d = d, rr = h(i * 4.2) * 360 })
	end
	E.gly = {}
	for i = 1, 26 do E.gly[i] = N.text(GLY[(i - 1) % #GLY + 1], { font = "code", ts = 0.05 + 0.1 * h(i * 3.9), col = (i % 4 == 0) and WH or CY, z = 8, ang = h(i * 6.1) * 6.283, r0 = 0.2 + 0.9 * h(i * 2.2), sp = 1 + h(i) }) end
	E.cur = {}
	for i = 1, 8 do E.cur[i] = N.text(">_", { font = "code", ts = 0.05, col = WH, z = 8, ang = h(i * 9.9) * 6.283, r0 = 0.3 + 0.6 * h(i * 4.4), sp = 1.4 }) end
	E.kb = N.img("kw_keyboard", { s = 0.3, ar = 2.8, col = CY, z = 9 })
	E.kbG = N.img("g_glow", { s = 0.9, ar = 1.8, col = EB, z = 6 })
	E.kg = {}
	for i = 1, 14 do E.kg[i] = N.img("g_glint", { s = 0.08, col = WH, z = 9 }) end
	E.typ = N.text("TYPING", { font = "code", ts = 0.05, col = WH, z = 9 })
	-- glitch bars + scanlines
	E.gb = {}
	for i = 1, 10 do E.gb[i] = N.rect({ w = 2.0, h = 0.02, col = CY, z = 45, screen = true }) end
	E.scan = {}
	for i = 1, 36 do E.scan[i] = N.rect({ w = 2.0, h = 0.004, col = { 0, 0, 0 }, z = 70, screen = true, y0 = -0.5 + (i - 0.5) / 36 }) end
	E.roll = N.rect({ w = 2.0, h = 0.12, col = CY, z = 69, screen = true, grad = "y" })
	E.crt = N.rect({ w = 2.0, h = 0.01, col = WH, z = 72, screen = true })
	-- the silence + ENTER + shatter
	E.cursor = N.text("_", { font = "code", ts = 0.09, col = CY, z = 30, screen = true })
	E.entG = N.img("g_glow", { s = 1.0, col = CY, z = 29, screen = true })
	E.ent = N.img("kw_enter1", { s = 0.55, col = WH, z = 31, screen = true })
	E.entT = N.text("ENTER", { font = "code", ts = 0.05, col = CY, z = 32, screen = true })
	E.crack = N.img("cracks", { s = 1.4, col = CY, z = 50, screen = true })
	E.crack2 = N.img("cracks", { s = 1.0, col = WH, z = 50, screen = true })
	E.sh = {}
	for i = 1, 30 do E.sh[i] = N.img(({ "shard1", "shard2", "shard3" })[(i - 1) % 3 + 1], { s = 0.06 + 0.16 * h(i * 3.1), col = (i % 3 == 0) and WH or CY, z = 55, screen = true,
		ang = h(i * 7.3) * 6.283, sp = 0.6 + 1.4 * h(i * 2.6), rs = (h(i * 5.5) - 0.5) * 900 }) end
	E.burst = N.img("g_burst", { s = 1.5, col = CY, z = 54, screen = true })
	E.sw = {}
	for i = 1, 3 do E.sw[i] = N.ring({ s = 0.2, th = 0.01, col = (i == 2) and RED or WH, z = 56, screen = true }) end
	E.white = N.rect({ full = true, screen = true, col = { 0.85, 0.98, 1 }, z = 85 })
	E.flash = N.rect({ full = true, screen = true, col = { 1, 1, 1 }, z = 90 })
	E.vign = N.img("g_vign", { s = 1.15, ar = 1.9, screen = true, z = 80, col = { 0, 0, 0 } })
end

function S.frame(N, t)
	local M = N.M
	local h = M.hash
	local cam = N.cam
	cam.x, cam.y, cam.z, cam.rot = 0, 0, 1, 0
	local DEN, STORM, GRA, SIL = 1.15, 1.75, 4.25, 4.6
	local on = M.lin(t, 0.0, 0.28) -- CRT power on
	local storm = M.smooth(M.lin(t, STORM, STORM + 0.5)) * (1 - M.lin(t, GRA + 0.25, SIL))
	local glitchHi = math.max(M.pulse(t, DEN, 0.5), M.pulse(t, GRA, 0.35), M.pulse(t, HIT, 0.4), 0.25 * storm)
	local q = math.floor(t * 14)
	local gx = (h(q * 1.7) - 0.5) * 0.05 * glitchHi -- frame-quantised glitch jitter
	E.bg.a = 1
	E.haze.a = 0.25 + 0.25 * storm
	-- CRT power-on line
	E.crt.a = (t < 0.35) and 1 or 0 E.crt.h = 0.004 + 1.0 * M.in3(M.lin(t, 0.12, 0.3)) E.crt.y = 0
	-- scanlines + rolling band
	for i, s in ipairs(E.scan) do s.y = s.y0 + (t * 0.02) % (1 / 36) s.a = 0.35 * on end
	E.roll.y = ((t * 0.45) % 1.3) - 0.65 E.roll.a = 0.06 * on
	-- code walls
	local codeA = M.smooth(M.lin(t, 0.25, 0.7)) * (1 - M.lin(t, SIL - 0.1, SIL))
	for i, c in ipairs(E.code) do
		local sp = c.sp * (1 + 4 * storm)
		local y = (((c.row / 13) - t * 0.08 * sp) % 1) * 1.1 - 0.55
		c.y = y c.x = c.side * (0.62 + 0.04 * h(i)) + gx c.a = codeA * (0.5 + 0.4 * h(i + q * 0.1)) * (1 + storm * 0.3)
		c.col = (glitchHi > 0.5 and h(i + q) > 0.7) and RED or CY
		if storm > 0.2 and h(i * 3 + q) > 0.8 then c.text = ({ "ERR 0x" .. tostring(math.floor(h(i + q) * 9999)), "OVERRIDE", "/* FASTER */", "KEYS: 999" })[i % 4 + 1] end
	end
	-- binary rain
	for i, b in ipairs(E.bin) do
		local y = ((b.r / 8 + t * b.sp * (0.4 + 1.6 * storm)) % 1) * 1.1 - 0.55
		b.x = b.x0 + gx b.y = y b.a = codeA * 0.55 * (0.4 + 0.6 * storm) * (1 - (y + 0.55) / 1.1 * 0.6)
		if h(i + q * 0.37) > 0.85 then b.text = (b.text == "1") and "0" or "1" end
	end
	-- HUD ring
	local hudA = M.smooth(M.lin(t, 0.4, 1.0)) * (1 - M.lin(t, SIL - 0.1, SIL))
	local hs = 1 + 0.25 * storm + 0.08 * M.pulse(t, DEN, 0.3)
	for i, r in ipairs(E.hud.r) do r.s = 0.9 * r.f * hs * (1 + 0.02 * math.sin(t * 8 + i)) r.a = hudA * ((i == 5) and 0.5 or 0.9) r.col = (M.pulse(t, DEN, 0.6) > 0 and i % 2 == 1) and RED or ((i == 5) and EB or CY) end
	for i, L in ipairs(E.hud.L) do
		local an = L.ang + t * (0.4 + 2.5 * storm)
		local rr = 0.45 * 0.82 * hs
		L.x = math.cos(an) * rr L.y = math.sin(an) * rr L.rot = math.deg(an) + 90 L.a = hudA * 0.8
	end
	for i, d in ipairs(E.hud.d) do
		local an = d.ang - t * (0.3 + 1.5 * storm)
		local rr = 0.45 * 1.12 * hs
		d.x = math.cos(an) * rr d.y = math.sin(an) * rr d.rot = math.deg(an) + 90 d.a = hudA * (d.on and 0.85 or 0.15)
	end
	-- terminal window
	local winA = M.smooth(M.lin(t, 0.3, 0.5)) * (1 - M.lin(t, STORM + 0.3, STORM + 0.6))
	local wy = -0.02
	E.win.a = winA * 0.85 E.win.x = gx E.win.y = wy
	local bw = { { 0, wy - 0.23, 0.95, 0.004 }, { 0, wy + 0.23, 0.95, 0.004 }, { -0.475, wy, 0.004, 0.46 }, { 0.475, wy, 0.004, 0.46 } }
	for i, b in ipairs(E.winB) do b.x = bw[i][1] + gx b.y = bw[i][2] b.w = bw[i][3] b.h = bw[i][4] b.a = winA b.col = (M.pulse(t, DEN, 0.6) > 0) and RED or CY end
	E.winT.a = winA E.winT.x = gx E.winT.y = wy - 0.21 E.winT.col = (M.pulse(t, DEN, 0.6) > 0) and RED or EB
	E.winTx.a = winA E.winTx.x = -0.33 + gx E.winTx.y = wy - 0.21
	N.typeLine(E.l1, t, -0.07 + gx, wy - 0.12, 0.45, 40, nil, winA)
	N.typeLine(E.l2, t, -0.15 + gx, wy + 0.0, 1.55, 45, nil, winA)
	-- DENIED
	local dA = M.win(t, DEN, STORM + 0.15, 0.01, 0.15)
	local dk = M.pulse(t, DEN, 0.35)
	local function setSplit(o, a, y, off, scale)
		local ts = 0.12 * scale
		o[1].x = -off + gx o[1].y = y o[1].a = a * 0.75 o[1].ts = ts
		o[2].x = off - gx o[2].y = y + off * 0.3 o[2].a = a * 0.75 o[2].ts = ts
		o[3].x = gx * 0.5 o[3].y = y o[3].a = a o[3].ts = ts
	end
	setSplit(E.den, dA * ((h(q * 3.1) > 0.15) and 1 or 0.2), 0.0, 0.006 + 0.03 * dk, 1 + 0.35 * dk)
	E.denBox.a = dA * 0.95 E.denBox.x = gx E.denBox.y = 0 E.denBox.h = 0.2 * (1 + 0.3 * dk)
	E.denB1.a = dA E.denB1.x = gx E.denB1.y = -0.1 * (1 + 0.3 * dk) E.denB2.a = dA E.denB2.x = gx E.denB2.y = 0.1 * (1 + 0.3 * dk)
	-- the storm: motifs vortex in from the edges, glyphs + cursors orbit
	for i, m in ipairs(E.mot) do
		local an = m.ang + t * m.sp * (0.3 + 1.6 * storm)
		local rr = m.r0 * (1.6 - 0.6 * storm) + 0.05 * math.sin(t * 5 + i)
		m.x = math.cos(an) * rr * 1.35 m.y = math.sin(an) * rr * 0.8 m.rot = m.rr + t * 120 * (m.d - 0.5)
		m.a = storm * (0.6 + 0.4 * m.d)
	end
	for i, g in ipairs(E.gly) do
		local an = g.ang - t * g.sp * (0.4 + 1.2 * storm)
		local rr = g.r0
		g.x = math.cos(an) * rr * 1.3 g.y = math.sin(an) * rr * 0.75 g.rot = math.sin(t * 3 + i) * 20 g.a = storm * 0.8
	end
	for i, c in ipairs(E.cur) do
		local an = c.ang + t * c.sp
		c.x = math.cos(an) * c.r0 * 1.2 c.y = math.sin(an) * c.r0 * 0.7 c.rot = math.deg(an) c.a = storm * 0.9
	end
	-- the central keyboard being hammered
	E.kbG.a = storm * 0.6 E.kbG.s = 0.9 + 0.1 * math.sin(t * 20)
	E.kb.a = storm * 0.95 E.kb.s = 0.3 * (1 + 0.04 * math.sin(t * 31)) E.kb.y = 0.0 + 0.004 * math.sin(t * 47)
	for i, g in ipairs(E.kg) do
		local qq = math.floor(t * 18 + i * 0.37)
		g.x = (h(qq * 1.3 + i) - 0.5) * 0.72 g.y = (h(qq * 2.7 + i) - 0.5) * 0.2 g.s = 0.06 + 0.06 * h(qq + i) g.a = storm * ((h(qq * 5.1 + i) > 0.4) and 0.9 or 0)
	end
	E.typ.a = storm * ((math.floor(t * 8) % 2 == 0) and 1 or 0.4) E.typ.y = -0.17 E.typ.text = ({ "TYPING", "TYPING.", "TYPING..", "TYPING..." })[math.floor(t * 8) % 4 + 1]
	-- progress bar + percent
	local pr = clamp(M.lin(t, STORM + 0.2, GRA - 0.05) ^ 0.7 + 0.02 * math.sin(t * 40), 0, 1)
	local bA = storm
	E.barB.a = bA * 0.5 E.barB.y = 0.3 E.barB.x = gx
	E.bar.a = bA E.bar.w = 0.7 * pr E.bar.x = -0.35 + 0.35 * pr + gx E.bar.y = 0.3
	E.pct.a = bA E.pct.text = tostring(math.floor(pr * 100)) .. "%" E.pct.y = 0.24 E.pct.x = gx
	-- GRANTED
	local gA = M.win(t, GRA, SIL + 0.05, 0.01, 0.12)
	local gk = M.pulse(t, GRA, 0.3)
	setSplit(E.gra, gA, 0.0, 0.004 + 0.025 * gk, 1 + 0.3 * gk)
	E.graBox.a = gA * 0.85 E.graBox.y = 0 E.graBox.x = gx
	-- glitch bars
	for i, b in ipairs(E.gb) do
		local r = h(i * 9.7 + q * 1.3)
		b.y = (r - 0.5) * 1.0 b.h = 0.01 + 0.05 * h(i + q * 2.1) b.x = (h(i * 2 + q) - 0.5) * 0.3
		b.col = (i % 3 == 0) and RED or ((i % 3 == 1) and CY or WH)
		b.a = glitchHi * ((r > 0.45) and 0.5 or 0) * ((math.abs(b.y) < 0.12 and dA > 0.5) and 0.25 or 1)
	end
	-- silence: blinking cursor, the ENTER key hovers in
	local sA = M.win(t, SIL, HIT + 0.02, 0.1, 0.01)
	E.cursor.a = sA * ((math.floor(t * 6) % 2 == 0) and 1 or 0.15) E.cursor.x = -0.04 E.cursor.y = 0.3
	local eIn = M.out3(M.lin(t, SIL + 0.05, HIT - 0.05))
	local slam = M.lin(t, HIT - 0.07, HIT)
	E.ent.a = sA * eIn E.ent.s = 0.45 + 0.25 * (1 - eIn) - 0.12 * slam E.ent.y = -0.04 + 0.04 * slam E.ent.rot = 0
	E.entG.a = sA * eIn * (0.4 + 0.2 * math.sin(t * 10)) E.entG.s = 0.9
	E.entT.a = sA * eIn E.entT.y = 0.23
	-- HIT: shatter
	local u = M.lin(t, HIT, S.T)
	local hA = (t >= HIT) and 1 or 0
	E.crack.a = hA * (1 - M.lin(t, HIT + 0.6, HIT + 1.4)) E.crack.s = 1.3 + 0.3 * M.out3(M.lin(t, HIT, HIT + 0.2)) E.crack.rot = 12
	E.crack2.a = hA * 0.8 * (1 - M.lin(t, HIT + 0.4, HIT + 1.0)) E.crack2.s = 0.9 E.crack2.rot = -30
	for i, s in ipairs(E.sh) do
		local d = M.out3(u) * s.sp * 1.1 + u * 0.3
		s.x = math.cos(s.ang) * d * 1.3 s.y = math.sin(s.ang) * d * 0.8 + 0.4 * u * u s.rot = s.rs * u s.a = hA * (1 - M.lin(t, HIT + 1.2, HIT + 2.2)) * 0.95
	end
	E.burst.a = hA * (1 - M.lin(t, HIT, HIT + 1.0)) * 0.9 E.burst.s = 1.0 + 1.5 * M.out3(M.lin(t, HIT, HIT + 0.6)) E.burst.rot = t * 30
	for i, s in ipairs(E.sw) do
		local w = M.lin(t, HIT + i * 0.06, HIT + 0.7 + i * 0.1)
		s.s = 0.1 + (2.2 + i * 0.5) * M.out3(w) s.a = (t >= HIT + i * 0.06 and w < 1) and (1 - w) or 0 s.th = 0.014 * (1 - w) + 0.002
	end
	E.white.a = M.smooth(M.lin(t, HIT + 0.55, S.T - 0.2))
	E.flash.a = math.max(0.9 * M.pulse(t, DEN, 0.12), 0.8 * M.pulse(t, GRA, 0.2), 1.0 * M.pulse(t, HIT, 0.3))
	E.vign.a = 0.6
	-- camera kicks (world: HUD + motifs) and zoom punch at the HIT
	local k = math.max(M.pulse(t, DEN, 0.35), M.pulse(t, HIT, 0.5)) ^ 2
	cam.x = M.noise(t * 45, 1) * 0.04 * k cam.y = M.noise(t * 45, 2) * 0.04 * k
	cam.z = 1 + 0.15 * M.pulse(t, HIT, 0.25) + 0.25 * storm * M.lin(t, STORM, GRA)
end

function S.play2D(C) local Neo = require(script.Parent:WaitForChild("Neo", 5)) return Neo.play(C, S) end
return S
