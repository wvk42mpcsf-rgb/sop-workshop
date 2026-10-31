# Improvement proposals (overnight log, 2026-10-31)

Ideas that are **not built yet**. Nothing here is approved. Each one needs the owner's yes before any work, and the normal safe-publish steps in `01-SAFETY.md`.

Nothing in the rejected list (`09-DESIGN-PHILOSOPHY.md`) is pitched here: no kill streak banners, no bounties, no earnable luck potions, no daily free roll, no item rarities, no random round events, no odds or pity changes, no Shop GUI changes.

**Honest note:** these were written from the docs and the script list. The existing feel scripts (`AbilityFeel`, `HudFeel`, `CameraShake`, `SOPKitSoundFeel`, `KillCam`, `WinScreenV2`, `WinnerCrown`, `SopUI.FX`) were not read line by line and nothing was played. Some ideas may already be partly done. Step one of each idea is "check what exists, show the owner a picture or clip".

## How to read the ranking

- **Impact:** how much a player notices it (High / Med / Low).
- **Effort:** S = an evening, M = a day or two, L = several days.
- **Risk:** chance of breaking something or touching a locked system.
- **LOCKED** = a system in the `01-SAFETY.md` never-touch list. Those ideas need the owner's yes on the exact change, or have to be built around the locked script.

## Ranked list (best impact for the effort first)

| Rank | Idea | Area | Impact | Effort | Risk |
|---|---|---|---|---|---|
| 1 | Hit feedback: flash + short shake + "thwack" when you get hit or land a hit | Game feel | High | S | Low |
| 2 | Elimination splash effect when a player hits the water | Game feel | High | S | Low (if client-only) |
| 3 | Panel open/close tweens and button press feedback, one shared helper | GUI polish | High | S-M | Low |
| 4 | First 30 seconds: three short lobby tips that point at Roll, Blessings, and the Q button | New players | High | M | Low |
| 5 | Lobby signs: "How to play" and "Your blessing" signs in `LobbyHub` | New players | Med | S | Low |
| 6 | Winner moment: slow-mo half second + confetti in the winner's blessing colour | Game feel | High | M | Med (near round end) |
| 7 | Font and colour audit: every panel on FredokaOne and the Shop palette | GUI polish | Med | S (audit) / M (fixes) | Low |
| 8 | Blessing quests: daily quests tied to using your blessing | Retention | Med | M | Med (quest saving) |
| 9 | Index "next milestone" bar in the lobby | Retention | Med | S-M | Low |
| 10 | Sound mix: SoundGroups for music / effects / UI with a volume slider each | Game feel | Med | M | Med (many sound sources) |
| 11 | Ability particle pass for blessings whose cast reads weak on low graphics | Game feel | Med | M | Low |
| 12 | Battle Pass "XP earned this round" line on the win screen | Retention | Med | S-M | Med (**LOCKED** data) |

## Game feel

