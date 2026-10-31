-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: ReplicatedStorage.StarterPickLayout (ModuleScript). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- StarterPickLayout (v293 lab, shipped v294; Tab, Oct 15-16 2026): the cards' words and the picker's layout math for StarterPickClient.
-- v295: on long landscape phones (width >= 1.9 x height: iPhone X and newer) the panel keeps 5% clear at each side, so
-- the notch / camera cut-out can't cover the first card; landscape cards: bigger art, art + name + line centred in the card.
-- Pure (no services), so the test can check every phone and tablet size for squish, overlap and tap-target size.
local L = {}

L.TITLE = "Pick your first blessing!"
L.SUBTITLE = "It's yours forever."
L.FIRST_ROUND_LINE = "Last one on a pillar wins!"
L.DONE_BUTTON = "IT'S YOURS!"
L.DONE_LINE = "Yours forever! Switch in Blessings."
L.RETRY_LINE = "Try again in a sec!"

-- THE ONE FLAG (the owner, Oct 15: the Flash avatar isn't made yet, no rush). false = the picker shows only Kangaroo + Tank and
-- the server refuses a Flash pick. When the Flash avatar is in, set this to true: Flash becomes the first card. Nothing else
-- changes (StarterPickServer reads this same flag; a saved Flash pick is always honoured).
-- v294 (Oct 16, root's call): ON. Flash plays in the player's own avatar until the Flash avatar is made; that's fine.
L.STARTER_FLASH_READY = true

-- art = the same blessing art the Roll and Blessings screens use
L.ALL_CARDS = {
	{ name = "Flash",    line = "Super fast. Dash away!", art = "rbxassetid://108111471479047" },
	{ name = "Kangaroo", line = "Jumps super high!",      art = "rbxassetid://73990236728009" },
	{ name = "Tank",     line = "Hard to knock off!",     art = "rbxassetid://77696773306977" },
}
function L.cardsFor(flashReady)
	local t = {}
	for _, c in L.ALL_CARDS do
		if c.name ~= "Flash" or flashReady == true then table.insert(t, c) end
	end
	return t
end
L.CARDS = L.cardsFor(L.STARTER_FLASH_READY)

local function clamp(v, a, b) return math.max(a, math.min(b, v)) end

-- vw, vh = the viewport in px; inset = the top bar height (GuiService:GetGuiInset().Y). The ScreenGui uses
-- IgnoreGuiInset = true, so every rect below is in full-screen pixels.
-- cards = the card list (default L.CARDS, i.e. 2 or 3 cards by the flag).
-- Returns { panel, title, subtitle, cards = {n rects}, button, art = {3 rects, relative to their card},
--          nameRect/lineRect = {3 rects relative to card}, text = {title, subtitle, name, line, button}, portrait }
function L.compute(vw, vh, inset, cards)
	inset = inset or 36
	cards = cards or L.CARDS
	local n = #cards
	local m = clamp(math.floor(math.min(vw, vh) * 0.03), 8, 24)
	local mx = m
	if vw >= vh * 1.9 then mx = math.max(m, math.floor(vw * 0.05)) end -- v295: notch side margin on long phones
	local safeX, safeY = mx, inset + 4
	local safeW, safeH = vw - 2 * mx, vh - safeY - m
	local portrait = vw < vh * 1.15
	local pw = math.floor(math.min(safeW, portrait and 560 or 920))
	local ph = math.floor(math.min(safeH, portrait and 860 or 600))
	local px = math.floor(safeX + (safeW - pw) / 2)
	local py = math.floor(safeY + (safeH - ph) / 2)
	local pad = clamp(math.floor(math.min(pw, ph) * 0.04), 8, 22)
	local gap = clamp(math.floor(math.min(pw, ph) * 0.03), 6, 18)
	local th = math.floor(clamp(ph * 0.11, 26, 54))
	local sh = math.floor(clamp(th * 0.6, 16, 30))
	local bh = math.floor(clamp(ph * 0.14, 48, 72))
	local bw = math.floor(clamp(pw * 0.42, 180, 380))
	-- v295: short landscape screens (phones): the PICK button goes to the RIGHT of the cards instead of under them, so the
	-- cards get the panel's whole height (v294 phone cards were ~200x160 with ~90 px art; now ~175x240 with ~150 px art)
	local side = (not portrait) and vh <= 480 and vw >= 640
	if side then
		bw = math.floor(clamp(pw * 0.27, 210, 260))
		bh = math.floor(clamp(ph * 0.22, 52, 76))
	end
	local r = {}
	r.portrait = portrait
	r.panel = { x = px, y = py, w = pw, h = ph }
	r.title = { x = px + pad, y = py + pad, w = pw - 2 * pad, h = th }
	r.subtitle = { x = px + pad, y = r.title.y + th, w = pw - 2 * pad, h = sh }
	r.side = side
	r.button = { x = math.floor(px + (pw - bw) / 2), y = py + ph - pad - bh, w = bw, h = bh }
	-- v295: room above the cards for half of the chosen card's "PICKED!" tag (it sits on the card's top edge)
	r.tagH = math.floor(clamp(math.min(pw, ph) * 0.06, 20, 30))
	local ay = r.subtitle.y + sh + gap + math.ceil(r.tagH / 2)
	local ah = r.button.y - gap - ay
	local aw = pw - 2 * pad
	if side then
		ah = py + ph - pad - ay
		aw = pw - 2 * pad - bw - gap * 2
		r.button = { x = px + pw - pad - bw, y = math.floor(ay + (ah - bh) / 2), w = bw, h = bh }
	end
	r.cards, r.art, r.nameRect, r.lineRect = {}, {}, {}, {}
	local cw, ch
	if not portrait then
		cw = math.floor((aw - (n - 1) * gap) / n)
		ch = ah
		if ch > cw * 1.5 then ch = math.floor(cw * 1.5) end -- too tall: shorter, not stretched
		if ch < cw * 0.8 then cw = math.floor(ch / 0.8) end -- too wide: narrower, not squashed
		local rowW = n * cw + (n - 1) * gap
		local x0 = math.floor(px + pad + (aw - rowW) / 2)
		local y0 = math.floor(ay + (ah - ch) / 2)
		for i = 1, n do
			r.cards[i] = { x = x0 + (i - 1) * (cw + gap), y = y0, w = cw, h = ch }
			-- v295: bigger art, the art + name + line block centred in the card (v294 left a blank strip at the bottom)
			local ip = math.floor(cw * 0.05)
			local nh = math.floor(clamp(ch * 0.14, 20, 40))
			local lh = math.floor(clamp(ch * 0.17, 34, 56))
			local s = math.floor(math.min(cw - 2 * ip, ch - nh - lh - 2.5 * ip))
			local top = math.floor(math.max(ip, (ch - (s + ip / 2 + nh + lh)) / 2))
			r.art[i] = { x = math.floor((cw - s) / 2), y = top, w = s, h = s }
			r.nameRect[i] = { x = ip, y = math.floor(top + s + ip / 2), w = cw - 2 * ip, h = nh }
			r.lineRect[i] = { x = ip, y = math.floor(top + s + ip / 2 + nh), w = cw - 2 * ip, h = lh }
		end
	else
		cw = aw
		ch = math.floor((ah - (n - 1) * gap) / n)
		if ch > cw * 0.5 then ch = math.floor(cw * 0.5) end
		local colH = n * ch + (n - 1) * gap
		local y0 = math.floor(ay + (ah - colH) / 2)
		for i = 1, n do
			r.cards[i] = { x = px + pad, y = y0 + (i - 1) * (ch + gap), w = cw, h = ch }
			local ip = math.floor(ch * 0.08)
			local s = ch - 2 * ip
			r.art[i] = { x = ip, y = ip, w = s, h = s }
			local tx = ip + s + ip
			local nh = math.floor(ch * 0.36)
			r.nameRect[i] = { x = tx, y = ip, w = cw - tx - ip, h = nh }
			r.lineRect[i] = { x = tx, y = ip + nh, w = cw - tx - ip, h = ch - 2 * ip - nh }
		end
	end
	-- text sizes: the design size, shrunk until the longest string fits its box (FredokaOne em widths measured with the real
	-- font: mixed case <= 0.51 em per char, CAPS <= 0.64), never under the minimum
	local function fit(texts, want, lo, w, h, em)
		local size = math.floor(want)
		while size > lo do
			local ok = true
			for _, t in texts do
				local lines = math.max(1, math.floor(h / (size * 1.15)))
				if #t * size * em > (w - 8) * lines then ok = false break end
			end
			if ok then break end
			size -= 1
		end
		return size
	end
	local lines, names, btns = {}, {}, { L.DONE_BUTTON, "TAP ONE" }
	for _, c in cards do
		table.insert(lines, c.line)
		table.insert(names, c.name)
		table.insert(btns, "PICK " .. string.upper(c.name))
	end
	local nr, lr = r.nameRect[1], r.lineRect[1]
	r.text = {
		title = fit({ L.TITLE }, clamp(th * 0.8, 22, 44), 22, r.title.w, r.title.h, 0.46),
		subtitle = fit({ L.SUBTITLE, L.DONE_LINE, L.RETRY_LINE }, clamp(sh * 0.8, 14, 24), 14, r.subtitle.w, r.subtitle.h, 0.5),
		name = fit(names, clamp(nr.h * 0.85, 16, 34), 16, nr.w, nr.h, 0.58),
		line = fit(lines, clamp(math.min(lr.h * 0.5, cw * 0.09), 14, 22), 14, lr.w, lr.h, 0.51),
		button = fit(btns, clamp(bh * 0.45, 20, 32), 20, r.button.w, r.button.h * 0.8, 0.72), -- v295: 0.72 = real width of "PICK KANGAROO"
	}
	return r
end

return L
