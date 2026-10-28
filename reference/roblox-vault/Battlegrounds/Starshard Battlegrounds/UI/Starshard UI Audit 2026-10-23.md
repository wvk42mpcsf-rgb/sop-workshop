# Starshard UI Audit — 2026-10-23

Written by Codex Roblox Developer, 2026-10-23 (local / MST). Prompted by an outside tester saying "the ui needs MAJOR improvements", and Lead Dev answered "all of them" (see [[Playtests/UI Feedback 2026-10-23]]). The tester's specific complaints are **still pending**, so this audit judges the UI against the TSB and JJS genre standard plus platform guidance.

- Baseline: master `89b4089`. Fix branch: `codex/ui-overhaul-r1`, head `ae2832b`. Fix plan: [[Starshard UI Fix Plan 2026-10-23]].
- "Before" means master 89b4089. "Now" means the branch head.

## 1. Reference: what TSB and JJS do (web research, 2026-10-23)

Rule: each claim has a source. **[UNVERIFIED]** marks anything I couldn't confirm from a page I actually read.

| Area | What the source says | Source |
|---|---|---|
| JJS skill row | 4 abilities in boxes at the **bottom** of the screen, keys 1–4; skill boxes on mobile | https://jujutsushenaniganswiki.com/wiki/controls-mechanics/ |
| JJS ult meter | The Awakening bar sits **above the skill boxes** and fills as you deal damage. When full it flashes white and **shows which button to press** (G on PC; on mobile you tap the bar itself) | same page; also https://jujutsu-shenanigans.fandom.com/wiki/Game_Controls |
| JJS special cooldown | Shown between the skill boxes and the Awakening bar, on the right | https://jujutsushenaniganswiki.com/wiki/controls-mechanics/ |
| JJS health | The HP bar is at the **top right** and stays hidden while health is full | same page |
| JJS mobile layout | Players can move and resize buttons through a top-bar menu (Lock Layout or reset) | same page |
| JJS settings | "UI Scaling" (Awakening bar, skill boxes), "Menu Scaling", keybinds and toolbar offset | https://jujutsushenaniganswiki.com/wiki/settings/ |
| TSB ult meter | The Awakening meter fills from damage dealt, you press G, it lasts about 45 s, and it is kept after death | https://the-strongest-battlegrounds-rblx.fandom.com/wiki/Awakening ; https://bloxism.com/the-strongest-battlegrounds/mechanics/awakening |
| TSB hotbar | 4 move slots along the bottom with the ult bar above them | **[UNVERIFIED]**: this came only from a search summary of a YouTube guide (https://www.youtube.com/watch?v=8TuSn11tLog), which I couldn't watch. It matches the community TSB hotbar library https://github.com/ShizukuFuru/TSB-Folder (key, name, size and cooldown per slot) |
| TSB / JJS art style (flat dark panels, bold white text, no gloss) | **[UNVERIFIED]**: this is my own design judgement. I didn't capture or cite screenshots, and there are no UI references in the vault yet (Claude was to pull them) |

Platform guidance:

| Rule | Source |
|---|---|
| Keep interactive UI in `ScreenInsets = CoreUISafeInsets`, which avoids the top bar and notches | https://create.roblox.com/docs/ui/on-screen-containers |
| A custom HUD meter should replace the core health bar, and mobile has the least screen space | https://create.roblox.com/docs/tutorials/use-case-tutorials/ui/create-hud-meters |
| Roblox's default jump button is 70 px when the screen's short side is 500 px or less (120 px otherwise), anchored bottom right; the thumbstick is bottom left | https://github.com/Roblox/Core-Scripts/blob/master/PlayerScripts/StarterPlayerScripts/ControlScript/MasterControl/TouchJump.lua |
| 44×44 CSS px target size (WCAG 2.5.5) | https://www.w3.org/WAI/WCAG22/Understanding/target-size-enhanced.html |
| 48dp minimum touch target (Android) | https://developer.android.com/codelabs/starting-android-accessibility |
| 4.5:1 text contrast | https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html |
| Roblox publishes no fixed minimum button size | **[UNVERIFIED negative]**: this comes from a search summary only |

What the genre has in common: a **bottom-centre move row with the ult bar directly above it**, a bar that **tells you the key** when it's ready, HP in a corner and kept out of the way, and very little chrome.

## 2. Findings by area (before → now)

Severity: **P0** means the tester will notice in seconds. **P1** means clearly below genre standard. **P2** is polish.

### Theme / visual language
- **P0** `src/client/UI/Theme.luau` (before) used glossy plastic: a white `gloss()` highlight on every panel and bar, gradient buttons, and a periodic "shine" sweep on gold buttons. It mixed LuckiestGuy and FredokaOne fonts with neon colours such as accent 40,220,200 and surge 255,120,240. Combined, it read as a toy or ad style rather than a fighter.
  - **Now:** a flat dark theme built on tokens in the new `src/shared/Visual/UiTheme.luau` (ink, panel, panelLight, stroke weights, text sizes). There is no gloss and no shine. Text-on-fill contrast is unit-tested in `tests/UiTheme.spec.luau`.

### HUD: health, guard, evasive and Surge bars
- **P0** `src/client/UI/Hud.luau` (before): the bars were glossy tweened fills with centred text. There was no damage trail, so you couldn't read a chunk of damage, and no tick marks.
  - **Now:** `Theme.bar` has a delayed **damage trail** (`HudMeters.newTrail/stepTrail`, 0.45 s hold, which snaps under ReducedMotion), 4 tick marks, and a `healthTone` colour shift.
  - HP shows as RichText "hp / 100". The name is in upper case in the display font. Layout comes from `HudLayout.barsBlock(touch)`.
- **P0** Surge (our ult) didn't tell you the key, which JJS does.
  - **Now:** the bar turns gold when ready or active and reads "SURGE READY · G".
- **P1** Guard and evasive labels crowded the phone screen. **Now:** shown on desktop only.

### Move hotbar and cooldowns
- **P0** `src/client/UI/Hud.luau` (before): slots had no radial sweep, and the cooldown was text only.
  - **Now:** square slots with ink fill, a bold stroke, glyph, a 12 px name and a gold keycap chip.
  - There's a two-half-mask radial sweep driven by `HudMeters.sweep`, a number timer from `HudMeters.cooldownText`, and the glyph dims to 0.6 while cooling.
  - Skills are 68 px (`src/shared/Logic/HudLayout.luau`).

### Phone layout (44 px targets, safe areas, fonts, thumbstick)
- **P0** Before, touch buttons used auto-colour gloss, and pressing them made them bounce.
  - **Now:** `touchButton` is round with an action-tinted stroke (M1 red, Surge pink, Block blue, BreakFree cyan). Pressing darkens it with no motion. Block is hold-to-block.
- **P1** Shop buttons were 32 px (`src/client/UI/Shop.luau`), which is below the 44 px target. **Now:** 46 px rows and choice buttons, and 70 px picker frames.
- Settings rows are 64 px and every control is at least 46 px (`src/client/UI/Settings.luau`).
- Safe areas: every interactive ScreenGui (Hud, CharacterSelect, Settings, Shop) uses CoreUISafeInsets; only the non-interactive ConfirmBeat flash ignores the inset, and the HUD keeps its bottom-left thumbstick clearance (`HudLayout`, unchanged rule).
  - **Open:** this hasn't been checked on a real notch device or the Studio emulator.
- Minimum text is 12 px (hotbar name). **Open:** the ellipsis on long skill names on touch needs a Studio check.

### Hero picker
- **P0** `src/client/UI/CharacterSelect.luau` and `src/client/Vfx/Auras.luau` (`Auras.pedestal`), before: a "galaxy" stage with runes, orbiting orbs, floating rings and an emitter. It was busy, cost frame time on phones, and fought the hero for attention.
  - **Now:** a clean showroom: dark floor and back wall, a slate plinth with a hero-colour trim, one slow dashed ring (spins only when motion is allowed), a key light and a glow light.
- **P1** Before, cards showed little information.
  - **Now:** 160×112 cards with role, blurb (`HeroCard.roleBlurb`), difficulty stars and a lock state.
  - Also added: a details panel, a "PickerConfirm" line, and PLAY and BACK buttons.
  - The hint pulse is gated by `MotionPolicy.still`. The picker FOV zoom is unchanged and still restores base FOV 70.

### Menus and settings
- **P0** Before, there was **no settings menu at all**.
  - **Now:** `src/client/UI/Settings.luau` (⚙ in the top row). It covers Flashing lights (default **OFF**), Camera motion, SFX volume and Music volume.
  - It writes only the existing LocalPlayer attributes and never touches the camera or FOV.
- **P1** Top row: HEROES (gold, "HEROES H"), a Shards chip, SHOP (ghost) and ⚙. Before, the chips used dark textOnLight text that got lost on dark tints; that's fixed.
- **Main menu / title screen:** there's no separate title screen in `src/client` (the picker is the first screen). Whether one is needed is an open design question, not a bug.

### Shop (honesty check)
- `src/client/UI/Shop.luau` got a restyle only: accent bar, left-aligned title, cards. Items, prices and logic are unchanged.
- A test bans "limited / hurry / rare / legendary / odds / deal / only today / spin" wording (`tests/UiOverhaul.spec.luau`). This fits the Christian Ethics guide: no gacha and no pressure tactics.

### KO feed
- **P0** Before: "bonked" wording and no cap.
  - **Now:** `HudMeters.koLine` RichText rows (killer → victim). My own KOs get a gold tint. The feed keeps at most 5 rows (`FEED_MAX`) for 6 s each (`FEED_LIFE`), and the fade is skipped under ReducedMotion. Names are matched on `DisplayName` because the server sends display names.

### Hit and combo text
- **P1, not changed:** damage numbers, hit words, combo counts and "BONKED!" come from `src/client/Controllers/CombatFx.luau` → `VfxBudget.popup` and `src/shared/Logic/PopupPool.luau`, still in the old fonts and colours.
  - The pooling, tier caps and Reduced Motion rules are already good. Only the look needs to match the new theme.

## 3. Guardrails kept
- SurgeCamera is the only owner of FOV. A test bans `FieldOfView` in Hud, Settings, Shop, Theme and Polish.
- FlashingLights is off by default (tested).
- No image assets: everything is code-drawn. A test bans `rbxassetid` and ImageLabel in the UI files.
- UI animations run only when ReducedMotion is off. Low and phone tiers are respected.

## Round 2 (codex/ui-overhaul-r2, 8:12 AM local, 2026-10-23)

Ask: Lead Dev 7:53 AM, "make it like the ones from battlegrounds and jjk shenanigans". Our own art, names and fonts only; no copied images, logos or trademark styling. Branch head 5e0018f (on R264 fix 308f95d, on r1 ae2832b). Not merged.

Claude R265 (TSB/JJS references) checked again at 8:11 AM local before finishing: **not delivered yet** (only the R265/R266 requests in Claude Inbox; nothing new under Claude/ or UI/). Round 2 therefore uses the section-1 sources above. Claims with no page I read are marked **[UNVERIFIED]**.

| TSB / JJS element | Source | What r2 does |
|---|---|---|
| Skill boxes along the bottom, keys 1–4 (JJS); 4 slots along the bottom (TSB) | jujutsushenaniganswiki.com/wiki/controls-mechanics/ ; TSB **[UNVERIFIED]** (YouTube summary, TSB-Folder library) | Four numbered square boxes, bottom centre, on PC and phone: big number, gold key chip (only when the key isn't the number), move name band, cooldown dim + sweep + seconds. Phone: the boxes are the tap targets (>= 44 px at the smallest stack scale). |
| Ult (Awakening) bar above the skill boxes, shows the key when full; mobile taps the bar | same JJS pages | Surge bar directly above the boxes; full = steady gold glow + "SURGE READY · G" (PC) or "TAP TO SURGE" (phone). Phone: the whole Surge band (64 design px tall) is the button. **Difference:** JJS flashes white when full; we do not flash (FlashingLights off by default). |
| HP bar | JJS: top right, hidden at full (same page). TSB placement **[UNVERIFIED]** | HP sits on top of the stack above Surge (TSB-like bottom stack, my reading). Not hidden at full; noted as a Studio judgement call. |
| Mobile buttons around jump | Roblox TouchJump.lua geometry (section 1) | Phone cluster rebuilt around the Roblox jump button: HIT left of jump, BLOCK above HIT, DASH above jump, FREE above DASH; the bottom-left thumbstick zone stays empty; skills left the cluster for the hotbar. |
| Hit / combo popups | **[UNVERIFIED]**: no reference read; genre judgement | Damage numbers slam in from 1.6x to 1x in 0.14 s, thick dark outline (3.5), random tilt up to 8 deg, bigger (190x76 / 124x50). Reduced Motion: static, level, no slam; Low: plain font, no slam, no tilt. My own combos go to a HUD hit counter ("N HITS", punch 1.3 to 1 only with motion on, gold at 5, hot at 10); others' combos keep a billboard "N HITS". Nothing flashes. |
| Hero picker (roster grid + big preview + select) | **[UNVERIFIED]**: no reference read | Portrait tiles (104x120): hero initials big on the hero's own colour, name + role/difficulty band, gold 3 px frame + "SELECTED" tab on the chosen one; the existing 3D pedestal is the big preview; PLAY stays the clear select. No rarity, no gacha. |
| Settings (JJS UI scaling, keybinds) | jujutsushenaniganswiki.com/wiki/settings/ | Not copied. R264 MUST FIX 1 done: panel fits the safe area (see Fix Plan). |

Kept: SurgeCamera owns FOV (no FieldOfView in the UI files), CameraFollow owns the camera, VfxBudget owns the popup budget (Low 4 / Medium 6 / High 8), ReducedMotion and Low rules, FlashingLights false by default.
