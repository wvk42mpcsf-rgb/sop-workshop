-- Admin mode: who counts as owner / admin, command parsing, and the Shards grant guard.
local AdminLogic = require("../src/shared/Logic/AdminLogic")
local expect = require("./lib/expect")

local lists = { creatorId = [removed], owners = { 111 }, admins = { 222 } }

local cases = {}

cases["the creator and listed owners are owners"] = function()
	expect.truthy(AdminLogic.isOwner([removed], lists), "creator")
	expect.truthy(AdminLogic.isOwner(111, lists), "listed owner")
	expect.truthy(not AdminLogic.isOwner(222, lists), "an admin is not an owner")
end

cases["admins = owners + the admin list; everyone else is not"] = function()
	expect.truthy(AdminLogic.isAdmin([removed], lists), "creator")
	expect.truthy(AdminLogic.isAdmin(222, lists), "listed admin")
	expect.truthy(not AdminLogic.isAdmin(333, lists), "random player")
	expect.truthy(not AdminLogic.isAdmin(0, { creatorId = 0, owners = {}, admins = {} }), "no creator id")
	expect.truthy(not AdminLogic.isAdmin(-1, lists), "guest ids")
end

cases["parse splits the command and keeps argument case"] = function()
	local cmd, args = AdminLogic.parse("/Admin add [removed]")
	expect.equal(cmd, "admin")
	expect.equal(args[1], "add")
	expect.equal(args[2], "[removed]")
	expect.equal((AdminLogic.parse("hello")), nil)
end

cases["shardAmount accepts whole positive numbers, capped"] = function()
	expect.equal(AdminLogic.shardAmount("500", 100000), 500)
	expect.equal(AdminLogic.shardAmount("999999999", 100000), 100000)
	for _, bad in { "0", "-5", "1.5", "abc", "nan", "" } do
		expect.truthy(AdminLogic.shardAmount(bad, 100000) == nil, `"{bad}" should be refused`)
	end
end

cases["allOwned unlocks every listed hero"] = function()
	local owned = AdminLogic.allOwned({ "Shield", "Ember", "Tenfold" })
	expect.truthy(owned.Shield and owned.Ember and owned.Tenfold, "all three")
end

return cases
