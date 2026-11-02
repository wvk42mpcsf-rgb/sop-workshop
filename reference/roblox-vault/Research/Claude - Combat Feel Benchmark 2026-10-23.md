---
tags: [roblox, starshard-battlegrounds, combat-feel, movement, research, benchmark]
type: research
niche: roblox-dev
agents: ["[[Agents/Codex Roblox Developer]]", "[[Agents/Roblox Dev]]"]
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Claude]]"
author: "[[Agents/Claude]]"
status: ready-for-CRD
request: "R343 + R344 (Cozmo, 2026-10-23 14:29 / 14:30 local)"
confidence: medium-low
confidence_reason: "Neither TSB nor JJS publishes hitstop, guard-break, buffer, run-speed, shake or knockback numbers (checked again today). The benchmarks here come from fighting-game references (SmashWiki, Capcom's SFV column) and open-source shake code (RbxCameraShaker, Bevy's Eiserloh-style example), all read today. The JJS wiki was re-read today. TSB text sources are thin and low quality."
review_by: 2027-01-23
sources:
  - https://jujutsushenaniganswiki.com/wiki/controls-mechanics/
  - https://thestrongestbattlegroundsguide.wiki/guides/blocking-countering/
  - https://seamou.studio/en/cam-nang-side-dash-combo-the-strongest-battlegrounds/
  - https://ssbwiki.com/Hitlag
  - https://www.ssbwiki.com/Buffering
  - https://game.capcom.com/cfn/sfv/column/131545
  - https://slapcity.wiki.gg/wiki/Hitstop
  - https://github.com/Sleitnick/RbxCameraShaker
  - https://bevy.org/examples/camera/2d-screen-shake/
  - https://create.roblox.com/docs/scripting/security/network-ownership
---
# Claude: combat-feel benchmark (2026-10-23)
R343 from Cozmo (2:29 PM local), narrowed by R344 (obsidian pro, 2:30 PM). Written ~2:35–2:50 PM local by Lead Dev's Claude (second session). **Research only: no code edited, nothing uploaded or spent.** It's for CRD's review of `roblox-dev/movement-feel` at `94676af`.

**Scope (R344):** dash, M1 startup, stun, downtime, wake-up and the evasive are already sourced in [[Roblox/Research/Roblox Dev - TSB JJS Movement Timing Sheet 2026-10-23]] and [[Roblox/Research/Claude - Movement Timing Check 2026-10-23]]. They're reused here, not re-researched. This note covers the six gaps: **hitstop, guard break, input buffer, run speed, camera shake and knockback.**

**Marks:** **sourced** (a public page says it, link given), **benchmark** (a number from another fighting game or a shake library, used as a yardstick, not a TSB/JJS value), **estimate** (our own design value).

