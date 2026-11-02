---
tags: [roblox, starshard-battlegrounds, animation, combat-feel]
type: deliverable
owner: "[[Agents/Claude]]"
created: 2026-10-24
request: "R420 loop (my pick of the next biggest TSB/JJS gap after R410): victim hit reactions + get-up"
status: built and checked in Blender; not imported, uploaded or played in Studio
pairs_with: "[[Claude M1 Animation Set v3 - Neon Impacts 2026-10-24]]"
---
# Hit-reaction and get-up set v1 (2026-10-24)
By Claude, ~2:55–3:20 PM local. In TSB and JJS, **getting hit** looks as good as hitting: the head snaps, the body twists away, and there's a real stumble and a get-up. In Starshard the victim still uses a code-driven `PoseCurveLogic` flinch (`CombatFx.playFlinch`, ~line 380), and after a ragdoll the server just switches the Humanoid to `GettingUp` (`server/Combat/Ragdoll.luau` ~line 64). These 4 clips replace that.

**Files** (`claude-react-v1/`): 4 `.rbxmx` animations and `SSB_React_v1_preview.mp4` (1× then 0.25×). The poses are in the same `.blend` as M1 v3 (frames 600–930), with the toolkit fixed.

| File | Plays when | Length | Joints | Priority | Timed to |
|---|---|---|---|---|---|
| `SSB_React_Light_FromLeft` | landed Light hit, attacker on the victim's left | 0.27 s | upper body + root twist (legs keep walking) | Action2 | `Config.Feel` Flinch.Light: snap 0.04 / hold 0.05 / recover 0.18 |
| `SSB_React_Light_FromRight` | same, from the right (mirror) | 0.27 s | upper body | Action2 | same |
| `SSB_React_Heavy_Stagger` | landed Heavy hit that doesn't ragdoll | 0.41 s | full body (a stumble step back) | Action2 | Flinch.Heavy: 0.05 / 0.08 / 0.28 |
| `SSB_Getup_KneelRise` | the moment a ragdoll ends (Humanoid enters `GettingUp`) | 0.50 s | full body (kneel → push off → stand) | Action3 | `Config.Stun.WakeImmunity` 0.5 s, so the get-up is exactly the immune window |

## Checks (in Blender, every frame)
- **Feet in the floor:** light reactions ≤ 0.02 studs, heavy stagger 0.00, get-up 0.00. The kneel is pinned to the floor, so it doesn't float either.
- **Lengths:** they equal the flinch shapes and wake immunity, so they never outlast the gameplay state they show.
- **Bug fixed:** I found and fixed a bug in my own toolkit, where rebuilding a clip cleared 200 frames and wiped neighbouring clips in the .blend. The exported M1 v3 files were made before that and aren't affected.

## Wiring (CRD, flag OFF until Lead Dev sees it)
- **Light / heavy:** in the `CombatFx` HitFx handler (~line 1246), where `playFlinch(victim, PoseCurveLogic.flinchPose(hitWeight, side), shape)` runs today:
  - If the flag is on and the victim's Animator has the clip loaded, play the matching track instead: `side` → FromLeft or FromRight for Light, and Stagger for Heavy.
  - Hit-stop pauses it with `AdjustSpeed(0)`, like the M1 clips.
  - Keep `playFlinch` as the fallback while the IDs are 0.
- **Get-up:** on the client that owns the character, when `Humanoid.StateChanged` enters `GettingUp` after a ragdoll, play `SSB_Getup_KneelRise` (Action3, fade 0.05). Remote players see it through Animator replication.
- 🔑 **Upload:** needs Lead Dev's or Owner's typed yes in CRD's chat, the same as M1 v3 (one yes line can cover all 10 clips).
