-- Berserker (Tab, Nov 3 2026, cutscenes v2): MYTHICAL, ~10.6 s. Crimson. Signature: a RAGE meter fills, the shake escalates with it,
-- everything turns red, a beat of black silence, then a giant axe slams down and cracks the screen. Emblem: crossed axes behind a horned
-- barbarian helmet (no star). Text: "BLOOD FOR BLOOD" typed (Grenze Gotisch), crumbles; "BERSERKER" slams in after the axe.
local S = { mode = "2D", key = "Berserker", blessing = "Berserker", rarity = "MYTHICAL", T = 10.6 }
local HUE = { 1, 0.12, 0.16 }
S.hue = HUE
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
local FILL0, FULL, SIL0, HIT = 1.6, 5.6, 6.6, 7.2
function S.build(N)
	E = common(N, HUE, "be_main", 0.72)
	E.helms = {}
	for i = 1, 10 do E.helms[i] = N.img("be_helm", { s = 0.1, z = (i % 3 == 0) and 41 or 8 }) end
	E.axes = {}
	for i = 1, 8 do E.axes[i] = N.img("be_axe", { s = 0.2, z = (i % 2 == 0) and 42 or 9 }) end
	E.embers = {}
	for i = 1, 30 do E.embers[i] = N.img("g_dot", { s = 0.02, z = 10, col = { 1, 0.35, 0.15 } }) end
	E.text = N.letters("BLOOD FOR BLOOD", { font = "goth", ts = 0.065, adv = 0.05, col = { 1, 0.85, 0.85 }, z = 32, scol = HUE, sa = 0.6 })
	E.title = N.letters("BERSERKER", { font = "goth", ts = 0.13, adv = 0.105, col = { 1, 0.93, 0.93 }, z = 33, scol = HUE, sa = 0.8 })
	E.tglow = N.img("g_glow", { s = 0.32, ar = 5, col = HUE, z = 31 })
	-- the rage meter
	E.mGlow = N.img("g_glow", { s = 0.16, ar = 7, screen = true, z = 64, col = HUE })
	E.mBack = N.rect({ screen = true, z = 65, col = { 0.08, 0, 0 } })
	E.mFill = N.rect({ screen = true, z = 66, col = HUE })
	E.mHot = N.rect({ screen = true, z = 67, col = { 1, 0.85, 0.7 } })
	E.mEdges = {}
	for i = 1, 4 do E.mEdges[i] = N.rect({ screen = true, z = 68, col = { 1, 0.5, 0.5 } }) end
	E.mTicks = {}
	for i = 1, 9 do E.mTicks[i] = N.rect({ screen = true, z = 68, col = { 0.4, 0, 0 } }) end
	E.mLabel = N.letters("RAGE", { font = "goth", ts = 0.08, adv = 0.06, col = { 1, 0.8, 0.8 }, z = 69, screen = true })
	E.pct = N.text("0%", { font = "goth", ts = 0.06, z = 69, screen = true, col = { 1, 0.9, 0.9 } })
	E.redTint = N.rect({ full = true, screen = true, col = HUE, z = 70 })
	E.bigAxe = N.img("be_axe", { s = 1.25, z = 72 })
	E.cracks = N.img("cracks", { s = 1.3, ar = 1024 / 700, z = 74, screen = true, col = { 1, 0.5, 0.45 } })
	E.slices = {}
	for i = 1, 6 do E.slices[i] = N.rect({ screen = true, z = 75 }) end
