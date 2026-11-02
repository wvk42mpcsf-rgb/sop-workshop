--!strict
-- Admin mode rules (Lead Dev 2026-10-25: "make it so i get everything in this game because im creator or like an admin
-- mode only accessible by me and people i choose"). Pure, so Lune tests can read it; Services/AdminService applies it.
--   * Owners: the place's creator plus Config.Admin.Owners. Only owners can add / remove admins.
--   * Admins: owners plus the saved admin list (added in game with /admin add <name>).
--   * Admin perks are applied at runtime and never written into anyone's save: removing someone from the list
--     removes everything at once, and real players' progress / Shards economy is untouched.
local AdminLogic = {}

export type Lists = {
	creatorId: number, -- game.CreatorId when the creator is a user, else 0
	owners: { number },
	admins: { number },
}

function AdminLogic.isOwner(userId: number, lists: Lists): boolean
	if userId <= 0 then
		return false
	end
	return userId == lists.creatorId or table.find(lists.owners, userId) ~= nil
end

function AdminLogic.isAdmin(userId: number, lists: Lists): boolean
	return AdminLogic.isOwner(userId, lists) or (userId > 0 and table.find(lists.admins, userId) ~= nil)
end

-- "/shards 500" -> "shards", { "500" }. Lower-cases the command, keeps argument case (player names).
function AdminLogic.parse(message: string): (string?, { string })
	local words = {}
	for word in string.gmatch(message, "%S+") do
		table.insert(words, word)
	end
	local head = words[1]
	if not head or string.sub(head, 1, 1) ~= "/" then
		return nil, {}
	end
	table.remove(words, 1)
	return string.lower(string.sub(head, 2)), words
end

-- A whole number of Shards to grant: 1..MaxGrant, or nil for anything else (text, 0, negative, NaN, decimals).
function AdminLogic.shardAmount(text: string?, maxGrant: number): number?
	local n = tonumber(text or "")
	if n == nil or n ~= n or n < 1 or n % 1 ~= 0 then
		return nil
	end
	return math.min(n, maxGrant)
end

-- Every hero id (admins own all heroes for the session).
function AdminLogic.allOwned(heroIds: { string }): { [string]: boolean }
	local owned = {}
	for _, id in heroIds do
		owned[id] = true
	end
	return owned
end

return AdminLogic
