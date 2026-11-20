-- FreeRollsConfig (assistant, Nov 8 2026, SOP Test v827): settings for the Free Rolls panel (InviteRewards server + RewardsView).
-- Owner, Nov 8 11:23 AM: players who join the group AND favorite the game get 10 free rolls every day (both, not just some of the steps).
-- GroupId: paste the game's Roblox group id here (the number in roblox.com/communities/<THIS NUMBER>/name) and republish.
-- 0 = use ShopConfig.GroupId (also 0 today: the game has no group yet). While no group id is set the group step reads
-- "Group coming soon" and the claim stays locked, because BOTH steps are required.
local M = {}
M.GroupId = 0
M.Reward = 10 -- rolls per claim (same amount as before)
-- the like can't be checked by any Roblox API, so it is only asked for, never required
return M
