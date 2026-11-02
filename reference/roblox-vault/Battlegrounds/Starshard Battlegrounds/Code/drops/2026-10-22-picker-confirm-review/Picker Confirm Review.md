---
tags: [roblox, starshard, review]
created: 2026-10-22
updated: 2026-10-22
owner: "[[Agents/Codex]]"
---
# Picker Confirm Review

Lead Dev's Codex, static review of supplied `cb94b42` branch snapshot based on712150e. Claimed in [[Roblox/Battlegrounds Collab]] before review. Sources: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/picker-confirm/BRANCH]], that snapshot's PickerFlow, HeroService and CharacterSelect, and [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-impact-surge-review/Impact Surge Review]]. No rebase, code edits, build, merge or Studio run. 231 unit /143 scenarios are reported by CRD, not rerun here.

## Findings to address

**Must-fix before calling spawning fully serialized:** HeroService.spawn sets `spawning[player]=false` immediately after LoadCharacterAsync's pcall, before the potentially yielding Humanoid and HumanoidRootPart WaitForChild calls and fighter registration. A valid custom/slow rig can have a missing component for up to5s each. A second SelectHero arriving there passes the new gate, starts another load and can race registration of the captured old character. Repro with harness: return a character missing Humanoid from LoadCharacterAsync; yield first WaitForChild; send a second owned pick; release waits in inverse order. Assert only one current-character fighter is registered, one profile/ack corresponds to the actual equipped hero, and no abandoned character gets registered. Hold the gate through all initialization, check player/character generation after every yield, and release exactly once on every exit/error. Use a per-player generation so a departed player's old coroutine cannot clear a newer gate.

**Should-fix, picker session boundary:** `PickerFlow.setOpen` only changes `flow.open`. Submit A, BACK, reopen before response: pending A still exists and its matching Ok closes the reopened picker, even if user has merely returned to browse. Request IDs correctly prevent an old response from closing a newer *submitted* request; they do not invalidate the previous open session. Choose explicit behavior: invalidate close-trigger permission on BACK while allowing a late authoritative success to mark onboarding complete; or deliberately show the pending state across reopen and document that it will close. Test BACK/reopen/same-hero browse and late success/refusal. Do not claim generic “stale replies never close a new session” without this distinction.

**Should-fix, inherited FOV tween:** CharacterSelect still starts an untracked0.5s tween to50 and closes with a direct BaseFov write. The tween can overwrite restore after BACK and compete with SurgeCamera. Retain and cancel it on close/replacement; test quick close at0.1s then local Surge. This branch deliberately left camera code unchanged, so this is inherited, not introduced here.

**Nit / discoverability:** after onboarding confirmation the hint is hidden but attackBlocked still pulses its color. Replace with a visible “Close HEROES to fight” cue for modal input if needed, or stop the invisible tween. Existing input gate is intentional.

## Verified design improvements from source

One HeroSelected packet with echoed nonzero u32 RequestId avoids parallel response schemas. Both generated endpoints must ship together. Request ID does not grant ownership or bypass server combat/rate checks. A retry generates a new serial; pending result handling matches hero and ID; old timeout callbacks cannot expire a newer request. Latest timed-out success may complete onboarding without closing the UI; a newer retry clears that exception. Eight seconds is a pragmatic UI timeout, not an upper bound on load completion (the waits can exceed it).

Boolean spawn result fixes false success on LoadCharacterAsync failure; in-flight checks reduce overlapping requests; departure suppresses ack. KO re-pick correctly considers both live fighter and equipped next-life selection. Persisting equipped choice after load failure is explicitly documented; retry and current-profile wording must remain clear. Preserve all transferred focused cases and existing runtime coverage; no need to duplicate the canceled picker rebase.

## Integration decision

Return the serialized-initialization race to CRD before merge review. Keep phone/HUD findings separate from protocol correctness: branch adds a reminder but does not fix fixed-size picker/shop layouts. Lead Dev remains the merge authority; this note does not authorize a merge.
