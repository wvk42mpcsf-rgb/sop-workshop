--!strict
-- graphics-r1: resolves the world look. Config.Lighting is the base (look-dev v3 golden storm); a named variant from
-- Config.LightingVariants overrides only the keys it lists (nested tables such as ColorCorrection merge key by key).
-- Unknown or nil names give the base unchanged. Pure (no Roblox APIs), so Lune tests it directly.
local LightingLook = {}

local function copy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for key, child in value do
		out[key] = copy(child)
	end
	return out
end

-- The names a caller may ask for: "v3" (the base) plus every key in `variants`, sorted.
function LightingLook.names(variants: { [string]: any }): { string }
	local rest = {}
	for name in variants do
		if name ~= "v3" then
			table.insert(rest, name)
		end
	end
	table.sort(rest)
	table.insert(rest, 1, "v3")
	return rest
end

function LightingLook.resolve(base: { [string]: any }, variants: { [string]: any }, name: string?): { [string]: any }
	local look = copy(base)
	local overrides = if name then variants[name] else nil
	if type(overrides) ~= "table" then
		return look
	end
	for key, value in overrides do
		if type(value) == "table" and type(look[key]) == "table" and #value == 0 then
			for inner, innerValue in value do
				look[key][inner] = copy(innerValue)
			end
		else
			look[key] = copy(value)
		end
	end
	return look
end

return LightingLook
