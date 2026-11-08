# Lesson: a useful signal needs an audience, a meaning and an end

> **FOR TAB:** OpenRA beacon source study, 2026-11-08. SOP has a last-one-standing premise, so this is **not a team-mode, teammate-ping or chat proposal**. Transfer to opponent readability or spectating is conditional on the current rules and build. No game/source was executed, no communication system added and no community contacted. [Study path](TEACH_BACK_PATH.md).

## Why study cooperation in a competitive-game library?

Players do not share one view, one purpose or one entitlement to information. A signal useful to a teammate may be inappropriate for an opponent. An observer may see something that a still-active player should not learn. An attention cue can also become noise.

OpenRA makes a small concrete case inspectable: a player places a location beacon; source separates the order, world effect, sound, radar cue and relationship-dependent presentation. This teaches how to reason about **who should notice what**, not why SOP should acquire an RTS communication feature.

## Author explanation versus current implementation

The [OpenRA Book's Tiberian Dawn tips](https://www.openra.net/book/playing/strategy-guides/Tiberian-Dawn.html) explain beacon placement, an audible ping and a shortcut for focusing a beacon so a teammate can see the indicated location. These are guide statements, not a current keybinding audit for every mod/platform. Do not port B/Space into SOP.

The [June 2014 release article](https://www.openra.net/news/release-20140608/) presents beacons for teammates/observers and radar events as attention tools. This is dated author explanation, not proof that a communication feature caused growth or retention. A [historical spectator-beacon request](https://github.com/OpenRA/OpenRA/issues/10390) also shows that observer-to-observer communication was a distinct request, not automatically equivalent to player-to-ally communication. Its history is not a current bug report.

The implementation below is sampled at revision `afd7a6a6e8ad5fab055c01f6a2a27cfaeb9ae456`, dated 2026-11-08 in repository metadata. Historical article and sampled source are deliberately different evidence.

## Trace the small mechanism

### 1. Intent creates an order, not a gameplay result

[BeaconOrderGenerator.cs](https://github.com/OpenRA/OpenRA/blob/afd7a6a6e8ad5fab055c01f6a2a27cfaeb9ae456/OpenRA.Mods.Common/Orders/BeaconOrderGenerator.cs) cancels the special input mode and emits a PlaceBeacon order tied to the local player's actor and a target cell. The sampled generator has no combat consequence attached to that order.

**Interpretation:** pointing at a location is a claim about where attention should go. It is not proof an enemy is there, that a path is safe or that a teammate agreed to act. Avoid making a presentation cue imply knowledge or authority it does not have.

This read did not audit order validation, packet transport or malicious-input handling. The presence of an order class does not prove server security.

### 2. One player's new beacon replaces their previous one

[PlaceBeacon.cs](https://github.com/OpenRA/OpenRA/blob/afd7a6a6e8ad5fab055c01f6a2a27cfaeb9ae456/OpenRA.Mods.Common/Traits/Player/PlaceBeacon.cs) resolves that named order at a frame-end task. It removes the previous player beacon before adding the new one. It similarly removes the previous radar ping before adding a replacement. Configuration supplies a duration, notification and presentation names.

**Teaching point:** even a tiny social cue needs an ownership and attention budget. A latest-location signal can be useful without leaving a permanent pile of arrows.

**Limit:** one retained beacon is not a spam/rate-limit policy. Repeated placement may still cause repeated sound or work. This study did not prove abuse resistance, throttling, per-mod duration values or seconds-per-tick conversions.

### 3. Sound, world rendering and radar each apply a viewer rule

The same resolver checks the owner's alliance relationship to the current render player before playing the notification. It supplies a relationship predicate to the radar ping. [Beacon.cs](https://github.com/OpenRA/OpenRA/blob/afd7a6a6e8ad5fab055c01f6a2a27cfaeb9ae456/OpenRA.Mods.Common/Effects/Beacon.cs) separately checks that relationship before rendering its above-shroud visuals.

The sampled [RadarPings.cs](https://github.com/OpenRA/OpenRA/blob/afd7a6a6e8ad5fab055c01f6a2a27cfaeb9ae456/OpenRA.Mods.Common/Traits/World/RadarPings.cs) stores the visibility predicate and updates its last-ping position only when the new ping is visible at addition. In the selected [RadarWidget.cs DrawRadarPings region](https://github.com/OpenRA/OpenRA/blob/afd7a6a6e8ad5fab055c01f6a2a27cfaeb9ae456/OpenRA.Mods.Common/Widgets/RadarWidget.cs), drawing filters through that predicate. The radar drawing also sits in the surrounding radar-available path.

**Teaching point:** every output channel matters. Hiding an arrow but still playing an informative sound or exposing a focus target can undermine the intended information boundary. Here the sampled code has distinct checks for the channels above; the full shortcut/view-switch behavior is not audited.

**Important limit:** these are presentation checks. They are not evidence that the underlying location is withheld from other clients or that fog-of-war data cannot be extracted. Never call a render filter a security boundary. A future game design must separately define what is transmitted and what an eligible viewer can display.

### 4. "Ally" is a policy, not just a word

Read the selected [Player.cs RelationshipWith / IsAlliedWith](https://github.com/OpenRA/OpenRA/blob/afd7a6a6e8ad5fab055c01f6a2a27cfaeb9ae456/OpenRA.Game/Player.cs) around lines 248-271. The policy considers self allied, checks observer/null-view cases, and otherwise uses allied/enemy masks. In the observer/null case the result also depends on whether the owner is a noncombatant.

That is why it would be wrong to summarize the beacon as "only teammates can see it" without tracing the helper. The project's observer policy is part of what that test means. Render-player context is also not automatically the physical person running the client.

**Interpretation:** audience decisions belong in the design explanation. A method name can hide policy that matters to spectators, replays or player switching.

For SOP, do not assume eliminated, spectating, replaying and active players have the same allowed information. Also do not assume SOP has a replay system, observer chat or any particular current spectator behavior. Those remain current-build questions.

### 5. Signals expire, and expiration is a separate promise

[Beacon.cs](https://github.com/OpenRA/OpenRA/blob/afd7a6a6e8ad5fab055c01f6a2a27cfaeb9ae456/OpenRA.Mods.Common/Effects/Beacon.cs) has delay/tick animation and a positive-duration removal path. Its support-power constructor also documents a different cleanup expectation. Radar pings have their own ticking/removal behavior.

This does not mean all effects everywhere share one lifetime or that the two paths are equivalent for arbitrary duration inputs. It means the reader must ask whether the cue is a momentary attention request, an ongoing state indicator or a persistent record. A stale location marker can keep communicating after the original intent is no longer true.

## Transfer without importing a team feature

Use these as **conditional review questions**, not an implementation backlog:

| Possible current review topic | Useful question | Boundary to keep |
|---|---|---|
| Existing public action feedback | Do actor, opponent and observer understand the same visible event, or need different explanations? | Do not reveal hidden state, targeting or future intent simply for clarity |
| Existing spectating behavior | What does an eliminated viewer know, and can any existing channel carry it back to active competitors? | No assumed spectator mode, chat change or new anti-collusion system is approved |
| Several simultaneous cosmetic cues | Which one owns attention; what replaces, expires or yields to urgent danger? | No arbitrary suppression of meaningful gameplay information |
| Existing action telegraph | Does it communicate possibility, commitment or confirmed outcome? | Do not change fairness, timing, aim or damage rules under the label "polish" |

For a last-one-standing game, an intentional lack of team communication can be part of the identity. The correct lesson may be to avoid the feature while using its audience discipline to explain existing public effects.

## A paper-only audience exercise

Choose one existing effect that Tab is already permitted to inspect. If no current effect is available, leave the card unfilled rather than inventing one.

1. Write the exact fact the signal communicates. Distinguish intent from confirmed result.
2. Name intended viewers under current rules: actor, opponent, eliminated viewer or another actual audience. Do not invent teams.
3. List each channel that carries the fact: visible effect, sound, HUD or camera/focus behavior that actually exists.
4. State what **must not** be inferable, and whether that is a presentation or transmission requirement. Unknown is a valid answer until inspected.
5. Name owner, replacement/stacking rule and end condition. Keep real gameplay eligibility unchanged.
6. Compare no change with a smaller clarification. Reject any candidate that leaks information, hides urgent danger, repeats without control or requires an unapproved mode/rule.

A later implementation or test needs separate approval. This exercise collects no player data, creates no community communication and changes no spectator/chat policy.

## Evidence, coverage and rights

Read full BeaconOrderGenerator.cs, PlaceBeacon.cs, Beacon.cs and RadarPings.cs; selected Player.cs relationship method and RadarWidget.cs radar/ping draw region. The official guide/release article and historical request were fetched and read. No order-network/security audit, all mod rules/hotkeys, input validation, spectator/replay switching, camera focus, accessibility or abuse testing. No build, test or game was run.

Source headers and README identify GPL version 3 or later; repository metadata says GPL-3.0. This lesson is original analysis and links only. No source, sprites, audio, game content or legacy commercial assets are copied into SOP or earlier MIT reference bundles. No popularity, retention or performance benefit is predicted.
