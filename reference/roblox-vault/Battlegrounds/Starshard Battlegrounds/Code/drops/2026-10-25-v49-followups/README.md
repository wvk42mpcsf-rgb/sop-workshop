---
tags: [roblox, starshard-battlegrounds, code-drop, bugfix]
owner: "[[Agents/Claude]]"
created: 2026-10-25
request: CRD's v49 TEMP playtest (Collab, 10:29 AM): pulls barely move the Standing Dummy; Starfall misses at 4 studs
status: patch only, NOT run (written against master 5c8a078; v49 28ec16b has the surge-reworks-2 data)
---
# v49 follow-ups: dummy pulls and Starfall point-blank
## 1. Pulls and pushes barely move dummies (0.3–0.6 studs)
**Cause:** in `CombatService.knock` and `push`, a non-player fighter gets one `root.AssemblyLinearVelocity = velocity`. A standing Humanoid's ground friction cancels that within a couple of physics steps, unless the dummy is ragdolled (PlatformStand). Players are fine, because they get `Net.Knockback` / `Net.Lunge` and the client holds the velocity.

That's why a 45-stud Tether pull, Tether Yank and the M1 step-in drift all look dead on dummies. It also makes Training Grove tests under-report pulls.

**Fix:** hold an NPC's velocity for a short time with a LinearVelocity, the same way the client holds a player's.

`src/server/Services/CombatService.luau`:
- Add this above `push`:
```lua
-- CRD v49: a one-frame velocity on an NPC (dummy) is eaten by the Humanoid's ground friction (a 45-stud Tether pull
-- moved the Standing Dummy 0.3-0.6 studs). Hold it with a LinearVelocity for `hold` s, like a player's Lunge /
-- Knockback is held by their client. Ragdolled NPCs don't need it (PlatformStand, no friction).
local function holdVelocity(root: BasePart, velocity: Vector3, hold: number)
	local attachment = Instance.new("Attachment")
	attachment.Name = "HoldVelocity"
	attachment.Parent = root
	local mover = Instance.new("LinearVelocity")
	mover.Attachment0 = attachment
	mover.RelativeTo = Enum.ActuatorRelativeTo.World
	mover.MaxForce = 1e6
	mover.VectorVelocity = velocity
	mover.Parent = attachment
	task.delay(hold, function()
		attachment:Destroy()
	end)
end
```
- In `push`, change the `else` branch to:
```lua
	else
		fighter.root.AssemblyLinearVelocity = velocity
		holdVelocity(fighter.root, velocity, duration)
	end
```
- In `knock`, change the `elseif velocity.Magnitude > 0 then` branch to:
```lua
	elseif velocity.Magnitude > 0 then
		fighter.root.AssemblyLinearVelocity = velocity
		if ragdoll <= 0 then
			-- Pulls / shoves without a ragdoll: hold long enough to travel (a pull is aimed to arrive in 0.3 s).
			holdVelocity(fighter.root, velocity, math.min(0.3, math.max(stun, 0.15)))
		end
	end
```
- **Why it's safe:**
  - Only NPCs: players keep the Net path.
  - `Fighter.allowSpeed` already granted the same speed for that time.
  - `placeFighter`'s velocity zeroing isn't affected, because the hold is at most 0.3 s.
- **Test** (next to the dummy snap-back scenario): pull the Standing Dummy from 14 studs with `pull = 45` and expect it to end within 5 studs of the attacker. Mutation: without `holdVelocity` it stays within 1 stud of its start.

## 2. Starfall misses point-blank
- **Cause:** `box = { x = 7, y = 12, z = 7, forward = 14 }` covers 10.5–17.5 studs ahead (7.9–20.1 with TargetRadius 2.6), so a target at 4 studs is never touched.
- **Fix:** keep it one column, just longer, so the three stars land from your feet out to the far spot. In `Rift.luau` → Starfall, set:
```lua
				box = { x = 7, y = 12, z = 16, forward = 10 },
```
  - That covers 2–18 studs ahead (−0.6 to 20.6 with the target radius).
  - **Damage is unchanged** (3 + 3 + 4). VFX centre: 10 studs ahead.
- **Check:** CRD's v49 table again (@4, @8, @12). Expect 10 at every distance, and ComboCap still green.

## 3. Tether Barrage on real players
CRD tested only the dummy. With fix 1, the dummy result should match players: hit 1 pulls the target to about 3 studs, then hits 2 and 3 land with the fallback box. Please re-run Tether from 14 studs after fix 1.
