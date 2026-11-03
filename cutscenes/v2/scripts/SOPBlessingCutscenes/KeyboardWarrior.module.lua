-- KeyboardWarrior (Tab, Nov 3 2026, cutscenes v2): LEGENDARY, ~7.6 s. Cyan / electric blue. Signature: the screen glitches into a typing
-- terminal, keys rain, a giant ENTER slam shatters the screen. Emblem: keyboard + two mice (no star). Text: typed terminal lines + the
-- spaced title. Drawn by the shared Neo engine; then the reveal.
local S = { mode = "2D", key = "KeyboardWarrior", blessing = "Keyboard Warrior", rarity = "LEGENDARY", T = 7.6 }
local HUE = { 40 / 255, 200 / 255, 1 }
S.hue = HUE
local E = {}
function S.build(N)
	local M = N.M
	E.bg = N.rect({ full = true, screen = true, col = { 0.0, 0.03, 0.06 }, z = 1 })
	E.haze = N.img("g_glow", { s = 2.2, ar = 1.6, col = HUE, z = 2 })
	E.scan = N.img("scan", { s = 1.2, ar = 1.9, screen = true, z = 60 })
	E.rays = N.img("g_rays", { s = 2.0, col = HUE, z = 3 })
	E.ring1 = N.img("magic", { s = 1.05, col = HUE, z = 4 })
	E.ring2 = N.img("g_ring", { s = 0.78, col = HUE, z = 4 })
	E.emb = N.img("kw_main", { s = 0.62, z = 6 })
	E.embGhost = N.img("kw_main", { s = 0.62, z = 5, col = { 1, 0.2, 0.4 } })
	E.cursor = N.text("_", { font = "mono", ts = 0.07, col = HUE, z = 30 })
	E.lines = {}
	local L = { "> run keyboard_warrior.exe", "> loading blessing ........ OK", "> words per minute: 999", "> press ENTER" }
	for i, s in ipairs(L) do E.lines[i] = N.letters(s, { font = "mono", ts = 0.05, adv = 0.0285, col = HUE, z = 30, scol = HUE, sa = 0.25 }) E.lines[i].s = s end
	E.title = N.letters("KEYBOARD WARRIOR", { font = "tech", ts = 0.058, adv = 0.052, col = { 0.85, 0.97, 1 }, z = 32, scol = HUE, sa = 0.5 })
	E.titleGlow = N.img("g_glow", { s = 0.22, ar = 6, col = HUE, z = 31 })
	E.keys = {}
	for i = 1, 34 do E.keys[i] = N.img((i % 7 == 0) and "kw_mouse" or "kw_key", { s = 0.08, z = (i % 3 == 0) and 40 or 7 }) end
	E.slices = {}
	for i = 1, 7 do E.slices[i] = N.rect({ screen = true, z = 70 }) end
	E.enter = N.img("kw_enter", { s = 0.5, z = 50 })
	E.shock = N.img("g_ring", { s = 0.5, z = 51, col = HUE })
	E.cracks = N.img("cracks", { s = 1.25, ar = 1024 / 700, z = 55, screen = true, col = { 0.75, 0.95, 1 } })
	E.shards = {}
	for i = 1, 16 do E.shards[i] = N.img("shard" .. ((i % 3) + 1), { s = 0.12, z = 56, col = { 0.8, 0.97, 1 } }) end
	E.flash = N.rect({ full = true, screen = true, col = { 1, 1, 1 }, z = 90 })
	E.ringR = N.img("rune_ring", { s = 1.25, z = 4 })
	E.shock2 = N.img("g_ring", { s = 0.4, z = 52, col = { 1, 1, 1 } })
	E.hflash = N.rect({ full = true, screen = true, col = HUE, z = 89 })
	E.vign = N.img("g_vign", { s = 1.15, ar = 1.9, screen = true, z = 80, col = { 0, 0, 0 } })
