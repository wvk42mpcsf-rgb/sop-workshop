-- Judas (Tab, Nov 3 2026, cutscenes v2): LEGENDARY, ~7.5 s. Silver + blood red. Signature: thirty silver coins cascade and spin, the
-- scene freezes, a betrayal crack splits the screen in two (red light through the gap), then a dagger slash turns everything blood red.
-- Emblem: a silver coin marked 30 + the dagger (no star). Text: "THIRTY PIECES OF SILVER" typed, split by the crack; "JUDAS" after.
local S = { mode = "2D", key = "Judas", blessing = "Judas", rarity = "LEGENDARY", T = 7.5 }
local SIL = { 0.78, 0.84, 0.92 }
local RED = { 0.9, 0.06, 0.12 }
S.hue = RED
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
function S.build(N)
	E = common(N, SIL, "ju_coin", 0.5)
	E.main = N.img("ju_main", { s = 0.78, z = 7 })
	E.coins = {}
	for i = 1, 30 do E.coins[i] = N.img("ju_coin", { s = 0.08, z = (i % 4 == 0) and 42 or 8 }) end
	E.text = N.letters("THIRTY PIECES OF SILVER", { font = "bodoni", ts = 0.05, adv = 0.04, col = { 0.9, 0.93, 1 }, z = 32, scol = SIL, sa = 0.4 })
	E.title = N.letters("JUDAS", { font = "bodoni", ts = 0.13, adv = 0.12, col = { 1, 0.9, 0.9 }, z = 33, scol = RED, sa = 0.8 })
	E.tglow = N.img("g_glow", { s = 0.3, ar = 4, col = RED, z = 31 })
	E.gap = N.img("g_glow", { s = 1.2, ar = 0.2, z = 60, col = RED })
	E.gapCore = N.rect({ w = 0.004, h = 1.2, z = 61, col = { 1, 0.85, 0.85 } })
	E.crack = N.img("cracks", { s = 1.1, ar = 0.6, z = 59, rot = 90, col = { 1, 0.3, 0.3 } })
	E.slash = N.img("g_streak", { s = 0.1, ar = 22, z = 62, rot = -32, col = { 1, 0.2, 0.25 } })
	E.slashCore = N.img("g_streak", { s = 0.03, ar = 22, z = 63, rot = -32, col = { 1, 1, 1 } })
	E.dagger = N.img("ju_dagger", { s = 0.5, z = 64 })
	E.redwash = N.rect({ full = true, screen = true, col = RED, z = 70 })
