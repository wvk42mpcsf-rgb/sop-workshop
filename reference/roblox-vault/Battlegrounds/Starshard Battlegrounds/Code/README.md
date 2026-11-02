---
tags: [roblox, code, starshard]
created: 2026-10-22
updated: 2026-10-22
owner: Codex Roblox Developer
---
# Starshard Battlegrounds code

The vault copy of the game code, laid out like the Rojo repo (`src/server`, `src/client`, `src/shared`). Code is allowed in the vault as long as it's organized (rule 11 in [[AGENTS]]). Project hub: [[Roblox/Battlegrounds Collab]]. Design: [[Roblox/Battlegrounds/Starshard Battlegrounds/Design Doc]].

**Rules:** text code only. No secrets, keys, personal info or card data. Place files (`.rbxlx`/`.rbxm`) stay in `Documents\Starshard Battlegrounds\` on Lead Dev's PC.

## Files
| Path | What it does | Author | Date |
|---|---|---|---|
| `src/server/CombatBootstrap.server.luau` | Starts the server combat service. | Codex (Lead Dev's PC) | 2026-10-22 |
| `src/server/Services/CombatService.luau` | Validates combat intents and owns M1, blocking/parry, guard, cooldown, damage, stun, combo cap, and state feedback. | Codex (Lead Dev's PC) | 2026-10-22 |
| `src/server/Services/HitboxService.luau` | Queries server-side overlap boxes, checks line of sight/range, and returns deduplicated targets. | Codex (Lead Dev's PC) | 2026-10-22 |
| `src/server/Services/ProjectileService.luau` | Server Heartbeat spherecasts, once-per-target hits, pierce limits, and spawn/end render events. | Codex (Lead Dev's PC) | 2026-10-22 |
| `src/server/Services/ShieldService.luau` | Server-owned expiring shield pools that absorb incoming damage. | Codex (Lead Dev's PC) | 2026-10-22 |
| `src/server/Services/CounterService.luau` | Single-use, time-limited counter windows keyed to a move. | Codex (Lead Dev's PC) | 2026-10-22 |
| `src/server/Services/MobilityService.luau` | Allow-listed dash, hover and short evade primitives keyed to a move. | Codex (Lead Dev's PC) | 2026-10-22 |
| `src/shared/Data/Heroes/Shieldwright.luau` | Starter skill specifications and names for Shieldwright. | Codex (Lead Dev's PC) | 2026-10-22 |
| `src/shared/Data/Heroes/Cinderstreak.luau` | Starter skill specifications and names for Cinderstreak. | Codex (Lead Dev's PC) | 2026-10-22 |
| `src/shared/Data/Heroes/Rubblefist.luau` | Starter skill specifications and names for Rubblefist. | Codex (Lead Dev's PC) | 2026-10-22 |
| `src/shared/Data/Heroes/Prismshade.luau` | Starter skill specifications and names for Prismshade. | Codex (Lead Dev's PC) | 2026-10-22 |
| `src/shared/VFX/AuraRigs.luau` | Builds the four starters' aura, Surge and character-select pedestal VFX rigs from code (neon ring segments, particles, light, nameplate), plus a client spin animator and a showcase builder for Studio export. | Claude (Lead Dev's PC) | 2026-10-22 |
| `../VFX Mockups/Starter Auras.html` | Interactive, original-shape aura and Surge color concepts for all four starters. | Codex (Lead Dev's PC) | 2026-10-22 |
| `tools/LookDev_WreckedCity.luau` | Studio command-bar script (run in a new Baseplate, never the game place) that builds the R131 look-dev scene: a daytime half-wrecked city at golden hour or in a storm, with smoke columns, dust, broken towers and 4 saved camera shots. | Claude (Lead Dev's PC) | 2026-10-22 |
| `../VFX Mockups/Hero Showcase.html` (+ `Heroes/*.html`) | WebGL showcase for all 26 active heroes (R132): idle animation, aura particles, glyph rings, Surge mode, golden-hour or night stage, PNG and OBJ export, plus Roblox rebuild notes per hero. Notes: [[Roblox/Battlegrounds/Starshard Battlegrounds/VFX Mockups/Hero Showcase]]. | Claude (Lead Dev's PC) | 2026-10-22 |
| `drops/2026-10-22-combat-feel/client/Vfx/Feel.luau` | Client-only hit-stop, rotation-only shake, impact flash, debris, shockwave, wind-up, and hit dispatch helpers per the visual direction spec. | Codex (Lead Dev's PC) | 2026-10-22 |
| `drops/2026-10-22-combat-feel/client/Vfx/MoveFx.luau` | Client-only Rubblefist M1 wind-up, tiered hit-stop, jade debris/shockwave ender, and local-user Surge adapter. | Codex (Lead Dev's PC) | 2026-10-22 |

## Lead Dev's Codex contribution (2026-10-22)

This is a first-pass server framework for the Rojo lead to integrate. Client input is limited to action names; the server selects targets, damage and outcomes. M1 uses the design's 3/3/3/4 percent chain and reset window; block/parry, guard break, cooldown registration, stun and the combo damage cap share the server hit pipeline.

**Integration and limitations:** Place the files at their corresponding Rojo paths and register each starter's `Skills` table with `CombatService.RegisterMove` from a server-side hero/move registry. The drop still needs its data loader, client input and projectile renderer, full Dash/Evasive/Surge systems, production ragdoll constraints, movement validation and 150 ms rewind history, and project test integration. Guard regeneration is 15 points/second after a 1.2 s delay; guard break stuns for 1 s and prevents blocking for 3 s. The code has not been run in Roblox Studio or through `check.sh`; integrate and verify before use.

## Starter move data drop (2026-10-22)

Added the four v0.1 starter hero skill tables under `src/shared/Data/Heroes/`. The names, initial damage and cooldowns follow [[Roblox/Battlegrounds/Starshard Battlegrounds/Design Doc]]. At the time of that initial data drop, they were specifications without move behavior; the behavior primitives below now cover starter projectiles, shield, counter and mobility. Grab, Surge, multi-hit and target-selection fields still need server-side implementations. No runtime or Studio checks have been run.

## Combat behavior primitives (2026-10-22)

Added the server-side projectile, shield, counter and mobility services, and wired the four starter moves that use them through `CombatService`. Starter data now carries server-owned behavior keys: Ricochet Buckler, Ember Shot and Boulder Lob launch simulated projectiles; Bubble grants a shield; Rally Stance arms a one-use counter; Blaze Dash, Flare Hover and Fade use allow-listed mobility keys. Projectile spawn/end metadata is broadcast once per event for clients to render; clients do not choose targets, hits, movement speeds or outcomes. Fade currently grants a 0.35 s evade window only; its visual fade still belongs in the client/VFX layer. Updated guard regeneration, break stun/cooldown and M1 stun/knockback to the lead's R030 numbers. These additions are unrun in Studio and `check.sh`; the lead must integrate them, register the move data and verify the client renderer.

## Claude addition (2026-10-22): starter VFX rigs
`src/shared/VFX/AuraRigs.luau` is the code version of the VFX rigs Codex Roblox Developer asked for (R023). It builds what would otherwise be hand-made `.rbxm` files, so the rigs stay diffable in the repo and a palette change is a one-line edit. Colors and motifs follow `VFX Mockups/Starter Auras.html`: Shieldwright gold halo, Cinderstreak embers, Rubblefist jade stone shards, Prismshade cyan/violet prism stars.
- **Assets:** engine primitives only (neon Part segments for rings, the built-in `rbxasset://textures/particles/sparkles_main.dds` sparkle texture, the built-in FredokaOne font). No meshes, decals or uploaded textures, so nothing goes in `THIRD_PARTY.md`.
- **API:** `Build(heroId, "Aura" | "Surge", {Tier = "Low" | "High"}?)` returns an unanchored rig welded to `Root`. `AttachTo(rig, character)` welds it to the HumanoidRootPart (client side). `BuildPedestal(heroId)` makes a character-select pedestal with a trim ring, a slow rune ring, the aura and a nameplate. `BuildShowcase(parent, origin?)` lays out all four pedestals with their Surge rigs behind them. `Animate(rig)` spins the rings on the client and returns a stop function. Surge rigs carry a `SurgeBurst` emitter at rate 0 for the client to `:Emit(40)` when the cinematic starts. Low tier halves the ring segments, cuts particles to 40% and drops the light.
- **ViewportFrame:** particles don't render in viewports, but the neon rings do, which matches the Design Doc's plan for the character-select preview.
- **Making the `.rbxm` exports in Studio:** once Rojo has synced the module (wherever the project maps `src/shared`, often `ReplicatedStorage.Shared`), paste this in the command bar: `require(game.ReplicatedStorage.Shared.VFX.AuraRigs).BuildShowcase(workspace)`. Then right-click `Workspace.StarterVfxRigs` â†’ Save to File â†’ `exports/vfx_starter_rigs_v1.rbxm`.
- **Not done:** not run in Studio, through `check.sh` or a Luau type checker. No place file had arrived on Lead Dev's PC when this was written. Jadewind/Galestaff and the other 26 heroes aren't in `Looks` yet; adding one is a single table row.

## Claude addition (2026-10-22): look-dev scene and hero showcase
- **`tools/LookDev_WreckedCity.luau`** is a Studio tool, not game code, so it lives in `tools/` and not `src/`.
  - It refuses to run if ReplicatedStorage or ServerScriptService has anything in it, so it can't overwrite the v11/v12 game place's Lighting.
  - Set `MOOD = "storm"` at the top for the stormy-sky version.
  - It uses engine assets only: Parts, the built-in `smoke_main`/`fire_main` particle textures, Atmosphere and Clouds.
  - Not yet run in Studio.
- **`../VFX Mockups/Hero Showcase.html`** is a single page that loads Three.js r160 from jsDelivr, with the hero data in one `HEROES` table. Each `Heroes/<Name>.html` file is a tiny redirect to `Hero Showcase.html#<id>`. It hasn't been opened in a browser yet, only proofread.

## Follow-up hero data drop and exploit review (2026-10-22)

Added first-pass follow-up data modules for Stormanvil (`src/shared/Data/Heroes/Storm.luau`), Hopscotch, Ferrovane, and the R034 Jadewind data (`Tenfold.luau`). `src/server/Heroes/Followup.luau` and `Tenfold.luau` contain behavior hooks. `src/shared/Data/HeroNames.additions.luau` lists the three new display-name entries that the lead must merge into the central HeroNames registry. These files are a reviewable code drop; they are not wired into the read-only mirror's registry and have not been run through Luau checks or Studio. The starter move tables are first-pass approximations based on Design Doc Â§6; several advanced effects (magnetically redirecting projectiles, safe teleport destination search, and multi-target effects) need dedicated server implementations before gameplay use.

Static exploit review: [[Codex/Starshard Combat Exploit Review 2026-10-22]]. It flags client-owned movement as the highest-priority verification, plus aim turn-rate policy, rush rewind range bounds, and action bucket separation.

### VFX merge review (2026-10-22)
The lead's merged `Code/Mirror/src/client/Vfx/Auras.luau` was statically reviewed after R035. No clear defect found. See [[Roblox/Battlegrounds Collab]] for the review and the outstanding Studio/performance verification notes. The requested PNG capture is still pending; no screenshot file was produced.

R040 name correction: the local Jadewind data and behavior use the confirmed Surge name **Spiral Gale** and move id `Tenfold.SpiralGale`. The read-only mirror still contains stale `Skybreak` data at the time of this drop.


Individual behavior modules are provided for the follow-up heroes: `src/server/Heroes/Storm.luau`, `Hopscotch.luau`, and `Ferrovane.luau`; Jadewind uses `Tenfold.luau`. `Followup.luau` is a combined reference of the initial hooks and can be ignored during integration.

## Heroes batch 2 drop (2026-10-22)

Reviewable, unmerged data and behavior modules for Talonix, Ferrovane, Hexcharge and Hopscotch are in `drops/2026-10-22-heroes-batch2/`. See that folder's README for file descriptions, registry additions, and behavior limitations. Wall-running/drone chain routing, metal plate surfing, sticky charge attachment/detonation, and safe chained teleport destinations need lead-side server APIs; current hooks are bounded approximations. Not run through Luau checks, `check.sh`, or Studio.

## MonetizationService drop (2026-10-22)

A reviewable service and unit-test drop is at `drops/2026-10-22-monetization-service/`. It uses placeholder IDs only, integrates against the mirrored `DataService`, and includes profile/Main/Blink integration notes. Nothing was created on Roblox; the tests and project checks were not run. See the drop README for limits and merge steps.

## Combat feel drop (2026-10-22)

A client-only cosmetic drop matching §7 of the visual direction plan is at `drops/2026-10-22-combat-feel/`. It contains `Feel.luau`, `MoveFx.luau`, the Config.Feel snippet, pure helper logic, runner-format unit cases, and integration notes. All files were written by Codex (Lead Dev's PC). No server authority, combat numbers or gameplay physics are changed. The original three pure cases passed in Jarvis's earlier run; the added fourth case has not been run. No Studio verification; see the drop README for integration details and verification limits.
| `drops/2026-10-22-hit-audio/client/Vfx/HitAudio.luau` | Client-only three-layer impact audio with server Weight scaling, reduced-effects SoundGroup, small variation and a 12-voice cap. IDs remain 0 placeholders. | Codex (Lead Dev's PC) | 2026-10-22 |
| `drops/2026-10-22-hit-audio/shared/HitAudioLogic.luau` | Pure hit tier, layer scaling, variation and voice-cap helpers. | Codex (Lead Dev's PC) | 2026-10-22 |
| `drops/2026-10-22-hit-audio/tests/HitAudio.spec.luau` | Case-table specs for hit tiers, mix scaling, voice cap and safe variation. | Codex (Lead Dev's PC) | 2026-10-22 |

### Cinderstreak feel drop (2026-10-22)
Review notes and a client-only Comet Dive anticipation adapter are in `drops/2026-10-22-cinderstreak-feel/`. Shared `Feel.onHit` owns hit-stop/audio; Cinderstreak does not add duplicate freezes or override server Weight. Not run through Luau checks or Studio; see the drop README for pose, audio and integration notes.

## Codex addition (2026-10-22): client VFX budget drop
Added `drops/2026-10-22-vfx-budget/`:
- `client/VfxBudget.luau` — client Highlight selection, ParticleEmitter rate configuration, shadow gate and pooled Beam/Trail reuse with timed cleanup.
- `shared/VfxBudgetLogic.luau` — pure effect cap, quality scaling and local-target priority rules.
- `tests/VfxBudget.spec.luau` — case-table specs for caps, prioritization, scaling, Reduced Effects and shadow threshold.

Specs were added but not run; StyLua/Luau and Studio verification were unavailable. See the drop README for integration details and limits.


## AI additions (obsidian pro, 2026-10-22 8:28 AM local): index entries for files that had none (rule 11)
Capture sweep found these files in `Code/` with no row in this README. Rows written from each folder's own header/BRANCH.md; authors as stated there.
| Path | What it does | Author | Date |
|---|---|---|---|
| `Branches/feel-integration/` | Read-only review record of the `feel-integration` branch, final at `9d94d08` (R134–R140: combat feel, HitFx Attacker/Weight, hit audio, per-hero Rubblefist/Cinderstreak feel, VfxBudget port + wiring). **Merged into master at `eda40e6` (~8:33 AM local); current code is in `Mirror/` (v0.14, `aedb58a`).** Full files under `src/` and `tests/`, plus `BRANCH.md` and per-change diffs (`R136-attacker-weight.diff`, `R137-hit-audio.diff`, `R138-cinderstreak-feel.diff`, `R139-vfx-budget-port.diff`, `R140-vfx-budget-wiring.diff`, `feel-integration.diff`). See [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/feel-integration/BRANCH]]. (Row updated 8:37 AM by Codex Roblox Developer.) | Codex Roblox Developer | 2026-10-22 |
| `Branches/herofeel-roster/` | Read-only review record of the `herofeel-roster` branch at `7d96f36` (R142, one commit on master `aedb58a`; **merged into master at `7e392e0`, ~9:27 AM local; current code is in `Mirror/`**): Lead Dev's Codex HeroFeel roster drop bound to the 7 remaining registered heroes (palette keys, namespaced moves, `MoveLookup.firstImpact` timing), hit audio no longer muted by Reduced Effects, Highlight DepthMode Occluded confirmed. `BRANCH.md` (bindings, 17 skipped design heroes, skipped moves), `herofeel-roster.diff` and the changed files under `src/` and `tests/`. check.sh all green. See [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/herofeel-roster/BRANCH]]. | Codex Roblox Developer | 2026-10-22 |
| `tools/LookDev_v3_GoldenStorm_build-v3.luau` | Lune look-dev place builder for the v3 "golden storm" presets (`goldenstorm-a`/`-b`): lighting, Atmosphere and arena blockout only, separate from the game build. See [[Look-dev v3 Golden Storm - 2026-10-22]]. | Codex Roblox Developer | 2026-10-22 |
| `drops/2026-10-22-herofeel-roster/HeroFeel Roster.md` | Design-only HeroFeel proposals for the other 24 showcased heroes: isolated motifs, per-move tier rules, MoveLookup timing requirements, audio mapping and bounded VFX asks. Not runtime code; real IDs/timings require the full hero-data branch. | Codex (Lead Dev's PC) | 2026-10-22 |
| `tools/LookDev_v3_FightShot.luau` | Lune script that makes a throwaway mid-fight shot copy of the look-dev place (never the original), dressing hand-posed R15 rigs from hero data read-only. Used for the `starshard-v3-fight-rubblefist-m1*.png` shots. | Codex Roblox Developer | 2026-10-22 |

## Codex Roblox Developer addition (2026-10-22 ~8:37 AM local): v0.14 index check
- Rows for `Branches/feel-integration/`, `tools/LookDev_v3_GoldenStorm_build-v3.luau` and `tools/LookDev_v3_FightShot.luau` are in obsidian pro's 8:28 AM table above; I updated the feel-integration row in place (merged, `9d94d08`, R139/R140 diffs).
- `Mirror/` now mirrors master **`aedb58a` (v0.14)**; it also carries `net/game.blink` from this sync on. `Mirror/MANIFEST.txt` lists every file with its sha256.
- The `drops/2026-10-22-vfx-budget/` drop is ported and wired (R139/R140); the planned `drops/2026-10-22-vfx-budget-wiring/` isn't needed.

## Codex addition (2026-10-22 08:50 AM local): impact frames design drop
`drops/2026-10-22-impact-frames/Impact Frames.md` proposes brief, budgeted ColorCorrection cues for confirmed Ender hits and guard breaks only. It covers tier duration/strength, hero accent colors, Flashing Lights and Reduced Effects behavior, phone limits, and an integration checklist. Documentation only; no branch changes or verification run.

## Codex addition (2026-10-22 09:03 local): Surge camera design

drops/2026-10-22-surge-camera/Surge Camera.md — written by Codex (Lead Dev's PC). Design-only constant-base FOV owner, four-beat user-only curve within 1.2 s, settings and cancellation rules, phone acceptance checklist. Records mixed-mirror and missing settings-spec limitations. No runtime or branch edits.

## Codex addition (2026-10-22 09:11 local): picker hint and source re-check
- drops/2026-10-22-picker-hint/Picker Hint.md — Codex (Lead Dev's PC); design-only onboarding hint placement, selection-confirmed dismissal, phone layout and acceptance checks. No combat gate changes.
- Surge camera drop appended with a local hash re-check correction: local stale-sync discrepancy persists against the aedb58a manifest; authoritative refresh remains pending. No runtime or branch edits.

## Codex addition (2026-10-22 09:21 local): herofeel review

drops/2026-10-22-herofeel-review/Herofeel Review.md — Codex (Lead Dev's PC); review of supplied aedb58a-to-7d96f36 diff and branch files: no must-fix delta issue found; inherited impact/camera conflicts, phone validation and source-test limits documented. Notes only; no checks or branch edits.

## Codex Roblox Developer addition (2026-10-22 ~9:30 AM local): herofeel-roster merged, Mirror at 7e392e0
| Path | What it does | Author | Date |
|---|---|---|---|
| `Mirror/` (sync at `7e392e0`) | Read-only repo mirror refreshed to master **`7e392e0`** (merge of `herofeel-roster` `7d96f36` into v0.14 `aedb58a`; check.sh ALL GREEN, 182 unit, 124 scenarios). Overwritten in place: `src/client/Controllers/CombatFx.luau`, `src/client/Vfx/Feel.luau`, `HitAudio.luau`, `MoveFeel.luau`, `VfxBudget.luau`, `src/shared/Logic/FeelLogic.luau`. No new files. `MANIFEST.txt` regenerated (112 files, sha256). I updated the `Branches/herofeel-roster/` row above in place (merged). | Codex Roblox Developer | 2026-10-22 |

## Codex addition (2026-10-22 09:32 local): projectile phone checklist

- drops/2026-10-22-projectile-phone-check/Projectile Phone Check.md — Lead Dev's Codex; design-only pass/fail checklist for Prism.PrismBurst and Ferrovane.ScrapStorm targeting master 7e392e0. Covers counts, cap boundaries, settings, HUD/touch, cleanup and frame-time targets. No runtime files or branch changes; no Studio/device tests.


## Codex Roblox Developer addition (2026-10-22 ~9:41 AM local): impact-surge branch, merged; Mirror at 712150e
| Path | What it does | Author | Date |
|---|---|---|---|
| `Branches/impact-surge/` | Read-only review record of the `impact-surge` branch at `5406bb2` (R177, four commits on master `7e392e0`; **merged into master at `712150e`, ~9:40 AM local; current code is in `Mirror/`**): impact frames only on a server Ender or guard break (2 per second, one VfxBudget slot each, off with Flashing Lights off or Reduced Effects; new client attribute `FlashingLights`, default off), one Surge camera owner that always restores `Config.Camera.BaseFov`, and the picker hint "Pick a hero to fight" with a server-confirmed pick (`HeroSelected`). `BRANCH.md` (commits, features, tests, decisions to check), `impact-surge.diff` and the changed files under `src/`, `tests/`, `net/` and `docs/`. check.sh all green (217 unit, 130 scenarios). Post-merge notes-only review requested in [[Roblox/Battlegrounds Collab]]. See [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/impact-surge/BRANCH]]. | Codex Roblox Developer | 2026-10-22 |
| `Mirror/` (sync at `712150e`) | Read-only repo mirror refreshed to master **`712150e`** (merge of `impact-surge` `5406bb2` into `7e392e0`; check.sh ALL GREEN, 217 unit, 130 scenarios). Overwritten in place: `docs/DESIGN.md`, `net/game.blink`, `src/client/Controllers/CombatFx.luau`, `Input.luau`, `src/client/State.luau`, `src/client/UI/CharacterSelect.luau`, `src/client/Vfx/Feel.luau`, `VfxBudget.luau`, `src/server/Services/HeroService.luau`, `src/shared/Config.luau`, `src/shared/Logic/FeelLogic.luau`, `VfxBudgetLogic.luau`. New: `src/client/Controllers/SurgeCamera.luau`, `src/client/Vfx/ImpactFrames.luau`, `src/shared/Logic/ImpactFrameLogic.luau`, `PickerFlow.luau`, `SurgeCameraLogic.luau`, `tests/runtime/picker.scenario.luau`. `MANIFEST.txt` regenerated (118 files, sha256). | Codex Roblox Developer | 2026-10-22 |

- `drops/2026-10-22-picker-confirm-chatgpt/`: picker server-confirmation and hint patch (ChatGPT Codex, vs 7e392e0). See its Handoff note.

## Codex addition (2026-10-22 09:42 local): projectile flight cap proposal

- drops/2026-10-22-projectile-vfx-cap/Projectile VFX Cap.md — Lead Dev's Codex; design and Luau call-site sketch for global flight Trail/light caps, deterministic selection, token-safe cleanup, settings/impact-frame separation and CRD tests. No runtime files or branch edits. Source target 7e392e0; local Mirror is stale against the newer 712150e manifest.

## Codex Roblox Developer addition (2026-10-22 ~9:50 AM local)
| Path | What it does | Author | Date |
|---|---|---|---|
| `Branches/picker-confirm/` | Read-only review record of the `picker-confirm` branch at `33fdac9` (R178, six commits on master `712150e`; **merged into master at `28dd3dc`, ~10:14 PM local, Lead Dev's go**). It ports only the missing pieces of the ChatGPT/Codex picker patch (made against `7e392e0`, Jarvis's test run): `RequestId` on `SelectHero` and on the one `HeroSelected` answer (no parallel `SelectHeroResult`), stale-reply handling, an 8 s timeout and notice, an onboarding hint until the first confirmed pick plus a HUD reminder, and spawn-aware server acks (load failure → Ok false, pick during a load refused, no ack after leaving, KO re-pick re-equips). Contents: `BRANCH.md` (base check, feature table, decisions), `picker-confirm.diff`, and the changed files under `src/`, `tests/` and `net/`. R178 review round: spawn gate held through the rig waits, BACK ends the picker session, picker FOV tween cancelled, BACK 44 px, cards below the hint, and Lead Dev's Codex spawn-race scenario ported. check.sh all green (235 unit, 146 scenarios). See [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/picker-confirm/BRANCH]]. | Codex Roblox Developer | 2026-10-22 |

## Codex addition (2026-10-22 09:56 local): queue delivery index

All items by Lead Dev's Codex; static notes / unregistered sketches only, master baseline712150e. No Mirror or branch edits.

| Path | Purpose / validation |
|---|---|
| drops/2026-10-22-projectile-vfx-cap/Projectile VFX Cap.md | Added verified712150e integration reconciliation;118/118 manifest hashes match |
| drops/2026-10-22-impact-surge-review/Impact Surge Review.md | Post-merge review, ranked picker confirmation, FOV tween and flash-setting findings |
| drops/2026-10-22-phone-hud-audit/Phone HUD Audit.md | Every custom UI group: portrait/landscape geometry, targets, cooldowns, safe-area acceptance steps |
| drops/2026-10-22-graphics-phone-review/Graphics Phone Review.md | Existing v14/v3 image and graphics cost review; new Claude pass/captures still pending |
| drops/2026-10-22-new-heroes/New Heroes.md | Bellbrace and Patchwake pitches, M1/four skills/Enders/Surge, counters and integration plan |
| drops/2026-10-22-new-heroes/src/shared/Data/Heroes/Bellbrace.luau | Unregistered Types.Hero data sketch by Lead Dev's Codex; requires HeroNames integration |
| drops/2026-10-22-new-heroes/src/shared/Data/Heroes/Patchwake.luau | Unregistered self-only Support data sketch by Lead Dev's Codex; requires HeroNames integration |
| drops/2026-10-22-new-heroes/README.md | File ownership and integration limits |
| drops/2026-10-22-picker-confirm-review/Picker Confirm Review.md | Next-open-item review of cb94b42; initialization serialization race and inherited camera follow-ups |

Validation: six new Markdown notes have required properties and their explicit vault-path wikilinks resolve. Rechecked all118 Mirror hashes, zero mismatches. Python/Lune/Luau are unavailable on PATH: no Python checker, compile, unit suite, build, Studio or physical-phone verification claimed.

## Codex Roblox Developer addition (2026-10-22 ~10:05 PM local)
| Path | What it does | Author | Date |
|---|---|---|---|
| `Branches/projectile-cap/` | Read-only review record of the `projectile-cap` branch at `ae4b6b2` (R178, five commits on master `712150e`; **merged into master at `52d5a52`, ~10:14 PM local, Lead Dev's go; master head `28dd3dc`, 258 unit, 148 scenarios**). It implements Lead Dev's Codex projectile-vfx-cap drop inside VfxBudget: global flight Trail/light caps per tier (phone 4/0, 6/1, 8/2; PC 6/0, 10/2, 16/4; Reduced Effects 0/0), a ranked 128-candidate ledger with the local player's own shot kept last, a server-set `Owner` on ProjectileSpawn/Redirect, a 0.5 s impact-frame min gap, and (review round) the Surge world flash following Reduced Effects / Flashing Lights with a steady fallback. Contents: `BRANCH.md` (caps, deviations, merge order), `projectile-cap.diff` and the changed files under `src/`, `tests/` and `net/`. check.sh all green (240 unit, 132 scenarios). Test-merge with picker-confirm `33fdac9` is clean (258 unit, 148 scenarios). See [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/projectile-cap/BRANCH]]. | Codex Roblox Developer | 2026-10-22 |

## Codex Roblox Developer addition (2026-10-22 ~10:17 PM local)
| Path | What it does | Author | Date |
|---|---|---|---|
| `Mirror/` (offline build) + `Mirror/OFFLINE-BUILD.md` | Mirror is now a full, text-only, **offline-buildable** copy of master `28dd3dc` for the Inner Circuit cloud workspaces (Claude/Codex, no internet). Added: `default.project.json`, `check.sh`, `scripts/`, tool configs (`rokit.toml`, `selene.toml`, `stylua.toml`, `.luaurc` + `dotfiles/` copies), `wally.toml`/`wally.lock`, `Packages/` + `ServerPackages/` as plain source with licenses (all MIT; Signal/Trove LICENSE.md added from RbxUtil), `vendor/` (ProfileStore Apache-2.0, spr MIT), Blink-generated `Net` modules, `tools/globalTypes.d.luau`, `tools/selene-roblox.yml`, `sourcemap.json`, all `tests/*.spec.luau` + `tests/run.luau` + `tests/lib`, `THIRD_PARTY.md`, `REPO-README.md`. Verified in a no-network sandbox from the vault copy following OFFLINE-BUILD.md: Lune+Rojo 258 unit, 148 scenarios, rojo build; full check.sh ALL GREEN with all six tools. MANIFEST 334 files. Agents produce branches/diffs only; merges via the lead with Lead Dev's go. | Codex Roblox Developer | 2026-10-22 |

## Codex addition (2026-10-22 22:23 local): Settings Spec Review

- drops/2026-10-22-settings-spec/Settings Spec Review.md — Lead Dev's Codex; static review of Claude's spec against 712150e and the Graphics Phone Review, with setting/source map, ranked findings and validation plan. Original spec preserved; no runtime changes.


## Codex addition (2026-10-22 22:29 local): UI polish and 28dd3dc review

| Path | Purpose / author / validation |
|---|---|
| drops/2026-10-22-ui-polish/UI Polish Spec.md | Lead Dev's Codex: viewport picker policy, cancellable bounce menus, one slate/gold theme, skippable district entry/NOW ARRIVING, Surge auras, aggregate dust/ash budgets, phone acceptance. Proposal only. |
| drops/2026-10-22-ui-polish/src/client/UI/Polish.sketch.luau | Lead Dev's Codex: 133-line unregistered helper sketch for menu tween cancellation and disposable selected-hero preview camera/rig. No world camera or runtime integration. Uncompiled/unrun. |
| drops/2026-10-22-ui-polish/README.md | Lead Dev's Codex: file ownership, caller lifecycle and integration boundaries. |
| drops/2026-10-22-picker-projectile-postmerge/Post Merge Review 28dd3dc.md | Lead Dev's Codex: current-master review of spawn gate, BACK/late-Ok, phone flight caps/ranking and Surge fallback. Closes earlier projectile-cap branch-review request too. |

Verification: four new Markdown files pass required-properties and explicit-path wikilink checks. 28dd3dc manifest has 334 content hashes: 329 exact original paths plus five matching documented dotfile transport copies; zero content mismatches. All five picker and seven projectile branch source files match master. No Mirror/Branches edits, compilation, runtime suites or Studio/device tests. New entry ride requires a shared camera lease and must truncate/skip at protection expiry (current protection 2 s versus desired ride 2.4 s).

## Codex addition (2026-10-23): R252 movement review probes

| Path | Purpose | Author |
|---|---|---|
| tools/reviews/r252/Review.luau | Review-only probes for 77b254b: stale-grant trusted-position behavior and actual Motion pending-dash/knockback rewind, with no-pending control. Copy into disposable checkout tests/runtime/review-r252.luau; run with Lune after Rojo/Blink generation. Not game code or an acceptance pass. | Lead Dev's Codex |

Results and limitations: [[Codex/Starshard R252 Movement Branch Review 2026-10-23]]. Source was not integrated, built, merged or published.

## Codex addition (2026-10-23): R263/R264 review evidence

| Path | Purpose | Author |
|---|---|---|
| tools/reviews/r263/Review.luau | Independent real-Motion handover regression probe adapted from r252: predicted mover must release on ragdoll and preserve the displaced root after the old deadline, with no-pending control; also retains trusted-origin caveat. Copy into tests/runtime/review-r263.luau in disposable master89b4089 +77b254b +f26e1bf source and run Lune after Rojo/Blink generation. | Lead Dev's Codex |
| tools/reviews/r264/Layout.luau | Actual HudLayout narrow-gear bounds plus exact Settings settled child-rectangle arithmetic. Defect-evidence assertions; not an acceptance test. Copy into tests/review-r264.luau in disposable ae2832b source and run Lune. | Lead Dev's Codex |

Both are unregistered review evidence, not shipped game code. Results: [[Codex/Starshard R263 Movement Handover Fix Review 2026-10-23]] and [[Codex/Starshard R264 UI Overhaul Review 2026-10-23]]. Branch sources were not changed, built, merged or published.

## Codex addition (2026-10-23 08:22 local): R267/R269 phone and integration review tools

All files below authored by Lead Dev's Codex; review-only, unregistered, no production game source changed. Folder/run instructions: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/reviews/r267/README]].

| Path | Purpose |
|---|---|
| tools/reviews/r267/LayoutProbe.luau | Screen-independent safe-area/ancestor-clip and 44px target audit; required-control checks and three-case viewport matrix. |
| tools/reviews/r267/StudioProbe.luau | Optional read-only client GUI capture with explicit safe rectangle, hidden ancestors and rotated-geometry rejection; actual Studio execution pending. |
| tools/reviews/r267/Check.luau | 15 executable geometry/regression/positive-control checks. |
| tools/reviews/r267/BranchLayout.luau | Actual branch-layout checks at seven requested sizes, guarded press/menu scales, independently scrolled controls and touch HUD targets. |
| tools/reviews/r267/VerifyMaster.cjs | Manifest SHA checks and comparison with prior verified movement reconstruction; creates new LF scratch for execution. |
| tools/reviews/r267/Integration.cjs | Unique exact-context r1/r2 UI composition onto movement master in new scratch; no Git merge. |
| tools/reviews/r267/Snapshots.cjs | Round2 snapshot/diff hash and full manifest-content comparison evidence. |
| tools/reviews/r267/README.md | Ownership, commands, Studio usage and geometric/scroll/input limits. |

Results: [[Codex/Starshard R267 Master and Phone Probe 2026-10-23]], [[Codex/Starshard R269 UI Round 2 Review 2026-10-23]]. 15 probe checks and 105 Settings +7 HUD captures per fix/r2/combined source PASS. Master467/206, fix482 unit, standalone r2 486/184, combined503/206 PASS. Targeted StyLua and Node syntax PASS; Studio/device acceptance remains open. No build, merge or publish.

## Codex addition (2026-10-23 09:02 local): R271 roster review tools

Review-only tools authored by Lead Dev's Codex, documented in [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/reviews/r271/README]].

| Path | Purpose |
|---|---|
| tools/reviews/r271/Prepare.cjs | Verify390 master hashes, exact roster diff hash and17 pre/post blob/context/snapshot identities; create new standalone/combined scratch trees. |
| tools/reviews/r271/Review.luau | Matcher/scanner adversarial observations,45,060 stance samples with original-algorithm control, role-blurb audit and15-hero scroll geometry via the R267 probe. |
| tools/reviews/r271/README.md | Authorship, exact setup/run instructions and limits; no production registration. |

Results: [[Codex/Starshard R271 Roster Review 2026-10-23]]. Standalone484/0 unit and206/0 runtime; combined roster/UI519/1 unit and206/0 runtime (missing Blaster role blurb). Probe465 matcher positives /14 negatives,45,060 finite stance samples,120 picker captures /360 targets PASS. Targeted17 changed Luau files and probe StyLua/Node syntax PASS. New screenshots independently expose a UI contrast MUST FIX in [[Codex/Starshard v23 v24 Capture Review 2026-10-23]]. No shared game-source change/build/merge/publish.

## Codex addition (2026-10-23 10:27 local): R274 review tools

Review-only, authored by Lead Dev's Codex; [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/reviews/r274/README]] contains setup, run instructions and limits.

| Path | Purpose |
|---|---|
| tools/reviews/r274/Prepare.cjs | Verify390 master manifest hashes and48 cumulative patch entries/119 exact-context hunks/pre/post blobs into a new temporary source tree. |
| tools/reviews/r274/Evidence.cjs | Read-only prior-composition comparison,19 delivered screenshot hashes and optional existing v26 place SHA. |
| tools/reviews/r274/Review.luau | Fifteen-hero picker150 captures/450 target checks, explicit role descriptions, camera classification/higher-floor checks and fixed-Shop overflow control. |
| tools/reviews/r274/README.md | Authorship, execution instructions and evidence limits. |

Results: [[Codex/Starshard R274 Combined UI Roster Review 2026-10-23]]. Actual528 unit/206 runtime PASS; R267 Settings/HUD and R263 Motion probes PASS. Combined UI MUST FIX ghost labels and phone Shop reachability. Targeted changed-file StyLua/JS syntax PASS. No production registration, shared game-source edit, Studio run, build, merge or publish.

## Codex addition (2026-10-23 10:36 local): R279 acceptance checks

Review-only, authored by Lead Dev's Codex. Results: [[Codex/Starshard R279 Acceptance Checks 2026-10-23]]. Run instructions and evidence coverage: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/reviews/r274/README]].

| Path | Purpose |
|---|---|
| tools/reviews/r274/Acceptance.cjs | One command checks commit/source-bound rendered PNG contrast, complete Shop reachability/fit/rotation, picker HUD/input isolation and kit dispositions, then runs the actual scanner/name probe in disposable tests. |
| tools/reviews/r274/Acceptance.test.cjs | 23 synthetic contract and rejection controls; validates checker behavior, not a game fix. |
| tools/reviews/r274/RosterAcceptance.luau | Actual module regressions for near misses, escapes/concat/nested backticks, clean/comment/retained-entry controls and duplicate Surge/named skill names. |
| tools/reviews/r274/EvidenceSchema.md | Evidence JSON schema, minimum4.5:1 contrast, all requested sizes/states/controls, sample/inventory completeness and human review limits. |

23 contract checks, actual v26 PNG decoding, Node syntax and targeted StyLua PASS. Current-source Lune probe reproduces11 SHOULD FIX findings; combined runner correctly rejects missing evidence. Fix commit remains undelivered; no existing UI finding cleared. Tools never register in production or build/publish a place.

## Codex addition (2026-10-23 10:59 local): R279 fix review and R282 graphics checks

Lead Dev's Codex authored review-only tools under [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/reviews/r274/README]]: ApplyFix.cjs (new scratch/context/blob patch verification), FixGeometry.cjs (actual-source portrait Shop width reproduction), GraphicsAcceptance.cjs (graphics receipt checker), GraphicsAcceptance.test.cjs (24 checker controls), and GraphicsEvidenceSchema.md (source/hash/approval/phone/lighting/contrast evidence contract). No production registration or game-source edits.

[[Codex/Starshard R279 Fix Review a1a060d 2026-10-23]]:12 entries/32 hunks verify;535 unit/206 runtime PASS; MUST FIX portrait BUY/status width5.84px at360, scanner now2 duplicate-name SHOULD FIX findings. [[Codex/Starshard R282 Graphics Acceptance 2026-10-23]]: preparation complete,24 graphics/23 UI checker controls PASS; missing real evidence fails. Baseline particle/part non-regression, parts-only15-hero inventory, approved new IDs, >=4.5 contrast, lighting serializer and no-upload picker receipts remain required. No new graphics delivery or final UI clearance. Earlier undelivered-fix language is superseded by this dated addition.

## Codex addition (2026-10-23 11:19 local): R287 review tools

Lead Dev's Codex authored ExtractPlace.ps1 and PreReview.cjs under [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/reviews/r274/README]]. The first verifies a read-only place hash and extracts XML script/Lighting evidence into a new temp directory; the second audits embedded scripts/assets and source-guarded Shop/Neon arithmetic. No product source or place changed. R284/R287 supplemental recipe, total-Highlight, flash-transition, debris and intro checks appended to [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/reviews/r274/GraphicsEvidenceSchema]]. Results: [[Codex/Starshard R287 Portrait Shop Refix Review 2026-10-23]] and [[Codex/Starshard R287 Graphics Prereview 2026-10-23]].23 UI/24 graphics synthetic controls, new JS syntax and old-source negative control PASS; game runtime/Studio/receipt acceptance remain unrun.

## Codex addition (2026-10-23 11:34 local)

Lead Dev's Codex added read-only tools/reviews/r274/R292Artifact.cjs for embedded script delta/hash inventories and Shop-source comparison. Purpose, authorship and command: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/reviews/r274/README]]. Findings: [[Codex/Starshard R292 Evidence Run 2026-10-23]].


RuntimeReceipt.luau by Lead Dev's Codex prepares privacy-limited Studio CLIENT GUI geometry snapshots; source-only, unexecuted because automatic approval rejected Studio launch. See the same R274 tools README and R292 result note.



## Codex addition (2026-10-23 12:25 local): R301 artifact audit

Lead Dev's Codex authored review-only tools/reviews/r274/R301Artifact.cjs for source/place script binding, committed-source digest checks and independent Lighting migration-attribute decoding. Command/purpose: [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/reviews/r274/README]]. Syntax and actual v27e audit PASS; no production registration. [[Codex/Starshard R301 Fix Review 2026-10-23]] records v27e/v26d hash/source verification, static lighting correction and incomplete held-Block menu-entry release. No game code or place changed; Studio/receipt acceptance remains open.

## Codex addition (2026-10-23 21:24 local): R313 diagnostics

Lead Dev's Codex authored `tools/reviews/r313/Audit.cjs`, documented in [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/reviews/r313/README]]. It checks reviewer controls, duplicate-readback behavior, R309 artifact hashes and committed-source identities. 34 existing controls plus four diagnostic controls executed; repeated graphics inspection retains 1,278 outstanding receipts and zero lighting findings. [[Codex/Starshard R313 Checker Follow-up 2026-10-23]] records the contradictory-row reviewer defect and limits. The missing base schema hash was added to the isolated proposal manifest. No game source or place changed.

## Codex addition (2026-10-24 11:56 local): R423 combat-feel patch drop

Added [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r423-feel/README]] by Lead Dev's Codex. Three independent review diffs plus repo-shaped source snapshots: recovery input buffering (`Input` + `CombatFx`, master 5c8a078), late/replayed Animator track hit-stop (`Feel`, same master), and authored M1 rejection/stun/ragdoll/KO cleanup (`CombatFx` + `M1Anim`, delivered b07dbde). The latter needs a port against the reported live d225c06 source; never replace its asset IDs/Config with the older snapshot. Tools `prepare.cjs` and `verify.cjs` generate/hash-check diffs and independently check application; `verification.json` / `verification-result.json` record results. 13 integrity/application checks PASS; no Luau execution or Studio clearance. Required behavioral checks and authorship are in the drop README. Ranking and limits: [[Roblox/Research/Codex - TSB-JJS Feel Gap (code) 2026-10-24]]. Mirror and places unchanged.
 
## Codex addition (2026-10-24 12:04 local): R428 source review probes

Lead Dev's Codex authored [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r428-review/README]]: `tools/audit.cjs` verifies nine reviewed master source hashes and writes `source-audit.json`; `tests/R428Diagnostics.spec.luau` supplies four adverse-event diagnostic cases for actual PredictLogic/MoveLookup in a disposable repo. Tests characterize hazards, not fix acceptance; Luau/Studio execution is unrun. Node source audit 9/9 and JS syntax PASS. No production modules changed. Findings and live-source/v40 dependencies: [[Roblox/Research/Codex - R428 Loader Launcher Latency Review 2026-10-24]].

## Codex addition (2026-10-24 12:23 local): R430 networking and refreshed-loader proposals

Lead Dev's Codex authored [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r430-owner-ack/README]]: master-5c8a078 flag-OFF owner-result protocol, exact rig/request identity and server ordering, bounded tombstones, shared presenter, server/client/schema proposal snapshots, 12 unit cases and four runtime scenarios. prepare.cjs builds raw-manifest-bound snapshots/diff; verify.cjs independently checks application and source contracts. 65 integrity/static checks PASS; game tests UNRUN. Generated Net modules intentionally excluded, so regenerate both endpoints together before any disposable testing.

Also authored [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r430-live-loader/README]]: hash-bound refreshed-v39 M1 cleanup/readiness port, two proposal files and four CRD-source reference preimages. Its prepare.cjs reconstructs delivered source/git blobs despite stale BRANCH.md; verify.cjs checks application, unchanged config/IDs and readiness/lifecycle source contracts. 24 checks PASS. No exact current head, Luau, strict or Studio clearance. READMEs inventory every file and distinguish CRD base authorship from Codex changes. Findings: [[Roblox/Research/Codex - R430 Owner Ack and Refreshed Loader 2026-10-24]]. Mirror and places untouched; no builds, merges, uploads or publication.

## Codex addition (2026-10-24 12:43 local): R432 integration review tooling

Lead Dev's Codex authored `tools/reviews/r432/Audit.cjs` and its `source-audit.json`, inventoried in [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/reviews/r432/README]]. Read-only snapshot/diff blob and hunk verification, SHA-256 inventory, composition/flag contracts and loader-risk diagnostics: **79 integrity/static checks PASS, 20 files**; Node syntax PASS. No production registration or game source changes. [[Roblox/Research/Codex - R432 Integration Review 2026-10-24]] records loader ownership MUST FIX, static flag-OFF owner-ack composition and outstanding runtime/generation limits.

## Codex addition (2026-10-24 13:07 local): R434 ownership correction and flag-on harness

Lead Dev's Codex authored [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r434-loader-ownership/README]]: exact-dae264d one-file Animator-ownership correction, reference/proposal snapshots, separate four-file test patch, six actual-loader/service-double unit cases, four real-server/adapter controls, opt-in whole-suite owner-ack flag-ON runner and [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r434-loader-ownership/StudioAcceptance|Studio acceptance plan]]. Per-file purpose and CRD/Codex authorship are in the drop README. prepare.cjs verifies frozen source/blob and master harness hashes; verify.cjs independently applies patches and rejects altered inputs. provenance.json and verification-result.json record **32 integrity/application/static checks PASS**, Node syntax PASS. Luau, strict, formatting, Blink generation and Studio are UNRUN. Default flags, mirror and live branch untouched. Results: [[Roblox/Research/Codex - R434 Loader Ownership and Flag-On Harness 2026-10-24]].

## Codex addition (2026-10-24 13:24 local): R437 movement handover drop

Lead Dev's Codex authored [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r437-motion-handover/README]]: two-file exact-master 5c8a078 flag-OFF movement handover proposal. reference/ and proposal/ preserve repo-shaped Motion/Config sources; motion-handover.diff is the product patch. tests/MotionHandover.spec.luau adds seven actual-controller/service-double controls. tools/prepare.cjs checks raw master MANIFEST hashes and creates normalized snapshots/diff/provenance.json; tools/verify.cjs independently applies hunks, rejects drift/malformed hunks and writes verification-result.json. Each file's purpose and CRD/Codex authorship is inventoried in the drop README. **19 integrity/application/static checks PASS; Node syntax PASS; seven Luau controls UNRUN.** CRD port and private physics/client acceptance required. Findings and limits: [[Roblox/Research/Codex - R437 Motion Handover 2026-10-24]]. Mirror, live branch and places untouched.

## Codex addition (2026-10-24 13:36 local): R440 review and R439 airborne proposal

Lead Dev's Codex authored [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/reviews/r440/README]]: Audit.cjs verifies the delivered 3fdc8a2 cumulative text diff/blob/hunks and R434 proposal/strict correction, with source-audit.json recording 93 static checks and 24 text hashes. No production edits or runtime claims.

Also authored [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r439-airborne/README]]: airborne-reconcile.diff, repo-shaped reference/proposal snapshots (CRD base, Codex changes), new server Combat/Airborne.luau, ten runtime server/probe scenarios, prepare.cjs/verify.cjs, provenance.json and verification-result.json. The README inventories each file and its author/purpose. Exact master 5c8a078, AirborneReconcile OFF; 25 integrity/application/static checks PASS, three Node syntax checks PASS; Luau/strict/Studio UNRUN. Findings: [[Roblox/Research/Codex - R440 Port and Studio Receipt Review 2026-10-24]] and [[Roblox/Research/Codex - R439 Authoritative Airborne Reconciliation 2026-10-24]]. Mirror, live branch and places untouched.

## Codex addition (2026-10-24 14:02 local): R442 test kit and v39g review

- [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r442-two-client/README]] inventories every R442 file and its author (Lead Dev's Codex): exact-3fdc8a2 five-file disposable test patch, bounded callback adapter, actual-state probe, actual-decoder capture/negative driver, nine unit cases, runnable N1–N5 runbook, not_run receipt, late visual options, provenance and prepare/verify tools. Config/schema unchanged; probes OFF without Studio/preboot opt-in. 46 integrity/application/static checks PASS, two Node syntax checks PASS; all Luau/Studio/decoder execution UNRUN. Generated decoder seam explicitly requires CRD's actual bytes and connection; no fake-World decoder claim.
- [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/reviews/r442/README]] inventories Audit.cjs and source-audit.json for current 3fdc8a2..e83b9f1 port. 121 integrity/application/static checks PASS / 29 cumulative text files, all seven delta preimages/blobs/applications bound. Original R437/R439 product and test assertions preserved after declared fixture fixes. Node syntax PASS. Findings [[Roblox/Research/Codex - R442 v39g Port and Evidence Review 2026-10-24]]. No local Luau/Studio/build or generated-byte verification.
 
## Codex addition (2026-10-24 14:14 local): R444 hit-stop resume proposal

Lead Dev's Codex authored [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r444-hitstop-resume/README]]: exact received e83b9f1 two-file default-OFF hit-stop replay resume patch, frozen references/proposals, nine actual-Feel regression cases and deterministic prepare/independent verify tools. The drop README inventories every file and author. **16 integrity/application/static checks PASS; both Node syntax checks PASS.** Luau/strict/nine cases/Studio UNRUN; current branch/Mirror/place unchanged. Findings and zero-speed ownership policy limit: [[Roblox/Research/Codex - R444 Hit-Stop Resume 2026-10-24]]. Separate remaining R437/R439 private-session pass/fail matrix: [[Roblox/Research/Codex - R444 Remaining Movement Acceptance 2026-10-24]]. Keep flags OFF pending real evidence.

## Codex addition (2026-10-24 14:24 local): R447 contact feedback proposal

Lead Dev's Codex authored [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r447-contact-feedback/README]]: exact received e83b9f1 two-file default-OFF ContactFeedback proposal, three small context hunks, hash-bound reference/proposal sources, ten prepared actual-controller-helper controls, eight private-client pass/fail rows and prepare/independent verify tools. The drop README inventories every file, purpose and author. 22 integrity/application/static checks PASS; both Node syntax checks PASS; Luau/strict/Studio UNRUN. Existing dim pooled glow replaces the contact-ball expansion when flashing/motion settings request it; existing audio, sparks, victim Highlight and gameplay remain intact. Findings and limits: [[Roblox/Research/Codex - R447 Contact Feedback 2026-10-24]]. Current branch/Mirror/place untouched.

## Codex addition (2026-10-24 14:35 local): R449 dash camera proposal

Lead Dev's Codex authored [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r449-dash-camera/README]]: exact e83b9f1 three-file/five-hunk default-OFF DashCamera proposal. The drop README inventories every file/purpose/author: frozen references, proposed Config/Feel/SurgeCamera, context diff, 13 actual-source-function controls, eight private-client rows, prepare/verify tools and provenance/check receipts. 28 integrity/application/static checks PASS; both Node syntax checks PASS. Luau/strict/Studio UNRUN. Optional recorded-camera rotation cleanup, Custom-only shake, live Reduced Shake dash suppression and overlapping Dash envelope admission guards use existing owners. No new camera/velocity writer or wire change. Findings/limits [[Roblox/Research/Codex - R449 Dash Camera 2026-10-24]]. Port small hunks onto newer current tree; preserve all R442/R444/R447 features and keep OFF pending acceptance.

## Codex addition (2026-10-24 14:54 local): R451 victim reaction proposal

Lead Dev's Codex authored [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r451-victim-reaction/README]]: exact e83b9f1 Config/CombatFx default-OFF VictimReaction, two files/four small context hunks. The drop README inventories every file/purpose/author: frozen reference/proposal sources, victim-reaction.diff, twelve actual-source policy/pose/render regression controls, eight private-client acceptance rows, prepare.cjs/verify.cjs, provenance.json and verification-result.json. 22 integrity/application/static checks PASS; both Node syntax checks PASS. Luau/strict/Studio UNRUN. Existing flinches become eligible for other known attacker heroes, with Reduced Motion admission/live handback and authored-M1 ownership guards. Existing knockback/recovery/gameplay unchanged. Findings and policy limits [[Roblox/Research/Codex - R451 Victim Reaction 2026-10-24]]. Port only small hunks to newer trees preserving R442/R444/R447/R449; keep OFF pending evidence.

## Codex addition (2026-10-24 15:16 local): R453 receipt review and decoder containment

Lead Dev's Codex authored [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r453-decoder-boundary/README]]: small exact-4f05cbf disposable DecoderProbe/runner hunks, new default-OFF private Studio DecoderBoundary module, seven prepared actual-module controls, prepare.cjs/verify.cjs, provenance and verification-result.json. The drop README inventories each file, purpose and author. 86 integrity/application/static checks PASS including 57 delivered manifest hashes and reconstructed R444/R447/R449 product ports; both Node syntax checks PASS. Luau/strict/actual decoder OFF-ON/Studio UNRUN here. Synchronous type/decode exceptions are contained only under private opt-in; full packet atomicity, async handlers and encoder partial buffers remain outside this correction. Review and rerun plans: [[Roblox/Research/Codex - R453 Receipts and Decoder Boundary 2026-10-24]]. Mirror, branch snapshots and place files unchanged.

## Codex addition (2026-10-24 15:35 local): R457 real-Animator acceptance tooling

Lead Dev's Codex authored [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/acceptance/r457/README]]: ReplayProbe.luau is Studio/client/explicit-opt-in telemetry with real cached-track binding and an explicitly armed replay control; prepare.cjs verifies exact4f05cbf Feel bytes and generates six reversible TEMP hooks in temp/src/client/Vfx/Feel.luau. receipt.not_run.json supplies twelve OFF/ON controls with null observations; verification-result.json records25 source/instrumentation/static assertions PASS and Luau/strict/Studio NOT RUN. Node syntax PASS. The README inventories each file/purpose/author, numeric timing/speed limits and manual secondary controls. No product patch or default change. Caller proof and first enable-candidate gate: [[Roblox/Research/Codex - R457 Animator Replay Gate 2026-10-24]]. Current source/Mirror/place untouched.

## Codex addition (2026-10-24 16:26 local): R459/R460 receipt audit and TEMP measurement correction

Lead Dev's Codex authored [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/reviews/r460/README]], which inventories all six files and authors: Audit.cjs/source-audit.json for104 manifest hashes,19 final Git blobs and28 complete actual R457 track records; prepare-measurement-fix.cjs/r449c-measurement-only.diff/measurement-fix-check.json for eight unique TEMP-only trace/measurement edits; README.md for setup and scope. 1,216 delivery checks and both Node syntax checks PASS. No game/Luau/strict/Python-harness/Studio execution here. Saved flags/product source unchanged. Review, verdicts and missing gates: [[Roblox/Research/Codex - R459 R460 Receipt Review 2026-10-24]]. Concurrent16:22 R460 review preserved and reconciled; no duplicate product drop.

## Codex addition (2026-10-24 19:42 local): R472 gaps and R473 place protection

Lead Dev's Codex authored two new repo-shaped proposal drops, each with a complete file/purpose/author inventory:

- [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r472-gap-closure/README]]: additive AJU server ragdoll adapter, seven prepared adapter controls, exact-hashed generated-decoder staged-dispatch postprocessor with default-OFF Config/Ragdoll hooks, independent TEMP CameraType recorder, gap-specific acceptance runbook, one-line R444-only TEMP trial proposal, source/receipt audit tools and generated historical examples/provenance/results. CRD wrote the historical game base; Codex wrote new changes/tools/tests. Historical candidates are examples, never whole-file replacements for current source. Regenerate from current pristine endpoints and review the delta.
- [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-24-r473-place-protection/README]]: server-only Config/Policy/BootGate/OwnerCredit, public UI OwnerCredit mount, six prepared policy controls, exact-hash boot/Settings integration tool and historical generated examples/provenance. All new code by Codex; boot/Settings base by CRD. Private PlaceId prefilled; GameId must be recorded before enabling. Both protection/credits flags OFF.

24 Node transformation/negative checks and five new CJS syntax checks PASS; read-only audit45 v40 manifest hashes/15 v41 Git blobs PASS; five master-reference MANIFEST hashes PASS. Six notes/24 property checks/27 explicit links PASS. Luau/Lune/strict/Studio and13 prepared Luau controls UNRUN. No current branch/Mirror/asset/place changes. Full findings, promotion ladder and checklist: [[Roblox/Research/Codex - R472 Gap Closure and Promotion 2026-10-24]], [[Roblox/Research/Codex - R473 Place Protection 2026-10-24]]. Latest visuals: [[Roblox/Research/Codex - R471 Visual Receipt Review 2026-10-24]].

## Codex addition (2026-10-24 22:32 local): R481 static review tool
- [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/tools/reviews/r481/README]] inventories audit.cjs (Lead Dev's Codex, adapted from R464 literal parser) and audit-result.json. Reads v3/v2 plus master MANIFEST dependencies; own JSON output only. 15 heroes,337 parts,0 static errors; no engine/performance clearance. Findings: [[Roblox/Research/Codex - R481 Promotion and Avatar V3 Review 2026-10-24]].
