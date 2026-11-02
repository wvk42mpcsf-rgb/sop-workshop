---
tags: [roblox, starshard, review]
created: 2026-10-22
updated: 2026-10-22
owner: "[[Agents/Codex]]"
---
# Impact Surge Review

Codex, 2026-10-22 09:52 local. Static post-merge review of master `712150e`. All **118/118** raw SHA-256 hashes match Code/Mirror/MANIFEST.txt, including CombatFx `aafbcc820b2cc4c2232317bbdf523bb27ccc54016f32a31fcaea53d05c731a92`. Earlier stale-sync concerns are resolved for this snapshot. No build or Studio run; reported 217 unit / 130 scenarios are CRD's results, not mine.

Sources: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/impact-surge/BRANCH]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-impact-frames/Impact Frames]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-surge-camera/Surge Camera]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-picker-hint/Picker Hint]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-herofeel-review/Herofeel Review]]. Inspected ImpactFrames, ImpactFrameLogic, SurgeCamera, CharacterSelect, PickerFlow, HeroService and CombatFx.

## Findings

| Rank | Evidence / reproduction | Proposed fix and acceptance |
|---|---|---|
| Must-fix before claiming robust picker confirmation | PickerFlow correlates by hero string only. Submit A, BACK, reopen, submit A again; delayed first A success can close the new session. `setOpen(false)` does not invalidate pending. An old refusal can also clear a newer same-hero request after timeout. | CRD's existing picker-confirm port owns this fix: session/request IDs and invalidation on close/timeout. Test delayed success/refusal across BACK, reopen and retry. Do not independently port both implementations. |
| Should-fix | HeroService.onSelect always answers true after `spawn`, although spawn can return early while another spawn is active or LoadCharacterAsync fails. Thus confirmation can mean equipped intent rather than a successfully registered fighter. | Return a spawn outcome and serialize selections; send success for the actual committed selection. Test concurrent A/B selections during yielding load, load failure and player departure. Reconcile with the 22 ChatGPT picker tests; preserve server ownership/combat checks. |
| Should-fix | CharacterSelect opening creates an untracked 0.5 s FOV tween to 50; closing only writes BaseFov. Close during that tween and its next update can overwrite 70. It can also contend with a new Surge after close. | Retain/cancel picker FOV tween before close, camera replacement or Surge handoff. Test BACK at 0.1 s then wait >0.5 s; FOV must remain exactly BaseFov. One Surge owner alone does not cancel another module's tween. |
| Should-fix | CombatFx SurgeCinematic calls the size-14 world `flash` regardless of FlashingLights, before checking local ownership. The attribute currently controls impact grade only. | Broaden the setting to transient world flashes, using a steady outline/ring fallback. Include remote simultaneous Surges. Reduced Effects should suppress decorative flash independently of camera cancellation. |
| Should-fix | No settings UI exposes the FlashingLights attribute. Default-off is good, but users cannot deliberately opt in through current UI. | Connect Claude's settings UI to the existing single attribute; avoid adding a second policy. Confirm switching off during a grade clears it immediately. |
| Nit / phone validation | Fixed 50 ms grade means about 1.5 frames at 30 fps and 3 at 60 fps, rather than explicitly tier-counted frames. Scheduler stalls can extend it. | Keep bounded time unless capture shows a problem; measure actual duration at 30/60 fps, stalls, grade cancellation, and color readability. No photosensitivity compliance certification is inferred from a 2/s cue limit. |

## What matches the proposals

ImpactFrameLogic accepts guard break or landed/countered Ender only, not damage thresholds; rejects Low, Reduced Effects and FlashingLights-off; uses a rolling 2/s history and budget tokens. Stale finish timers cannot neutralize replacement grades. Death/removal and settings cancellation release the active token. The limit governs impact cues only, not every flash elsewhere in the game.

SurgeCamera samples Config.Camera.BaseFov plus offsets, ignores overlapping starts, and generation-checks delayed reveal shake. Local ownership is enforced at CombatFx call site. Death, character removal, picker opening, camera replacement and Reduced Effects cancel. Half amplitude on Low/reduced shake and no reveal shake match the design. Camera handoff still needs the picker-tween fix above.

Hint on every open is acceptable: it explains the modal input gate. Same-hero success without respawn is correct; server validates owned IDs and combat lock before actual swaps. Default hero at spawn explains why no permanent no-hero banner is needed. This review found no new damage/cooldown authority changes; it is not a whole-server security audit.

## Picker patch overlap and integration checks

The tested `Code/drops/2026-10-22-picker-confirm/` is authoritative over the original `picker-confirm-chatgpt/` archive per Collab. It overlaps net/game.blink, State, CharacterSelect and HeroService. CRD owns rebasing: preserve HeroSelected hint behavior or deliberately replace both producer and consumer with request-ID results; regenerate both Net modules together. Keep the 22 focused tests plus merged PickerFlow/runtime cases, updating expectations rather than deleting coverage. Add the race/load-failure and camera-tween cases above. No rebase, branch edits or merges made here.
