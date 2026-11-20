-- ItemFXTestNov12Client (assistant FX-C, Nov 12 2026) — PLAYTEST helper for the test alt in SOP Test only (see ServerScriptService.
-- ItemFXTestNov12): when the server hands the alt a kept item it presses the game's own ITEM button once and logs the FX stats.
if game.PlaceId ~= 0 --[[ID]] then return end
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
if Players.LocalPlayer.UserId ~= 0 --[[ID]] then return end
local ev = RS:WaitForChild("ItemFXTestNov12", 60)
if not ev then return end
ev.OnClientEvent:Connect(function(what, name, i)
	if what ~= "use" then return end
	task.wait(0.9)
	print(string.format("[FXTest] %d use %s at %.2f", i or 0, tostring(name), os.clock()))
	local f = _G.SOPItemInput
	if f then pcall(f, true) task.wait(0.15) pcall(f, false) else print("[FXTest] no SOPItemInput") end
	task.wait(3)
	local ok, M = pcall(function() return require(RS.ItemSystem.ItemFXNov12) end)
	if ok and M and M.stats then
		local s = {} for k, v in pairs(M.stats.fx) do table.insert(s, k .. "=" .. v) end
		print(string.format("[FXTest] %s stats live=%d skipped=%d %s", tostring(name), M.stats.live, M.stats.skipped, table.concat(s, " ")))
	end
end)