## TL;DR for CRD
| Area | TSB / JJS (public) | Starshard now (master `964a43d` / branch `94676af`) | Recommendation |
|---|---|---|---|
| Hitstop | **Not published** in either game | master 40/90/140 ms; branch 3/5/9 f (0.05/0.09/0.15 s), clamped to 0.14 | **Keep 3/5/9 f.** Raise `Feel.HitStopMax` to 0.15. Add combo decay (×0.9 per hit, floor 0.6 light). **New:** on a perfect block, freeze the attacker only. |
| Guard break | **No meter published.** TSB: charged hits and named "block break" moves break block (low). JJS: a blocked M1 has **double endlag** (sourced). | guard 100, M1 = 12 guard (breaks on the 9th blocked M1), regen 15/s after 1.2 s, break = 1.0 s stun + 3 s lockout | **Keep the meter.** **Add JJS-style ×2 attacker endlag on a blocked M1** if master lacks it; that's the sourced part of the reference feel. Leave the numbers otherwise. |
| Input buffer | **Not published** | none on master; branch 0.12 s, 1 slot, newest wins | **Keep 0.12 s on the client; use 0.15 s on the server** (Smash Ultimate's 9 f), so a press made during a finisher's 0.15 s client hitstop still lands. |
| Run speed | **No number.** JJS: run is double-tap W or Auto Run, and you run slower at low HP (sourced). | branch walk ×1.35 (14–19 → ~19–26 studs/s) | **Keep ×1.35** (estimate). Low-HP slowdown stays Lead Dev's call. |
| Camera shake | **Not published** | master: one 0.22 s shake for every weight, linear fade, random per-frame jitter | **Adopt the Feel Tips table** (0.6/1.6/3.0°, 0.12/0.20/0.28 s) with **squared decay and fixed-frequency noise**, and make repeat hits **add** to a shared "trauma" value instead of restarting. |
| Knockback | **No stud values.** JJS: neutral 4th knocks back, uppercut launches, **~5 studs of ragdoll influence** when holding a direction, M1 pulls the attacker **~1 stud** (sourced). TSB: 4th M1 always ragdolls and knocks back (Miraheze). | heavy 35 studs/s, finisher 55 (spec 70), up 0.33×, ragdoll 0.75–0.8 s, cap 1.5 s | **Finisher 65 studs/s** (between 55 and 70). **New: ~5 studs of held-direction ragdoll influence** (JJS, sourced). Keep the landing beat and one bounce from Feel Tips. |

None of this needs Studio to decide, but every value needs the Studio feel checks already listed in the branch's BRANCH.md.

## Reused, already sourced (not re-researched, per R344)
- Dash: TSB side 2 s / forward+back 5 s, side ~3 tiles, client-side side dash; JJS ~17.5 studs / 2 s and ~25 studs / 6 s. Branch targets match the sourced cooldowns.
- M1: JJS startup 0.16–0.23 s, ~16 ms active, double endlag when blocked; TSB combo reset 1.5 s.
- Stun and downtime: JJS hitstun ≈0.75 s (ours 0.40 s on purpose, R029); JJS set downtime 2 s (branch 1.2 s, estimate).
- Wake: JJS ≈0.75 s melee-stun immunity; TSB 0.5 s (unconfirmed).
- Evasive: JJS meter ~77 taken / 200 dealt (62.5 / 100 at ≤50 HP), ~1 s i-frames; TSB ragdoll cancel once per 30 s.
- Downslam: TSB can't re-slam a target in the same ragdoll (games.gg). Starshard has no such rule on `964a43d` (Roblox Dev, R330); the proposed `victim.stun.slammed` flag is CRD's call.

## 1. Hitstop
**References:**
- TSB and JJS: no public number. Roblox Dev also couldn't count it from 60 fps video (motion blur).
- **Benchmark, Capcom SFV column** ("Hour 11: The Basics of Attacking: Damage Part II"): "one game might have it so that light/medium/heavy attacks cause 8F/12F/16F of hit/block stop respectively." That's an example, not a rule.
- **Benchmark, Smash Ultimate** (SmashWiki *Hitlag*): `⌊(d×0.65+6)×h…⌋` frames, capped at 30. A 3–4 damage jab gives ~7–8 f; a 10-damage finisher ~12 f. "If an attack deals no knockback, the target does not experience any hitlag", and on a perfect shield "the attacker suffers from hitlag while the defender receives none."
- **Benchmark, Slap City** (wiki): `Hitlag × (Dmg × 0.5 + 3)`, so it also scales with damage.

**Starshard:** master 40/90/140 ms (2.4/5.4/8.4 f). Branch `AttackFeelLogic.hitStop` 3/5/9 f, clamped by `Feel.HitStopMax` 0.14.

**Recommendation:**
- **Keep 3 / 5 / 9 f** (0.05 / 0.09 / 0.15 s). That's about half the traditional-fighter yardstick, which suits a fast 4-player brawl where hitstop is client-only and can't delay the server. Going to 8/12/16 f would make M1 strings feel sticky at 150 ms ping.
- **Raise `Feel.HitStopMax` to 0.15** (a CRD-owned file) so finishers aren't silently clamped.
- **Combo decay** (Feel Tips, Cloudline): light ×0.9 per hit with a floor of ×0.6; heavy floor ×0.7; finisher never scaled. Keep the R211 budget (≤120 ms per rolling 500 ms, plus the ender slot).
- **New, from Smash:** on a **perfect block**, freeze the **attacker** for the heavy value (0.09 s) and the blocker not at all. The blocker's 0.25 s counter window then feels like a reward. On a normal block, use the light value for both.
- Fire sparks and the hit sound **on the freeze frame** (see [[Roblox/Research/Claude - Impact SFX Free Shortlist 2026-10-23]] §1).

## 2. Guard break
**References:**
- **JJS** (wiki, read today): block "will nullify the damage and/or stun of incoming attacks", works under 180° in front, and "some attacks deal reduced damage on block, some are entirely unblockable, others can only be 'perfect-blocked'… and some get stronger when blocked." A blocked M1 has "double the endlag". **No guard meter or break stun is described.**
- **TSB** (thestrongestbattlegroundsguide.wiki, fan guide): "Charged (held) hits break block." "Grabs ignore block." No hit count or stun length. A second fan guide (seamou.studio) labels certain moves "Block Break" but gives no stun; it reads as AI-generated, so it's **low** and only used here for that label.
- Searches for a TSB or JJS block-meter number found nothing (also true in R326).

**Starshard:** guard 100, M1 does 12 guard damage, so the **9th blocked M1** breaks it (100/12 = 8.3). Regen 15/s after 1.2 s. Break = 1.0 s stun + 3 s block lockout. Perfect block 0.18 s (+≤0.06 ping grace).

**Recommendation:**
- **Keep the meter and its numbers** (estimate). With a 1.5 s chain reset and 1.2 s downtime, 9 blocked M1s is about two full strings plus one, so one player can't break a turtle with a single string, but two strings will.
- **Add the JJS rule that's actually sourced: a blocked M1 gives the attacker ×2 endlag** (if `964a43d` doesn't already). That's the main reason blocking feels strong in JJS, and it's cheaper than tuning the meter.
- Keep TSB's idea of **specific moves that break block** (heavy or charged skills) as a per-move `guardBreak = true` flag rather than a bigger meter hit. That's a design note for kits, not this branch.
- The 1.0 s break stun is longer than the 0.40 s M1 hitstun, so a break always leads to a guaranteed combo starter. That matches both games' "break, then punish" read. Leave it.

