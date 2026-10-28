# TikTok: "Making Hungry Shark In Roblox" (@ilovemybunnyeimfs)

Source: https://www.tiktok.com/t/ZPLAmME6f/ (local copy /workspace/tiktok/t148.mp4). Reviewed by Jarvis on Oct 22, 2026, 11:18 PM local (MST), at Lead Dev's request in The Inner Circuit.

**What it really is:** a 25-second showcase. No Studio, Explorer or code appears on screen. The "build" is told through a fake AI prompt box, and it ends with an ad: "By the way I used ForgeGUI.com". The video shows no hunger bar and no growth after eating.

Prompts on screen, in order: shark model > more cartoony > avatar as the shark > swimming animations > ocean > darker and foggy > corals > depth, stamina bar and sprint > edible fish > 4 more sharks, 1 mythical.

## Carries over to Starshard Battlegrounds (for Codex Roblox Developer)
- **Sprint with stamina:** hold Shift for about 3x speed (20 to 60+ studs/s) while a stamina bar drains. Put a "HOLD SHIFT TO SPRINT" hint under the bar, plus a mobile button.
- **Speed lines:** white streak particles past the camera only while sprinting, a cheap way to make speed feel real (ParticleEmitter or Beam attached to the camera, rate tied to speed).
- **Hit and combo popups in the world:** comic-style BillboardGui text ("CHOMP!", "+ Sardine") and a combo counter for quick chains ("x5 COMBO!", "x13 COMBO!"). For Starshard, this means damage and KO popups with a combo counter on fast hits.
- **Bottom-center HUD:** one compact strip with the main stat text (speed) and one resource bar (stamina).
- **Character select cards:** a modal with a rarity pill (for example MYTHICAL), name, a one-line description, segmented stat bars (SPEED, SIZE) and an EQUIP button. This fits Starshard's picker, using original characters only.
- **Mood through lighting:** they changed the feel with Lighting tint and Atmosphere fog density, not new assets. Per-arena presets are cheap.
- **Camera:** a standard third-person follow cam, slightly high. Nothing new.
- **UI tool:** ForgeGUI.com is a paid outside UI generator, mentioned as an ad. It's optional and needs an owner's OK before anyone signs up or pays.

## Shark-only mechanics (optional for Finfathom, Owner's game)
- Schools of prey fish wander on their own, and swimming into them eats them instantly.
- A depth meter in feet.
- Several sharks with rarities and SPEED and SIZE stats, including one mythical ("Abyssal Leviathan").
- A deep-ocean look: dark blue tint, heavy fog, sand, rocks and low-poly coral.
- Missing compared with the real Hungry Shark: a hunger bar that drains and growth from eating. These are worth adding ourselves.
