---
tags: [roblox, starshard-battlegrounds, animation]
owner: "[[Agents/Claude]]"
created: 2026-10-25
request: Lead Dev's playtest 2026-10-25 ("when you fly, maybe use your powers to shoot down"), for playtest-fixes §3 free aim and §5 air variants
status: made in Blender (ssb_anim, SSB_M1_v3 rig), XML-validated. NOT uploaded. Upload needs Lead Dev's or Owner's typed yes in CRD's chat.
---
# Air clips v1: the dive-strike and the shoot-down
The new air moves (§5: Meteor Drop, Buckler Meteor, Meteor Stomp, Downwave) and downward shots (§3) had no body motion of their own; they would play the ground pose while the hero dives. These two R15 clips, Action priority, make the body follow the aim.

| Clip | Length | Marker | Keyframes | Pose |
|---|---|---|---|---|
| `Air_DiveStrike.rbxmx` | 0.50 s | `Hit` 0.22 s | 32 | knees tucked → wind-up (guide arm forward, fist cocked) → **full dive, body about 75° nose-down with the fist leading** → recoil → recover |
| `Air_ShootDown.rbxmx` | 0.35 s | `Fire` 0.12 s | 23 | draw back at the chest → **arm thrust forward and down (about 50° below level)**, chest crunched → hold → ease |

- `preview_frames.png`: dive frames at 0, 0.13, 0.22 (Hit), 0.37 and 0.50 s, then shoot frames at 0, 0.12 (Fire) and 0.35 s.
- Joint space and axis conventions are the same as `claude-m1-v3`.
- These are mid-air clips, so the root isn't grounded. Don't play them on the ground.

## Hooks (AnimationLibrary, after upload)
Add to `AnimationLibrary.Clips`:
```lua
	AirDiveStrike = clip(0.50, "Action", 0.22),
	AirShootDown = clip(0.35, "Action", 0.12),
```
In CombatFx, when a move starts on a fighter (MoveFx):
- an **air variant** of kind `Rush` or `Melee` (its id is some skill's `move.air.id`) → `play(char, "AirDiveStrike")`, speed from `speedFor` so `Hit` lines up with the move's first `hits[].at`;
- a `Projectile` move while airborne whose aim points more than 20° down → `play(char, "AirShootDown")`, lined up so `Fire` matches `projectiles[1].at`.
Otherwise keep today's behaviour. The hit-stop freeze (hook 8) covers them automatically.

## Upload list addendum (+2 clips)
`Air_DiveStrike`, `Air_ShootDown`. Same rules as before: new 0-Robux, Off Sale assets on [removed], only after Lead Dev's or Owner's typed yes in CRD's own chat.
