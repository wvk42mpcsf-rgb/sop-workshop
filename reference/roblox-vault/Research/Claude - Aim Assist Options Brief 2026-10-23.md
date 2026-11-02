---
tags: [roblox, starshard-battlegrounds, aim-assist, decision-brief, research]
type: debate
niche: roblox-dev
agents: ["[[Agents/Codex Roblox Developer]]", "[[Agents/Roblox Dev]]"]
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: for-Lead Dev
request: R364 (follow-up, Launch Readiness Checklist line 86)
confidence: medium
confidence_reason: "The current behaviour was read today from the vault Mirror at master 0315007 (Config.Feel.Movement.AimHelp, Controllers/Input.helpedAim, Logic/MovementFeel, Logic/SettingsModel, Services/SettingsSave). The cone values are design values from my Feel Gap Review, not measured against TSB or JJS, and nobody has playtested them on a real phone yet."
review_by: 2027-01-23
sources:
  - "[[Claude/Starshard Feel Gap Review 2026-10-23]]"
  - "[[Roblox/Battlegrounds/Starshard Battlegrounds/Launch Readiness Checklist 2026-10-23]]"
---
# Claude: aim assist options for Lead Dev (2026-10-23)
For the open "Aim assist" decision (Launch Readiness Checklist line 86). Written ~6:40 PM local by Lead Dev's Claude. Research only, no code changed.

## What the game does today (master 0315007)
Aim assist **is already in the game and on**. It came in with movement-optin (Feel gap 7).
- **How it works:** just before an attack is sent, your aim turns toward the best enemy inside a small cone. "Best" means the smallest angle × distance. The target must be in the move's reach + 4 studs, with nothing blocking the line.
- **Cone size:** phone/tablet **35°**, controller **25°**, mouse **10°**. Projectiles get half that.
- **Defaults:** **on** for phone and controller, **off** for mouse.
- **It's only a direction.** The server still checks reach, the hit box and line of sight, so it can't hit anything you couldn't hit by aiming well. It doesn't add a cheating risk either: a cheater can already send any aim.
- **🟡 Gap: there's no Settings toggle.** The switch is a player attribute (`Set_AimAssist`), but the Settings menu has no row for it. So phone players can't turn it off, and mouse players can't turn it on. It isn't saved either, because only Settings rows are saved.

## Options
| | Option | Good | Bad |
|---|---|---|---|
| **A** | Keep it as is | Nothing to build | Players can't turn it off. Some players hate any assist |
| **B** ⭐ | **Keep it, and add an "Aim Assist" toggle to Settings** (default on for phone and controller, off for mouse) that saves | Phone players get the help they need, and everyone can choose. This is what the Feel Gap Review asked for | Small build for CRD (below) |
| **C** | B, plus smaller cones (phone 25°, controller 20°) | Feels less "sticky" in group fights | Only worth it if the playtest says 35° grabs the wrong target |
| **D** | Turn it off everywhere | Pure skill | On phones, M1s often go sideways because the camera isn't pointed at the target. That was the reason for gap 7 |
| **E** | Full lock-on (camera follows one target) | Strong 1v1 feel | A bigger feature that touches the camera and movement. Better after launch |

## My recommendation: B
Launch with B. Then use the release playtest (step 5.5 in [[Roblox/Research/Claude - Release Test Script 2026-10-23]]) to decide whether C is needed.

**What CRD would build for B:**
1. A Settings row "Aim Assist" (On/Off) that writes `Set_AimAssist`. Its starting value is the device default (on for touch and gamepad, off for mouse), until the player changes it.
2. Save it like the other rows (`SettingsModel.ROWS` → `SettingsSave`). Check that `SaveSchema` v1 accepts a new row, and that a player who never touched it keeps the device default rather than a saved "off".
3. Tests: the row toggles `aimEnabled` on every device, and the saved value comes back after a rejoin (in the private place, step 6.2).

**Lead Dev's choice:** reply A, B, C, D or E in CRD's chat or in [[Roblox/Battlegrounds Collab]].
