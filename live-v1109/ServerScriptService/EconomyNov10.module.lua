-- EconomyNov10 (ModuleScript, assistant, Nov 10 2026, task c50d45ee): THE one place for every ROUND cash number.
-- the owner 3:29-3:30 PM Nov 10: "50 for a player KO, 50 for a bot too + 100 cash for 1st place etc, add onto it, make it all better"
-- + "a fully good economy system ... the numbers should correlate to each other and look pretty, like even numbers".
-- Switch: ReplicatedStorage.EconomyNov10 (BoolValue). false = the v1000 economy exactly (KO 50 with no time limit, win 100, nothing else).
-- Ladder (all multiples of 5, each step the one above halved):  1st 100  >  2nd 50 (= one KO)  >  3rd 25  >  play 10.
-- Read by CoinHandler (KO), SOPEconomyNov10Server (placements / play / draw) and DailyQuestManager (quest text).
-- Nothing here touches odds, pity, prices, Robux, passes, the Battle Pass or saved data keys; cash goes through ServerUtil:addCoins
-- (leaderstats.Coins, saved by DataManager exactly like every other cash reward).
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local M = {}
M.KO = 50               -- knock someone off, a player OR a bot (same as before)
M.KO_WINDOW = 15        -- KO cash only if your hit landed in the last 15 s before they went out (before: any time in that life)
M.FIRST = 100           -- 1st place: paid by RoundSystem (unchanged, not doubled); here only for the breakdown
M.SECOND = 50           -- NEW 2nd place (the last one knocked out before the winner)
M.THIRD = 25            -- NEW 3rd place
M.DRAW = 50             -- NEW draw (2+ still standing when the round ends): each real player standing gets the 2nd-place cash, no 1st
M.DRAW_MIN_SECONDS = 90 -- a real draw needs the full water rise; a round that stopped earlier (crash / safety stop) pays no draw cash
M.PLAY = 10             -- NEW: everyone who played the round, so nobody earns 0
M.PLAY_MIN_MOVE = 10    -- ...played = in the round at GO!, not AFK, and moved 10+ studs or got hit or knocked someone off
M.ROUND_TO = 5          -- Double Coins x2 / VIP x1.5 on the NEW rewards round to the nearest 5 (VIP 3rd = 40, not 37)
M.QUEST_ELIM_DESC = "Knock off 3 players or bots" -- the daily quest text (bots always counted; the old text said "players")

function M.on()
	local b = RS:FindFirstChild("EconomyNov10")
	return b ~= nil and b:IsA("BoolValue") and b.Value == true
end

-- the game's pass math (CoinHandler / RoundSystem: x2 Double Coins, then x1.5 VIP), rounded to the nearest 5
function M.passCash(player, base)
	local n = base
	if player:GetAttribute("Pass_DoubleCoins") then n *= 2 end
	if player:GetAttribute("Pass_VIPPass") then n *= 1.5 end
	return math.floor(n / M.ROUND_TO + 0.5) * M.ROUND_TO
end

-- exactly what RoundSystem pays the winner (for the breakdown line only; RoundSystem pays it)
function M.winCash(player)
	local n = M.FIRST
	if player:GetAttribute("Pass_DoubleCoins") then n *= 2 end
	if player:GetAttribute("Pass_VIPPass") then n = math.floor(n * 1.5) end
	return n
end

-- this round's cash, part by part, published as the player attribute RoundCashParts ("2ND 50|KO 100|PLAY 10", not saved)
-- for the end-of-round results card. Display only.
local ORDER = { "WIN", "2ND", "3RD", "DRAW", "KO", "PLAY" }
local parts = {}
function M.resetParts(player)
	parts[player] = nil
	if player:GetAttribute("RoundCashParts") ~= nil then player:SetAttribute("RoundCashParts", nil) end
end
function M.addPart(player, key, amount)
	if typeof(player) ~= "Instance" or not player:IsA("Player") or (amount or 0) <= 0 then return end
	local t = parts[player]
	if not t then t = {} parts[player] = t end
	t[key] = (t[key] or 0) + amount
	local out = {}
	for _, k in ipairs(ORDER) do if t[k] then table.insert(out, k .. " " .. t[k]) end end
	player:SetAttribute("RoundCashParts", table.concat(out, "|"))
end
function M.getParts(player) return parts[player] end
Players.PlayerRemoving:Connect(function(p) parts[p] = nil end)

return M
