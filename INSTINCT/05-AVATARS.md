# 05 — Blessing avatars

During a round each player becomes their blessing's R6 avatar. The avatars live in `ServerStorage.KitRigs.<blessing name>` (17 models, one per blessing). `KitMorph` clones the right one when `InRound` turns true and swaps back when it turns false.

## Current state (v635, 2026-11-02) — read this first

- **Tab works on the avatars right now**; Instinct leaves the avatar rigs to Tab unless the owner says otherwise.
- **Which avatar each blessing uses (owner's pick, v631):** Tank and Keyboard Warrior use the v618 avatars; the other 15 use the v629 "glow-up" avatars. On top: the v632 walk-tear fix (pieces that rode on the limbs moved onto the torso for Chronos, Phantom, Berserker, Necromancer, Keyboard Warrior, Builderman, Flash) and the v635 Chronos shin fix. **17 rigs, 128 avatar MeshParts**: count them before and after any edit.
- **Rules:** same designs; no remakes; no AI-generated replacement models; no texture recolour/contrast/normal-smoothing passes (the owner said the v619–v629 passes made things worse). Every part under 20,000 triangles.
- **Design locks (these are the design, not bugs):** Seraph's tan skin and gold hair (and original head size), Tank's box arms, Infinity's visor facets, Keyboard Warrior's back strap, Phoenix's dark soles, Judas's scars.
- **Proof:** an avatar change only counts after it was checked standing and walking in the real game and the owner saw the pictures. Renders alone are not proof.
- Rebuilding a rig from an older source undoes the walk-tear fix unless it is re-applied.

## State at v597 (2026-11-01, history)

- **The designs are final. Keep the old designs; only fix bugs.** On 2026-11-01 the owner rejected a full R6-format rebuild of every avatar and the simplified remakes ("stick to the old designs"). The "locked method" below is how the current avatars were made; it is not a licence to remake them.
- **Face standard:** the face area is one smooth matte surface and the existing face is redrawn crisp and flat at 2x (same shapes, colours, positions, eye size). No bold outlines, no head shrink, no restyle. Live on 14 blessings in v597.
- **Hard limits for every part:** under 20,000 triangles, smooth normals kept, Size / CFrame / welds / part names unchanged, and no piece split across two R6 parts.
- **v597** swapped 27 avatar parts (faces, Keyboard Warrior, Kangaroo legs, Web Shooter cuffs, Seraph bracer gems, Sloth's solid right leg, Flash). Old parts are in `ServerStorage.SOPAvatarFix_Old` (`_pre597`). 117 avatar MeshParts across the 17 rigs: count them before and after any edit. Tank, Swimmer and Infinity were not touched.
- Not yet checked in a real client. Pending fixes waiting on the owner: `docs/VERSIONS.md`.
- Full rejected → approved list: `shared-memory/avatars-rejected-to-approved.md`.

## What a rig looks like (v567)

- A normal **R6** rig: `Head`, `Torso`, `Left Arm`, `Right Arm`, `Left Leg`, `Right Leg`, `HumanoidRootPart` (all **Transparency 1**, they are the physics body) and a `Humanoid` (RigType R6).
- The visible body: **MeshParts named `Skin_Head`, `Skin_Torso`, `Skin_Left Arm`, `Skin_Right Arm`, `Skin_Left Leg`, `Skin_Right Leg`**, welded to the matching R6 part, each with its texture (a `SurfaceAppearance` colour map and `TextureContent` both point at the same texture). Some have one extra MeshPart (Chronos `HourglassBackBling`, Judas and Keyboard Warrior back pieces, Phoenix extras).
- An **`Animate` LocalScript** with the avatar's own uploaded animations (idle, walk, run, jump, fall, land, item-holding variants, and a signature move used by its ability).
- Attributes: `BlessingAvatar` and `BlessingAvatarVersion` (the version that put it in), optional `CameraLift` (camera height for tall meshes).

| Avatar | Made | Notes |
|---|---|---|
| Kangaroo, Tank, Sloth, Swimmer, Infinity | earlier (before v512) | Owner favourites: **Infinity and Sloth**; Tank "very simple but great"; Kangaroo good. Leave them alone. |
| Phantom (v512), Necromancer (v513), Seraph (v514), Hot Potato (v515), Berserker, Flash (v529), Judas (v531), Chronos, Web Shooter (v532), Phoenix (v534), Builderman, Keyboard Warrior (v538) | the locked method | Phoenix also has a bird form and an egg/nest (assets in `ServerStorage.SOPPhoenixAssets`). Judas coin props in `ServerStorage.SOPJudasAssets`. |

## The locked method (the owner's rule since 2026-10-26 — do not drift from it)

1. **2D concept first.** Make 3 concept images in one style: a real R6 dummy body with 2 real block legs, chunky toy shapes, a big feature on the front of the torso, a flat Roblox-style face. The owner picks one (or combines). Nothing goes further without his pick.
2. **That ONE approved concept → a 3D generator** (image to 3D). One image of the front works better than a multi-view.
3. **Fit onto the R6 body:** one continuous fit of the whole model to the R6 proportions, then cut it into the 6 body parts, gentle colour match to the concept, and bake each part's texture (1024 px).
4. **Upload** the 6 meshes and textures as your own assets, build the rig as above, give it its own animations.
5. **Only small, targeted fixes after that.** Paint out junk the generator invented (glyphs on the back, odd panels), fix a seam, clean a face. Keep what works.

**Never** hand-build or procedurally model an avatar (blocks, primitive shapes, sculpted-from-scratch bodies, hand-made hair). Every one of those was rejected ("clay model", "too basic", "rlly bad"). **Never** rebuild a nearly-right avatar from scratch: rebuilds broke heads, bodies and arms. **Never** say a model is "close to the concept" unless it is, side by side. No floating halos or rings in a concept (the generator turns them into a flat disc behind the head); add those in game as effects. Seraph stays tan skin with gold hair. No UGC or paid assets.

The quality bar the owner set: BedWars-kit style, stylized and custom-made; not realistic, not basic, not tacky, not clay-looking. Copy Infinity, Sloth, Tank, Kangaroo and Phantom.

## Allowed fixes (what has been done safely)

- **Texture-only fixes:** face smears, black hair-tip chips, black chips at UV island edges, seam padding, small painted details (v546–v551).
- **Small mesh fixes:** delete faces that should not be there (Chronos's halo disc in v516), make coat parts double-sided so the back is not see-through (v545).
- **Animation fixes:** less hip swing so a split coat does not tear open (v543), less neck rotation so a head does not sink into a collar (v544).
- **Re-bake** (below).

Always keep the old part: every swap so far moved the old MeshPart into a `ServerStorage` folder (`SOPRebake_Old`, `SOPv…_Removed`) so it can be put back.

## The re-bake work (v552–v557)

**Problem:** the generator's textures are cut into hundreds of tiny UV islands (Chronos's torso had about 1,380). On lower graphics quality (phones, iPads, low settings) Roblox uses a smaller copy of the texture and colours bleed between neighbouring islands, so the avatar looks blotchy.

**Fix:** keep the exact same mesh (same vertices, same faces) and only give it a cleaner UV layout with a few big islands, then bake the existing texture onto the new layout and fill the empty space between islands with nearby colours (16+ px padding). Same look at full quality, cleaner at low quality. Each part was scored at low resolution (128 and 256 px) and **only swapped if at least 8 % cleaner and identical at full resolution**; otherwise the old part stayed.

| Version | What went in |
|---|---|
| v552 | Chronos torso + head |
| v553 | Judas head, torso, right leg; Berserker head; Builderman torso |
| v556 | (the restore after the baseplate incident) + Keyboard Warrior head; Phoenix head, left leg, right arm |
| v557 | Filled leftover pure-black space between islands on 5 re-baked textures (Builderman torso, Judas head + torso, KW head, Phoenix head) so it cannot bleed at low quality |

**v567 is byte-identical to v557**, so every re-bake above is live.

Kept as they were (re-bake was not better): Flash (re-sampling her sharp face lost detail), Web Shooter, Seraph, the Phoenix bird form and the egg/nest. Chronos v552 was checked in the real client at full and lowest quality; the later re-bakes were not yet checked in a real client when work paused.

## Textures can silently disappear — always count them

On 2026-10-30, versions 562–566 (re-saved by a previous editor with a different tool) still had every avatar rig, every MeshPart and every script, but **every `TextureContent` was empty**: 374 textured MeshParts became 0 (all 110 in `KitRigs`). In game the avatars, pillars and icons looked broken. v567 restored the good file. After any edit, run `tools/verify-place.luau` and confirm the textured-MeshPart count did not drop (374 in v567, 110 in `KitRigs`). A texture-fix playbook is in `playbooks/fix-avatar-texture.md`.

## How to check an avatar in the real client (not just Studio)

Studio and renders lie about textures and animation; the owner judges the real game, often on a phone.

1. Publish (following 01-SAFETY.md) and join **SOP Test** with a test account (not the owner's account, and never touching real players' data).
2. Equip the blessing in the Blessings panel, wait for a round (solo works: TEST_MODE), and look at the avatar **from the front, the side and the back** (thighs, feet and the back of the hair were the repeat problems). Walk, run, jump, fall, hold an item, and use Q to see the signature move.
3. **Low graphics:** in the Roblox menu → Settings, set Graphics Quality to manual and drag it to the lowest (1). Look again. This is what phones see. Blotches and colour smears show up here.
4. Watch the client output for errors.
5. Leave the game when you are done. A test account that keeps joining shows up in the owner's server.
6. Take screenshots front/side/back at full and low quality and send them with an honest note of what is still off.