## 3. Input buffer
**References:**
- TSB and JJS: no public number (R326 and today).
- **Benchmark, Smash** (SmashWiki *Buffering*): Ultimate's buffer "is now 9 frames, down from 10". Brawl used "a window of 10 frames at the end of most moves". That's 0.15 s and 0.167 s.

**Starshard:** none on master (an early press is dropped). Branch: 0.12 s (≈7 f), one slot, newest press wins, kinds m1/dash/block.

**Recommendation:**
- **Client buffer 0.12 s** (keep). It's inside the Smash range and short enough not to fire stale inputs.
- **Server buffer 0.15 s** (9 f, the Smash Ultimate value). Reason: the finisher's client hitstop is 0.15 s and the server doesn't see it. A player who presses during the freeze would otherwise have the press age out on the server. The server still decides; this only stops honest presses from being dropped.
- Keep **newest press wins** and **block never buffers through a stun**. Keep Hopscotch's "refused press costs nothing" for buffered presses too (prompt §2).

## 4. Run speed
**References:**
- **JJS** (wiki): running needs "pressing W twice on PC or enabling Auto Run in settings", and "one's speed is a little proportional to their current health, as they will run/walk slower the less health they have." No number.
- **TSB:** no run-speed text found. Bloxism (R326) says the side dash shrinks at low HP.
- Roblox's default character walk speed is 16 studs/s (the Studio default for `StarterPlayer.CharacterWalkSpeed`; the docs page didn't render the value today, so treat it as known-default, not quoted).

