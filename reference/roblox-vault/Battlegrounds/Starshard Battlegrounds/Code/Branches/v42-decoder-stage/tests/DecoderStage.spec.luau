-- R453 v42 decoder stage: whole-packet validation before the generated Blink decoder dispatches anything.
local fs = require("@lune/fs")
local Stage = require("../src/server/Test/DecoderStage")
local Boundary = require("../src/server/Test/DecoderBoundary")
local cases = {}
local function test(name, fn)
	cases["R453v42 " .. name] = fn
end

local function packet(bytes: { number }): buffer
	local b = buffer.create(#bytes)
	for i, v in bytes do
		buffer.writeu8(b, i - 1, v)
	end
	return b
end
local function rep(n: number, v: number?): { number }
	return table.create(n, v or 0)
end
local function cat(...: { number }): { number }
	local out = {}
	for _, t in { ... } do
		table.move(t, 1, #t, #out + 1, out)
	end
	return out
end
local useMove = cat({ 0 }, rep(18))

test("one valid UseMove passes", function()
	assert(Stage.validate(packet(useMove)))
end)
test("two valid records pass (batched frame)", function()
	assert(Stage.validate(packet(cat(useMove, { 2, 1 }, { 3 }, rep(13)))))
end)
test("valid-then-truncated is rejected as a whole (R453 atomicity case)", function()
	assert(not Stage.validate(packet(cat(useMove, { 0 }, rep(5)))))
end)
test("unknown tag 255 and server-only tag 8 are rejected", function()
	assert(not Stage.validate(packet(cat({ 255 }, rep(18)))))
	assert(not Stage.validate(packet(cat({ 8 }, rep(7)))))
	assert(not Stage.validate(packet(cat(useMove, { 255 }))))
end)
test("empty packet is rejected", function()
	assert(not Stage.validate(buffer.create(0)))
end)
test("every truncation of every fixed record is rejected", function()
	for index, layout in Stage.LAYOUT do
		if #layout.strings == 0 then
			for cut = 0, layout.block - 1 do
				assert(not Stage.validate(packet(cat({ index }, rep(cut)))), `index {index} cut {cut}`)
			end
			assert(Stage.validate(packet(cat({ index }, rep(layout.block)))), `index {index} full`)
		end
	end
end)
test("strings: exact length passes, short body and over-max fail", function()
	-- SelectHero: len u8, RequestId u32, then body
	assert(Stage.validate(packet(cat({ 7, 5 }, rep(4), rep(5, 65)))))
	assert(not Stage.validate(packet(cat({ 7, 5 }, rep(4), rep(4, 65)))))
	assert(not Stage.validate(packet(cat({ 7, 25 }, rep(4), rep(25, 65)))))
	-- SetCosmetic: two lengths then two bodies
	assert(Stage.validate(packet(cat({ 10, 2, 3 }, rep(5, 66)))))
	assert(not Stage.validate(packet(cat({ 10, 2, 3 }, rep(4, 66)))))
	assert(not Stage.validate(packet(cat({ 10, 17, 0 }, rep(17, 66)))))
	-- ShopBuy: Kind, len, body
	assert(Stage.validate(packet(cat({ 9, 1, 32 }, rep(32, 67)))))
	assert(not Stage.validate(packet(cat({ 9, 1, 33 }, rep(33, 67)))))
end)
test("boundary ON: valid-then-truncated dispatches zero handlers; valid recovery dispatches one", function()
	local handlerCalls = 0
	-- Fake decoder that behaves like Blink: dispatch per record as decoded, error on overrun.
	local function fakeDecoder(_, bytes: buffer)
		local cursor = 0
		while cursor < buffer.len(bytes) do
			local index = buffer.readu8(bytes, cursor)
			cursor += 1
			buffer.readu32(bytes, cursor + 14) -- last field of UseMove; errors when truncated
			cursor += 18
			if index == 0 then
				handlerCalls += 1
			end
		end
	end
	local wrapped, summary = Boundary.wrap(fakeDecoder, true)
	wrapped(nil, packet(cat(useMove, { 0 }, rep(5))), {})
	assert(handlerCalls == 0, "staged: nothing dispatched")
	wrapped(nil, packet(useMove), {})
	assert(handlerCalls == 1 and summary().rejectedPacket == 1 and summary().decoderFaults == 0)
	-- OFF keeps legacy behaviour: first record dispatches, then the error escapes.
	handlerCalls = 0
	local raw = Boundary.wrap(fakeDecoder, false)
	assert(not pcall(raw, nil, packet(cat(useMove, { 0 }, rep(5))), {}))
	assert(handlerCalls == 1)
end)
test("flag attribute name is the existing R453 private-test flag", function()
	assert(Boundary.FLAG == "R453DecodeGuardEnabled")
end)
test("layout matches the generated Blink server Net.luau (drift guard)", function()
	local ok, src = pcall(fs.readFile, "src/server/Net.luau")
	assert(ok, "src/server/Net.luau missing: run `blink net/game.blink` (check.sh does this first)")
	local closure = string.match(src, "Reliable%.OnServerEvent:Connect%(function.-\nend%)")
	assert(closure, "reliable closure not found")
	local seen = {}
	for index, name in
		string.gmatch(closure, "Index == (%d+) then%s+local Value[^\n]-SerdesFunctions%.ReadEVENT_(%w+)%(%)")
	do
		local i = tonumber(index) :: number
		seen[i] = true
		local layout = Stage.LAYOUT[i]
		assert(layout, `generated index {i} ({name}) missing from Stage.LAYOUT`)
		local body = string.match(src, "function SerdesFunctions%.ReadEVENT_" .. name .. "%(%).-\nend")
		assert(body, name)
		local block = tonumber(string.match(body, "Read BLOCK: (%d+) bytes"))
		assert(block == layout.block, `{name}: block {block} vs layout {layout.block}`)
		local strings = 0
		for at, _ in string.gmatch(body, "Length = buffer%.readu8%(RecieveBuffer, BLOCK_START %+ (%d+)%)") do
			strings += 1
			assert(layout.strings[strings] and layout.strings[strings].at == tonumber(at), `{name} string {strings}`)
		end
		local maxes = {}
		for max in string.gmatch(body, "> (%d+) then error") do
			table.insert(maxes, tonumber(max))
		end
		assert(strings == #layout.strings, `{name}: {strings} strings vs {#layout.strings}`)
		for n, s in layout.strings do
			assert(maxes[n] == s.max, `{name} string {n} max`)
		end
		assert(not string.find(body, "readstring%(RecieveBuffer, Read%(Length%)") or strings > 0)
		assert(
			not string.find(body, "buffer%.readu16") and not string.find(body, "for Index"),
			`{name}: unsupported field kind`
		)
	end
	local n = 0
	for _ in seen do
		n += 1
	end
	assert(n == 10, `expected 10 client->server reliable events, saw {n}`)
	for i in Stage.LAYOUT do
		assert(seen[i], `Stage.LAYOUT index {i} not in generated closure`)
	end
end)
return cases