end
function S.frame(N, t)
	local M = N.M
	local cam = N.cam
	local fill = M.smooth(M.lin(t, FILL0, FULL))
	local rage = (t < SIL0) and fill or 0
	local hit = M.pulse(t, HIT, 1.3)
	local sh = (0.002 + 0.03 * rage ^ 2) * ((t < SIL0) and 1 or 0) + hit ^ 1.4 * 0.07
	cam.z = 1 + 0.08 * rage + 0.35 * M.pulse(t, HIT, 0.35) ^ 2 - 0.04 * M.lin(t, HIT + 0.4, S.T)
	cam.x = M.noise(t * (12 + 20 * rage), 1) * sh cam.y = M.noise(t * (12 + 20 * rage), 2) * sh cam.rot = M.noise(t * 14, 3) * sh * 40
	local hb = math.max(0, math.sin(t * (4 + 8 * rage))) ^ 8 -- heartbeat, speeding up with rage
	local after = (t >= HIT) and 1 or 0
	local sil = (t >= SIL0 and t < HIT)
	E.bg.a = 1
	E.bg.col = sil and { 0, 0, 0 } or M.mix({ 0.012, 0.004, 0.004 }, { 0.22, 0.0, 0.01 }, math.max(rage, after * (1 - 0.5 * M.lin(t, HIT, S.T))))
	E.haze.a = (0.03 + 0.42 * rage + 0.25 * hb * rage) * (sil and 0 or 1) + after * 0.45 E.haze.col = HUE
	E.vign.a = 0.85 + (sil and 0.15 or 0)
	local hold = sil and 0 or 1
	-- emblem: dark helmet at first, glowing and shaking with the rage, black in the silence, blasts after the axe
	E.emb.a = (0.55 * M.smooth(M.lin(t, 0.3, 1.6)) + 0.45 * rage) * hold + after
	E.emb.s = (0.66 + 0.06 * rage + 0.03 * hb * rage) * (1 + 0.15 * M.out3(M.lin(t, HIT, HIT + 0.5)) - 0.15 * after)
	E.emb.y = -0.07 E.emb.rot = M.noise(t * 20, 7) * 3 * rage
	E.emb.col = M.mix({ 0.75, 0.75, 0.78 }, { 1, 0.75, 0.75 }, math.max(rage, after))
	E.rays.a = (0.05 + 0.55 * rage) * hold + after * 0.4 * (1 + M.pulse(t, HIT, 1)) E.rays.rot = t * (8 + 30 * rage) E.rays.y = -0.07
	E.ring1.a = (0.1 + 0.6 * rage) * hold + 0.5 * after E.ring1.rot = t * (10 + 40 * rage) E.ring1.y = -0.07 E.ring1.s = 1.05
	E.ring2.a = (0.15 + 0.6 * rage) * hold + 0.5 * after E.ring2.rot = -t * (14 + 50 * rage) E.ring2.y = -0.07 E.ring2.s = 0.85
	-- swarm: helmets drift, axes spin past faster and faster
	for i, e in ipairs(E.helms) do
		local front = (i % 3 == 0)
		local ang = M.hash(i * 2.7) * math.pi * 2 + t * (0.15 + 0.6 * rage) * ((i % 2 == 0) and 1 or -1)
		local r = 0.55 + 0.3 * M.hash(i * 5.1)
		e.x = math.cos(ang) * r * 1.4 e.y = math.sin(ang) * r * 0.75 - 0.05 e.s = front and 0.17 or 0.09
		e.rot = math.sin(t * 2 + i) * 15 e.a = (0.55 * M.win(t, 1.0, SIL0, 0.6, 0.05) + 0.6 * after * M.win(t, HIT, S.T, 0.3, 0.3)) * (front and 1 or 0.7)
	end
	for i, e in ipairs(E.axes) do
		local front = (i % 2 == 0)
		local sp = (0.5 + 1.4 * rage) * (front and 1.4 or 0.8)
		local u = (t * sp * 0.3 + M.hash(i * 3.3)) % 1
		local dir = (i % 2 == 0) and 1 or -1
		e.x = dir * (-1.1 + 2.2 * u) e.y = (M.hash(i * 8.1) - 0.5) * 0.8 e.rot = t * 360 * (0.6 + rage) * dir + i * 50
		e.s = front and 0.32 or 0.16 e.a = M.win(t, 2.4, SIL0, 0.6, 0.05) * (front and 0.75 or 0.5) * math.sin(u * math.pi)
	end
	for i, e in ipairs(E.embers) do
		local u = (t * (0.3 + 0.5 * M.hash(i)) * (1 + rage + 2 * after) + M.hash(i * 4.4)) % 1
		e.x = (M.hash(i * 9.9) - 0.5) * 1.8 + M.noise(t, i) * 0.05 e.y = 0.55 - u * 1.15 e.s = 0.015 + 0.02 * M.hash(i * 2.2)
		e.a = (rage * hold + after) * math.sin(u * math.pi)
	end
	-- the meter (bottom centre)
	local mv = M.win(t, 1.1, HIT, 0.4, 0.01) * ((sil and (0.5 + 0.5 * hb)) or 1)
	local mw, mh, my = 1.05, 0.065, 0.39
	local f = (t < SIL0) and fill or 1
	E.mBack.a = mv * 0.9 E.mBack.w = mw E.mBack.h = mh E.mBack.x = 0 E.mBack.y = my
	E.mFill.a = mv E.mFill.w = math.max(0.001, mw * f) E.mFill.h = mh E.mFill.x = -mw / 2 + mw * f / 2 E.mFill.y = my
	E.mFill.col = M.mix({ 0.6, 0, 0.05 }, { 1, 0.25, 0.2 }, f)
	E.mHot.a = mv * (0.6 + 0.4 * hb) E.mHot.w = 0.008 E.mHot.h = mh * 1.3 E.mHot.x = -mw / 2 + mw * f E.mHot.y = my
	E.mGlow.a = mv * (0.3 + 0.6 * f) E.mGlow.y = my E.mGlow.s = 0.18 E.mGlow.ar = 6
	local ed = { { 0, my - mh / 2 - 0.004, mw + 0.012, 0.004 }, { 0, my + mh / 2 + 0.004, mw + 0.012, 0.004 }, { -mw / 2 - 0.004, my, 0.004, mh + 0.012 }, { mw / 2 + 0.004, my, 0.004, mh + 0.012 } }
	for i, e in ipairs(E.mEdges) do e.x, e.y, e.w, e.h = ed[i][1], ed[i][2], ed[i][3], ed[i][4] e.a = mv end
	for i, e in ipairs(E.mTicks) do e.x = -mw / 2 + mw * i / 10 e.y = my e.w = 0.003 e.h = mh e.a = mv * 0.8 end
	N.typeLine(E.mLabel, t, -mw / 2 + 0.09, my - 0.07, 1.2, 12, nil)
	for _, e in ipairs(E.mLabel) do e.a = e.a * mv end
	E.pct.text = tostring(math.floor(f * 100 + 0.5)) .. "%" E.pct.x = mw / 2 - 0.05 E.pct.y = my - 0.07 E.pct.a = mv
	-- typed line, crumbling when the meter tops out
	N.typeLine(E.text, t, 0, 0.25, 1.4, 12, FULL + 0.2, 1, 0.004 * rage)
	-- everything turns red at full rage (and flickers with the heartbeat)
	E.redTint.a = (t >= FULL - 0.4 and t < SIL0) and (0.35 + 0.25 * hb) * M.lin(t, FULL - 0.4, FULL) or 0
	-- red glitch slices at the top of the rage
	local gl = (t > FULL and t < SIL0) and (M.hash(math.floor(t * 20)) > 0.55)
	for i, e in ipairs(E.slices) do
		local k = math.floor(t * 30)
		e.a = gl and (0.3 + 0.6 * M.hash(i + k)) or 0
		e.x = (M.hash(i * 4.4 + k) - 0.5) * 0.6 e.y = (M.hash(i * 8.8 + k) - 0.5) * 0.95
		e.w = 0.5 + 1.3 * M.hash(i * 2.1 + k) e.h = 0.01 + 0.05 * M.hash(i * 6.6 + k)
		e.col = (i % 2 == 0) and HUE or { 1, 0.9, 0.9 }
	end
	-- THE AXE: swings down from the top in 0.14 s, slams, sticks, fades
	if t >= HIT - 0.14 then
		local u = M.lin(t, HIT - 0.14, HIT)
		local ang = M.lerp(-120, 0, M.in3(u))
		local px, py = 0, 0.62 -- swing pivot below the screen
		local r = 0.62
		E.bigAxe.x = px + math.sin(math.rad(ang)) * r E.bigAxe.y = py - math.cos(math.rad(ang)) * r
		E.bigAxe.rot = ang E.bigAxe.a = 1 - M.lin(t, HIT + 0.5, HIT + 0.9) E.bigAxe.s = 1.25
	else
		E.bigAxe.a = 0
	end
	E.cracks.a = (t >= HIT) and (1 - 0.6 * M.lin(t, HIT + 0.5, S.T)) or 0 E.cracks.s = 1.3
	local su = M.lin(t, HIT, HIT + 0.8)
	E.shock.s = 0.3 + 2.6 * M.out3(su) E.shock.a = (t >= HIT) and (1 - su) or 0
	for i, e in ipairs(E.title) do
		local ti = HIT + 0.6 + (i - 1) * 0.07
		local u = M.lin(t, ti, ti + 0.12)
		e.x = e.bx + M.noise(t * 25, i) * 0.003 e.y = 0.37 e.a = (t >= ti) and 1 or 0 e.ts = 0.12 * (1 + 0.9 * (1 - M.out3(u))) e.rot = 0
	end
	E.tglow.a = 0.5 * M.win(t, HIT + 0.6, S.T, 0.3, 0.2) E.tglow.y = 0.37
	E.flash.a = M.pulse(t, HIT, 0.09) + 0.25 * hb * rage * ((t < SIL0) and 1 or 0) * 0.4 + M.smooth(M.lin(t, 9.9, S.T))
	E.flash.col = (t < HIT) and { 1, 0.5, 0.5 } or { 1, 1, 1 }
	if t >= HIT and t < HIT + 0.09 then E.flash.col = { 1, 1, 1 } end
	extras(N, E, t, HIT, S.hue)
end

-- played by StarterPlayerScripts.SOPBlessingCutscenes (mode "2D" -> run2D -> play2D) through the shared Neo engine
function S.play2D(C) local Neo = require(script.Parent:WaitForChild("Neo", 5)) return Neo.play(C, S) end
S.IMG = { "rbxassetid://108429082853932", "rbxassetid://108801318539439", "rbxassetid://111282535438488", "rbxassetid://130989170400797", "rbxassetid://135880945332792", "rbxassetid://136809349067615", "rbxassetid://138048647679996", "rbxassetid://139676754099251", "rbxassetid://72483326656233", "rbxassetid://74403007216367", "rbxassetid://78782475819902", "rbxassetid://83388867908103", "rbxassetid://83876228146362", "rbxassetid://84117587045533" } -- preloaded by the shell before the screen goes black
S.CUES = { { key = "track", id = 100916972833525, vol = 0.75 } } -- the cutscene's own sound (timed to its beats, then the reveal sting)
return S
