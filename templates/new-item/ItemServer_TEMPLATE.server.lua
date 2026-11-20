-- MyItemsNov13Server (TEMPLATE): a Script in ServerScriptService. Pattern copied from PillarItemsNov12Server (see live-v1109/).
-- The use arrives through the shared lab-item system: Lab.HANDLERS[def.lab.mech](char, root, def, a, knocker, ownerId, player, tool, isBot)
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local CombatUtil = require(SSS:WaitForChild("CombatUtil"))

-- 1) switch: false = this file does nothing
local sw = RS:FindFirstChild("MyItemsNov13")
if not sw then sw = Instance.new("BoolValue") sw.Name = "MyItemsNov13" sw.Value = true sw.Parent = RS end
local function on() return sw.Value == true end

-- 2) FX event to clients (client plays VFX/SFX when the SERVER says the hit happened)
local fxEv = RS:FindFirstChild("N13ItemsFX") or Instance.new("RemoteEvent")
fxEv.Name = "N13ItemsFX" fxEv.Parent = RS
local function fxAll(...) fxEv:FireAllClients(...) end

-- 3) wait for the shared systems
local Lab, N9
for _ = 1, 900 do
	Lab, N9 = _G.SOPLabItems, _G.SOPItemsNov9
	if Lab and Lab.HANDLERS and Lab.consume and Lab.setCd and N9 and N9.hit then break end
	task.wait(0.1)
end
if not (Lab and N9) then warn("[N13] item systems missing") return end

local function isUse(a) return a.phase == "release" or a.phase == "swing" or a.phase == "use" end

-- 4) the handler: name must match def.lab.mech
local Hn = {}
function Hn.n13_myitem(char, root, def, a, knocker, ownerId, player, tool, isBot)
	if not on() then return false end
	if not isUse(a) or Lab.onCd(char, def.id) then return false end
	-- spend one use + start the cooldown (same as spend() in PillarItemsNov12Server)
	Lab.setCd(char, def.id, def.lab.cooldown or def.cooldown or 0.8, player)
	Lab.consume(tool, def, 0.4)
	local L = def.lab
	local hits = 0
	for _, e in ipairs(CombatUtil.inRadius(root.Position, char, L.radius)) do
		local v = e.root.Position - root.Position
		local dir = Vector3.new(v.X, 0, v.Z)
		dir = dir.Magnitude > 0.05 and dir.Unit or root.CFrame.LookVector
		-- N9.hit = Shield check + push through ItemHandler.pushItem (adds %, scales with %) + FX event
		if N9.hit(e, dir, L.power, L.lift, knocker, ownerId, def.id, "blast") then hits += 1 end
	end
	fxAll("n13use", def.id, char, root.Position, hits)
	return true
end
for k, fn in pairs(Hn) do
	Lab.HANDLERS[k] = function(...)
		local ok, res = pcall(fn, ...)
		if not ok then warn("[N13] " .. k .. ": " .. tostring(res)) return false end
		return res
	end
end
print("[N13] ready")