### 1. Hit feedback
- **What:** when you get knocked back, a 0.1 s white edge flash, a small camera shake (short, low strength), and a punchy impact sound. When your hit lands on someone, a small "hit" pop on them and a lighter sound for you.
- **Why:** right now players may not feel *who* hit them or whether their hit landed. Clear feedback makes every item and ability feel stronger without changing any numbers.
- **Effort:** S. **Risk:** Low. Client-only. Keep the shake small and add a "Camera shake" toggle in Settings for people who get motion sick.
- **Touches:** `StarterGui.SOPClientScripts.CameraShake`, `StarterPlayerScripts.AbilityFeel`, `HudFeel`, `ReplicatedStorage.SoundManager`. Reads the existing `KnockTag` credit. No locked system. A Settings toggle touches `SettingsGUI` (not locked).
- **Sources:** [Particle emitters (size and rate cost)](https://create.roblox.com/docs/en-us/effects/particle-emitters.md), [Sound groups](https://create.roblox.com/docs/en-us/sound/groups.md).

### 2. Elimination effect
- **What:** when a player falls in the water, a big splash, a ring of spray, and a short "out" sound for everyone near. The eliminated player's screen tints blue for half a second before the kill cam.
- **Why:** falling in the sea is the core moment of SOP. It should feel like a big deal, for both the winner of the fight and the loser.
- **Effort:** S. **Risk:** Low if it only *listens* for the elimination and draws effects on clients.
- **Touches:** a new client script, or `KillCam` / `SOPKitSoundFeel`. **Must not edit** `WaterDeath`, `WaterFX`, `WaterSurfaceFX` or `RoundSystem` (all **LOCKED**). Read an existing signal (attribute or remote) instead. If none exists, ask the owner before adding one.
- **Note:** this is a one-off effect, not a kill streak banner or bounty (both rejected).
- **Sources:** [Improve performance (particles and draw calls)](https://create.roblox.com/docs/en-us/performance-optimization/improve.md), [DevForum: particles on server vs client](https://devforum.roblox.com/t/emitting-particles-from-the-server-vs-from-the-client/696142).

### 6. Winner moment
- **What:** when the last player is left, a half-second slow-motion camera on them, confetti in their blessing's rarity colour (`BlessingCatalog.RarityColors`), and a short fanfare. Then the existing win screen.
- **Why:** the end of a round is the screenshot moment. It makes the winner proud and makes others want to win next time.
- **Effort:** M. **Risk:** Med. It runs right when the round ends, which is when the locked round flow resets things.
- **Touches:** `StarterPlayerScripts.WinScreenV2`, `ServerScriptService.WinnerCrown`. **Must not edit** `RoundSystem` (**LOCKED**). Only listen to what `WinnerCrown` already knows.

### 10. Sound mix
- **What:** put every sound into three groups under SoundService: Music, Effects, UI. Give Settings a slider for each.
- **Why:** with 17 blessings, items and the sea all making noise, a few loud sounds can drown the rest. Players on phones often want music off but effects on.
- **Effort:** M. **Risk:** Med (sounds are created in many scripts, e.g. `PhantomServer` makes its own `Sound` objects).
- **Touches:** `ReplicatedStorage.SoundManager`, `SOPClientScripts.SoundSystem`, `SOPKitSoundDefs`, `SettingsGUI`. Do not change any ability's gameplay. The Shop's own sounds stay as they are (**LOCKED**).
- **Note:** Roblox now also has newer "audio objects". Check them, but SoundGroups are simpler for a first pass.
- **Sources:** [Sound groups](https://create.roblox.com/docs/en-us/sound/groups.md), [SoundGroup class](https://create.roblox.com/docs/reference/engine/classes/SoundGroup), [Audio objects](https://create.roblox.com/docs/audio/objects).

### 11. Ability particle pass
- **What:** after the avatar checks, look at every Q ability on **lowest graphics** on a phone. For any cast that is hard to see, add or enlarge one effect in that blessing's own colour theme (Chronos cyan, Sloth lilac, and so on).
- **Why:** many players are on phones at low graphics. If they cannot see a stomp circle or a yawn cone, they cannot dodge it. That is the "every blessing needs a counter" rule.
- **Effort:** M. **Risk:** Low, if looks only.
- **Touches:** `StarterPlayerScripts.BlessingSignatureFX`, each `<Name>Client` script. Ability numbers stay the same. **Do not touch** the ability HUD (`KitAbilityUI`, `SOPActionHUD`, `SOPActionHUDCore`, **LOCKED**).
- **Sources:** [Particle emitters](https://create.roblox.com/docs/en-us/effects/particle-emitters.md) (keep rate low; mobile caps at 100 per second per emitter).

## New player experience

### 4. The first 30 seconds
- **What:** a new player sees three short tips, one at a time, in the Shop's style: "Tap ROLL to get your first blessing", "Pick it in BLESSINGS", "In a round, press Q (or the button) to use it". Each tip points at the real button and disappears when used. Shown once.
- **Why:** players decide in the first minutes if they stay. SOP's hook (blessings) is behind two menus; a new player may never find it.
- **Effort:** M. **Risk:** Low.
- **Touches:** a new client script using `SopUI`, maybe `StarterGui.HUD.LobbyHUDVisibility`. "Shown once" can use `HudSeenServer` if it already tracks this. **Do not** add new saved data without the owner (data saving is **LOCKED**). **Do not** edit `RollView` (**LOCKED**); only point an arrow at the Roll button on the HUD.
- **Measure it:** funnel events (joined, rolled, equipped, played a round) would show where new players drop off.
- **Sources:** [Onboarding (Creator Hub)](https://create.roblox.com/docs/production/game-design/onboarding), [DevForum: Improving onboarding through funnel events](https://devforum.roblox.com/t/improving-onboarding-through-funnel-events/3064458).

### 5. Lobby signs
- **What:** two or three signs in `LobbyHub`: "Knock everyone into the sea. Last one standing wins." / "The sea rises. Pillars fall." / "Roll for a blessing. Press Q to use it." FredokaOne, Shop colours, big enough to read on a phone.
- **Why:** zero-click teaching while players wait for a round.
- **Effort:** S. **Risk:** Low (parts + SurfaceGui, no scripts).
- **Touches:** `Workspace.LobbyHub` only. Words say "blessing", never "power" or "kit".

## Retention (using what already exists)

### 8. Blessing quests
- **What:** add quest types to the existing daily quests: "Use your blessing 5 times", "Knock 3 players off with your blessing", "Play a round as a Rare or better". Rewards are **coins** (not rolls, not potions).
- **Why:** gives players a reason to try different blessings and come back each day, using the quest panel that already exists.
- **Effort:** M. **Risk:** Med. Quest progress is saved, and saving is **LOCKED**.
- **Touches:** `ServerScriptService.DailyQuestManager`, `StarterGui.QuestsGUI.QuestsView`. Count uses from the existing `UseKitAbility` flow and `KnockTag`. If the quest needs a new saved field, ask the owner first (`DataManager`, **LOCKED**).
- **Avoid:** luck potions or free rolls as rewards (both rejected ideas).

### 9. Index "next milestone" bar
- **What:** a small bar in the lobby HUD: "Index 7 / 17 - 3 more for 10 Rolls". Tapping it opens the Index.
- **Why:** the Index milestones (6 / 10 / 14 / 17) are a strong goal, but only if players see them. This shows the next goal without opening a menu.
- **Effort:** S-M. **Risk:** Low (read-only).
- **Touches:** `StarterGui.HUD` (new label), reads `BlessingCatalog.Milestones` and `IndexMilestoneHandler`. Read only; no changes to rewards or saving.

### 12. Battle Pass XP line on the win screen
- **What:** "+120 Battle Pass XP" line on the end-of-round screen.
- **Why:** reminds players the Battle Pass is moving every round.
- **Effort:** S-M. **Risk:** Med. The Battle Pass is **LOCKED** (`BattlePassXP`, `BattlePassData`, `BattlePassUI`). Only possible if `WinScreenV2` can **read** an XP value that already exists. Needs the owner's yes even then.
- **Touches:** `WinScreenV2` (read only).

## GUI polish

### 3. Open/close tweens and press feedback
- **What:** one shared helper in `SopUI` that every panel uses: open = scale from 0.9 to 1 with a fade-in over about 0.18 s (Back/Out); close = 0.12 s fade and shrink. Buttons squash to about 0.94 size on press and bounce back. Add it to panels one at a time.
- **Why:** the Shop feels good partly because it moves. The other panels can feel the same without changing their layout.
- **Effort:** S-M. **Risk:** Low. Use a `UIScale` for the pop so panel positions never change. Never tween the same property twice at once (the second tween cancels the first).
- **Touches:** `ReplicatedStorage.SopUI` / `SopUI.FX`, the existing `ButtonAnimator` scripts, then `BlessingsView`, `IndexView`, `QuestsView`, `DailyView`, `SpectateController`, `SettingsGUI`. **Never** the Shop GUI, `RollView`, or `BattlePassUI` (all **LOCKED**).
- **Sources:** [UI animation / tweens](https://create.roblox.com/docs/ui/animation), [TweenService](https://create.roblox.com/docs/reference/engine/classes/TweenService.md).

### 7. Font and colour audit
- **What:** go through every panel on a phone and list anything not in FredokaOne or off the Shop palette (coral, yellow, mint, blue, purple, pink). Also list buttons near the phone's bottom corners (where the default thumb controls sit) and anything outside the safe area. Send the list with screenshots; fix after the owner's yes.
- **Why:** one font and one palette make the game look like one product. Phone layout problems are the most common UI bug.
- **Effort:** S for the audit, M for fixes. **Risk:** Low.
- **Touches:** the panel scripts above, `HudSkin`, `DarkSkin` scripts. **Do not edit** `SOPClientScripts.FontEnforcer` (**LOCKED**); if it misses something, report it to the owner. Shop, `RollView`, Battle Pass stay as they are.
- **Sources:** [On-screen UI containers / ScreenInsets](https://create.roblox.com/docs/ui/on-screen-containers), [Adaptive design guidelines](https://create.roblox.com/docs/en-us/production/publishing/adaptive-design.md), [DevForum: Designing UI, tips and best practices](https://devforum.roblox.com/t/designing-ui-tips-and-best-practices/3074034).

## Ask the owner first

These need his words or his decision. Nothing below should be built or changed until he answers.

### Infinity's description
- **Now:** catalog and Blessings panel say "Boundless energy that never runs out." (since v572). The **LOCKED** roll screen `RollView` still shows the old "Power that never runs out", which breaks the "never power" rule.
- **Options for the line (pick one, or write your own):**
  1. "Boundless energy that never runs out." (keep the v572 line and copy it into `RollView`)
  2. "Boundless energy. A hollow void that never runs dry."
  3. "Endless energy, folded into one orb."
- **Question:** may we change that one string in `RollView`? It is locked, so it needs a yes on that exact change.

### Seraph's description
- **Now:** "...touched by the divine." everywhere except `RollView`, which still says "blessed with divine power".
- **Options:**
  1. "Angelic radiance. The rarest blessing, touched by the divine." (copy the current line into `RollView`)
  2. "Angelic radiance. The rarest blessing of all, sent from above."
  3. "Wings of light. The rarest blessing, touched by the divine."
- **Question:** same as above: may we change that one string in `RollView`?

### Builderman's ability
- Bridge Builder today: bridge range 110, lasts 7 s, air platform 5 s, no knockback.
- **Questions:** Do you want to keep Bridge Builder and only polish it, or change what it does? Should an Epic have a way to push people, or stay pure movement? Any reference (a BedWars kit, a clip) for what it should feel like?

### Keyboard Warrior's ability
- CAPS LOCK today: homing key, range 110, power 58, 14 s cooldown, plus the passive keycap air-walk.
- **Questions:** Keep CAPS LOCK, change it, or replace it? Should the air-walk stay passive? Any reference for the feel?

### Chronos cutscene Part 2
- Part 1 is approved and live. Part 2 is waiting on your plot.
- **Questions:** What happens in Part 2? Who or what is in it, and how should it end? Any reference clip or pictures? Once we have it we will show 4-6 test frames before building it. (We will not invent the plot.)

### Balance proposals from BALANCE.md
- Seraph (Celestial) and Berserker (Mythical) look weaker than their rarity. Do you want to change their numbers, or keep them as they are? Infinity's full shot should be checked in a real round first.

## Sources used

- Roblox Creator Hub: [UI animation / tweens](https://create.roblox.com/docs/ui/animation), [TweenService](https://create.roblox.com/docs/reference/engine/classes/TweenService.md), [On-screen UI containers](https://create.roblox.com/docs/ui/on-screen-containers), [Adaptive design guidelines](https://create.roblox.com/docs/en-us/production/publishing/adaptive-design.md), [Sound groups](https://create.roblox.com/docs/en-us/sound/groups.md), [Particle emitters](https://create.roblox.com/docs/en-us/effects/particle-emitters.md), [Improve performance](https://create.roblox.com/docs/en-us/performance-optimization/improve.md), [Onboarding](https://create.roblox.com/docs/production/game-design/onboarding)
- DevForum: [Designing UI, tips and best practices](https://devforum.roblox.com/t/designing-ui-tips-and-best-practices/3074034), [Improving onboarding through funnel events](https://devforum.roblox.com/t/improving-onboarding-through-funnel-events/3064458), [Particles on server vs client](https://devforum.roblox.com/t/emitting-particles-from-the-server-vs-from-the-client/696142)
