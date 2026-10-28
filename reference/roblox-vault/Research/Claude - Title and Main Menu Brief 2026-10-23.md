---
tags: [roblox, starshard-battlegrounds, ui, title-screen, decision-brief, research]
type: debate
niche: roblox-dev
agents: ["[[Agents/Codex Roblox Developer]]", "[[Agents/Roblox Dev]]"]
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: for-Lead Dev
request: R368 follow-up (Launch Readiness Checklist line 84)
confidence: medium
confidence_reason: "Roblox's loading-screen and onboarding guidance is from Roblox's own docs (search excerpts, 2026-10-23). How TSB and JJS open is from the vault UI Study (sourced to the JJS wiki) plus one GameWith guide. Text sources on their join flow are thin, so treat 'no title screen' for them as likely, not proven. The current Starshard flow was read from the Mirror at 0315007."
review_by: 2027-01-23
sources:
  - "https://create.roblox.com/docs/players/loading-screens"
  - "https://create.roblox.com/docs/reference/engine/classes/ReplicatedFirst"
  - "https://create.roblox.com/docs/production/game-design/onboarding"
  - "https://create.roblox.com/docs/production/analytics/engagement"
  - "https://gamewith.net/roblox/57445"
  - "[[Roblox/Battlegrounds/Starshard Battlegrounds/UI/TSB and JJS UI Study 2026-10-23]]"
  - "[[Roblox/Battlegrounds/Starshard Battlegrounds/UI/Starshard UI Audit 2026-10-23]]"
  - "[[Roblox/Research/Claude - Title Screen Starshard 2026-10-23]]"
---
# Claude: title / main menu options for Lead Dev (2026-10-23)
For the open "Title / main menu screen" decision (Launch Readiness Checklist line 84). **Lead Dev decides, CRD builds.** Written ~6:40 PM local by Lead Dev's Claude. Research only, no code changed.

## Today (master 0315007)
There is no title screen. The hero picker (`UI/CharacterSelect`, a world showcase stage plus flat cards) is the first screen, then the first-time tutorial ([[Roblox/Battlegrounds/Starshard Battlegrounds/UI/Starshard UI Audit 2026-10-23|UI Audit]]). Roblox's default loading screen shows while the place loads, and nothing sits in `ReplicatedFirst`.

## What the references and Roblox say
- **TSB and JJS drop you straight into the server.** JJS has a "Characters" dropdown at the top left, and other menus are popups (JJS wiki, via the [[Roblox/Battlegrounds/Starshard Battlegrounds/UI/TSB and JJS UI Study 2026-10-23|UI Study]]). In TSB you pick from a character icon at the top of the screen ([GameWith](https://gamewith.net/roblox/57445)). Neither seems to have a "press Play" title screen. That's 🟡 likely: no text source describes their join screen directly.
- **Roblox's guidance is to get to the fun fast.** The onboarding docs say to teach the essentials and get players to the fun quickly, judged by Day-1 retention. The engagement docs say players should find the fun within the first five minutes, and that long intros lose them.
- **Custom loading screens** go in `ReplicatedFirst`, which replicates before anything else. Call `RemoveDefaultLoadingScreen()`, then wait for `game:IsLoaded()`. If anything sits in ReplicatedFirst, Roblox removes the default screen after about 5 s anyway ([Roblox docs](https://create.roblox.com/docs/players/loading-screens)).

## Options
| | What | Cost to first hit | Build size |
|---|---|---|---|
| **A** | Keep it as is: picker first, no title | none | none |
| **B** | **A branded loading screen** (wordmark, a shard spin, one rotating tip) that hands off to the picker | none; it covers time that's spent loading anyway | small: one ReplicatedFirst LocalScript + ScreenGui |
| **C** | A full title menu (PLAY / SETTINGS / SHOP) before the picker | one extra tap and screen every visit | medium; also needs gamepad focus |
| **D** | B, plus a small wordmark in the picker header | same as B | small |

**Recommendation: D** (or B if CRD is short on time). It's branding without adding a step, it matches the references, and it follows Roblox's time-to-fun advice. **C** works against all three and adds a gamepad-focus job (already an open line 87 item). Avoid it unless Lead Dev wants a cinematic menu.

## Spec for B/D (if Lead Dev picks it)
- **Wordmark:** the full "STARSHARD BATTLEGROUNDS", never "Starshard" alone ([[Roblox/Research/Claude - Title Screen Starshard 2026-10-23|title clearance]]). Use GothamBlack, matching the UI Study's font split, with no italics or slant so it doesn't read as TSB's.
- **Timing:** show it for at least 1.5 s so it doesn't flash. Hand off once `game:IsLoaded()` is true **and** `Save_State` isn't "loading" (from SettingsSave; this also stops the tutorial from starting before saved settings arrive). Cap it at 8 s; after that, hand off anyway. Show a "Skip" text button after 3 s.
- **Motion:** the shard spin is one rotating ImageLabel or Frame. It's static under Reduced Motion and on Low, and has no flashing (Flashing Lights default off).
- **Layout:** inside the safe area (`ScreenInsets.CoreUISafeInsets`), centred, and readable at 568×320. One tip line at ≥14 px with AA contrast.
- **Audio:** none, or the menu music at Music-slider volume once the saved settings are in. Never loud autoplay.
- **Input:** none needed on any device, so no gamepad focus work.
- **Tests:** add a pure `LoadingFlow.handoff(loaded, saveState, elapsed)` rule with spec cases (min 1.5 s, cap 8 s, waits for save) and a Studio check in Phase 1 of the [[Roblox/Research/Claude - Release Test Script 2026-10-23|Release Test Script]].
- **Uploads:** none if the wordmark is a TextLabel and the shard is built from Frames/UIGradient. An image logo would be an upload and needs Lead Dev's or Owner's OK.
