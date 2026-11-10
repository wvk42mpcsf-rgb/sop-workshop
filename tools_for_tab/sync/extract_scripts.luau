-- extract_scripts.luau - dump every Script/LocalScript/ModuleScript from a .rbxl into an
-- output tree that MIRRORS the DataModel path (no flattening), plus scripts_index.tsv.
--
-- Run: lune run extract_scripts.luau [place.rbxl] [outdir]
--   defaults: latest.rbxl, extracted/
--
-- Names are sanitized for the filesystem ([^%w%-%._] -> _). Roblox allows duplicate sibling
-- names and names that sanitize to the same string; the old flat extractor silently
-- OVERWROTE those and lost scripts. This one never overwrites: every write goes to a
-- unique file, duplicates get __2/__3 suffixes, and each collision is warned about and
-- recorded in the index's collision column. The index is the stable identity:
-- datamodel_path + class + bytes + file; make_manifest.sh adds sha256.

local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local process = require("@lune/process")

local input = process.args[1] or "latest.rbxl"
local outdir = process.args[2] or "extracted"

local place = roblox.deserializePlace(fs.readFile(input))

local lines = { "datamodel_path\tclass\tbytes\tfile\tcollision" }
local seen = {}
local collisions = 0
local count = 0

local function safe(s)
	return s:gsub("[^%w%-%._]", "_")
end

local function ensureDir(p)
	local cur = ""
	for part in p:gmatch("[^/]+") do
		cur = cur == "" and part or (cur .. "/" .. part)
		pcall(fs.writeDir, cur)
	end
end

local function walk(inst, path, rel)
	local name = safe(inst.Name)
	local p = path .. "/" .. name
	local r = rel .. "/" .. name
	local cn = inst.ClassName
	if cn == "Script" or cn == "LocalScript" or cn == "ModuleScript" then
		local ok, src = pcall(function()
			return inst.Source
		end)
		if ok and src then
			local file = outdir .. r .. ".lua"
			local collision = ""
			if seen[p] then
				collisions += 1
				local n = seen[p] + 1
				seen[p] = n
				file = outdir .. r .. "__" .. tostring(n) .. ".lua"
				collision = "duplicate-sanitized-path #" .. tostring(n)
				warn("collision: " .. p .. " kept as " .. file)
			else
				seen[p] = 1
			end
			local parent = file:match("^(.*)/[^/]+$")
			if parent then
				ensureDir(parent)
			end
			fs.writeFile(file, src)
			count += 1
			table.insert(lines, p .. "\t" .. cn .. "\t" .. tostring(#src) .. "\t" .. file .. "\t" .. collision)
		end
	end
	for _, child in inst:GetChildren() do
		walk(child, p, r)
	end
end

for _, child in place:GetChildren() do
	walk(child, "", "")
end

fs.writeFile("scripts_index.tsv", table.concat(lines, "\n"))
print(tostring(count) .. " scripts extracted to " .. outdir .. "/ (" .. tostring(collisions) .. " collisions, none overwritten)")
if collisions > 0 then
	warn("collisions happened - check the collision column of scripts_index.tsv before diffing")
end
