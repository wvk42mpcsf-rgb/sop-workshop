-- extract_scripts.luau - export every script source from a .rbxl into a reviewable tree.
-- Run: lune run extract_scripts.luau <place.rbxl> <outdir>
-- File layout mirrors the DataModel hierarchy; names are sanitized ONLY for the
-- filesystem. The index keeps the ORIGINAL unsanitized path plus a duplicate
-- ordinal, so every script has a unique, traceable identity.
--
-- Never-overwrite rule: every output file path is RESERVED before the next script
-- is named. A duplicate "Foo" gets Foo__2.lua only if no real sibling is already
-- named Foo__2; otherwise Foo__3.lua, and so on. Nothing ever overwrites anything.

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")

local inFile, outDir = process.args[1], process.args[2]
if not inFile or not outDir then
	print("usage: lune run extract_scripts.luau <place.rbxl> <outdir>")
	return
end

local game = roblox.deserializePlace(fs.readFile(inFile))

local function isScript(inst)
	return inst:IsA("Script") or inst:IsA("LocalScript") or inst:IsA("ModuleScript")
end

-- file-safe name for one path component (filesystem layout only)
local function san(name)
	name = name:gsub("[^%w%s%-%._]", "_")
	name = name:gsub("%s+", " ")
	name = name:sub(1, 80)
	if name == "" then
		name = "unnamed"
	end
	return name
end

local n = 0
local indexLines = { "datamodel_path\tdup_ordinal\tclass\tbytes\tfile\tnote" }
local reserved = {} -- every concrete output path handed out so far
local origCount = {} -- how many scripts seen per ORIGINAL datamodel path

local function dump(inst)
	if isScript(inst) then
		n = n + 1

		-- original (unsanitized) path, e.g. ServerScriptService/Gull Call
		local origParts = {}
		local node = inst
		while node and node ~= game do
			table.insert(origParts, 1, node.Name)
			node = node.Parent
		end
		local orig = table.concat(origParts, "/")
		origCount[orig] = (origCount[orig] or 0) + 1
		local ord = origCount[orig]

		-- sanitized relative path for the file tree (display names, spaces kept)
		local rel = table.concat(origParts, "/", 1, #origParts - 1)
		if rel ~= "" then
			rel = table.concat((function()
				local t = {}
				for s in rel:gmatch("[^/]+") do
					table.insert(t, san(s))
				end
				return t
			end)(), "/")
		end
		local base = san(origParts[#origParts])

		-- reserve a unique output path; never clobber a real sibling or an earlier dump
		local file
		local suffix = 1
		while true do
			local name = (suffix == 1) and (base .. ".lua") or (base .. "__" .. suffix .. ".lua")
			file = (rel == "" and name) or (rel .. "/" .. name)
			if not reserved[file] then
				reserved[file] = true
				break
			end
			suffix += 1
		end
		local natural = (rel == "" and (base .. ".lua")) or (rel .. "/" .. base .. ".lua")
		local note = ""
		if ord > 1 then
			note = "duplicate path #" .. ord
		end
		if file ~= natural then
			note = (note ~= "" and (note .. "; ") or "") .. "renamed to avoid overwrite"
		end

		-- mkdir -p the parent
		local parent = file:match("^(.*)/[^/]*$")
		local acc = outDir
		for seg in (parent or ""):gmatch("[^/]+") do
			acc = acc .. "/" .. seg
			if not fs.isDir(acc) then
				fs.writeDir(acc)
			end
		end
		fs.writeFile(outDir .. "/" .. file, inst.Source or "")
		table.insert(
			indexLines,
			table.concat({ orig, tostring(ord), inst.ClassName, tostring(#(inst.Source or "")), file, note }, "\t")
		)
	end
	for _, child in inst:GetChildren() do
		dump(child)
	end
end

dump(game)
fs.writeFile(outDir .. "/scripts_index.tsv", table.concat(indexLines, "\n"))
print(n .. " scripts extracted -> " .. outDir .. " (index: scripts_index.tsv)")
