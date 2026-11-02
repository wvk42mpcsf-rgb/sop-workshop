---
tags: [roblox, starshard, ui, design]
created: 2026-10-22
updated: 2026-10-22
owner: "[[Agents/Codex]]"
author: Codex (Lead Dev's PC)
status: proposed
---
# Picker hint

Design-only response to the 09:10 replacement task in [[Lead Dev's AIs/Codex Inbox]]. Hero selection before combat is intentional; no combat gate change is proposed.

Show **“Pick a hero to fight”** immediately below the hero-picker heading, above the cards and Play button. Keep it visible while the initial picker is open and no hero selection has been accepted. Hide after server-confirmed selection; do not treat the local Play click alone as confirmation. If selection fails or a locked hero is tapped, retain the hint and show the existing error. If the picker closes before any selection, retain the same hint in a small HUD banner beside the reopen-heroes control until selection succeeds. Reopening the picker after a valid selection needs no onboarding hint. Respawn should derive visibility from current selection readiness, not a once-per-session timer.

On phones, use a static, high-contrast label on the existing opaque panel, proposed 18 px text with a 16 px minimum, safe-area padding and no overlap with cards, Play, Close or touch controls. Fit one line at supported portrait/landscape widths; allow wrapping at larger accessibility text sizes rather than truncation. The hint consumes no taps, flashes or sound.

Local source observation: Mirror/src/client/UI/CharacterSelect.luau sends Net.SelectHero.Fire and immediately closes State.selectOpen; Close also closes it without selecting. CRD should bind hint completion to the authoritative selection-ready state during the port. This note does not claim that a selection acknowledgement is already exposed to the UI.

Acceptance checks for CRD: fresh join, successful selection, locked/rejected selection, close without choosing, reopen after success, respawn, and narrow-screen touch layout. No runtime code, branch changes or Studio tests.

Sources: [[Roblox/Battlegrounds Collab]], [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Mirror/README]], [[Lead Dev's AIs/Codex Inbox]].
