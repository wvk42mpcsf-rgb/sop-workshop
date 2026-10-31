-- READ-ONLY EXPORT of Survive On Pillars (SOP Test) live v564, 2026-10-30.
-- Instance: ServerScriptService.SOPCosmeticToggles (Script). Editing this file changes nothing in the game.
-- Owner names, user ids and redeem codes are redacted; everything else is the real source.

-- SOPCosmeticToggles (Tab, SOP Test v317, Oct 18 2026, overnight). SERVER, LOOKS ONLY. One switch per cosmetic added on
-- the night of Oct 17-18, so any of them can be turned off without touching code or republishing an old backup:
--   ReplicatedStorage attribute  SOP_CalmWater  (v313 calmer water)      false = the v312 water (stronger foam/splash/waves,
--                                                                        full-screen rise blur + red flash) comes back
--   ReplicatedStorage attribute  SOP_SeaLife    (v314 seagulls + fish)    false = no gulls, no leaping fish
--   ReplicatedStorage attribute  SOP_AfterFlood (v315 rainbow)            false = no rainbow after a flooded round
-- All three are true in the place. In Studio: click ReplicatedStorage, untick the attribute in Properties, publish.
-- How: when the server starts (before anyone joins) SeaLife / AfterFlood just get Disabled, and CalmWater=false puts the
-- v312 copies kept in ServerStorage.SOPv313_Removed back in place of the v313 water scripts (the v313 ones are moved to
-- ServerStorage.SOPToggledOff, never deleted). Players get their copies of these scripts when they join, so a switch
-- flipped in a running server applies from the next server. Nothing here touches gameplay, data, rise or drowning.
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")

local function on(attr) return RS:GetAttribute(attr) ~= false end -- missing = on (as shipped)

local parked = nil
local function park(inst)
	if not parked then
		parked = SS:FindFirstChild("SOPToggledOff")
		if not parked then parked = Instance.new("Folder") parked.Name = "SOPToggledOff" parked.Parent = SS end
	end
	inst.Parent = parked
end

local function resolve(full) -- "StarterPlayer.StarterPlayerScripts.WaterFX" -> parent instance, short name
	local parts = string.split(full, ".")
	local ok, cur = pcall(function() return game:GetService(parts[1]) end)
	if not ok or not cur then return nil end
	for i = 2, #parts - 1 do
		cur = cur:FindFirstChild(parts[i])
		if not cur then return nil end
	end
	return cur, parts[#parts]
end

local report = {}
for _, n in ipairs({ "SOPSeaLife", "SOPAfterFlood" }) do
	if not on("SOP_" .. string.sub(n, 4)) then
		local s = game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild(n)
		if s and s:IsA("LocalScript") then s.Disabled = true table.insert(report, n .. " off") end
	end
end

if not on("SOP_CalmWater") then
	local kept = SS:FindFirstChild("SOPv313_Removed")
	if kept then
		for _, old in ipairs(kept:GetChildren()) do
			if old:IsA("LuaSourceContainer") then
				local parent, short = resolve(old.Name)
				local cur = parent and parent:FindFirstChild(short)
				if cur and cur.ClassName == old.ClassName then
					local back = old:Clone()
					back.Name = short
					if back:IsA("LocalScript") or back:IsA("Script") then back.Disabled = cur.Disabled end
					for _, ch in ipairs(cur:GetChildren()) do ch:Clone().Parent = back end -- (sounds / values the script carried)
					park(cur)
					back.Parent = parent
					table.insert(report, short .. " -> v312")
				end
			end
		end
	end
end

RS:SetAttribute("SOP_TogglesApplied", #report > 0 and table.concat(report, ", ") or "all on")
if #report > 0 then print("[SOP] cosmetic switches: " .. table.concat(report, ", ")) end
