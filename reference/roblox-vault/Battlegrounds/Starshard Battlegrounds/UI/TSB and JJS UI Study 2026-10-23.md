---
tags: [roblox, starshard, ui, research, tsb, jjs]
date: 2026-10-23
---
# TSB and JJS UI Study (2026-10-23)

Grok Bot for Owner, 10:33 AM local (MST). Owner asked to "study up on strongest battlegrounds and jjshenanigans and learn those ui".

**This builds on earlier notes instead of repeating them:** [[Starshard UI Audit 2026-10-23]], [[Starshard UI Fix Plan 2026-10-23]], [[Claude/Starshard UI References 2026-10-23]] (the JJS stack order, tooltip tags and build-numbers table), and [[Visual Direction/Reference Breakdown - Presentation and Impact 2026-10-22]] (settings layers and impact frames). The new material here:
- pixel measurements from Owner's 1920×1080 TSB screenshot
- real mobile HUD frames from both games, taken from YouTube storyboards
- Roblox game API facts
- a checked gap list against v26, with the code read at `codex/ui-roster-combined` HEAD 6df521f

**How sure each fact is:**
- **SOURCED:** a URL is given.
- **MEASURED:** I read it off a saved reference image in [[References/README|UI/References]].
- **UNVERIFIED:** I couldn't confirm it. These are never filled in with guesses.
- Storyboard frames are 320×180, so anything measured from them is about ±2% of the screen.

> [!warning] IP and safety
> References are for layout study only. Copy no logos, art, names, move names or exact text from TSB or JJS. Starshard's spec below is its own style. It is kid-safe and has no gacha, spins, rarity or timers. TSB's store page itself says it has "randomized rewards (emotes and spins)" (games.roblox.com, place 10449761463), and **we do not do that.**

---

## 1. Per-game breakdown

### 1A. The Strongest Battlegrounds (TSB)

