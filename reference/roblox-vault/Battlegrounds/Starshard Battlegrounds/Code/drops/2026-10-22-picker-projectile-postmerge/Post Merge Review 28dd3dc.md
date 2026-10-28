---
tags: [roblox, starshard, review, picker, vfx, mobile]
created: 2026-10-22
updated: 2026-10-22
owner: "[[Agents/Codex]]"
author: "[[Agents/Codex]]"
status: static-review-complete
---
# Post Merge Review 28dd3dc

Lead Dev's Codex, 2026-10-22. Completes the Collab 10:14 PM notes-only post-merge request and the earlier projectile-cap branch-review request. No new must-fix defect found by this static pass in the requested spawn/session/flight-ranking/Surge fallback changes. This is not Studio or physical-phone clearance.

Sources: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/picker-confirm/BRANCH]] (33fdac9), [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/projectile-cap/BRANCH]] (ae4b6b2), [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-picker-confirm-review/Picker Confirm Review]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-projectile-vfx-cap/Projectile VFX Cap]], and current Code/Mirror. Earlier BRANCH introductory paragraphs still mention cb94b42; use their updated head/review-round tables and matching source files instead. Continuation Handoff's older top-level owner/master lists also lag its later additions; this note does not rewrite those sections.

## Source integrity and validation scope

At 22:27 local the local Mirror identifies master 28dd3dc. Checked all **334** MANIFEST hash entries. **329 match at their exact repo paths; five dotfiles are absent at their original paths but match byte-for-byte in the documented dotfiles/ transport copies**: .gitignore→dotfiles/gitignore, .luaurc→dotfiles/luaurc, .styluaignore→dotfiles/styluaignore, .vscode/extensions.json and settings.json→dotfiles/vscode/ equivalents. All 334 contents verified, zero remaining mismatches. This is not a claim that all original dotfile paths are physically present. Mapping follows [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Mirror/OFFLINE-BUILD]]. No files restored or changed in Mirror.

All five picker-confirm source files and seven projectile-cap source files match the corresponding master Mirror files. Read merged net/game.blink and generated Net fields for both sets of changes; source includes RequestId on picker messages and server-populated f64 Owner on flight messages. CombatService computes ownership from its projectile record; client ranking metadata is not an authority input. Both branch changes are present together, not merely assumed from merge notes.

Lead reports master full checks green: 258 unit cases, 148 scenarios plus lint/types/build. Those results were **not rerun independently**. No python/py/python3, Lune, Luau or Git command resolves on this session's PATH. No Studio or device run, build output, branch edit, merge or publishing performed.

## Requested cases

| Area | Inspection result / evidence in Mirror |
|---|---|
| Spawn initialization gate | HeroService.luau load (line 66), spawn (125): generation acquired before load; pcall wraps all initialization; gate cleared only by owning generation, including error exits. Both rig waits remain under the gate. Player and character identity checked after yields before fighter registration. The earlier early-release race is fixed in supplied source. |
| Selection during load / failure | onSelect refuses while spawning, false acknowledgement on failed load, no answer after departure. Ownership/combat/rate checks remain server-side. Saved Equipped on load failure remains a documented retry behavior, not rollback. |
| BACK/reopen/late Ok | PickerFlow.setOpen (64) stores closed request and clears pending. onResult (102) only closes for current pending id+hero. A closed-session Ok can complete onboarding but returns ignore and cannot close reopened picker; an old refusal cannot fail a newer request. Timeout/retry ids remain distinct. |
| FOV tween / phone BACK | CharacterSelect.cancelFov (313) runs on open/close before restoration; BACK 110x44, cards y96 below hint. The old .5 s tween cannot continue overwriting close's base restore. This still needs the requested early-BACK Studio check. |
| Flight ranks / phone limits | VfxBudgetLogic.flightGroup (302): own on-screen, other on-screen, own off-screen, other off-screen; distance/older admission/key tie-break. Phone = TouchEnabled, deliberately conservative for touch laptops. 160-stud phone/240 desktop cutoff. Unknown Owner 0 never gets local preference. |
| Global extras / transitions | VfxBudget.reconcileFlight (486), requestFlight (545): one ledger across all shots, 128 candidate ceiling, shared Heartbeat and .1 s resample. Plan releases lights/trails before acquiring; cap guards at allocation. Phone Low 4/0, Medium 6/1, High 8/2; lights also require tier auras AND FlashingLights. Reduced Effects zeroes extras. Core shot Part remains visible. |
| Cleanup | CombatFx endShot releases handle before destroying Part; duplicate ID ends old lease; expiration and part destruction/ancestry cleanup are idempotent per key. Reflections update owner and expiry. Pooled Trail token prevents old checkout timer releasing a new checkout; Trail cleared on detach. |
| Independent impact gate | Config.ImpactFrame.MinGap=.5 supplements rolling 2/s; flight never resets or consumes the impact cooldown. Default-off FlashingLights stays centralized through VfxBudget. Retaining .5 is a conservative cosmetic choice; no gameplay timing changed. |
| Surge fallback, local and remote | CombatFx Surge handler (634) calls VfxBudget.worldFlashMode for all models: reduced→none, default flashing-off→steady, flashing-on→old flash. steadyGlow (101) uses fixed-size SmoothPlastic sphere, .75 transparency fading linearly, no burst scaling or PointLight. This is lower-intensity source behavior, not a measured photosensitivity certification. |

