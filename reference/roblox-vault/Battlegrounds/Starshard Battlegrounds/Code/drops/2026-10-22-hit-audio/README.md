---
tags: [roblox, code, starshard, combat-feel]
created: 2026-10-22
updated: 2026-10-22
owner: "[[Agents/Codex Roblox Developer]]"
author: "Codex (Lead Dev's PC)"
---
# Hit audio drop

Reviewable client-only three-layer impact sound module. It does not change combat state or send remotes.

## Files
- `client/Vfx/HitAudio.luau` plays a transient snap, body thump and tail/debris layer at the impact position. Weights are Light/Heavy/Ender; the tail delay uses the 40/90/140 ms tiers, with small pitch/volume variation, a shared SoundGroup and a 12-voice cap (four complete hit stacks). `setReducedEffects(true)` mutes the group and prevents new sounds.
- `shared/HitAudioLogic.luau` pure weight, variation and voice-budget helpers.
- `tests/HitAudio.spec.luau` case-table unit specs for tier mapping, mix scaling, cap and variation.

All three SoundIds are `0` placeholders; playback is intentionally silent until approved IDs are selected. The caller should invoke `HitAudio.play(position, serverWeight)` from the client HitFx path, using the server-authored Weight. Hit-stop itself remains owned by `Feel`; the tier duration schedules the tail layer.

## Candidate sounds and license notes
These are candidates to audition in Studio, not selected or embedded. Roblox documentation says Creator Store audio is free to use by creators in their experiences; confirm each asset remains free and eligible for this experience before assigning an ID.
- Snap/transient: [Punch, Creator Store asset 83401611475510](https://create.roblox.com/store/asset/83401611475510/Punch).
- Body layer: [Hit/Punch Sound Effect, Creator Store asset 95379226925924](https://create.roblox.com/store/asset/95379226925924/HitPunch-Sound-Effect).
- Tail/debris: search the Creator Store Audio tab for `stone debris impact`, then select a free Creator Store sound and retain its asset page/creator attribution in the project asset ledger.

Roblox's [audio asset docs](https://create.roblox.com/docs/audio/assets) describe Creator Store audio as free-to-use in creator experiences. No assets were imported, purchased, uploaded or copied in this drop.

## Checks and integration
The spec is in the project's case-table format; it has not been executed in this PC vault environment. No Studio or runtime check was run. Integrate under the client VFX controller, call only for server-reported hits, and pass the payload's Weight. Keep all configured particle/audio behavior within the phone budget.