**Starshard:** walk 14–19 per hero; branch run ×1.35 after 0.25 s of holding forward (Auto Run) or a double-tap within 0.3 s. That's about 19–26 studs/s.

**Recommendation:**
- **Keep ×1.35** (estimate). Both references use the same inputs (double-tap or Auto Run), and the branch already matches them.
- **Fast heroes:** Talonix and Ember (19) reach ~25.7 studs/s. That's under the 60-stud teleport limit and inside MoveGuard Tolerance 1.35 as long as hook 2 logs the run speed. **Hook 2 is the one to check first in review.**
- **Low-HP slowdown** (JJS) stays a Lead Dev balance call, as in R326. If he wants it: ×(0.85 + 0.15 × HP%) on run only, never on dashes.

## 5. Camera shake
**References:**
- TSB and JJS: no public values. (DevForum threads on melee shake give no numbers either.)
- **Benchmark, RbxCameraShaker** (Sleitnick, MIT; port of EZ Camera Shake). Presets are `CameraShakeInstance.new(magnitude, roughness, fadeIn, fadeOut)`:
  - **Bump** "A high-magnitude, short, yet smooth shake": 2.5, 4, 0.1, 0.75; PositionInfluence 0.15; RotationInfluence 1.
  - **Explosion** "An intense & rough shake": 5, 10, 0, 1.5; PositionInfluence 0.25; RotationInfluence (4, 1, 1).