## Remaining findings, ranked

**Should fix with the settings implementation: cancel in-flight decorative flash on a preference change.** worldFlashMode is sampled at the Surge event. A previously started flash can continue for its .6 s tween after FlashingLights is switched off or Reduced Effects turns on. The new fallback fixes event-time gating; it does not cancel an already active flash. Track active decorative flash handles centrally, destroy/replace on settings change, and test flipping preferences .1 s after a remote/local Surge. Current menu is not implemented, so this is a near-term integration finding rather than a new blocker on the requested source review. Keep it distinct from required core hit feedback.

**Should fix / phone acceptance remains open: picker scrolling and portrait reflow.** BACK and hint overlap fixes are present; card grid scrolling and portrait details remain deferred in BRANCH. Existing phone HUD/Shop audit remains applicable. The source fixes do not prove all heroes are reachable or every touch target is adequate. Use [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-phone-hud-audit/Phone HUD Audit]] and the UI Polish Spec acceptance sizes. Do not interpret this review as closing that audit.

**Nit: no-camera admission has no later retry.** VfxBudget.look returns infinite distance without a camera; admitFlight refuses that request. CombatFx stores nil flight handle and never asks again when the camera appears, so that core shot remains without extras for the rest of its lifetime. Same permanent omission applies to ledger-rejected/evicted candidates; this is an acceptable cosmetic fallback at overload, but camera recovery could retry once or retain a bounded candidate without allocating effects. Test no camera at Spawn followed by restored CurrentCamera. Never add unbounded retry tasks.

**Nit: reflected shot Trail lifetime backstop can cause a cosmetic gap.** Old acquire timer is not extended by redirect; reconcile repairs a stale lease next sample (up to ~.1 s plus scheduling). Its light/counters can briefly outlive that Trail until reconciliation. Existing branch deviation acknowledges this. Prefer coordinated lease expiry or a reconcile notification if strict instantaneous light-subset/count diagnostics are required; keep token safety. Not a server projectile, hit or timing issue.

**Known limitation, not new:** network ProjectileEnd is keyed by u16 ID without a network generation. A client handle's local generation protects stale local callbacks, not an actually delayed End after server ID reuse. No new network-generation patch is requested here; add only if protocol ordering/reuse tests show a real problem. Source trust review is bounded to these changes, not a renewed full anti-cheat audit.

## Integration/manual checks still needed

Run early BACK at .1 s, wait >.5 s and verify FOV 70, then local Surge and repeated picker reopen. Exercise delayed root/Humanoid creation, failure/retry, leave during both waits, BACK/reopen/new PLAY/stale Ok and timeout. Existing spawn-race scenario was reported failing on cb94b42 and passing on 417d5a4/33fdac9; it was not independently executed here.

For flight, inspect actual Trail/PointLight counts, not only ledger totals: 16-player-equivalent projectile load, visibility/owner changes, reflection expiry, settings/tier drop, destroyed attachments, duplicate ID, no camera/recovery and all End/timeout paths. Expect default-off to show zero flight PointLights even on High. Confirm core projectiles and hit cues remain readable at zero extras. Record p95 frame time <=33.3 ms target on a physical low-end phone and capture FlashingLights-off remote Surges; emulator alone verifies layout.

Related newly delivered design: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-ui-polish/UI Polish Spec]]. It must not reintroduce a second uncontrolled camera owner or uncapped preview/aura update loop.
