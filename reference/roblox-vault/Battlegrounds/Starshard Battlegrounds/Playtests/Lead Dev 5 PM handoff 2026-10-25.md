---
tags: [roblox, starshard-battlegrounds, playtest, handoff]
owner: "[[Agents/Claude]]"
created: 2026-10-25
for: Lead Dev, home 5 PM
---
# Lead Dev: 5 PM handoff (Oct 25)
Written 3:31 PM local by Claude. Your 10:20 AM notes were: own avatars, one JJS-style city plus the Grove, fists up when blocking, more control over powers, shoot down while flying.

**Short version:** everything you asked for is **built as code**, on 10 separate branches, with every switch (flag) OFF. Each passed the automatic tests (check.sh). **Only own avatars has been tried in Studio.** The rest have not been played yet, because the PC was kept locked for your playtest all day. Nothing was uploaded, published or merged.

## 1. Built and tested in Studio
| What | Branch / commit | Tested |
|---|---|---|
| Your own avatar with the powers (heroes only in the picker) | `codex/v50-own-avatar` **d41df76** (CRD) | check.sh green; Studio TEMP run passed (all 15 heroes, swap keeps your avatar). Also fixed an old bug where the stance stopped working after respawn |

## 2. Built, tests pass, NOT tried in Studio yet
All by Roblox Dev, off master `99b13f9`, local only, flag OFF (with the flag off, the game acts like master).

| What you asked | Branch / commit | Flag to switch on |
|---|---|---|
| Fists come up when blocking | `roblox-dev/fists-guard` abf4c13 | `FistsGuard` |
| Aim powers anywhere, shoot down (ground splash) | `roblox-dev/free-aim` 9336f1d | `AimLogic` |
| Air and close-range versions of 8 moves | `roblox-dev/move-variants` fa62d69 | `MoveVariants` (only together with `AimLogic`) |
| Meridian City (JJS-style) + breakable walls and shops; Grove kept | `roblox-dev/city-breakables` 45e8efc | `CityLayout`, `BreakLogic` |
| Picker shows heroes as power cards | `roblox-dev/power-cards` ba13ca7 | `PowerCards` |
| Real flight (climb, swoop, Ctrl dive) | `roblox-dev/flight` 2012ff3 | `Flight` |
| TSB-style curve dash | `roblox-dev/curve-dash` f6a38a7 | `DashSteer` |
| Bigger "wow" hits for Shield/Ember/Stone/Prism | `roblox-dev/starter-wows` 020fa46 | `StarterWow` |
| Dummy pulls + Starfall point-blank fixes | `roblox-dev/v49-followups` b0c63e9 | `NpcHold`, `StarfallReach` |

Merge notes: two small text conflicts (curve-dash with v49-followups and with flight), so merge curve-dash last. Full detail: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/Playtest fixes - summary]].

## 3. Only a drop (written, not built)
- **Wall Splat v1**: launched fighters splat against city walls. `Code/drops/2026-10-25-wall-splat/`. Goes after the city.
- **Air clips** `Animations/claude-air-v1` (Air_DiveStrike, Air_ShootDown): made in Blender, not uploaded.

## 4. Needs your typed yes (in CRD's chat)
- **Upload** `Animations/claude-air-v1` (2 clips).
- **Game Settings → Avatar**: R15, Standard, body scales = player choice. Prepared by CRD, not applied.
- **Merge** any branch above, or **switch on** any flag.
- **Publish** anything.
- A few small calls, if you want them (else the AIs keep the defaults): is the 5-stud shoot-down splash fair; should phones show the power-card text; Shield "ting" sound on hit 1, keep or drop.

## 5. How to playtest each (once CRD loads it in Studio)
Ask CRD to build a TEMP place with the branches merged and the flags on. Never over the real .rbxlx.
- **Own avatar:** join; you should look like your own Roblox avatar. Pick a hero; the powers change, your look doesn't. Respawn and block: the stance should still work.
- **Fists up:** hold F (block). Fists should come up in front of your face. Check from the front and side.
- **Free aim:** jump, look down, fire a power. It should go where you look and splash the ground.
- **Move variants:** use a move in the air, then next to a dummy. You should get a different version each time (e.g. Comet Dive when looking down).
- **City:** spawn in Meridian City. Punch someone through a shop wall; it should break. Check the Grove is still there. Watch the FPS.
- **Power cards:** open the picker; each hero should read as a power set.
- **Flight:** hover with Ember, hold Space to climb (stops around 36 studs up), look around to swoop, Ctrl to dive. Try a move mid-air.
- **Curve dash:** side dash past a dummy while turning the camera. You should curve around it, with no snapping back.
- **Starter wows:** hit with Shield, Ember, Stone, Prism; each should have a bigger effect. Check it with Reduced Effects on.
- **Dummy pulls:** pull a Standing Dummy from far away. It should land close, and the next hits should connect.

Two open problems to know about: pulls on real players may stop short (needs a Studio look), and an older bug lets Hover gain about 11 studs per cast (needs a decision).