Game facts (SOURCED, https://games.roblox.com/v1/games?universeIds=3808081382):
- Place 10449761463, by Yielding Arts, 15 players per server, R6 avatars.
- Controls from the description: G ultimate, F block, Q dash, double-tap W to run, LMB punch, B emote wheel.

**HUD, desktop** (MEASURED on `References/tsb-fight-hud-reference-2026-10-23.jpg`, 1920×1080):

| Element | Position and size | Look |
|---|---|---|
| Hotbar | 4 square slots, about 75×75 px each (3.9% of width, 7% of height). Gaps are about 8 px (0.45% of width), so the whole bar is about 326 px (17% of width), centred at x≈50%. It sits on the bottom edge: y 1000–1075, about 5 px (0.5%) margin. | Flat dark see-through fill, about #5F5F5F–#6E6A6B over a #A29DA3 floor, so roughly a 35–40% black overlay. No visible rounded corners and no heavy outline. |
| Slot number | Small bold white number centred above each slot, outside the box | White with a dark edge |
| Move name | Inside the slot, centred, white regular sans, up to 2 lines | White |
| **Cooldown** | **A red fill that drains downward inside the slot.** Slot 1 was nearly full of red and slot 3 had red only at the bottom. | Blended red #63494C–#A54E54. No seconds number was visible (the shot can't confirm whether there's a timer; UNVERIFIED). |
| Ult / awakening bar | A long thin **slanted (parallelogram)** bar right above the slot numbers: x≈712–1200 (25% of width), y≈963–984 (about 20 px, 2% of height) | Dark see-through track |
| Awakening title | Centred above the bar at y≈937–960: bold italic white capitals with a dark shadow or outline. It shows the hero's awakening name. | This is TSB's awakening meter. It fills from damage dealt and is kept on death (SOURCED, Fandom Awakening via search excerpt). Activating it swaps the hotbar to the awakening moves (SOURCED, https://the-strongest-battlegrounds-rblx.fandom.com/wiki/The_Strongest_Hero). |
| HP | Top right: a thin pill at x 1744–1830, y 20–24 (about 86×5 px), next to Roblox's ⋯ menu | Bright green #27F177. Most likely Roblox's own core health bar (my inference, UNVERIFIED). |
| Combo counter and damage numbers | None in the shot, and no source mentions one | UNVERIFIED |

- Each character has 8 moves: 4 base and 4 awakening (SOURCED, https://allthings.how/the-strongest-battlegrounds-character-roster-movesets-and-access-rules/).
- **Overhead** (MEASURED): white sans name, with a thin green bar about 130×8 px under it (≈#55D48D, dark outline). It looks like Roblox's default Humanoid name and health display (inferred).
- **Top left** (MEASURED): Roblox's new topbar, plus the game's own dark rounded-square icon chips, about 50 px each:
  - Roblox logo
  - chat, with a badge
  - a **"Characters" pill** with a head icon and a badge
  - crossed swords
  - gear
  - emote figure
  - hat (cosmetics)
  - gift
  - Badges are white circles with dark numbers.
- **Leaderboard** (MEASURED): Roblox's default PlayerList at x≈1513–1900 (20% of width), y≈40–585.
  - Columns: People, Kills, Total Kills. These are leaderstats.
  - Dark see-through background (#262429-ish) with row separators.
- **Character select** (SOURCED):
  - The "Characters" head icon at the top left, next to Settings, opens a list of the characters you've unlocked. The change applies when you next respawn (https://allthings.how/the-strongest-battlegrounds-character-roster-movesets-and-access-rules/ , https://www.thestrongestbattlegrounds.wiki/characters/the-strongest-battlegrounds-best-character).
  - On console it's D-pad down (https://the-strongest-battlegrounds-rblx.fandom.com/wiki/Characters).
  - What the list looks like: UNVERIFIED.
- **Settings, shop and emotes:**
  - UI scale lives in Keybind Settings, under a UI section (SOURCED, https://games.gg/roblox/guides/the-strongest-battlegrounds-skill-builder-v2-guide/ , https://mxblox.com/games/the-strongest-battlegrounds).
  - The update log lists (SOURCED, https://the-strongest-battlegrounds-rblx.fandom.com/wiki/Updates):
    - a Blood toggle, off by default
    - a mobile shift-lock setting
    - an emote wheel update
  - How the settings and shop panels look: UNVERIFIED.
- **Mobile** (SOURCED and MEASURED):
  - On-screen attack, block, dash, ultimate, stick and emote buttons (https://thestrongestbattleground.wiki/tools/controls/).
  - Players can move the buttons: there's an unlock in settings and a "Reset Mobile Buttons" option. The character button moved to the far left for small screens (Fandom Updates, above).
  - In the storyboard frame (`References/ref-tsb-mobile-hud-frame.png`, video https://www.youtube.com/watch?v=6-qHN1uehiM) the buttons are:
    - **dark see-through circles with a thin light outline and an icon only, no words:** a running figure for dash, a shield for block, a fist for punch
    - each about 10% of screen width
    - (that player had moved them to the left; the default spots are UNVERIFIED)
  - Also in that frame:
    - The ult bar turns solid red once awakened, about 33% wide and about 4% tall, with the mode name on it and a small number under it.
    - The hotbar slots are almost fully see-through.
    - HP is a green pill at the top right.
    - There's a large blue round lock button at the top right.
    - Overhead names are small, with a small red dot above the target. What the dot means is UNVERIFIED.
- **Look and feel:**
  - Fonts: UNVERIFIED, though it looks like Roblox's default sans for names and bold italic for the mode title.
  - Corners: square-ish.
  - Strokes: thin dark edges on text.
  - Animation: UNVERIFIED.
- **Graphics** (MEASURED, store thumbnails `ref-tsb-store-thumb-1..3`):
  - Flat grey concrete tile floor (~#928B92) with dark seams.
  - Grey wedge and slab debris piles, low-poly boulders and cliff walls.
  - Orange explosion VFX and thick dust smoke.
  - Mostly grey and neutral, so the fighters and VFX stand out.

### 1B. Jujutsu Shenanigans (JJS)

Game facts (SOURCED, games.roblox.com, universe 3508322461, place 9391468976, by Tze's Shenanigans):
- Controls: M1, 1–4, Q, F, R special, W+W sprint, G awaken.

**HUD** (SOURCED, https://jujutsushenaniganswiki.com/wiki/controls-mechanics/ , fetched 2026-10-23, page updated 2026-09-24, plus Claude's R265 note):
- **The bottom stack, top to bottom:**
  1. The awakening bar. It flashes white and shows its key when full. On mobile, the bar itself is the button.
  2. A beam-clash meter, which only appears above the awakening bar during clashes.
  3. The special cooldown, with the evasive bar to its left.
  4. 4 skill boxes.
- Skill boxes carry tooltip tags: TARGET, RAGDOLL, HIT, HIT TWICE, TOGGLE, 1/?, USE TWICE, USE AGAIN, USE THRICE, SPECIAL, HOLD, DIRECTION, TIME. These describe how a move works; they're not lore.
- HP is at the top right and **hidden when full**.
- Burst shows as a white outline plus an orb on the torso.
- The top bar has Lock and Reset Layout for the mobile buttons.

**Mobile, MEASURED** from `References/ref-jjs-mobile-hud-frame.png` (video https://www.youtube.com/watch?v=PTfhUQWyuVM). Positions are % of the game view:
- **Awakening bar:** bright cyan, about 35% wide, about 5% tall, centred, at about 74–79% of the height. It carries a short "tap" prompt.
- **Name label:** the awakening mode name, white, sits just above the bar.
- **4 grey square boxes:** each about 7.5% of width, about 30% of width in total, touching the bottom edge. Each has a number above it and a 2-line name.
- **Box use:** boxes go cyan when used (`ref-jjs-mobile-contact-b.png`). Whether that's a cooldown or an active state is UNVERIFIED.
- **Right-side cluster:** round grey buttons with thin outlines and icons only, each about 8% of width:
  - shield (block) at the top
  - star (special) and running figure (dash) in the middle row
  - a big dark circle (M1) and the jump button at the bottom right
  - This matches https://progameguides.com/roblox/all-controls-in-jujutsu-shenanigans-roblox/ : block is a shield, M1 a punch, jump an up arrow, dash a running figure, special a star, skills are 1–4 at the bottom, and awakening is the bar above the skills.
- **Top bar:** Roblox's chips plus a "Characters" pill, a currency number, a gear, a lock and a plus. An FPS readout sits under the Roblox logo.
- **Overhead:** small white name over a slim yellow-green bar (about 12% of width up close), with a red dot above the target.

Other JJS details:
- **Character select** (SOURCED): a dropdown from "Characters" at the top left, with colour-coded titles: Base-Only in grey, Overpowered in yellow (https://jujutsushenaniganswiki.com/wiki/characters/). It's the only dropdown; other menus are full-screen popups, and players ask for a bigger browser (https://www.reddit.com/r/JujutsuShenanigans/comments/1vvo5dg/).
- **Settings** (SOURCED): UI Scaling and Menu Scaling (https://jujutsushenaniganswiki.com/wiki/settings/). Claude's note lists the tabs General, Controls, Audio, Performance and Fun.
- **Leaderboard and shop look:** UNVERIFIED.
- **Fonts:** UNVERIFIED. Bold sans, white with a dark outline.
- **Graphics** (MEASURED, `ref-jjs-store-thumb-2..4` and the frames):
  - pastel low-poly city blocks, grey roads with crosswalks, simple trees
  - voxel-cube destruction (the store page says "destruction inspired by combat mayhem")
  - bright white and cyan VFX bursts, purple orbs
  - The scene is light and pastel, and the VFX does the shouting.

---

## 2. Shared patterns (what both games do)

1. **One slim bottom-centre stack:** a thin ult bar sits above 4 square numbered skill boxes that touch the bottom edge, about 17% (TSB desktop) to 30% (JJS phone) of screen width. **Nothing about the player's own fighter sits in the middle of the screen.**
2. **The ult bar is the loudest thing on the HUD**, and it changes colour or flashes when ready or active. On phone, tapping the bar activates it.
3. **HP is tiny and in the corner** (top right), not a big bar in the stack. JJS even hides it when full.
4. **Skill boxes are plain:** a flat dark or grey see-through fill, a number above, a short name inside, and a fill that shows the cooldown. No bevels, no gold frames.
5. **Icon-only round touch buttons** (shield, runner, fist, star) cluster on the right around jump. Players can move them (unlock, reset).
6. **Character select is a small top-left "Characters" pill** that opens a list. It's not a full-screen takeover, and the pick applies on respawn.
7. **Overheads are small:** a name and a slim bar at Roblox's default size.
8. **Roblox's own UI is reused:** the topbar chips, the PlayerList with leaderstats, the default overhead. The game adds only what combat needs.
9. **The world is neutral** (grey tiles in TSB, pastel city in JJS), so fighters and VFX pop. Destruction debris is part of the look.
10. **Settings are mainly for performance and comfort:** UI scale, performance modes, VFX and blood toggles.

## 3. Differences

| | TSB | JJS |
|---|---|---|
| Ult bar | Slanted parallelogram, red once awakened, with an italic mode title | Flat cyan bar, flashes white with the key, carries a tap prompt |
| Cooldown | Red fill draining downward (MEASURED) | Box turns cyan (meaning UNVERIFIED) |
| Extra bars | None visible | Special cooldown and evasive bar, plus a clash meter |
| Move info | Name only | Name plus mechanic tooltip tags |
| HP | Always-on thin green top-right pill | Top right, hidden at full |
| Leaderboard | Roblox PlayerList, Kills and Total Kills | UNVERIFIED |
| World | Grey concrete arena, slab debris | Pastel city, voxel cubes |
| Monetisation | Discloses randomized rewards (spins) | UNVERIFIED |

---

## 4. Starshard UI spec (our own style)

**Style idea, "Starshard night-glass":**
- dark slate glass panels
- one warm gold accent
- rounded pills instead of TSB's slant
- small star ticks
- no italics

Use the existing tokens in `src/shared/Visual/UiTheme.luau`:
- panel #18202B, ink #0B0F15, text #F3F0E9
- gold #EDBC72, health #4ADE80 / #FACC15 / #F2545B, evasive #22D3EE
- fonts GothamBlack, GothamBold and BuilderSans, all built into Roblox

Design canvases: PC 1280×720 and phone 844×390, inside `ScreenGui.ScreenInsets = CoreUISafeInsets`. Every bar scales through one `UIScale` (the existing `barsScale`). Touch targets stay at least 44 px after scaling.

### 4.1 Hotbar (both devices)

**Size and position:**
- PC: 4 slots of 72×72, 8 px gap, 312 px total (24% of the 1280 canvas; on a 1920 screen that's 17%, the same as TSB). Bottom margin 10 px. `AnchorPoint (0.5,1)`, `Position UDim2.new(0.5,0,1,-10)`.
- Phone: 4 slots of 56×56 (never under 44 after scaling), 6 px gap, 242 px total (29% of 844), bottom margin 6 px.

**Slot look:**
- Frame `BackgroundColor3 #0B0F15`, `BackgroundTransparency 0.45`
- `UICorner` 6
- `UIStroke` 1 px, #F3F0E9, transparency 0.75
- `UIAspectRatioConstraint` 1

**Text:**
- Key number: above the slot, centred, 14 px GothamBold, white, with a 1.5 px `UIStroke` in #000 at transparency 0.4.
  - Phone shows the number too; tapping the box fires the move.
  - Gamepad shows its button glyph (glyph art is ours; UNVERIFIED which ones).
- Move name: inside the bottom 40% of the slot, BuilderSansBold 12 px (11 px minimum on phone), `TextWrapped`, 2 lines at most, no `TextScaled`.
- Starshard original move names only.

**Cooldown:**
- A child Frame anchored at the top, drawn over the slot, height = remaining/total. It **drains top to bottom**, like TSB, but in our colour: #3A4A66 at transparency 0.25, not red.
- Whole seconds are shown in the middle, 20 px GothamBold, with one decimal place under 1 s. That's already in v26.
- When the move is ready: the stroke turns gold #EDBC72 for 0.15 s, then goes back. This is skipped under ReducedMotion.

**Optional tags:** one small tag above the name, 10 px caps on an ink chip, our own words. Examples: "HOLD", "AIM", "2×". At most one per move. It's off on phone if it would push text under 11 px.

### 4.2 Surge bar (our ult)

**Size and position:**
- PC: a 296×10 pill (`UICorner` 0.5 scale), 22 px above the slots (above the key numbers).
- Phone: a 220×10 pill, with an invisible tap band 44 px tall over it (the bar is the button, like JJS).

**Fill:**
- Track: #0B0F15 at 0.2.
- Charging fill: `UIGradient` from #EDBC72 to #FFF3D6.
- **Change Surge from pink #E879F9 to gold**, so the "big power" colour is the game's one warm accent. That keeps it apart from TSB red and JJS cyan.
- A tiny 4-point star tick rides the fill edge. It's our own art: a 12 px ImageLabel or two rotated Frames.

**Label:**
- 12 px GothamBold caps above the bar. It says "SURGE" while charging, "SURGE READY · G" on PC, and "TAP TO SURGE" on phone.
- No italics and no slant, so it doesn't read as TSB's title.

**When ready:**
- The `UIStroke` breathes from 1 to 2 px, gold, on a 1.2 s cycle.
- No flashing while FlashingLights is off. Under ReducedMotion the stroke stays fixed at 2 px.

**While active:**
- The bar drains, and the label shows the hero's original Surge name.

### 4.3 HP, guard and evasive (this replaces the big stacked block)

- **HP:** a slim bar 296×8 on PC and 220×6 on phone, 6 px above the Surge label, `UICorner` 3. Colours go green, then yellow, then red at 60% and 30%, plus the existing damage-trail chip.
  - **Hidden at full HP when out of combat**, like JJS (this is in the Fix Plan backlog). It fades in on the first hit, with no fade under ReducedMotion.
  - Numbers ("100/100") are off by default, with a "Show HP numbers" toggle in Settings.
  - **Drop the hero name from the fight HUD.** It's already in the picker and the overhead.
- **Guard:** shown only while blocking, as a 3 px bar under the HP bar in #60A5FA.
- **Evasive:** a 6×56 vertical pip left of slot 1 (JJS puts its evasive bar left of the special), in #22D3EE.
- **Total stack height:**
  - PC: about 72 + 16 + 34 + 14 ≈ 136 px, which is 19% of the height, and it's all thin lines.
  - Phone: about 56 + 14 + 26 + 12 ≈ 108 px, which is **28% of the height**. v26 uses about 50%.

### 4.4 Touch cluster (phone)

- Right side, around Roblox's jump button (70 px TouchJump on screens with a short side of 500 px or less).
- Sizes: M1 84 px, Block 64 px, Dash 60 px, Break-free 52 px.
- **Icons only, in our own shapes:**
  - M1: a starburst
  - Block: a hex shield
  - Dash: two chevrons
  - Free: a broken ring
- A 10 px caption sits under each icon, only for the first 3 sessions or when "Button labels" is on.
- Look: circle `UICorner` 0.5 scale, #0B0F15 at 0.45, `UIStroke` 2 px #F3F0E9 at 0.5. Pressed state: fill at 0.2, and the button shrinks to 0.94 through `UIScale` (no shrink under ReducedMotion).
- Bottom left stays clear for the thumbstick.
- **Later:** a "Move buttons" unlock in Settings with "Reset layout", saved per device. Both games have this.

### 4.5 Top left and top bar

- Use **icon-only 44×44 chips** in a row right of Roblox's own chips: Heroes (a person icon), Shop (a bag), Settings (a gear).
  - `UICorner` 8, #18202B at 0.2, `UIStroke` 1 px in #BBC4D0 at 0.35 (the existing ghost token).
  - On PC only, a text label appears on hover.
- Shards: a small counter chip, 12 px, not a big button.
- **The "Pick a hero" toast moves to top centre**, 1 line, and hides itself after 4 s. It never sits over the hero, and it's never shown during a fight.
- The KO feed sits top right, under Roblox's menu, with 3 rows at most.

### 4.6 Overhead (BillboardGui)

- `Size UDim2.fromScale(4, 0.7)` (studs), `StudsOffset (0, 3.2, 0)`, `MaxDistance 60`, `AlwaysOnTop false`, `LightInfluence 0`.
- Name: 14 px BuilderSansBold, white, 1 px dark `UIStroke`.
- Bar: 4 × 0.12 studs, `UICorner` full, a 1 px #0B0F15 stroke, health colours.
- Show it for other fighters and dummies, and **hide your own** (you have the HUD).
- Use `Humanoid.DisplayDistanceType = None` so Roblox's default tag doesn't double up.
- World signs ("Blocking Dummy" style pad labels) shrink to 4×0.8 studs, `MaxDistance 30`, white text, **not pink**.

### 4.7 Leaderboard

- Use Roblox's PlayerList with `leaderstats`: **KOs** (this session) and **Best Streak**. Use kid-friendly words: "KOs", not "Kills".
- Zero custom UI. It's free, and players already know it.

### 4.8 Character select ("Heroes")

- The Heroes chip opens the picker.
- **The HUD and touch cluster hide behind the picker.** At 6df521f this is reported fixed but not re-screenshotted, so it's UNVERIFIED on screen.
- Keep the v26 grid plus details plus PLAY. Add a quick switch: picking mid-match applies on next respawn, with a 1-line toast. TSB does this.
- No rarity colours and no locked "premium" heroes.

### 4.9 Settings

**Tabs** (phone: one scrolling list with section headers):
- **Comfort:**
  - Flashing Lights, OFF by default
  - Camera Motion
  - Reduced Motion
  - Show HP numbers
  - Button labels
- **Performance:**
  - Graphics Low/Auto, feeding `GraphicsTier`
  - Effects Amount, feeding VfxBudget
- **Interface:**
  - UI Size, 80–120%, feeding a root `UIScale` (both games have this)
  - Move Buttons / Reset Layout (later)
- **Audio:**
  - Effects volume
  - Music volume

**Saving:** settings persist through a DataStore or profile. Today they're session-only (`SettingsModel.luau` line 4).

### 4.10 Shop

- Cosmetics only, with a fixed price shown up front. You see exactly what you get.
- **No randomized rewards, spins, crates, rarity tiers, countdown timers or "limited" pressure.** TSB discloses spins; we don't do them.
- One clear BUY button per row in gold #EDBC72 with ink text. Owned items say "Owned".
- Phone: full-height sheet inside the safe area, sticky title, rows scroll. 6df521f says this is fixed; re-check it on screen.

### 4.11 Fonts, palette, corners, strokes, motion

**Fonts:**
- GothamBlack: titles
- GothamBold: numbers and labels
- BuilderSansBold and BuilderSansExtraBold: body and buttons
- No italics.

**Palette:**
- glass #0B0F15 at 0.45 on the HUD
- panels #18202B at 0.06
- gold #EDBC72: Surge and the call to action
- cyan #5CC8F0: info
- health ramp #4ADE80 / #FACC15 / #F2545B
- cooldown #3A4A66

**Shape:** `UICorner` 6 on slots, 8 on chips and panels, round on touch buttons and bars. `UIStroke` hairline 1 px on HUD items, 1.5–2 px on buttons.

**Motion:** 0.12–0.2 s Quad Out tweens only. No looping shine. ReducedMotion turns every tween into a snap.

### 4.12 Graphics and feel (for the world team, not UI code)

- **Calm the arena so fighters pop.** Both games use a neutral ground and let the VFX be loud.
- Swap the pink spawn and pad rings and the pink signs for slate with a thin gold or cyan rim.
- Use a stone-tile ground, darker than the grass.
- Add debris chunks on big hits, kept inside the VfxBudget limit.
- These are the "graphics still don't look up to par" items. The detail is in [[Roblox/Research/Starshard Graphics Upgrade Research 2026-10-23]].

---

## 5. Gap list: spec vs v26

Sources: the v26 shots in [[Screenshots/v26-ui-roster/index]] and code at `codex/ui-roster-combined` HEAD 6df521f in /workspace/roblox/starshard-uiroster. That worktree has uncommitted edits from another agent, which I didn't read or touch.

| # | Spec | v26 today | Gap |
|---|---|---|---|
| G1 | Phone stack takes 28% or less of the height | The stack starts at about 50% of the height and covers the hero (13-phone-mid-fight, 15-phone-surge-ready) | **Big** |
| G2 | HP is a slim bar, hidden at full, no name, no numbers | "STAR SOLDIER", "100/100", and a thick segmented HP bar plus guard and evasive rows (04, 05, 06) | **Big** |
| G3 | Surge is a gold pill | Pink #E879F9 fill (05), though gold when READY (06) | Medium |
| G4 | Slots have a hairline stroke and a top-to-bottom drain | Gold-bordered boxes with icons, numbers in the box and seconds (05). The drain direction is UNVERIFIED from the stills. | Medium (style) |
| G5 | Icon-only touch buttons | Text buttons: HIT, BLOCK, DASH, FREE, with coloured rings (15) | Medium |
| G6 | Icon-only 44 px top chips; toast at top centre that hides itself | Wide "HEROES H" / "0 Shards" / "SHOP" chips, plus a "Pick a hero to fight" toast under them. On phone it covers the view (15). | **Big on phone** |
| G7 | Small overheads with MaxDistance; own tag hidden | The dummy shows Roblox's default name tag plus a huge pink world label "Blocking Dummy" (15); the pad label sits at `MaxDistance 45`, `Size 8×1.4` studs (WorldService.luau ~381) | Medium |
| G8 | leaderstats KOs and Best Streak | **No `leaderstats` anywhere in src** (git grep at 6df521f) | Small (easy win) |
| G9 | HUD hidden behind the picker | Shows through in v26 (01, 11). 6df521f's message says it's fixed, but there's no new screenshot. | Re-check |
| G10 | Shop and Settings fit on phone; ghost-button text readable | v26 overflows (17, 18), and the SHOP chip, buy buttons, OFF and X were dark on dark (08, 09). 6df521f says both are fixed (UiTheme `ghost` and `buttonShade`). | Re-check |
| G11 | Settings: UI Size, Reduced Motion, Graphics Low, saved | Only Flashing Lights, Camera Motion, Effects volume and Music volume, session-only (SettingsModel.luau) | Medium |
| G12 | Shop is fixed-price cosmetics, no spins | Already true: "Cosmetics only. Nothing here changes combat." (08) | None, keep it |
| G13 | Movable touch buttons | Not present | Later |
| G14 | Neutral arena | Pink pads and rings, pink signs, ball trees (04, 06) | Medium (world team) |

## 6. Prioritised change list (for the coder)

All of these are on a new branch off `codex/ui-roster-combined`. Keep `./check.sh` green and add HudLayout specs for each new rect. Don't touch SurgeCamera (FOV), CameraFollow or the VfxBudget limits. Nothing gets published.

1. **P0. Shrink the phone stack (G1, G2).**
   - In `HudLayout.luau`, change `BARS_TOUCH` from {300,184} to {242,108}, then reflow the rows: HP 6, Surge 10 with a 44 px tap band, slots 56. Assert in the specs that the stack top is at least 0.72 × height on 844×390 and 735×413.
   - Desktop `BARS_DESKTOP` changes from {440,184} to {312,136}.
2. **P0. Slim HP (G2).**
   - Remove the hero name and "100/100" from the fight HUD in Hud.luau. Put the numbers behind a new `SettingsModel` row, `ShowHpNumbers`, off by default.
   - HP hides at full when out of combat for 3 s or more. Guard shows only while blocking. Evasive becomes the vertical pip left of slot 1.
3. **P0. Top-left clean-up (G6).**
   - Icon-only 44×44 chips for Heroes, Shop and Settings, with a hover label on PC.
   - Shards becomes a small chip.
   - The picker toast moves to top centre, hides after 4 s, and is never shown while in combat.
4. **P1. Surge colour and shape (G3).**
   - `UiTheme.colors.surge` changes to the gold gradient (#EDBC72 to #FFF3D6), and the bar becomes a pill.
   - Ready shows the breathing 2 px gold stroke: static under ReducedMotion, no flash while FlashingLights is off.
   - Add a contrast test for the label against the track.
5. **P1. Hotbar style (G4).**
   - Hairline `UIStroke` instead of the gold border.
   - Key number above the slot.
   - Top-to-bottom drain fill in #3A4A66 at 0.25.
   - Gold ready ping for 0.15 s.
6. **P1. Touch icons (G5).**
   - Original icon glyphs for M1, Block, Dash and Free, built from Frames or our own ImageLabels.
   - Captions only for the first 3 sessions or with "Button labels" on. Sizes stay at 84/64/60/52, and the 44 px minimum stays.
7. **P1. Overheads (G7).**
   - One pooled BillboardGui per other fighter or dummy, `MaxDistance 60`. Set `DisplayDistanceType = None` on Humanoids, and hide your own tag.
   - Pad labels become 4×0.8 studs, `MaxDistance 30`, white.
8. **P2. Leaderboard (G8).** Server-side `leaderstats` folder with `KOs` and `Best Streak` IntValues, updated where KOs are already counted.
9. **P2. Settings additions (G11).**
   - UI Size 80–120% on a root `UIScale`
   - Reduced Motion
   - Graphics Low/Auto (GraphicsTier)
   - Effects Amount (VfxBudget)
   - Persistence through the profile. This is a DataStore write, so get Owner's OK on the design first.
10. **P2. Re-screenshot G9 and G10** on a build of 6df521f or later, and update [[Screenshots/v26-ui-roster/index]] or start a v27 folder.
11. **P3. Movable touch buttons (G13):** unlock, drag, Reset Layout, saved per device.
12. **P3. World calm-down (G14):** a world-team ticket, not UI.

## Open UNVERIFIED items
- TSB and JJS font families
- the TSB cooldown timer text
- whether either game has a combo counter or damage numbers
- the JJS cyan box meaning (cooldown or active)
- the TSB default mobile button spots
- what the TSB and JJS shop and settings panels look like
- the JJS leaderboard
- the red dot over targets

A real HUD video at full resolution, or Owner playing and sharing screenshots, would settle most of these.