end
local HIT = 5.0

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
function S.frame(N, t)
	local M = N.M
	local cam = N.cam
	-- camera: slow push, zoom punch + shake on the hit
	local punch = M.pulse(t, HIT, 0.35)
	local sh = M.pulse(t, HIT, 1.1) ^ 1.5 * 0.045 + M.win(t, 2.4, 4.4, 0.3, 0.1) * 0.004
	cam.z = 1 + 0.06 * M.smooth(M.lin(t, 0.6, HIT)) + 0.28 * punch ^ 2 - 0.05 * M.lin(t, HIT + 0.4, S.T)
	cam.x = M.noise(t * 22, 1) * sh
	cam.y = M.noise(t * 22, 2) * sh
	cam.rot = M.noise(t * 18, 3) * sh * 40
	local glitch = (t > 0.62 and t < 0.78) or (t > HIT + 0.55 and t < HIT + 0.62) or (t > 1.32 and t < 1.40) or (t > 4.40 and t < 4.48)
	-- background + haze
	E.bg.a = 1
	E.bg.col = M.mix({ 0, 0.02, 0.05 }, { 0, 0.07, 0.13 }, M.win(t, 2.4, 7.6, 0.5, 0.1))
	E.haze.a = 0.10 + 0.25 * M.win(t, 2.2, 7.6, 1.2, 0.2) - 0.25 * M.win(t, 4.45, HIT, 0.05, 0)
	E.scan.a = 0.10 + 0.20 * M.win(t, 0.6, 3.0, 0.1, 0.6)
	E.vign.a = 0.85
	-- cursor blink on black, then joins the terminal
	E.cursor.a = (t < 0.75) and ((math.floor(t * 4) % 2 == 0) and 1 or 0) or 0
	E.cursor.x, E.cursor.y = -0.02, 0
	-- terminal lines type fast (Chronos-style text feature, KW's voice)
	for i, Ln in ipairs(E.lines) do
		local t0 = 0.75 + (i - 1) * 0.42
		local w = #Ln.s * 0.0285
		local ty = -0.16 + (i - 1) * 0.06 - 0.10 * M.smooth(M.lin(t, 2.4, 3.0))
		N.typeLine(Ln, t, -0.55 + w / 2, ty, t0, 55, 2.45 + i * 0.05)
		local fade = 1 - M.lin(t, 2.4, 2.9)
		for _, e in ipairs(Ln) do e.a = e.a * fade * ((glitch and (M.hash(t * 31 + _) > 0.5)) and 0.2 or 1) end
	end
	-- emblem: faint ghost behind the terminal, then full; rings counter-rotate; RGB ghost offset on glitches
	local emOn = 0.12 * M.win(t, 0.8, 2.4, 0.4, 0) + M.smooth(M.lin(t, 2.3, 3.0))
	emOn = emOn * (1 - 0.85 * M.win(t, 4.45, HIT, 0.05, 0))
	local breathe = 1 + 0.02 * math.sin(t * 3.1)
	E.emb.a = M.clamp01(emOn) * (1 - 0.9 * M.win(t, HIT, HIT + 0.6, 0, 0.25)) E.emb.s = 0.62 * breathe * (0.92 + 0.08 * M.smooth(M.lin(t, 2.3, 3.2))) + 0.22 * M.out3(M.lin(t, HIT + 0.4, HIT + 1.0))
	E.emb.y = -0.04
	E.embGhost.a = (glitch and 0.6 or 0) + 0.5 * M.pulse(t, HIT, 0.25)
	E.embGhost.x, E.embGhost.y, E.embGhost.s = 0.025, -0.04, E.emb.s
	E.rays.a = 0.35 * M.win(t, 2.6, 7.6, 0.8, 0.1) * (1 - 0.9 * M.win(t, 4.45, HIT, 0.05, 0)) + 0.4 * M.pulse(t, HIT, 1.2)
	E.rays.rot = t * 9 E.rays.y = -0.04
	E.ring1.a = 0.55 * M.win(t, 2.5, 7.6, 0.6, 0.1) * (1 - 0.9 * M.win(t, 4.45, HIT, 0.05, 0))
	E.ring1.rot = t * 14 E.ring1.y = -0.04 E.ring1.s = 1.0 + 0.05 * M.pulse(t, HIT, 0.6)
	E.ring2.a = 0.6 * M.win(t, 2.6, 7.6, 0.6, 0.1) * (1 - 0.9 * M.win(t, 4.45, HIT, 0.05, 0))
	E.ring2.rot = -t * 22 E.ring2.y = -0.04
	-- keys rain (two depths: small behind, big blurred-fast in front), speeding up toward the hit
	for i, e in ipairs(E.keys) do
		local front = (i % 3 == 0)
		local sp = (front and 1.6 or 0.75) * (1 + 0.8 * M.lin(t, 3.0, 4.4))
		local ph = M.hash(i * 1.37)
		local u = (t - 2.2) * sp + ph * 1.4
		e.x = (M.hash(i * 9.1) - 0.5) * 1.7
		e.y = -0.65 + (u % 1.4)
		e.s = (front and 0.15 or 0.065) * (0.8 + 0.4 * M.hash(i * 3.3))
		e.rot = (M.hash(i * 2.2) - 0.5) * 90 + t * (M.hash(i) - 0.5) * 120
		e.a = M.win(t, 2.2, 4.48, 0.3, 0.08) * (front and 0.85 or 0.55) * (glitch and 0.3 or 1)
		e.z = front and 40 or 7
	end
	-- title (spaced, typed under the emblem), crumbles on the hit
	N.typeLine(E.title, t, 0, 0.33, 2.7, 16, HIT + 0.02)
	E.titleGlow.a = 0.35 * M.win(t, 2.7, HIT, 0.4, 0.05) E.titleGlow.y = 0.33
	-- glitch slices
	for i, e in ipairs(E.slices) do
		e.a = glitch and (0.25 + 0.6 * M.hash(i + math.floor(t * 30))) or 0
		e.x = (M.hash(i * 4.4 + math.floor(t * 30)) - 0.5) * 0.6
		e.y = (M.hash(i * 8.8 + math.floor(t * 30)) - 0.5) * 0.95
		e.w = 0.6 + 1.2 * M.hash(i * 2.1 + math.floor(t * 30)) e.h = 0.01 + 0.05 * M.hash(i * 6.6 + math.floor(t * 30))
		e.col = (i % 3 == 0) and { 1, 0.2, 0.45 } or ((i % 3 == 1) and HUE or { 1, 1, 1 })
	end
	-- ENTER: strobes in during the silence, then the giant slam
	local strobe = (t > 4.50 and t < 4.56) or (t > 4.68 and t < 4.76) or (t > 4.86 and t < HIT)
	if t < HIT then
		E.enter.a = strobe and 0.9 or 0
		E.enter.s = 0.22 + 0.1 * M.lin(t, 4.5, HIT)
		E.enter.rot = 0
	else
		local u = M.lin(t, HIT, HIT + 0.12)
		E.enter.s = M.lerp(2.6, 0.62, M.out3(u)) * (1 - 0.06 * M.pulse(t, HIT + 0.12, 0.25))
		E.enter.a = 1 - M.lin(t, HIT + 0.35, HIT + 0.75)
		E.enter.rot = M.noise(t * 30, 9) * 3 * M.pulse(t, HIT, 0.6)
	end
	E.enter.y = 0
	-- shockwave + cracks + shards
	local su = M.lin(t, HIT + 0.08, HIT + 0.8)
	E.shock.s = 0.3 + 2.4 * M.out3(su) E.shock.a = (t > HIT + 0.08) and (1 - su) or 0
	E.cracks.a = (t > HIT + 0.06) and (0.95 - 0.55 * M.lin(t, HIT + 0.6, S.T)) or 0
	E.cracks.s = 1.25 * (1 + 0.04 * M.lin(t, HIT, S.T))
	for i, e in ipairs(E.shards) do
		local ang = M.hash(i * 5.9) * math.pi * 2
		local sp = 0.5 + 1.2 * M.hash(i * 1.9)
		local u = math.max(0, t - HIT - 0.05)
		e.x = math.cos(ang) * (0.05 + sp * u) e.y = math.sin(ang) * (0.05 + sp * u) + 0.15 * u * u
		e.s = (0.06 + 0.12 * M.hash(i * 7.3)) * (1 + 1.6 * u)
		e.rot = M.hash(i) * 360 + u * (M.hash(i * 3) - 0.5) * 700
		e.a = (t > HIT + 0.05) and (1 - M.lin(u, 0.6, 1.8)) or 0
	end
	-- flashes: glitch pops, the 2-frame hit, the white wash out
	E.flash.a = 0.9 * M.pulse(t, HIT, 0.07) + 0.35 * M.pulse(t, 0.62, 0.06) + M.smooth(M.lin(t, 6.6, S.T))
	E.flash.col = { 1, 1, 1 }
	extras(N, E, t, HIT, HUE)
end

-- played by StarterPlayerScripts.SOPBlessingCutscenes (mode "2D" -> run2D -> play2D) through the shared Neo engine
function S.play2D(C) local Neo = require(script.Parent:WaitForChild("Neo", 5)) return Neo.play(C, S) end
S.IMG = { "rbxassetid://108429082853932", "rbxassetid://108801318539439", "rbxassetid://111282535438488", "rbxassetid://125423802797877", "rbxassetid://129672687602169", "rbxassetid://130989170400797", "rbxassetid://135880945332792", "rbxassetid://136809349067615", "rbxassetid://138048647679996", "rbxassetid://139676754099251", "rbxassetid://72483326656233", "rbxassetid://78478435744830", "rbxassetid://78782475819902", "rbxassetid://83876228146362", "rbxassetid://84117587045533" } -- preloaded by the shell before the screen goes black
S.CUES = { { key = "track", id = 84428079603692, vol = 0.75 } } -- the cutscene's own sound (timed to its beats, then the reveal sting)
return S
