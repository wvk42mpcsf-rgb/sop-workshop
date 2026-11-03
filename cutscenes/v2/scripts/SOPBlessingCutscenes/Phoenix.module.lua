-- Phoenix (Tab, Nov 3 2026, cutscenes v2): LEGENDARY, ~7.4 s. Orange-gold. Signature: the screen burns to ash (everything greys out and
-- crumbles), one ember beats twice in the dark, then REBIRTH: the fire bird erupts with its wings across the screen. Emblem: the phoenix
-- + burning feathers (no star). Text: "FROM THE ASHES" typed, burns to ash with the rest; "PHOENIX" slams in after the rebirth.
local S = { mode = "2D", key = "Phoenix", blessing = "Phoenix", rarity = "LEGENDARY", T = 7.4 }
local HUE = { 1, 0.55, 0.12 }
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
function S.build(N)
	E = common(N, HUE, "ph_main", 0.7)
	E.smoke = {}
	for i = 1, 6 do E.smoke[i] = N.img("g_smoke", { s = 0.9, z = 5 }) end
	E.embers = {}
	for i = 1, 40 do E.embers[i] = N.img("g_dot", { s = 0.02, z = (i % 4 == 0) and 45 or 8 }) end
	E.feath = {}
	for i = 1, 14 do E.feath[i] = N.img("ph_feather", { s = 0.14, z = (i % 3 == 0) and 44 or 9 }) end
	E.core = N.img("g_glow", { s = 0.2, z = 20 })
	E.text = N.letters("FROM THE ASHES", { font = "serif", ts = 0.06, adv = 0.05, col = { 1, 0.86, 0.6 }, z = 32, scol = HUE, sa = 0.5 })
	E.title = N.letters("PHOENIX", { font = "serif", ts = 0.12, adv = 0.11, col = { 1, 0.95, 0.8 }, z = 33, scol = HUE, sa = 0.7 })
	E.tglow = N.img("g_glow", { s = 0.3, ar = 5, col = HUE, z = 31 })
	E.wingL = N.img("ph_main", { s = 0.7, z = 7 })
	E.burn = N.img("g_glow", { s = 3.0, ar = 1.2, z = 85, col = { 1, 0.35, 0.05 } })
	E.front = N.img("g_glow", { s = 0.5, ar = 5, z = 84, screen = true, col = { 1, 0.6, 0.15 } })
	E.front2 = N.img("g_streak", { s = 0.08, ar = 25, z = 86, screen = true, col = { 1, 0.9, 0.6 } })
	E.char = N.rect({ screen = true, z = 83, col = { 0.02, 0.018, 0.016 } })
