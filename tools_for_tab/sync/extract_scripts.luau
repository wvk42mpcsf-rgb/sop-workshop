-- extract_scripts.luau - dump every Script/LocalScript/ModuleScript from latest.rbxl to extracted_*.lua
-- plus scripts_index.tsv (path, class, byte size). Run: lune run extract_scripts.luau
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local place = roblox.deserializePlace(fs.readFile("latest.rbxl"))
local lines = { "path\tclass\tbytes" }
local function safe(s) return s:gsub("[^%w%-%./]", "_") end
local function walk(inst, path)
	local p = path .. "/" .. safe(inst.Name)
	local cn = inst.ClassName
	if cn == "Script" or cn == "LocalScript" or cn == "ModuleScript" then
		local ok, src = pcall(function() return inst.Source end)
		if ok and src then
			fs.writeFile("extracted" .. p:gsub("/", "_") .. ".lua", src)
			table.insert(lines, p .. "\t" .. cn .. "\t" .. tostring(#src))
		end
	end
	for _, child in inst:GetChildren() do walk(child, p) end
end
for _, child in place:GetChildren() do walk(child, "") end
fs.writeFile("scripts_index.tsv", table.concat(lines, "\n"))
print(tostring(#lines - 1) .. " scripts extracted")
