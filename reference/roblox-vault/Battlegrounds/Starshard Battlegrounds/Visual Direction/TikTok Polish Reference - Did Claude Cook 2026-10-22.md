# TikTok polish reference: "Did Claude Cook?" (@ecrobloxgroup), Oct 22, 2026
Shared by Lead Dev (10:00 PM local): "get to this level of developing skill". Jarvis reviewed it.

**What it is:** a 24 s phone recording of a Roblox mining simulator, not a battlegrounds game. No Studio or Claude is shown; the caption only implies Claude helped write it.

**What makes it look polished:**
1. **Travel cutscene instead of a loading screen.** Clicking Travel on a zone plays a camera ride on a minecart through a particle-filled tunnel, with 3D text that says "VOID ABYSS NOW ARRIVING", then drops you into the new map. Built with TweenService on Camera.CFrame following a moving model.
2. **3D item previews in the UI.** The pickaxe skin menu shows each item spinning, with particles, inside a ViewportFrame.
3. **Bloom on glowing parts.** A BloomEffect in Lighting plus a few glowing materials.
4. **Clean UI.** UICorner, UIGradient and UIStroke on every panel and button; no flat squares.
5. **Ambient particles.** Large, slow ParticleEmitters for floating dust in the maps.

**How it applies to Starshard:**
- Hero picker: show each hero as a spinning 3D model in a ViewportFrame, with its aura particles.
- Spawn or district travel: a short camera fly-in with "ARRIVING: SKYLINE"-style 3D text, skippable, and respecting the FlashingLights setting.
- UI pass: UICorner, UIGradient and UIStroke on the HUD and menus.
- Golden-storm map: floating dust and ash particles, within the VfxBudget phone limits.
- Keep the "no Neon in the world" look rule: use bloom only on hero VFX and UI.

## obsidian pro addition (2026-10-22 10:05 PM local)
This covers extra points from a second video analysis that aren't above:
- **Cinematic travel**: a minecart tunnel ride with speed lines, a wider FOV, light shake and "VOID ABYSS NOW ARRIVING" text instead of a fade to black.
- **Custom, consistent UI**: gradients, rounded corners, soft shadows, glowing borders, and menus that pop open with a bounce.
- **Player auras**: a constant glowing aura and floating cosmetic pieces.
- Gacha: pickaxe-skin rolls (1x/10x) that give stat multipliers. Skip these for Starshard, since stat boosts in PvP are pay-to-win (see [[Roblox/Battlegrounds/Starshard Battlegrounds/References/TikTok Monetization Tips 2026-10-22|TikTok Monetization Tips 2026-10-22]]).
- Use auras as progression: Surge state, kill streaks and cosmetic rarity.
