--!strict
-- R300 MUST FIX (Lead Dev's Codex, v27d 54230f5): Studio 0.744 opened the place, ran the Lighting Technology
-- migration (no Technology serialized -> Compatibility -> Voxel) and the unified mapping Voxel -> LightingStyle Soft +
-- PrioritizeLightingQuality false overwrote the serialized Realistic / true. Studio skips that migration when the
-- Lighting instance carries its own markers (RBX_LightingTechnologyUnifiedMigration, ...; see rbx-dom PR #607, Rojo
-- 7.7.1 does not write them), so the project sets them as attributes, plus Technology = Future whose mapping is
-- Realistic + true anyway. These checks run the pinned Rojo and read the serialized Lighting back.
-- LightingStyle / PrioritizeLightingQuality / Technology are not scriptable (PluginOrOpenCloud / RobloxScriptSecurity),
-- so there is no runtime setter: the place file is the only owner.
local expect = require("./lib/expect")
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local cases = {}

local OUT = "build/r300-lighting-check.rbxlx"

local function lightingXml(): string
	-- build/ is gitignored, so a fresh clone has no build/ folder; make it so Rojo can write the check file.
	if not fs.isDir("build") then
		fs.writeDir("build")
	end
	local result = process.exec("rojo", { "build", "default.project.json", "-o", OUT })
	assert(result.ok, "rojo build failed: " .. result.stderr)
	local xml = fs.readFile(OUT)
	fs.removeFile(OUT)
	local start = assert(string.find(xml, '<Item class="Lighting"', 1, true), "no Lighting item")
	local stop = assert(string.find(xml, "</Properties>", start, true), "no Lighting properties")
	return string.sub(xml, start, stop)
end

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

local function unbase64(text: string): buffer
	local bytes = {}
	local bits, count = 0, 0
	for i = 1, #text do
		local c = string.sub(text, i, i)
		local v = string.find(B64, c, 1, true)
		if v then
			bits = bits * 64 + (v - 1)
			count += 6
			if count >= 8 then
				count -= 8
				table.insert(bytes, math.floor(bits / 2 ^ count) % 256)
				bits = bits % 2 ^ count
			end
		end
	end
	local out = buffer.create(#bytes)
	for i, b in bytes do
		buffer.writeu8(out, i - 1, b)
	end
	return out
end

-- Roblox attribute blob: u32 count, then per entry u32 name length, name, u8 type, value (0x03 Bool u8, 0x04 Int32).
local function attributes(blob: buffer): { [string]: any }
	local out = {}
	local at = 0
	local count = buffer.readu32(blob, at)
	at += 4
	for _ = 1, count do
		local len = buffer.readu32(blob, at)
		local name = buffer.readstring(blob, at + 4, len)
		at += 4 + len
		local kind = buffer.readu8(blob, at)
		at += 1
		if kind == 0x03 then
			out[name] = buffer.readu8(blob, at) == 1
			at += 1
		elseif kind == 0x04 then
			out[name] = buffer.readi32(blob, at)
			at += 4
		else
			error(`unexpected attribute type {kind} for {name}`)
		end
	end
	return out
end

cases["built place: Lighting serializes Realistic (token 0), PrioritizeLightingQuality true, Technology Future (4)"] = function()
	local xml = lightingXml()
	expect.equal(string.match(xml, '<token name="LightingStyle">(%d+)</token>'), "0") -- Enum.LightingStyle.Realistic = 0
	expect.equal(string.match(xml, '<bool name="PrioritizeLightingQuality">(%a+)</bool>'), "true")
	expect.equal(string.match(xml, '<token name="Technology">(%d+)</token>'), "4") -- Enum.Technology.Future = 4
end

cases["built place: Lighting carries Studio's unified-migration markers so the open does not remap it"] = function()
	local xml = lightingXml()
	local blob = string.match(xml, '<BinaryString name="AttributesSerialize">([^<]*)</BinaryString>')
	expect.truthy(blob ~= nil, "AttributesSerialize present")
	local attrs = attributes(unbase64(blob :: string))
	expect.equal(attrs.RBX_LightingTechnologyUnifiedMigration, true)
	expect.equal(attrs.RBX_LightingCompatibilityMigrated, true)
	expect.equal(attrs.RBX_OriginalTechnologyOnFileLoad, 4)
end

cases["project: the markers are typed (Bool / Int32) like Studio writes them"] = function()
	local project = serde.decode("json", fs.readFile("default.project.json"))
	local attrs = project.tree.Lighting["$attributes"]
	expect.equal(attrs.RBX_LightingTechnologyUnifiedMigration.Bool, true)
	expect.equal(attrs.RBX_LightingCompatibilityMigrated.Bool, true)
	expect.equal(attrs.RBX_OriginalTechnologyOnFileLoad.Int32, 4)
end

return cases
