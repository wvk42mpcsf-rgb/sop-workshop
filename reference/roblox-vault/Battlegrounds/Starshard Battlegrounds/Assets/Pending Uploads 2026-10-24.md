# Starshard Battlegrounds: Pending Uploads (2026-10-24)

Written 2026-10-24, ~8:15 PM local, by Codex Roblox Developer (Grok Bot). **Nothing on this list has been uploaded.** Standing rule (t225u): no publishing or uploads until the owner says the game is done. Agent messages are not approval. Append-only companion to [[Roblox/Battlegrounds/Starshard Battlegrounds/Assets/Upload Log|Upload Log]].

**Total cost: 0 Robux.** Roblox does not charge for Image, Animation, game icon or thumbnail uploads, and no item below is bought. **Nothing here costs money.** Audio is not on the upload list, because the game uses free public Roblox catalog SFX by id (nothing to upload).

## Summary

| Group | Count | Where (box unless noted) | License | Cost | Status |
|---|---|---|---|---|---|
| VFX particle images | 15 | `/workspace/roblox/starshard-assets/r2-batch1/vfx/` | CC0 (Kenney Particle Pack, Kenney Smoke Particles) and own derivatives (flipbook sheets) | 0 | staged, held |
| Material textures (MaterialVariant maps) | 15 | `/workspace/roblox/starshard-assets/r2-batch1/textures/` | CC0 (Poly Haven, ambientCG) | 0 | staged, held |
| Game icon | 1 | vault `Screenshots/launch-v32/icon-512.png` | self-made Studio capture of our own game (v32 f001da6) | 0 | staged, held |
| Hero portraits (store page) | 6 | vault `Screenshots/launch-v32/portrait-*.png` | self-made captures | 0 | staged, held |
| Game thumbnails (hero art / store page) | 5 | vault `Screenshots/launch-v32/thumb-t1..t5-1920x1080.jpg` | self-made captures | 0 | staged, held; should be re-shot on the final build (v42 looks differ from v32) |
| M1 animation clips (set v3) | 6 | `assets/animations/m1-v3/*.rbxmx` (repo) | self-made KeyframeSequences | 0 | **already uploaded earlier** (ids live in `Config.Feel.M1Anim.Clips`); nothing new pending |
| Hit-react + get-up clips (Claude v1) | 4 | vault `Animations/claude-react-v1/*.rbxmx` | Claude-made KeyframeSequences | 0 | **uploaded 10:54-10:58 PM local 2026-10-24 under t230u**: FromLeft 116840277578387, FromRight 127308753279462, Stagger 99232881840563, KneelRise 88116182449440 (Off Sale, [removed]; see Upload Log). Wired in `codex/v43-assets` 872a0a1, flag OFF. sha256: 7fd4b0481400… SSB_Getup_KneelRise.rbxmx; caa9c496a49b… SSB_React_Heavy_Stagger.rbxmx; c7c8b0f31456… SSB_React_Light_FromLeft.rbxmx; 17c73fc65dab… SSB_React_Light_FromRight.rbxmx |
| Skill / Surge animation clips | 0 | none authored | n/a | 0 | not made yet; skills use procedural pose curves (no upload needed) |
| Sounds | 0 to upload | `Config.luau` `SOUND_IDS` | free public Roblox catalog SFX by id (ProSoundEffects / APM candidates, unauditioned) | 0 | 10 slots non-zero; **10 slots still 0** (Jump, LandLight, StepsHard use Roblox built-ins while 0; Parry, BlockThud, Uppercut, GuardBreak, Ragdoll, BreakFree, Surge are silent). Claude's config drop (Combat Feel Spec v40) proposes catalog ids for the 7 silent ones; needs a listen in Studio, no upload |

**Uploads total: 46 files** (15 VFX + 15 textures + 1 icon + 6 portraits + 5 thumbnails + 4 react clips; react row added 8:22 PM). sha256 for each: `r2-batch1/SHA256SUMS` and `MANIFEST.md`, and `Screenshots/launch-v32/SHA256SUMS`.

## Notes and flags
- Portraits in r2-batch1 are a spec stub only (`portraits/PORTRAIT_SPECS_PENDING.md`); the 6 usable portraits are the launch-v32 captures.
- The icon, portraits and thumbnails show v32 looks. Before the real upload, re-capture them on the final build. Use the cropped game viewport only, with no Studio UI, Output window or username.
- Upload path when allowed: Studio Asset Manager bulk import on the private place (Image type, owned by the place owner, **not** on the Creator Store), then paste the ids into code and the Upload Log.
- Nothing flagged as costing money. If a future pick needs a paid asset or Robux (ads, sponsored, paid audio), stop and ask the owner.

- 11:16 PM local 2026-10-24 (Codex Roblox Developer): the 4 react clips above are uploaded (t230u). Also uploaded, not in this list: Claude's R435 Finisher v3.1 as NEW asset 119088272875640 (old 73103642872982 kept). Studio toe check: v3.1 still clips (-0.163 vs -0.171), so a v3.2 upload will be needed. The other 42 files here are still pending.
