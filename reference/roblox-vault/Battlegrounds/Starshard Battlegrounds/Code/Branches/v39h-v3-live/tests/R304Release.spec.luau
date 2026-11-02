--!strict
-- R304 MUST FIX (Codex/Starshard R301 Fix Review 2026-10-23): holding F and opening Settings without letting go
-- never sent Down=false until a later End, Cancel or focus loss. Any menu opening (picker, Shop, Settings) now runs
-- one shared release (PickerFlow.menuChanged) that lets go of every held input exactly once per open.
-- The simulator below drives PickerFlow exactly the way Controllers/Input does (press path + three menu observers,
-- each notified on every change, as State:observe does) and records every SetBlock it would send.
local PickerFlow = require("../src/shared/Logic/PickerFlow")
local expect = require("./lib/expect")
local fs = require("@lune/fs")

local cases = {}

local function code(path: string): string
	return (string.gsub(fs.readFile(path), "%-%-[^\n]*", ""))
end

type Sim = {
	sent: { string },
	press: (action: string, down: boolean) -> (),
	set: (menu: string, open: boolean) -> (),
	held: () -> boolean,
}

local function sim(): Sim
	local h = PickerFlow.newHeldInput()
	local menus = { select = false, shop = false, settings = false }
	local sent: { string } = {}
	local function open(): boolean
		return PickerFlow.menuOpen(menus.select, menus.shop, menus.settings)
	end
	local function notify()
		for _, action in PickerFlow.menuChanged(h, open()) do
			table.insert(sent, `{action}:up`)
		end
	end
	notify() -- observe() calls each listener once at start
	local function press(action: string, down: boolean)
		if open() then
			local verdict = PickerFlow.menuInput(action, down, PickerFlow.isHeld(h, "Block"))
			if verdict == "release" then
				if PickerFlow.setHeld(h, "Block", false) then
					table.insert(sent, "Block:up")
				end
				return
			elseif verdict == "drop" then
				return
			end
		end
		if action == "Block" and PickerFlow.setHeld(h, "Block", down) then
			table.insert(sent, if down then "Block:down" else "Block:up")
		end
	end
	local function set(menu: string, value: boolean)
		local before = (menus :: any)[menu];
		(menus :: any)[menu] = value
		if before ~= value then
			notify() -- selectOpen, shopOpen and settingsOpen each have an observer; all three run on a change
			notify()
			notify()
		end
	end
	return {
		sent = sent,
		press = press,
		set = set,
		held = function()
			return PickerFlow.isHeld(h, "Block")
		end,
	}
end

local function joined(s: Sim): string
	return table.concat(s.sent, ",")
end

cases["hold F, open Settings without letting go: Down=false fires once, on the open"] = function()
	local s = sim()
	s.press("Block", true)
	s.set("settings", true)
	expect.equal(joined(s), "Block:down,Block:up", "released on open, not on a later End")
	expect.equal(s.held(), false)
	s.press("Block", false) -- the key finally comes up under the menu
	s.press("Block", false) -- WindowFocusReleased also sends Block up
	s.set("settings", false)
	expect.equal(joined(s), "Block:down,Block:up", "no double release")
end

cases["every menu (picker, Shop, Settings) releases a held guard exactly once per open"] = function()
	for _, menu in { "select", "shop", "settings" } do
		local s = sim()
		for round = 1, 3 do
			s.press("Block", true)
			s.set(menu, true)
			s.press("Block", false)
			s.set(menu, false)
			expect.equal(#s.sent, round * 2, `{menu} round {round}: one down and one up`)
			expect.equal(s.sent[round * 2], "Block:up", menu)
		end
	end
end

cases["no stuck state: after the menu closes the guard works again"] = function()
	local s = sim()
	s.press("Block", true)
	s.set("shop", true)
	s.press("Block", true) -- new guard under a menu is dropped
	expect.equal(s.held(), false)
	s.set("shop", false)
	s.press("Block", false)
	s.press("Block", true)
	expect.equal(s.held(), true)
	s.press("Block", false)
	expect.equal(joined(s), "Block:down,Block:up,Block:down,Block:up")
end

cases["opening a second menu over the first, or switching menus, sends nothing more"] = function()
	local s = sim()
	s.press("Block", true)
	s.set("select", true)
	s.set("settings", true) -- still open: not a new edge
	s.set("select", false)
	s.set("shop", true)
	s.set("settings", false)
	s.set("shop", false)
	s.set("settings", true) -- a real new open with nothing held
	expect.equal(joined(s), "Block:down,Block:up")
end

cases["opening a menu with nothing held sends nothing"] = function()
	local s = sim()
	s.set("settings", true)
	s.set("settings", false)
	s.press("Block", true)
	s.press("Block", false)
	s.set("shop", true)
	expect.equal(joined(s), "Block:down,Block:up")
end

cases["menuChanged: only the closed -> open edge hands back held actions, sorted and once"] = function()
	local h = PickerFlow.newHeldInput()
	expect.equal(PickerFlow.setHeld(h, "Block", true), true)
	expect.equal(PickerFlow.setHeld(h, "Block", true), false, "repeat down is not an edge")
	expect.equal(PickerFlow.setHeld(h, "Skill1", true), false, "taps are not held actions")
	expect.equal(#PickerFlow.menuChanged(h, false), 0, "closed -> closed")
	local out = PickerFlow.menuChanged(h, true)
	expect.equal(#out, 1)
	expect.equal(out[1], "Block")
	expect.equal(#PickerFlow.menuChanged(h, true), 0, "open -> open")
	expect.equal(#PickerFlow.menuChanged(h, false), 0, "open -> closed")
	expect.equal(PickerFlow.isHeld(h, "Block"), false)
	expect.equal(PickerFlow.setHeld(h, "Block", false), false, "already released: no second up")
end

cases["Input wires the shared release to all three menus and keeps no private block flag"] = function()
	local src = code("src/client/Controllers/Input.luau")
	for _, menu in { "selectOpen", "shopOpen", "settingsOpen" } do
		expect.truthy(string.find(src, `State.{menu}:observe(onMenuChanged)`, 1, true) ~= nil, menu)
	end
	expect.truthy(string.find(src, "PickerFlow.menuChanged(heldInput", 1, true) ~= nil, "uses menuChanged")
	expect.equal(string.find(src, "blockHeld", 1, true), nil, "no second held flag to drift")
	local _, sends = string.gsub(src, "Net%.SetBlock%.Fire", "")
	expect.equal(sends, 2, "one edge send + one shared release helper")
end

return cases
