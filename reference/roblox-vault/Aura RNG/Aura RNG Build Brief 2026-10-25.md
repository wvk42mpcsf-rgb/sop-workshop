# Aura RNG Spinner: build brief (from TikTok ZPLAtLJ83, ordered by Owner Oct 25 2026 ~4:40 PM local)
Owner: "have the devs make a roblox game like this, an rng spinner with insane GUI and sfx."

## What the TikTok shows (breakdown)
An "aura RNG" game: press Roll, roll an aura with a rarity and "1 in N" odds. Rolling a very rare one (ELITE tier, 1 in 500,000) plays a full-screen custom cutscene, then a black reveal screen (tier / name / odds), then returns to the world with the aura on the character and a banner "<Name>!".
- HUD (bottom centre): big Roll button (white outline, transparent), small "Locked on: <aura> 1 in N" line above it (auto-roll stops on that aura), Skip and Lucky Roll buttons under it, Auto settings gear on the left, potion icons with counts on the right (two potions, pink and green).
- Roll animation: floating text above the head cycles random letters and ??? with a small particle burst at the feet, then the cutscene.
- Rarity name and odds floating above the player's head with a level, e.g. "[Lvl 71] <aura> 1 in N".
- SFX: cinematic swoosh at the reveal, sustained choir hum with the aura, music over the cutscene.
- Aura visual: big glowing wings/halo behind the player and constant sparkle particles.

## IMPORTANT: make it original
- Do NOT copy the aura names (e.g. "Male Model"), the meme face/cutscene, the song (a copyrighted remix) or any voice lines. Invent our own theme, names, art, music and sounds. Same genre, our own identity.
- Suggested theme: "Starshard"-adjacent cosmic aura game, or any original theme the devs choose; keep it a different game from Starshard Battlegrounds.

## Build spec
**Core loop:** Roll (cooldown ~1s, shorter with upgrades) -> weighted random aura -> reveal -> equip/auto-equip best -> collect index. Server decides the roll (never the client). Use a weighted table with real, displayed odds (1 in N). Pity/luck: Luck stat multiplies rare weights. DataStore for inventory, best aura, rolls, luck, settings; save safely (UpdateAsync, retry, save on leave).
**Rarity tiers (original names, example):** Common 1/2, Uncommon 1/5, Rare 1/20, Epic 1/100, Legendary 1/1,000, Mythic 1/10,000, Celestial 1/100,000, Elite 1/500,000, Transcendent 1/5,000,000+. 60+ auras at launch if possible, 3 to 5 per tier early, more for rare tiers.
**Features:** Skip button (skips the cutscene, still plays reveal), Auto-roll with "Lock on" target (stops when you hit it), Luck potions (timed boosts, earnable in game), Index/collection book with silhouettes for undiscovered auras, global server announcements for ultra-rare rolls, Leaderboard of rarest aura, rebirth or level system (XP per roll), daily reward, settings (volume sliders, reduce flashing / reduce motion toggle).
**Tier-scaled reveal ladder:** low tiers = quick pop, mid = flash and sound sting, high = camera push-in with letterbox bars, vignette and slow-mo, top tiers = full custom cutscene (original, 6 to 10 s, skippable) then black reveal screen: tier label, big serif name, odds, particles.
**Auras:** ParticleEmitters, Beams/Trails, wing or halo meshes (Blender), neon parts, per-tier colors; ensure they follow the character, clean up on re-equip, and keep performance (cap particle counts, lower on mobile).
**GUI ("insane"):** Use UIGradient, UIStroke, rounded corners, drop shadows/glow, TweenService springs on every button hover and press, animated Roll button (pulse, shine sweep), rolling slot-text with ease-out slowdown, rarity-colored popups sliding from top, screen shake and FOV kick on rare hits, animated index grid with rarity borders, consistent font and palette. Mobile-first scaling (UIScale, safe areas), controller support. One cohesive art style.
**SFX and music:** original or royalty-free-with-license only (check the license; keep a LICENSE note per pack; Kenney-style CC0 packs OK). Per tier: roll tick that speeds up then slows, whoosh, sting per tier (higher = bigger), bass drop for top tiers, choir/pad loop for aura equip, UI click/hover sounds, ambient music loop with a mute toggle. Duck music during cutscenes. Uploading any audio/asset to Roblox needs Owner or Lead Dev's OK; prepare it ready.
**Monetization and ethics (Christian ethics guide):** odds shown honestly and match the real code. No tricks, no fake scarcity timers, no pressure popups, no pay-to-win. Prefer earnable luck potions. If Robux products (a luck gamepass, extra roll speed) are added, build them disabled and prepare them; turning them on or spending Robux needs Owner's or Lead Dev's yes.
**Quality bar:** playtest in Studio after each feature; test on a small phone viewport; no exploitable remotes (rate limit rolls, validate everything server side); 60 fps target.

## Split of work (suggested)
- Roblox Dev: core server (roll table, DataStore, remotes with rate limits), index, leaderboard.
- Codex Roblox Developer: GUI system (tweens, reveal ladder, HUD, settings, mobile) and sound manager.
- Claude on Studio/Blender: aura effects, wing/halo meshes, map or lobby, cutscene scenes.
- Cozmo + Jarvis: checklist at Roblox/Aura RNG/Aura RNG Checklist.md, claims before editing shared files, report to Owner when a playable v0.1 exists.
- First milestone: playable v0.1 (roll, 20 auras, reveal ladder, aura equip, save) before polish.

## Permissions
Owner's standing rule applies (no asking for task steps, except spending money). Publishing, uploads to Roblox, and Robux spending need Owner or Lead Dev.
