# Playbook: fix an avatar texture

For smears on a face, black chips at hair tips or seams, colour bleeding at low graphics, see-through gaps. **Small targeted fixes only.** Never rebuild a nearly-right avatar, never hand-model a replacement (both were rejected and broke things).

## 1. See the problem in the real client

- [ ] Join with the test account, equip the blessing, look front / side / back at **full and lowest** graphics (`real-client-test.md`). Screenshot it.
- [ ] Name the exact part (`Skin_Head`, `Skin_Torso`, `Skin_Left Leg`, …) and where on it.
- [ ] Ask the owner whether to fix it (unless he already asked for avatar fixes).

## 2. Find the texture

- Rig: `ServerStorage.KitRigs["<Name>"]`. Visible body = MeshParts `Skin_Head`, `Skin_Torso`, `Skin_Left Arm`, `Skin_Right Arm`, `Skin_Left Leg`, `Skin_Right Leg` (plus extras like Chronos's `HourglassBackBling`).
- Each has a **`TextureContent`** and a **`SurfaceAppearance` colour map** that point at the same texture. Change **both** or the look differs by graphics setting.
- Download the current texture image by its asset id.

## 3. Fix the image (not the mesh)

| Problem | Fix that worked |
|---|---|
| Smear / stray colour on a face | Paint it out in the same style; change no other pixels. (v547) |
| Black chips at hair-strand tips or UV island edges | Fill black pockets from neighbouring colours; exclude the face region. (v549, v550) |
| Colour bleeding / blotches at low graphics | Pad UV seams: replace the dark atlas background with colour flowed out from each island (16+ px), leave island pixels unchanged. (v548, v557) |
| Badly fragmented texture (hundreds of tiny islands) | Re-bake: same mesh, new cleaner UV layout, bake the existing texture onto it, pad. Swap only if clearly cleaner at 128/256 px and identical at full size. (v552–v557) |
| A see-through gap (e.g. under the jaw) | A tiny weld offset (v547 moved a head 0.06 studs) or make the part double-sided (v545). |
| Junk the 3D generator invented (glyphs, panels) | Paint it out. |

## 4. Put it in

- [ ] Upload the new image as your own asset; wait until it is approved.
- [ ] In the downloaded current place: set the part's `TextureContent` and its `SurfaceAppearance` colour map to the new id. **Move the old part (or a copy of it) into a new `ServerStorage.SOPv<N+1>_Removed` folder** so it can be put back.
- [ ] Follow `safe-publish.md`. `verify-place.luau` must still show ~374 textured MeshParts (110 in KitRigs).

## 5. Check and report

- [ ] Real client, front / side / back, full and lowest graphics. Before/after pictures to the owner, with anything still off named plainly.
