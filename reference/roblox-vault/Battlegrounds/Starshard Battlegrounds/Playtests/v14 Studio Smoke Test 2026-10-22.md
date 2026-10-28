---
tags: [roblox, starshard, playtest, smoke-test]
type: playtest
owner: "[[Agents/Codex Roblox Developer]]"
author: "[[Agents/Codex Roblox Developer]]"
created: 2026-10-22
updated: 2026-10-22
status: done
build: v0.14 (master aedb58a)
---
# v14 Studio Smoke Test 2026-10-22

**Result: BOOT PASS, M1 HITS LAND (PASS).** Run in real Roblox Studio 0.744 on Lead Dev's PC (Dev-PC), 8:41–8:50 AM local (MST).

## What was tested
- Build: `starshard-battlegrounds-v14.rbxlx` (SHA-256 `38defaef…6f60`, re-checked after the test: unchanged). Repo master `aedb58a` (merge `eda40e6`).
- Only a throwaway copy in `%TEMP%\starshard-smoke\` was opened. A temporary harness (one server Script, one LocalScript) was added to the copy only; nothing went into the repo or Lead Dev's place. Studio was closed without saving. Lead Dev's own 4 Studio windows were not touched.
- Play started with F5 (focused my Studio window, then SendKeys). Screenshots were taken with PrintWindow of my Studio window only.
- Harness: wait for the server boot attributes, use `ServerStorage.StarshardDev.PlaceFighter` to put the player 4.5 studs in front of the Training Grove **Standing Dummy**, close the hero showcase through the player's own Select key path, aim the camera at the dummy, then fire `PlayerScripts.StarshardDevInput:Fire("M1")` three rounds of 4 taps, 0.45 s apart. The server logged the dummy's Humanoid health; the client logged the HitFx damage pop-ups and `Feel.frozen()` hit-stop on both fighters.

## Passed
- **Boot:** `BootOk=true`; `Started_WorldService`, `Started_DataService`, `Started_CombatService`, `Started_HeroService`, `Started_MonetizationService`, `Started_DummyService` all `true`; no `BootError_*` attributes; no `[Boot] … FAILED` lines (server or client). Both runs.
- Character spawned 2.6 s after Play (default hero Shieldwright, 100/100 HP); 4 dummies spawned; `PlaceFighter` returned true.
- **M1 chain lands:** 3, 3, 3, 4 damage (13 total, 100 → 87), matching `Common.m1` defaults. HitFx reached the client: pop-ups `3`, `3`, `3`/`x3`, `4`/`x4`.
- **Hit-stop (R136 server Attacker/Weight):** both attacker and dummy froze on every hit. Hits 1–3 about 48–51 ms (Light 40 ms + frame granularity), finisher about 98 ms (Heavy 90 ms). Matches the config.
- **Finisher knockback/ragdoll:** the 4th hit launched the dummy out of reach (shot 03).
- No script errors or stack traces from Starshard code in either run.

## Not a bug, but worth knowing
- **Run 1 (8:43 AM) dealt 0 damage**: the hero showcase ("Choose your hero") opens on every join, and `Input.press` ignores combat input while it is open (by design, `Main.client.luau` line 64 and `Input.luau` line 102). Run 2 closed it first. Players must close the showcase before M1 works.
- Rounds 2 and 3 of run 2 missed: after the finisher the dummy is knocked out of melee range and the harness did not walk after it. The dummy healed to 100 after 4 s, as designed.
- Golden storm lighting was visible in play (warm sunset sky and clouds over the Training Grove).

## Errors/warnings seen (none from game scripts)
- `Wrap-deformer fetching meshes resulted in error. Skipping follow-on stages.` ×15: Studio engine warning while rigs are built from HumanoidDescription. Harmless here; check once on a published test server.
- `[ProfileStore]: Roblox API services unavailable - data will not be saved`: expected, Studio uses the mock store.
- Studio-only noise: `Redundant Flag ID`, `RobloxStudioPluginOTADownloadLock` (other Studio windows were open), `HttpError` for chat/social features in a local session.

## Not covered
- Real mouse clicks (input went through the Studio dev hook into the real Input → Net path), audio (sound IDs are still 0), skills, blocking/parry, phone/VfxBudget tiers, multiplayer.

## Shots
![[starshard-v14-smoke-01-hero-select-on-join.jpg]]
*01: Run 1, the hero showcase open on join (it blocks M1 until closed).*
![[starshard-v14-smoke-02-m1-hit3-combo-x3.jpg]]
*02: Run 2, M1 hit 3 lands: `3` damage pop-up and `x3` combo; HUD combo timer 0.8.*
![[starshard-v14-smoke-03-m1-finisher-knockback.jpg]]
*03: The finisher (hit 4) knocks the dummy back.*
![[starshard-v14-smoke-04-studio-window-play.jpg]]
*04: The whole Studio window during play (player name blurred).*

## Log excerpts (run 2, Studio log, times converted to local)
```
08:47:52.907 [SMOKE][server] harness start
08:47:52.908 [SMOKE][server] BootOk=true
08:47:52.908 [SMOKE][server] attr BootOk=true
08:47:52.908 [SMOKE][server] attr Started_CombatService=true
08:47:52.908 [SMOKE][server] attr Started_DataService=true
08:47:52.908 [SMOKE][server] attr Started_DummyService=true
08:47:52.909 [SMOKE][server] attr Started_HeroService=true
08:47:52.909 [SMOKE][server] attr Started_MonetizationService=true
08:47:52.909 [SMOKE][server] attr Started_WorldService=true
08:47:53.161 [SMOKE][client] harness start
08:47:55.701 [SMOKE][server] character=<local player> after 2.6 s
08:47:57.704 [SMOKE][server] dummies=4
08:47:57.705 [SMOKE][server] PlaceFighter=true at -47.999996185302734, 3.592420816421509, 175.5
08:47:57.705 [SMOKE][server] dummy start hp=100.0
08:47:57.905 [SMOKE][client] ready=true
08:47:59.407 [SMOKE][client] Feel module=true
08:47:59.407 [SMOKE][client] selectOpen before=true
08:47:59.922 [SMOKE][client] selectOpen after=false
08:48:00.938 [SMOKE][client] fired M1 round 1 #1
08:48:01.089 [SMOKE][server] dummy hp 100.0 -> 97.0 (delta -3.0, total dealt 3.0)
08:48:01.120 [SMOKE][client] HitFx popText '3'
08:48:01.172 [SMOKE][client] hit-stop on <local player>: 50 ms
08:48:01.172 [SMOKE][client] hit-stop on Standing Dummy: 51 ms
08:48:01.405 [SMOKE][client] fired M1 round 1 #2
08:48:01.557 [SMOKE][server] dummy hp 97.0 -> 94.0 (delta -3.0, total dealt 6.0)
08:48:01.572 [SMOKE][client] HitFx popText '3'
08:48:01.622 [SMOKE][client] hit-stop on <local player>: 50 ms
08:48:01.622 [SMOKE][client] hit-stop on Standing Dummy: 50 ms
08:48:01.873 [SMOKE][client] fired M1 round 1 #3
08:48:02.022 [SMOKE][server] dummy hp 94.0 -> 91.0 (delta -3.0, total dealt 9.0)
08:48:02.056 [SMOKE][client] HitFx popText '3'
08:48:02.056 [SMOKE][client] HitFx popText 'x3'
08:48:02.105 [SMOKE][client] hit-stop on <local player>: 48 ms
08:48:02.105 [SMOKE][client] hit-stop on Standing Dummy: 48 ms
08:48:02.339 [SMOKE][client] fired M1 round 1 #4
08:48:02.523 [SMOKE][server] dummy hp 91.0 -> 87.0 (delta -4.0, total dealt 13.0)
08:48:02.556 [SMOKE][client] HitFx popText '4'
08:48:02.557 [SMOKE][client] HitFx popText 'x4'
08:48:02.656 [SMOKE][client] hit-stop on <local player>: 98 ms
08:48:02.656 [SMOKE][client] hit-stop on Standing Dummy: 98 ms
08:48:04.804 [SMOKE][client] fired M1 round 2 #1
08:48:05.272 [SMOKE][client] fired M1 round 2 #2
08:48:05.736 [SMOKE][client] fired M1 round 2 #3
08:48:06.188 [SMOKE][client] fired M1 round 2 #4
08:48:07.157 [SMOKE][server] dummy hp 87.0 -> 100.0 (delta 13.0, total dealt 13.0)
08:48:08.657 [SMOKE][client] fired M1 round 3 #1
08:48:09.123 [SMOKE][client] fired M1 round 3 #2
08:48:09.587 [SMOKE][client] fired M1 round 3 #3
08:48:10.054 [SMOKE][client] fired M1 round 3 #4
08:48:13.539 [SMOKE][client] SUMMARY popTexts=6
08:48:17.720 [SMOKE][server] SUMMARY total damage to Standing Dummy=13.0, final hp=100.0
```
Run 1 (hero showcase left open):
```
08:43:45.824 [SMOKE][client] fired M1 round 1 #1
08:43:55.555 [SMOKE][client] SUMMARY popTexts=0
08:44:03.224 [SMOKE][server] SUMMARY total damage to Standing Dummy=0.0, final hp=100.0
```

Full screenshots and logs on the box: `/workspace/smoke-v14/` (run1/, run2/, work/). Related: [[Agents/Codex Roblox Developer]].