end
local ASH0, ASH1, HIT = 2.7, 3.55, 4.55
function S.frame(N, t)
	local M = N.M
	local cam = N.cam
	local punch = M.pulse(t, HIT, 0.4)
	local sh = M.pulse(t, HIT, 1.2) ^ 1.6 * 0.04 + M.win(t, 1.2, ASH0, 0.5, 0.2) * 0.003
	cam.z = 1 + 0.05 * M.smooth(M.lin(t, 0, ASH1)) + 0.3 * punch ^ 2 - 0.04 * M.lin(t, HIT + 0.3, S.T)
	cam.x = M.noise(t * 20, 1) * sh cam.y = M.noise(t * 20, 2) * sh cam.rot = M.noise(t * 16, 3) * sh * 30
	local ash = M.smooth(M.lin(t, ASH0, ASH1)) * (1 - (t >= HIT and 1 or 0))
	local GREY = { 0.55, 0.53, 0.5 }
	local fire = M.mix(HUE, GREY, ash)
	local reborn = (t >= HIT) and 1 or 0
	E.bg.a = 1 E.bg.col = M.mix(M.mix({ 0.03, 0.005, 0 }, { 0.10, 0.025, 0 }, M.win(t, 0.8, ASH0, 1.5, 0.3)), { 0.012, 0.012, 0.012 }, ash)
	if reborn == 1 then E.bg.col = M.mix({ 0.16, 0.05, 0 }, { 0.08, 0.02, 0 }, M.lin(t, HIT, S.T)) end
	E.haze.a = 0.14 + 0.34 * M.win(t, 0.3, ASH1, 0.8, 0.5) + 0.45 * reborn * (1 - 0.4 * M.lin(t, HIT, S.T)) E.haze.col = fire E.haze.y = 0.25 - 0.25 * reborn
	E.vign.a = 0.85
	-- fire smoke columns rising from the bottom (burns to grey ash)
	for i, e in ipairs(E.smoke) do
		local u = (t * 0.22 + M.hash(i * 3.7)) % 1
		e.x = (i - 3.5) * 0.3 + M.noise(t * 0.7, i) * 0.08 e.y = 0.55 - u * 0.9 e.s = 0.7 + 0.5 * u e.rot = i * 40 + t * 12
		e.col = M.mix(M.mix({ 1, 0.35, 0.05 }, { 1, 0.75, 0.25 }, M.hash(i)), GREY, ash)
		e.a = (0.25 * M.win(t, 0.7, ASH1 + 0.4, 1.0, 0.5) + 0.25 * reborn * M.win(t, HIT, S.T, 0.2, 0.6)) * math.sin(u * math.pi)
	end
	-- embers rise (fire) -> ash flakes fall (after the burn) -> embers blast up (rebirth)
	for i, e in ipairs(E.embers) do
		local front = (i % 4 == 0)
		local x0 = (M.hash(i * 9.2) - 0.5) * 1.8
		if t < ASH0 + 0.2 then
			local u = (t * (0.25 + 0.35 * M.hash(i)) + M.hash(i * 2.2)) % 1
			e.x = x0 + M.noise(t * 1.5, i) * 0.05 e.y = 0.55 - u * 1.15 e.col = M.mix({ 1, 0.8, 0.3 }, { 1, 0.3, 0.05 }, u)
			e.a = M.win(t, 0.1, ASH0 + 0.2, 0.4, 0.3) * math.sin(u * math.pi) * (front and 1 or 0.8)
		elseif t < HIT then
			local u = (t * (0.06 + 0.06 * M.hash(i)) + M.hash(i * 2.2)) % 1
			e.x = x0 + M.noise(t * 0.6, i) * 0.06 e.y = -0.55 + u * 1.1 e.col = GREY
			e.a = 0.55 * M.win(t, ASH0 + 0.2, HIT, 0.4, 0.05)
		else
			local u = math.max(0, t - HIT)
			local ang = M.hash(i * 4.4) * math.pi * 2 local sp = 0.3 + 0.9 * M.hash(i * 1.3)
			e.x = math.cos(ang) * sp * u * 1.3 e.y = math.sin(ang) * sp * u - 0.25 * u * u e.col = M.mix({ 1, 0.95, 0.7 }, HUE, M.lin(u, 0, 1.5))
			e.a = 1 - M.lin(u, 1.2, 2.6)
		end
		e.s = (front and 0.05 or 0.022) * (0.7 + 0.6 * M.hash(i * 5.5))
	end
	-- burning feathers drift; at the rebirth they explode outward
	for i, e in ipairs(E.feath) do
		local front = (i % 3 == 0)
		if t < HIT then
			local u = (t * 0.12 + M.hash(i * 1.9)) % 1
			e.x = (M.hash(i * 7.1) - 0.5) * 1.6 + math.sin(t * 1.3 + i) * 0.05 e.y = -0.6 + u * 1.25 e.rot = math.sin(t * 1.6 + i) * 35 + i * 25
			e.col = M.mix({ 1, 1, 1 }, GREY, ash) e.a = M.win(t, 0.9, ASH1, 0.8, 0.5) * (front and 0.75 or 0.5)
			e.s = front and 0.2 or 0.11
		else
			local u = math.max(0, t - HIT)
			local ang = M.hash(i * 6.3) * math.pi * 2 local sp = 0.4 + 0.8 * M.hash(i * 2.6)
			e.x = math.cos(ang) * sp * u * 1.4 e.y = math.sin(ang) * sp * u * 0.9 e.rot = ang * 57 + 90 + u * 120
			e.s = (front and 0.24 or 0.13) * (1 + 0.6 * u) e.col = { 1, 1, 1 } e.a = 1 - M.lin(u, 1.0, 2.2)
		end
	end
	-- the bird: faint inside the fire -> ash -> REBIRTH (erupts, wings across the screen)
	local pre = 0.42 * M.win(t, 0.25, ASH1, 0.6, 0.5)
	E.emb.col = M.mix({ 1, 1, 1 }, GREY, ash)
	if t < HIT then
		E.emb.a = pre E.emb.s = 0.7 E.emb.y = 0.02
	else
		local u = M.lin(t, HIT, HIT + 0.35)
		E.emb.a = 1 E.emb.s = M.lerp(0.25, 0.86, M.outBack(u)) * (1 + 0.015 * math.sin(t * 3)) E.emb.y = -0.03 - 0.02 * M.lin(t, HIT, S.T)
	end
	-- wings flash across the whole screen on the hit (a big ghost of the bird blown out wide)
	local wu = M.lin(t, HIT, HIT + 0.7)
	E.wingL.a = (t >= HIT) and (0.75 * (1 - wu)) or 0 E.wingL.s = 0.9 + 1.6 * M.out3(wu) E.wingL.ar = 1.5 E.wingL.y = -0.03 E.wingL.col = { 1, 0.85, 0.5 }
	E.rays.a = (0.2 * M.win(t, 1.2, ASH0, 0.8, 0.4) + reborn * (0.55 + 0.45 * M.pulse(t, HIT, 1.0))) E.rays.rot = t * 10 E.rays.col = fire
	E.ring1.a = 0.5 * reborn * M.win(t, HIT, S.T, 0.4, 0.2) E.ring1.rot = t * 12 E.ring1.s = 1.1
	E.ring2.a = 0.6 * reborn * M.win(t, HIT, S.T, 0.2, 0.2) E.ring2.rot = -t * 20 E.ring2.s = 0.95
	-- the single ember that beats twice in the dark before the rebirth
	local beat = M.pulse(t, 3.85, 0.25) + M.pulse(t, 4.25, 0.25)
	E.core.a = (t > ASH1 and t < HIT) and (0.35 + 0.65 * beat) or (reborn * M.pulse(t, HIT, 0.6))
	E.core.s = 0.12 + 0.12 * beat + reborn * 1.5 * M.pulse(t, HIT, 0.6) E.core.col = { 1, 0.6, 0.15 }
	-- text: typed in the fire, crumbles to ash; title slams letter by letter after the rebirth
	N.typeLine(E.text, t, 0, 0.34, 0.8, 11, ASH0 + 0.15)
	for _, e in ipairs(E.text) do e.col = M.mix({ 1, 0.86, 0.6 }, GREY, ash) end
	for i, e in ipairs(E.title) do
		local ti = HIT + 0.35 + (i - 1) * 0.07
		local u = M.lin(t, ti, ti + 0.12)
		e.x = e.bx e.y = 0.36 e.a = (t >= ti) and 1 or 0 e.ts = 0.12 * (1 + 0.8 * (1 - M.out3(u))) e.rot = 0
	end
	E.tglow.a = 0.45 * M.win(t, HIT + 0.4, S.T, 0.4, 0.2) E.tglow.y = 0.36
	-- shockwave + flashes + the burn-out at the end
	local su = M.lin(t, HIT, HIT + 0.7)
	E.shock.s = 0.3 + 2.5 * M.out3(su) E.shock.a = (t >= HIT) and (1 - su) or 0 E.shock.col = { 1, 0.8, 0.4 }
	E.burn.a = 0.35 * M.win(t, ASH0 - 0.3, ASH0 + 0.4, 0.3, 0.4)
	local fu = M.lin(t, ASH0 - 0.2, ASH1 - 0.05)
	local fy = 0.62 - 1.3 * M.smooth(fu)
	local fv = (t > ASH0 - 0.2 and t < ASH1 + 0.1) and 1 or 0
	E.front.a = 0.9 * fv E.front.y = fy E.front.x = 0 E.front.rot = M.noise(t * 3, 4) * 4
	E.front2.a = 0.9 * fv E.front2.y = fy + 0.01 E.front2.rot = E.front.rot
	-- behind the burn front the picture is charred: a dark sheet grows up from the bottom, then fades away into the grey ash beat
	E.char.a = fv * 0.7 * (1 - M.lin(t, ASH1 - 0.1, ASH1 + 0.1)) E.char.w = 2.2 E.char.h = math.max(0.001, 0.62 - fy) E.char.x = 0 E.char.y = fy + (0.62 - fy) / 2
	E.flash.a = M.pulse(t, HIT, 0.09) + M.smooth(M.lin(t, 6.7, S.T))
	E.flash.col = (t < HIT + 0.2) and { 1, 0.95, 0.85 } or { 1, 1, 1 }
	extras(N, E, t, HIT, S.hue)
end

-- played by StarterPlayerScripts.SOPBlessingCutscenes (mode "2D" -> run2D -> play2D) through the shared Neo engine
function S.play2D(C) local Neo = require(script.Parent:WaitForChild("Neo", 5)) return Neo.play(C, S) end
S.IMG = { "rbxassetid://108429082853932", "rbxassetid://108801318539439", "rbxassetid://111282535438488", "rbxassetid://130989170400797", "rbxassetid://131556248232021", "rbxassetid://135880945332792", "rbxassetid://138048647679996", "rbxassetid://139676754099251", "rbxassetid://72483326656233", "rbxassetid://78782475819902", "rbxassetid://83876228146362", "rbxassetid://84117587045533", "rbxassetid://89510624462421" } -- preloaded by the shell before the screen goes black
S.CUES = { { key = "track", id = 118249021137052, vol = 0.75 } } -- the cutscene's own sound (timed to its beats, then the reveal sting)
return S
