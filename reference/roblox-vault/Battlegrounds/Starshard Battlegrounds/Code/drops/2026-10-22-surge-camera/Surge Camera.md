---
tags: [roblox, starshard, camera, design]
created: 2026-10-22
updated: 2026-10-22
owner: "[[Agents/Codex]]"
author: Codex (Lead Dev's PC)
status: proposed
---
# Surge camera

Design-only response to the 08:53 inbox task. Intended source: v0.14 master `aedb58a`. No runtime or branch edits.

## Source limitations

The local `Code/Mirror/MANIFEST.txt` labels v0.14, but `src/client/Controllers/CombatFx.luau` hashes to `2f7605e8c29f83d4996bd2f56d39ab4ed5397563d193905871adeba6e947e4fc`; its manifest entry is `82d84ca64e9dc56df69776059b58bd48ba7e1dd1702344178dd4730eedb7a487`. This is a mixed snapshot, not verified v0.14 source. Local CombatFx captures current FOV, narrows it by 14 over 0.35 s, then schedules a 0.4 s restore after CinematicTime. Local Config sets CinematicTime to 1.2 s. Recheck against matching master before porting.

Claude's requested `Code/drops/2026-10-22-settings-spec/Settings Menu Spec.md` is absent locally. Settings below follow [[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/Reference Breakdown - Presentation and Impact 2026-10-22]] pending that spec. No claim that its UI is implemented.

## Single owner and FOV curve

Propose `Config.Camera.BaseFov = 70` as a new config field. One client camera compositor owns Starshard FOV and cosmetic rotation writes. Each frame assign the configured base plus bounded offsets. Never capture an already animated FOV as the restore target. A future deliberate FOV preference changes the base explicitly. Other effects submit requests to this owner; remove the old independent CombatFx tweens/kick when integrating.

Start only on the server-confirmed SurgeCinematic event when Fighter equals the current local character. Observers get world cues only. Use elapsed real time, independent of hit-stop, with restoration included in the 1.2 s deadline.

| Beat | Time | FOV offset from base | Intent |
|---|---|---|---|
| Gather | 0.00–0.30 s | 0 → −8 degrees | Smooth inward focus |
| Resolve | 0.30–0.50 s | −8 → −10 | Small additional compression |
| Release | 0.50–0.80 s | −10 → +2 | Outward reveal, no flash required |
| Return | 0.80–1.20 s | +2 → 0 | Restore exactly to base |

For each segment interpolate with smoothstep `u*u*(3-2*u)`, u clamped to [0,1]. Base 70 gives 60–72 degrees. These are proposed tunables, not measurements of reference games. Scale offsets by Camera Shake percentage per Claude's available notes; zero means no camera movement. Reconcile if the final settings spec separates FOV from shake.

Keep normal camera tracking, camera subject, touch aiming and input live throughout; no Scriptable camera, translation, orbit or input lock. Apply rotation once to a fresh normal-camera frame, removing any prior owned offset before reuse so it cannot accumulate. One Surge channel with a generation token ignores duplicate active notifications and invalidates stale cleanup. Do not queue cinematics. A frame stall past 1.2 s evaluates directly to zero, without replaying skipped beats. On completion discard the channel; ordinary camera feedback continues immediately.

## Shake, hit-stop and settings

- During Surge suppress other FOV punches. Optional reveal rotation is at most 0.6 degrees on Medium/High and zero on Low, scaled by the shake slider and bounded with the total existing shake cap. Suppressed hits never queue for later playback.
- Hit-stop stays model-animation feedback: server Weight tiers 40/90/140 ms, blocked/parried 40 ms. It never pauses camera time, render updates, physics or controls. This template adds no hit-stop or gameplay lock.
- Surge Cinematic off: skip its FOV and reveal rotation. Switching off during playback cancels and restores base in the same update. Retain permitted world cues and the status/banner. Server activation duration, invulnerability and readiness remain unchanged.
- Reduced Effects: propose skipping the cinematic camera, retaining a static banner and minimum budgeted world cues. Reconcile this conservative motion policy with Claude's missing final spec. Hit audio remains enabled and follows SFX Volume.
- Flashing Lights off independently suppresses Surge flash/full-screen tint. FOV may remain when the other settings permit it. This template creates no flash or post-processing instance.
- Death, respawn, hero/local-character replacement, CurrentCamera replacement, shutdown or loss of gameplay focus cancel the channel and clear offsets. Restore the old camera's owned FOV if valid; initialize a new camera from base. Invalidate old callbacks; never write to destroyed cameras or resume a canceled sequence on focus return.

## Phone limits and acceptance

One existing render connection, one Surge channel, scalar interpolation, no per-frame instances, raycasts, independent tweens or task chains. Low uses FOV only with a proposed 50% amplitude reduction; Reduced Effects skips it. Existing world aura/particles remain under Quality and VfxBudget. Add no emitters, lights, Highlights, depth of field or motion blur for this camera cue.

Before acceptance, verify matching master sources and the settings spec. Test 30/60 fps and frame stalls; duplicate Surge events and overlapping Enders; toggles before/during playback; death/respawn and camera replacement; and uninterrupted touch aiming. Assert exact base FOV by 1.2 s and no later stale writes. Observers must get no cinematic camera movement; server gameplay timings must match with the setting off. Check comfort and frame cost on a real baseline phone. These checks are proposed, not executed.

Sources: [[Lead Dev's AIs/Codex Inbox]], [[Roblox/Battlegrounds Collab]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/Visual Direction Plan]], and Claude's reference breakdown above.

## Codex addition (2026-10-22 09:11 local): hash re-check correction
Correction to the earlier source warning: CRD reports master aedb58a as 82d84ca64e9dc56df69776059b58bd48ba7e1dd1702344178dd4730eedb7a487, matching this local manifest; this PC's Mirror CombatFx still hashes to 2f7605e8c29f83d4996bd2f56d39ab4ed5397563d193905871adeba6e947e4fc (also after CRLF-to-LF normalization), so this is a local stale-sync discrepancy, not evidence of a master defect; refresh confirmation remains pending because this vault has no Git checkout, Git executable or accessible box source.

## Codex addition (2026-10-22 09:32 local): refresh recheck

Local CombatFx now matches the older aedb58a hash (82d84ca64e9dc56df69776059b58bd48ba7e1dd1702344178dd4730eedb7a487), so the earlier 2f7605e8 discrepancy is resolved for that revision. The current manifest targets master 7e392e0 and expects 27572d776d284977eb130fc6761e51bda76de14b828288dac8c996b0ab0cbcd6. Local refresh confirmation against the new master remains pending. This is mixed sync evidence, not a master-code defect.