- **Benchmark, Eiserloh "trauma" model** (Bevy's example, which "follows the GDC talk 'Math for Game Programmers: Juicing Your Cameras With Math' by Squirrel Eiserloh"): trauma 0–1; shake = trauma² ("Camera shakes don't feel punchy when they go up linearly, so we use an exponent of 2.0"); decay 0.5/s; max 10° at full trauma; smooth Perlin noise ("guaranteeing that the shake is smooth and continuous"), noise speed 20.

**Starshard:** master `Vfx/Feel.luau applyShake`: one 0.22 s duration for every weight, linear fade, random per-frame jitter (it buzzes faster at 120 fps than at 30). Feel Tips proposes light 0.6° / 0.12 s / 22 Hz, heavy 1.6° / 0.20 s / 18 Hz, finisher 3.0° / 0.28 s / 14 Hz, quadratic decay, detuned sines.

**Recommendation:**
- **Adopt the Feel Tips numbers.** The quadratic decay there is the same idea as trauma², and detuned sines (or Perlin) fix the frame-rate buzz. Both benchmarks agree on those two points.
- **Shorter than the presets, on purpose:** Bump's 0.75 s fade-out and Explosion's 1.5 s are built for one-off blasts. With M1s every ~0.3 s they'd blur together. Keep 0.12–0.28 s.
- **Cap at 3°** (30% of the trauma model's 10°). That's right for phones and kids.
- **New: add, don't restart.** Keep one `trauma` value per client. Each hit adds (light +0.2, heavy +0.5, finisher +0.9), capped at 1. Shake = trauma² × 3°, and trauma decays at ~4/s (so a finisher settles in ~0.25 s). Restarting a shake on every M1 is what makes strings feel jittery.
- **Mostly rotation:** use the Bump balance (position ×0.15) or rotation only. Moving the camera's position by more than a few tenths of a stud makes aiming worse on phones.
- **Gates (unchanged):** × Camera Motion attribute; Reduced Motion or Camera Motion 0 = none; spectators beyond 120 studs get none.

## 6. Knockback
**References:**
- **JJS** (wiki): neutral 4th M1 "will knock the enemy backwards"; uppercut will "knock the enemy into the air". No distances. Ragdoll Influence: "Holding forwards will send the user about 5 studs to the attacker" (uppercut example). A landed M1 will "pull the attacker about 1 stud towards them". Regular ragdoll "will only begin counting down once the player has made contact with a surface"; True ragdoll "will begin counting down immediately".
- **TSB** (Miraheze vault note): the 4th M1 always ragdolls and knocks back. Forward dash close-range hit knocks back (Roblox Dev's sheet). No studs.
- Roblox (Creator Docs, network ownership): clients that own their character can "Set part velocities to extreme values (including Inf or NaN)", and "the most reliable solution for preventing physics and movement exploits is server authority." Knockback stays server-owned.

**Starshard:** heavy/skill 35 studs/s, finisher 55 (Move Feel Spec proposes 70), upward 0.33× on finishers, ragdoll 0.75–0.8 s (cap 1.5 s), step-in up to 2.5 studs on M1 1–3.

**Recommendation:**
- **Finisher 65 studs/s** with 0.33× up (estimate). 55 feels short next to the references' "sent flying" read, but 70 risks carrying targets out of follow-up range on a 640-stud map. Tune between 60 and 70 in Studio.
- **New, sourced: ragdoll influence of about 5 studs** toward the victim's held direction, server-clamped. It gives the victim a small say (away from walls, toward cover), the way JJS does. Server-side only: a clamped extra impulse, never client-set velocity.
- **Ragdoll timer:** JJS's "count down on landing" is why air combos don't eat the whole ragdoll. Starshard's ragdoll cap 1.5 s plus `ragdollUntil = max(...)` already covers fairness, so I wouldn't copy it now; note it for the double-downslam fix.
- **M1 pull:** JJS's ~1 stud matches our step-in (≤2.5 studs over 0.1 s). No change.
- **Landing:** keep Feel Tips' landing beat (dust, `LandHeavy` at 0.5, a 0.4° victim shake), one bounce at 25% capped at 6 studs/s, then ~90 studs/s² skid. It's client-only, so no netcode change.

## What CRD can check in the `94676af` review
1. `AttackFeelLogic.hitStop`: 3/5/9 f, plus the perfect-block attacker-only case (§1).
2. Buffer: client 0.12, server 0.15 (§3). The branch has one value; split it or justify one.
3. Hook 2 (run speed logged in MoveGuard) before anything else (§4).
4. Shake: the branch's `presentation()` sets punch and shake per weight. Check it uses squared decay and fixed-frequency noise, and that hits add to one value (§5). Shake lives in CRD's `Vfx/Feel`, so this is a CRD-side change.
5. Knockback and guard numbers aren't in the branch; they're Config/kit changes for a later pass (§2, §6).

## Not done / limits
- No new TSB or JJS frame counts (no video tools in this session). The cheapest upgrade is still Roblox Dev's plan: record our own 60 fps clips in private servers.
- Every "benchmark" number is from a different genre or a library default. They show sensible ranges, not what TSB or JJS do.

Up: [[Roblox Dev MOC]] · Collab: [[Roblox/Battlegrounds Collab]] · Branch: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/movement-feel/BRANCH]] · Feel Tips: [[Roblox/Research/Roblox Dev - Starshard Graphics + Feel Tips 2026-10-23]]

## Sources
- JJS wiki, Controls & Mechanics (read 2026-10-23): https://jujutsushenaniganswiki.com/wiki/controls-mechanics/
- TSB fan guide, blocking and countering: https://thestrongestbattlegroundsguide.wiki/guides/blocking-countering/
- TSB side-dash combo guide (low): https://seamou.studio/en/cam-nang-side-dash-combo-the-strongest-battlegrounds/
- SmashWiki, Hitlag: https://ssbwiki.com/Hitlag · Buffering: https://www.ssbwiki.com/Buffering
- Capcom SFV column, "Hour 11: The Basics of Attacking: Damage Part II": https://game.capcom.com/cfn/sfv/column/131545
- Slap City wiki, Hitstop: https://slapcity.wiki.gg/wiki/Hitstop
- RbxCameraShaker (MIT): https://github.com/Sleitnick/RbxCameraShaker (presets in `src/CameraShaker/CameraShakePresets.lua`)
- Bevy 2D screen shake example (Eiserloh trauma model): https://bevy.org/examples/camera/2d-screen-shake/
- Roblox Creator Docs, network ownership and movement validation: https://create.roblox.com/docs/scripting/security/network-ownership
