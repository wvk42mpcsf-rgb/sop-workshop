-- Author: Lead Dev's Codex. Actual server selection + geometric fake World controls. UNRUN.
local Boot = require("./harness/Boot")
-- CRD port fixture fix: FloorMaterial is engine-owned (read-only to scripts), so fake it as the harness.
local Inst = require("./harness/Instance")
local roblox = require("@lune/roblox")
local v, CFrame, Enum = Boot.v, roblox.CFrame, roblox.Enum
local FORWARD = v(0, 0, -1)
local cases = {}

local function setup(world, enabled, y)
	local s = Boot.server(world)
	s.Config.Feel.AirborneReconcile.Enabled = enabled
	local f = Boot.dummy(s, "Stone", v(0, y, 0), FORWARD)
	f.humanoid.RigType = Enum.HumanoidRigType.R15
	f.humanoid.HipHeight = 2
	f.humanoid.MaxSlopeAngle = 45
	f.root.CollisionGroup = "Default"
	f.state.chainIndex = #f.hero.m1.chain
	f.state.lastM1End = world.now
	return s, f
end

local function press(s, f, jump, expected)
	assert(s.CombatService.requestMove(f, 0, FORWARD, jump), "request must remain legal")
	assert(f.state.currentMove == expected.id, `expected {expected.id}, got {f.state.currentMove}`)
	s.world.assertClean("R439 selection")
end

cases["R439 OFF retains stale grounded FloorMaterial selection above floor"] = function(world)
	local s, f = setup(world, false, 8)
	Inst.rawSet(f.humanoid, "FloorMaterial", Enum.Material.Plastic)
	press(s, f, false, f.hero.m1.chain[#f.hero.m1.chain])
end

cases["R439 ON absence of support selects slam despite stale grounded FloorMaterial"] = function(world)
	local s, f = setup(world, true, 8)
	Inst.rawSet(f.humanoid, "FloorMaterial", Enum.Material.Plastic)
	press(s, f, false, f.hero.m1.slam)
end

cases["R439 ON support rejects stale Air and selects grounded finisher"] = function(world)
	local s, f = setup(world, true, 3)
	Inst.rawSet(f.humanoid, "FloorMaterial", Enum.Material.Air)
	press(s, f, false, f.hero.m1.chain[#f.hero.m1.chain])
end

cases["R439 ON support plus jump-held selects launcher"] = function(world)
	local s, f = setup(world, true, 3)
	Inst.rawSet(f.humanoid, "FloorMaterial", Enum.Material.Air)
	press(s, f, true, f.hero.m1.launcher)
end

cases["R439 ON authoritative Hover beats support and jump-held"] = function(world)
	local s, f = setup(world, true, 3)
	s.FighterState.addStatus(f.state, { kind = "Hover", duration = 2 }, world.now)
	press(s, f, true, f.hero.m1.slam)
end

cases["R439 ON early chain unchanged above floor"] = function(world)
	local s, f = setup(world, true, 8)
	f.state.chainIndex = 1
	press(s, f, true, f.hero.m1.chain[1])
end

cases["R439 ON untrusted player teleport cannot obtain airborne selection"] = function(world)
	local s = Boot.server(world)
	s.Config.Feel.AirborneReconcile.Enabled = true
	local _, f = Boot.player(s, "TestA", 1001, nil, v(0, 3, 0), FORWARD)
	f.humanoid.RigType = Enum.HumanoidRigType.R15
	f.humanoid.MaxSlopeAngle = 45
	f.root.CollisionGroup = "Default"
	Inst.rawSet(f.humanoid, "FloorMaterial", Enum.Material.Plastic)
	f.state.chainIndex = #f.hero.m1.chain
	f.state.lastM1End = world.now
	f.model:PivotTo(CFrame.new(0, 103, 0)) -- deliberately bypass sanctioned placement, no frame to legalize it
	assert(s.Fighter.trustedPosition(f, world.now).Y < 10, "guard must reject spoofed height")
	press(s, f, false, f.hero.m1.chain[#f.hero.m1.chain])
end

cases["R439 ON unsupported rig falls back without a guessed height"] = function(world)
	local s, f = setup(world, true, 8)
	f.humanoid.RigType = Enum.HumanoidRigType.R6
	Inst.rawSet(f.humanoid, "FloorMaterial", Enum.Material.Plastic)
	press(s, f, false, f.hero.m1.chain[#f.hero.m1.chain])
end

cases["R439 probe honors contact tolerance and rejects distant support"] = function(world)
	local s, f = setup(world, true, 3.14)
	local probe = world.require("ServerScriptService.Server.Combat.Airborne")
	local function sample(y)
		return probe.sample(
			world.workspace,
			f.model,
			f.humanoid,
			f.root,
			v(0, y, 0),
			{ f.model },
			s.Config.Feel.AirborneReconcile
		)
	end
	assert(sample(3.14) == false, "0.15 stud tolerance supports near-ground root")
	assert(sample(3.17) == true, "outside tolerance has no support")
	assert(sample(8) == true, "apex needs no vertical velocity test")
end

cases["R439 probe ignores noncolliding decorations and registered character support"] = function(world)
	local s, f = setup(world, true, 8)
	local decor = world.part(v(10, 0.5, 10), CFrame.new(0, 5, 0), "VisualOnly")
	decor.CanCollide = false
	local other = Boot.dummy(s, "Stone", v(0, 5, 0), FORWARD)
	local probe = world.require("ServerScriptService.Server.Combat.Airborne")
	assert(
		probe.sample(
			world.workspace,
			f.model,
			f.humanoid,
			f.root,
			f.root.Position,
			{ f.model, other.model },
			s.Config.Feel.AirborneReconcile
		) == true,
		"neither VFX nor another fighter is world support"
	)
end

return cases
