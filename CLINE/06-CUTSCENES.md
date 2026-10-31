# 06 — Roll cutscenes

When a player rolls a **Legendary, Mythical or Celestial** blessing, a short cutscene plays on their screen before the result. Common, Rare and Epic never get one. Every roll of such a blessing plays it; the **NEW!** stamp shows only the first time. **There is no skip button** (the owner removed it). Nothing is saved and no roll is spent by a cutscene.

## How it is wired

There are two halves, both read-only observers of the roll (they never change odds, saves or the roll code):

| Part | Script | Role |
|---|---|---|
| Infinity (the first one) | `ServerScriptService.SOPRollCutsceneServer` (LOCKED) + `StarterPlayerScripts.SOPRollCutscene` (LOCKED) | Wraps `InventoryManager.hasKit` with a pass-through that only remembers which blessing `KitHandler` just asked about and whether the player owned it. When `RollSpent` fires a moment later, that is what was rolled. If it is Infinity it fires `ReplicatedStorage.SOPRollCutscene` to that player. For any other blessing it fires the BindableEvent `ServerScriptService.SOPBlessingRolled(player, name, isNew)`. It copies the Infinity rig into `ReplicatedStorage.SOPCutsceneRigs` so the client can pose the real avatar. |
| Every other Legendary+ | `ServerScriptService.SOPBlessingCutsceneServer` + `StarterPlayerScripts.SOPBlessingCutscenes` (LocalScript engine with one ModuleScript per scene) | Listens to `SOPBlessingRolled`, keeps only blessings in its `SCENES` table (Judas, Keyboard Warrior, Phoenix, Berserker, Necromancer, Seraph, Chronos) and fires `ReplicatedStorage.SOPBlessingCutscene` to that player. The client engine hides the HUD and core GUI, takes the camera, plays the scene module, then restores everything. |

Scene modules live under `StarterPlayerScripts.SOPBlessingCutscenes`: `Judas`, `KeyboardWarrior`, `Phoenix`, `Berserker`, `Necromancer`, `Seraph`, `Chronos`, plus `CS2D` (the 2D engine) and large `<Name>Data1..5` modules that hold baked image data. The UI font is protected by `FontEnforcer` (LOCKED); the cutscene engine works around it inside its own script, never by editing FontEnforcer.

**Owner test:** the owner and the test account can type `/cutscene <name>` (for example `/cutscene judas`, `/cutscene kw`), `/infinitycutscene`, or `/chronoscutscene` in chat to play one without rolling. Add ` old` to see it without the NEW! stamp. Other players cannot use these.

**To add a scene** (only after the owner approves the plot): add the blessing to `SCENES` and `ALIASES` in `SOPBlessingCutsceneServer` and add its ModuleScript under `SOPBlessingCutscenes`. Do not touch the Infinity half.

## What is approved

- **Chronos Part 1** — the owner's favourite ("this is cool asf"). Locked as v7 of the mockup on 2026-10-24 and rebuilt in game as a 2D ScreenGui cutscene (eye, clock dial burst, hourglass vortex, real serif text) in v485–v486. **Part 2 is waiting on the owner's plot.** Do not invent it.
- **Keyboard Warrior v7** — approved ("let's publish it as the cutscene for Keyboard Warrior").
- **Infinity** — the in-game Infinity cutscene is the third reference the owner points to.
- The other scenes in the game (Judas, Phoenix, Berserker, Necromancer, Seraph) are older versions. On 2026-10-26 the owner said the cutscenes being made then were "rlly bad", rejected a motion-graphics Judas v3, and parked new cutscene work until he gives a reference or a plot.

## Rules for cutscene work

1. **Get a reference clip or an exact plot from the owner first.** Ask which existing cutscene or video it should feel like. Guessing failed many times.
2. Every cutscene needs its **own plot that makes sense** and tight pacing: not slow, not confusing, not text-heavy. The bar is Chronos Part 1, Keyboard Warrior v7 and Infinity: own plot, hype pacing, custom 2D art and text.
3. Show 4–6 test frames (a contact sheet) before any full render, and never send a video nobody has watched.
4. Chronos visuals follow the owner's reference: stars + a clock ring; hourglasses 2D and fitting inside the circle; sand on the screen instead of glass; never end on one lone hourglass.
5. No skip button. Legendary and up only. No bars or UI clutter on screen.
6. Use the blessing's real avatar, or the default R6 body, never a hand-built character.
7. Roblox needs ID verification and a fee to upload videos, so cutscenes are built from images, text and parts in the game, not as one uploaded video.
