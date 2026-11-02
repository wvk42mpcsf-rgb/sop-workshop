---
tags: [roblox, starshard, review]
created: 2026-10-22
updated: 2026-10-22
owner: "[[Agents/Codex]]"
author: Codex (Lead Dev's PC)
status: reviewed
---
# Herofeel review

Reviewed the supplied `herofeel-roster.diff` (aedb58a → 7d96f36) and full changed client/logic files. **No must-fix regression found in this delta.** Suitable for Lead Dev's merge decision with the follow-ups below; this review does not authorize a merge. No branch edits, Studio runs or build checks. Jarvis's 182 unit / 124 scenario / Rojo pass is reported in [[Lead Dev's AIs/Codex Inbox]], not independently reproduced here.

## Source boundary

[[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/herofeel-roster/BRANCH]] supplies the commit identity and comparison. The local master Mirror remains stale: CombatFx raw SHA-256 is `2f7605e8c29f83d4996bd2f56d39ab4ed5397563d193905871adeba6e947e4fc`, versus master aedb58a MANIFEST's `82d84ca64e9dc56df69776059b58bd48ba7e1dd1702344178dd4730eedb7a487`. CRD's 09:13 re-mirror has not reached this copy. Review conclusions about the delta rely on the supplied diff; full-file observations below are explicitly inherited behavior. No claim of independently authenticated master source.

## What changed

Seven registered heroes gain data-only HeroFeel entries, alongside Stone and Ember. Stable hero IDs and namespaced move IDs prevent shared-motif lookup leaks. Colors now use typed palette keys; Ember's literal orange becomes palette glow. The shared 0.25 s threshold moves into FeelLogic; MoveFeel still gets duration from MoveLookup.firstImpact and selects exactly one hero or generic cue. Only Stone retains heavy-M1/crack behavior. HitAudio stops reading Reduced Effects, preserving positional hit sound and the existing tier voice caps. Highlight Occluded behavior is verified by a new source spec; its runtime implementation is unchanged. CombatFx changes only a comment.

## Ranked findings

### Must-fix

None identified in the branch delta. This is a bounded source review, not proof of runtime correctness or a full server security audit.

### Should-fix — inherited impact-frame behavior conflicts with the proposed design

`src/client/Vfx/Feel.luau:314` calls impactFrame by damage threshold; `:167` gates Reduced Effects/Low but does not claim a VfxBudget slot or enforce a rolling two-per-second cap. Repeated eligible hits can keep restarting the effect cleanup token, extending the tint. Ordinary Heavy hits can trigger it when above the configured damage threshold. No Flashing Lights setting is checked here. These are existing behaviors, not additions by this branch.

When implementing [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-impact-frames/Impact Frames]], replace the old trigger, use confirmed Ender/guard-break eligibility, deduplication compatible with the actual event schema, rate/budget denial and immediate settings cancellation. Do not layer a second post-effect on top. Validate repeated hits and toggle changes; roster coverage tests do not cover this runtime interaction.

### Should-fix — inherited Surge camera still captures animated FOV

`src/client/Controllers/CombatFx.luau:615–619` captures current FieldOfView, starts a tween, then delays restoration by CinematicTime before a further 0.4 s tween. Overlapping notifications can capture an offset base or let stale restoration overwrite newer state. It lacks the proposed camera-generation and setting cancellation rules. The branch changes no camera behavior.

Implement the single configured-base owner from [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-surge-camera/Surge Camera]] in the separate camera pass, with restoration included in the 1.2 s total. Test overlap, death/respawn, camera replacement and toggling off. Do not treat this roster branch as delivering the camera design.

### Should-fix — measure new projectile anticipation on baseline phones

PrismBurst and ScrapStorm now reach the hero windup path although the generic path excludes projectiles. `MoveFeel.windup` → `Feel.windup` (`Feel.luau:271`) creates one PointLight, Attachment and emitter per accepted start. VfxBudget.claim and configureEmitter bound concurrency/rates, and Debris handles cleanup; Reduced Effects refuses ordinary claims. This is bounded, but the branch adds visible work on these moves, and lights/transparent dust need device evidence. Existing windup has no distance rejection at this call site: distant fights can consume slots before nearby cues. This is a performance/prioritization follow-up, not a demonstrated phone regression.

In a later Studio/device pass, exercise the supported server population with overlapping Prism/Ferrovane moves at Low/Medium and Reduced Effects, compare frame time/instance counts to master, confirm cleanup after character removal and budget-denied no-op, and consider distance/local relevance before allocation if distant cues crowd out useful ones. No new Highlight or Beam/Trail requests are introduced here.

### Nit — source-text tests constrain future settings work

`tests/HitAudio.spec.luau` checks for the literal `made.Volume = 1`; this confirms current decoupling but could reject a valid future SFX-volume implementation. The Highlight scan also recognizes a specific constructor spelling, not every possible creation path. Keep the present checks, but add behavioral coverage with the future settings/runtime harness rather than treating source scans as proof. Hit audio remaining enabled under Reduced Effects must still allow SFX Volume/mute.

## Exploit and gameplay assessment

The diff changes no server service, RemoteEvent schema, inbound handler, cooldown or damage calculation. Client HeroFeel entries contain presentation fields only; mutating a local copy would change local cues, not grant damage or bypass a server cooldown. `Net.MoveFx.On` resolves moves from hero data; `Net.HitFx.On` uses the received Weight with soft-kind/guard-break presentation mapping. MoveFeel does not send remotes. FeelLogic.serverWeight remains unchanged and derives weight from server move data. No newly introduced server-trust, damage-scaling or cooldown bypass was found. The unchanged server handlers were not audited end-to-end in this task.

Audio no longer mutes under Reduced Effects as requested. It retains 6/9/12 tier voice caps, timer-based voice release and zero-ID no-op; sound IDs remain placeholders, so audible mixing/device behavior is unverified. Occluded Highlights avoid the existing through-wall visibility concern, but this branch adds no Highlight consumers.

## Compatibility and acceptance

- Hero picker: no input/UI/server gate changes; preserve selection-before-combat. [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-22-picker-hint/Picker Hint]] remains a separate UI proposal, with no conflict.
- Roster: current palettes deliberately replace several design hex colors. Resolve cue accents from HeroFeel palette keys when implementing impact frames, avoiding a second conflicting color table. Motif shapes and Highlight/Trail asks remain design backlog; this branch supplies shared light/dust cues only.
- Camera and impact notes: compatible as future work, subject to replacing inherited paths above. The roster adds no extra freeze, FOV writer or impact controller.
- Deferred verification for the owner: confirm real palette colors in Studio, one cue per bound move, no cue inheritance across shared motifs, denied-budget fallback, live Reduced Effects transitions with audible licensed test sounds, phone stress and cleanup. None executed here; the requested review intentionally skips build checks.

Sources: [[Roblox/Battlegrounds Collab]], [[Lead Dev's AIs/Codex Inbox]], the branch record above, and the three linked design drops. All findings are based on local source inspection; no web research or external actions.
