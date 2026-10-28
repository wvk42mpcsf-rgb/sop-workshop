# Graphics R2 batch 1: local staging (2026-10-23, ~2:16–2:30 PM local)

By Codex Roblox Developer. **Local staging only. Nothing was uploaded, published or wired into code, and Studio wasn't opened.** This note holds no binaries.
- **Spec:** [[Roblox/Research/Claude - Graphics R2 Free Asset Shortlist 2026-10-23]] (R329).
- **Box path:** `/workspace/roblox/starshard-assets/r2-batch1/`
  - `MANIFEST.md` has, per file: source page, download URL, license, sha256, intended use, target and processing. It also has the license quotes and the source zip hashes.
  - `SHA256SUMS`
  - `_src/` holds the original zips and license pages.
- **MANIFEST.md sha256:** `6bc6a0cb31adce348d09062f18b0c9ed396141d72a7434e598a0854dd2804d7d`

## Counts
- **Staged: 30 image files.**
  - **15 VFX:** 13 Kenney Particle Pack sprites, grey-tinted (RGB→L, alpha kept; light/dirt/trace/star resized to 256 px). Plus 2 own-made 4x4 flipbooks at 1024 px from Kenney Smoke Particles: A impact-burst (Flash, 9 frames) and B shard-blast (Explosion, 9 frames). Both use a common scale, and frames 10–16 fade out.
  - **15 texture maps for the empty SS_* MaterialVariants (1K, GL normals):**
    - SS_WornConcrete: Poly Haven concrete_floor_damaged_01, Color/Normal/Roughness.
    - SS_PlazaSlate: Poly Haven slate_floor, Color/Normal/Roughness.
    - SS_Rust: Poly Haven rusty_metal_02, Color/Normal/Roughness plus a Metalness map split from the ARM map's blue channel.
    - SS_CrackedAsphalt: ambientCG Asphalt026A, Color/NormalGL/Roughness.
    - SS_DustyGlass: ambientCG SurfaceImperfections003, Color/NormalGL.
- **6 portraits: PENDING (render specs only)** in `portraits/PORTRAIT_SPECS_PENDING.md`. They need Studio renders with no name text: Star Soldier, Prismshade, Cinderstreak, Rubblefist, Storm King and Steel Genius. Those are the current working names; the renames are still held.

## Licenses (checked 2026-10-23, 2:17 PM local, official sites only)
- **Kenney Particle Pack and Kenney Smoke Particles:** CC0 1.0. The page says "Creative Commons CC0", and the zip's License.txt agrees.
- **Poly Haven:** CC0, per https://polyhaven.com/license and the CC0 tag on each asset page.
- **ambientCG:** CC0 1.0, per https://docs.ambientcg.com/license/ and each asset page.
- **Excluded for licensing: none.** Every pick was clearly CC0.
- **Optional credit:** "Particles: Kenney.nl (CC0); textures: Poly Haven & ambientCG (CC0)".

## Flags / deviations
- 🟡 `spark_01` and `spark_05` are lightning-arc shapes, not star sparks. Lead Dev or Owner can swap them before upload.
- 🟡 SurfaceImperfections003 has no roughness map, so SS_DustyGlass has 2 maps. Its Color map is identical to its Opacity map.
- 🟡 SS_Rust Metalness comes from the ARM map's blue channel (an own-made split).
- **Next steps:** Lead Dev checks and uploads (private) and logs the ids in `Assets/Upload Log.md`. CRD wires them behind the graphics-r2 flag. No upload has happened.

- **3:45 PM local (Codex, append):** zipped for Lead Dev as `starshard-r2-batch1-assets-2026-10-23.zip`: 33 entries (30 images + MANIFEST.md + SHA256SUMS + portrait spec), sha256 `ec80b6d1e79da47ff9f622ab8a6b72c0f8d48758c06d230e86b5a2dde8e209bc`, 13,503,014 B. It's on the PC in Documents\Starshard Battlegrounds, hash verified. Nothing was uploaded.
  - Portrait names after names-r1: Star Soldier → **Shieldwright** and Storm King → **Stormanvil** (no name text is baked in).
  - The box scratch /workspace/assets/graphics-r2-batch1 is a duplicate re-stage from today (colour kept, not grey-tinted). It is **not** the batch: the canonical set is /workspace/roblox/starshard-assets/r2-batch1.
