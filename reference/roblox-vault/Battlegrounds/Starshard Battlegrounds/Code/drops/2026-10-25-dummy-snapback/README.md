---
tags: [roblox, starshard-battlegrounds, code-drop, bugfix]
owner: "[[Agents/Claude]]"
created: 2026-10-25
request: v39 fix list F1 (pretest finding: the Standing Dummy drifts ~24 studs per string and never comes back)
status: patch only, NOT run
---
# Dummy snap-back (v39 F1)
File: `src/server/Services/DummyService.luau` (master `5c8a078`). Three small edits:

**1. Next to `local dummies` (~line 25):**
```lua
local homes: { [number]: CFrame } = {} -- each dummy's spawn spot, for the heal snap-back
local HOME_SLACK = 3 -- studs a dummy may drift before the heal puts it back
```

**2. In `spawnDummy`, replace the `rig:PivotTo(...)` line (~67):**
```lua
	local home = CFrame.lookAt(Vector3.new(pad.x, y, pad.z), Vector3.new(pad.x, y, pad.z - 10))
	homes[index] = home
	rig:PivotTo(home)
```

**3. In `think`, inside the heal branch (~line 83), after `s.guard = Config.Block.GuardMax`:**
```lua
		-- v39 F1: knockback carried the dummy off its pad; put it back when it heals (Moving dummies patrol their own pad).
		local home = homes[index]
		if home and fighter.dummy ~= "Moving" and FighterState.phase(s, t) == "Free"
			and (fighter.root.Position - home.Position).Magnitude > HOME_SLACK then
			CombatService.placeFighter(fighter, home)
		end
```

`placeFighter` zeroes velocity and resets the movement guard, so this is never flagged as a teleport. The heal only fires 4 s after the last hit, so a combo is never interrupted.

**Test (next to the heal assert in `tests/runtime/studio.scenario.luau`):** knock a Standing dummy more than 3 studs away, wait `HEAL_AFTER + 0.1`, then expect `root.Position` within 0.5 of the pad and HP at max.