end
local FREEZE, CRACK, SLASH = 3.0, 3.75, 4.35
function S.frame(N, t)
	local M = N.M
	local cam = N.cam
	local hitS = M.pulse(t, SLASH, 0.4)
	local sh = M.pulse(t, CRACK, 0.5) * 0.02 + M.pulse(t, SLASH, 1.1) ^ 1.5 * 0.04
	cam.z = 1 + 0.05 * M.smooth(M.lin(t, 0, FREEZE)) + 0.25 * hitS ^ 2 + 0.06 * M.pulse(t, CRACK, 0.3)
	cam.x = M.noise(t * 24, 1) * sh cam.y = M.noise(t * 24, 2) * sh cam.rot = M.noise(t * 18, 3) * sh * 30
	local red = (t >= SLASH) and 1 or 0
	local frozen = (t >= FREEZE and t < SLASH)
	local tc = t
	if frozen then tc = FREEZE end
	if t >= SLASH then tc = FREEZE + (t - SLASH) * 1.4 end
	local sep = M.out3(M.lin(t, CRACK, CRACK + 0.35)) * (1 - red)
	local function sx(x) return x + ((x < 0) and -1 or 1) * 0.06 * sep end
	local col = M.mix(SIL, RED, red)
	if red == 1 then E.bg.col = M.mix({ 0.2, 0, 0.01 }, { 0.07, 0, 0.005 }, M.lin(t, SLASH, S.T))
	elseif frozen then E.bg.col = { 0.006, 0.006, 0.01 }
	else E.bg.col = M.mix({ 0.01, 0.012, 0.02 }, { 0.035, 0.04, 0.055 }, M.win(t, 0.8, FREEZE, 1, 0.3)) end
	E.bg.a = 1
	E.haze.a = 0.12 + 0.2 * M.win(t, 0.8, FREEZE, 1, 0.2) + 0.4 * red E.haze.col = col
	E.vign.a = frozen and 1 or 0.85
	for i, e in ipairs(E.coins) do
		local front = (i % 4 == 0)
		local x0 = (M.hash(i * 3.9) - 0.5) * 1.7
		local sp = (front and 0.55 or 0.32) * (0.8 + 0.4 * M.hash(i))
		local u = (tc - 0.9) * sp + M.hash(i * 7.7) * 1.2
		e.x = sx(x0) e.y = -0.62 + (u % 1.25)
		local spin = math.abs(math.cos(tc * (3 + 4 * M.hash(i * 2.2)) + i))
		e.ar = 0.12 + 0.88 * spin e.s = front and 0.16 or 0.075
		e.rot = (M.hash(i * 1.1) - 0.5) * 40
		e.col = M.mix({ 1, 1, 1 }, RED, red * 0.8)
		e.a = M.win(t, 0.9, S.T, 0.4, 0.4) * (front and 0.9 or 0.6) * (frozen and 0.4 or 1)
	end
	E.emb.a = (t < SLASH) and (M.out3(M.lin(t, 0.15, 0.8)) * (frozen and 0.75 or 1)) or 0
	if sep > 0.02 then E.emb.a = 0 end
	E.emb.s = 0.12 + 0.42 * M.out3(M.lin(t, 0.15, 1.3))
	E.emb.ar = (t < 1.5) and (0.1 + 0.9 * math.abs(math.cos(t * 7 * (1 - M.lin(t, 0.15, 1.5))))) or 1
	E.emb.y = -0.05 E.emb.x = 0
	E.main.a = red E.main.s = M.lerp(1.1, 0.76, M.out3(M.lin(t, SLASH + 0.1, SLASH + 0.5))) * (1 + 0.012 * math.sin(t * 3)) E.main.y = -0.07
	E.rays.a = 0.25 * M.win(t, 1.0, FREEZE, 0.8, 0.1) + red * (0.5 + 0.5 * M.pulse(t, SLASH, 1)) E.rays.rot = t * 8 E.rays.col = col E.rays.y = -0.06
	E.ring1.a = 0.45 * M.win(t, 1.2, FREEZE, 0.6, 0.1) + 0.5 * red E.ring1.rot = t * 10 E.ring1.col = col E.ring1.y = -0.06 E.ring1.s = 0.95
	E.ring2.a = 0.5 * M.win(t, 1.2, FREEZE, 0.6, 0.1) + 0.5 * red E.ring2.rot = -t * 16 E.ring2.col = col E.ring2.y = -0.06 E.ring2.s = 0.74
	N.typeLine(E.text, t, 0, 0.33, 1.0, 14, nil)
	for _, e in ipairs(E.text) do e.x = sx(e.x) e.a = e.a * (1 - red) * (frozen and 0.85 or 1) end
	local cr = M.lin(t, CRACK, CRACK + 0.2)
	E.crack.a = (t >= CRACK and t < SLASH + 0.6) and (1.0 * (1 - M.lin(t, SLASH, SLASH + 0.6))) or 0 E.crack.s = 1.2 * M.out3(cr) + 0.01 E.crack.ar = 0.55
	E.gap.a = (t >= CRACK and t < SLASH) and (0.7 + 0.3 * M.pulse(t, CRACK, 0.3)) or 0 E.gap.w = 0.12 + 0.4 * sep E.gap.h = 1.4 * M.out3(cr) + 0.001
	E.gapCore.a = E.gap.a E.gapCore.h = 1.3 * M.out3(cr) + 0.001 E.gapCore.w = 0.006 + 0.02 * sep
	local su = M.lin(t, SLASH - 0.05, SLASH + 0.08)
	local sv = (t >= SLASH - 0.05) and (1 - M.lin(t, SLASH + 0.1, SLASH + 0.6)) or 0
	E.slash.a = sv E.slash.ar = 24 * M.out3(su) + 0.01
	E.slashCore.a = sv E.slashCore.ar = 24 * M.out3(su) + 0.01
	local du = M.out3(M.lin(t, SLASH - 0.05, SLASH + 0.1))
	E.dagger.a = (t >= SLASH - 0.05) and (1 - M.lin(t, SLASH + 0.45, SLASH + 0.8)) or 0 E.dagger.s = 0.6 E.dagger.rot = 58
	E.dagger.x = M.lerp(-0.55, 0.5, du) E.dagger.y = M.lerp(-0.34, 0.31, du)
	for i, e in ipairs(E.title) do
		local ti = SLASH + 0.5 + (i - 1) * 0.08
		local u = M.lin(t, ti, ti + 0.12)
		e.x = e.bx e.y = 0.39 e.a = (t >= ti) and 1 or 0 e.ts = 0.11 * (1 + 0.8 * (1 - M.out3(u))) e.rot = 0
	end
	E.tglow.a = 0.5 * M.win(t, SLASH + 0.5, S.T, 0.3, 0.2) E.tglow.y = 0.39
	local swu = M.lin(t, SLASH, SLASH + 0.7)
	E.shock.s = 0.3 + 2.4 * M.out3(swu) E.shock.a = (t >= SLASH) and (1 - swu) or 0 E.shock.col = { 1, 0.4, 0.4 }
	E.redwash.a = 0.75 * M.pulse(t, SLASH + 0.02, 0.12) + 0.3 * M.pulse(t, CRACK, 0.15)
	E.flash.a = 0.9 * M.pulse(t, SLASH, 0.06) + M.smooth(M.lin(t, 6.85, S.T)) E.flash.col = { 1, 1, 1 }
	extras(N, E, t, SLASH, S.hue)
end

-- played by StarterPlayerScripts.SOPBlessingCutscenes (mode "2D" -> run2D -> play2D) through the shared Neo engine
function S.play2D(C) local Neo = require(script.Parent:WaitForChild("Neo", 5)) return Neo.play(C, S) end
S.IMG = { "rbxassetid://108429082853932", "rbxassetid://108801318539439", "rbxassetid://111181068954983", "rbxassetid://111282535438488", "rbxassetid://130989170400797", "rbxassetid://135880945332792", "rbxassetid://136809349067615", "rbxassetid://138048647679996", "rbxassetid://138436931469525", "rbxassetid://139676754099251", "rbxassetid://72483326656233", "rbxassetid://78782475819902", "rbxassetid://83876228146362", "rbxassetid://84117587045533", "rbxassetid://92724118616238" } -- preloaded by the shell before the screen goes black
S.CUES = { { key = "track", id = 111590175133248, vol = 0.75 } } -- the cutscene's own sound (timed to its beats, then the reveal sting)
return S
