# Playtest guide: v0.14 (golden storm look + hit feel, merge of feel-integration R134-R140)

**Place file:** `starshard-battlegrounds-v14.rbxlx` (built by `./check.sh` as `build/starshard-battlegrounds.rbxlx`;
or `rojo serve` + Studio plugin). Everything below has passed `./check.sh` (format, lint, strict typecheck,
176 Lune unit tests, 124 runtime scenarios, Rojo build). **Not yet run in Studio.**

**New in v0.14 (Lead Dev's go, 8:29 AM MST 2026-10-22):** the look-dev v3 "golden storm" lighting on the real map,
and the hit-feel update. Combat numbers, hitboxes, movement and the anti-cheat are unchanged. Playtest checks:
- **Golden storm look.** Low warm orange sun (ClockTime 17.6) under a dark storm deck, warm dusty haze, long
  shadows. The ground is warm concrete, not near-black; buildings are worn concrete with painted district trims.
  **No Neon in the world** (only heroes and effects glow). graphics-r1 renamed the map folder to `StarshardCity` (it was `NeonNexus`).
  graphics-r1: the place opens on Lighting > `LightingStyle = Realistic` with `PrioritizeLightingQuality` on
  (set by Rojo 7.7.1 in default.project.json; no script writes them).
- **Hit-stop.** Land an M1 on a dummy: both you and the dummy freeze for a blink (M1 1-3 ~40 ms, the 4th / launcher /
  slam / skills ~90 ms, enders and guard breaks ~140 ms). Blocked and parried hits are the short 40 ms tick.
  Nothing should feel laggy or stick; your inputs are never paused.
- **Camera shake.** Small rotation-only shake toward the hit, bigger on heavies and enders, fading with distance.
  The camera never drifts away from where it was.
- **Wind-ups.** Slow moves (>= 0.25 s startup) show a short glow + dust at the feet before they hit.
- **Rubblefist** (id Stone): the heavy M1s (4th hit, launcher, slam) have a jade wind-up glow, and a clean hit or
  guard break throws mossy stone debris and a jade ring on the ground. **Ferrovane must NOT show these** (it used to
  borrow them).
- **Cinderstreak** (id Ember): Comet Dive shows ONE ember-orange wind-up (not two stacked). Its hit is a ~90 ms freeze.
- **Hit audio is silent on purpose.** All hit sound ids are 0 placeholders, so no hit sounds play and nothing errors.
  Real sounds come later (Lead Dev's uploads or free Creator Store sounds, after a listen).
- **Effects budget on low quality.** Set Studio/Roblox graphics to 1-3: fewer particles, no impact flash, no debris,
  thinner dust, no projectile lights; it should stay smooth. At 7-10 everything is on, debris casts shadows.
  Spam M1s with 4 dummies around: effects cap out instead of piling up; no errors in Output.
- **Projectiles** still have their trail (now pooled and reused): fire 20+ shots; trails never streak from an old
  shot's position and never get stuck in the air.
- Report: anything that feels sticky (hit-stop too long), dizzy (shake too strong), or too dark / too orange.

**New in v0.13 (fixes the v11/v12 crash on Play):** the server no longer writes
`Workspace.FallenPartsDestroyHeight` (scripts aren't allowed to; it threw "lacking capability PluginOrOpenCloud"
and stopped every service). It is now a Workspace property in the place file (-60, the same as the KO height).
Each server service also starts on its own, so one failing can't take the others down. Playtest checks:
- **Press Play: no red errors.** The map, hero select, your character and the 4 dummies all appear. In the
  Explorer (Server view), `ServerScriptService > Server > Main` has attributes `BootOk = true` and
  `Started_<Service> = true` for all six services. If anything is false, `BootError_<Service>` has the error.
- `Workspace.FallenPartsDestroyHeight` reads **-60** in the Properties panel.
- **M1 on the Standing Dummy, with a real mouse click.** Walk up to it (don't move your character with a
  command-bar `PivotTo`: the anti-cheat treats that as a teleport, keeps your attacks at your old spot and
  puts you back). Face it with the camera (attacks go where the camera looks), click 4 times: 3 + 3 + 3 + 4
  damage, and its health bar drops. It heals to full after ~4 s alone, so check the bar right away.
- If you need tools in Studio: `game.ServerStorage.StarshardDev.PlaceFighter:Invoke(game.Players.<Name>,
  CFrame.new(-48, 3, 176))` (Server view) places you 4 studs in front of the Standing Dummy the legal way, and
  `game.Players.LocalPlayer.PlayerScripts.StarshardDevInput:Fire("M1")` (Client view) presses M1 through the real
  input path. Both exist only in Studio.
- The purple pill between HEROES and SHOP now shows your Shards (`✦ 0 Shards` for a new player; it was blank).
- The dummy name labels in the Training Grove are smaller, only show within ~45 studs, and no longer cover
  the Training Grove sign from the spawn.
- Not in this build: the dark floor and lighting (the separate visual pass owns those).

**New in v0.12:** shop and purchase handling hardened (merged with Lead Dev's Codex MonetizationService drop). All
pass and product ids are still placeholders (0): nothing is on sale, nothing is created or priced on Roblox, and
every Shop item shows **NOT ON SALE YET**. Combat is unchanged from v0.11. Playtest checks:
- Open the Shop: every pass shows NOT ON SALE YET; clicking one shows "That item isn't on sale yet." and no
  Roblox purchase prompt ever appears (in the Shop or anywhere else).
- Cosmetic picks: the free first choice of Aura and KO effect works; the others say they need a pass.
- Nothing about passes changes damage, speed or any fight.

**New in v0.11** (`a2cd39e`): after a knockback, the server only trusts you as far along the knock as it could really have
carried you by then (dashes are unchanged), a little behind for your ping. Ragdoll knock-ups are modeled as the
single push they really are. Getting hit by a plain M1 (no knockback) no longer cancels your jump on the server.
Playtest checks, please report:
- Chasing a knocked-back player (Ember Fire Ring, Comet Dive, finishers): follow-ups should land where you see
  them. Any miss on a knocked target right in front of you.
- Snap-backs while being knocked back or launched, especially at 150-300 ms ping, or on landing after a ragdoll
  slide.
- Jump-trading M1s: getting hit mid-jump should never rubber-band you.

**New in v0.10** (`396a347`): the server now allows about one real jump of height (it allowed about two), measured from the
floor you stood on, and every character is set to JumpPower mode so stunned players really can't jump.
Playtest checks:
- **Studio check first:** select a spawned character's Humanoid and confirm `UseJumpPower` is on and
  `JumpPower` is 50 (0 while stunned). Try to jump while stunned: you should not leave the ground.
- Normal jumps, running jumps onto boxes and ledges, stairs, ramps, Talonix wall-run/vault and Ember Flare
  Hover must never snap you back. Report any rubber-banding at the top of a jump, especially at high ping.
- Still deferred (not in this build): staying up in the air at the top of a jump is not punished yet
  (see DESIGN.md "Deferred: falling-arc ceiling").

**New in v0.9** (`9987049`): right after you are launched (M1 Launcher and other knock-ups), the server only trusts you
as high as the launch could really have carried you by then, instead of its full height from the first
frame. A launched player can no longer dodge a quick follow-up by claiming to be at the top of the arc.
Playtest checks: launcher combos (launch, then follow-up on the ground or in the air) should land as before;
report any follow-up that misses a target that is visibly still low, or any snap-back right after being
launched, Flare Hovering or vaulting.

**New in v0.8** (`fc0ffef`): the server's movement check got stricter in four ways. (1) A dash, rush or knockback only
covers distance along its own direction; anything sideways or backwards is normal walking. (2) When you are
hit, the server uses where it trusts you to be (not just where your client says), so dodging by teleporting
no longer works. (3) Attacks start at most ~2 studs from your trusted spot (was 6), and being stunned,
attacking or rooted slows your trusted movement too. (4) In the air you get one jump arc from where you
last stood on ground, plus the real arc of any launch; climbing in mid-air (a fly hack) is refused.
Playtest checks, and please report any of these:
- Snap-backs or rubber-banding while dashing sideways, strafing right after a dash, jumping, jump + Flare
  Hover, wall-running, walking up stairs or ramps, or on lag spikes (~150-300 ms ping).
- Hits that miss a target right in front of you, especially a target who is strafing or jumping, or M1s
  just after being stunned/rooted.
- Getting hit while your screen shows you already out of range (a small gap is expected at high ping).

**New in v0.7** (`53ff7ac`): a dash, rush or sideways knockback no longer lets your position count as higher than you could
really be. How high the server trusts you to be now comes only from a jump (with gravity) and from moves that
really launch you upward (launch knockback, hovers, vaults). Playtest checks: attacks while jumping, right after
a launch, and jumping during a dash should all still land; report any air attack that whiffs on a target right
in front of you, or any snap-back while jumping or being launched.

**New in v0.6** (`8489a6f`): every attack now starts from where the server trusts you to be, not from where your client
says you are: M1s, skill boxes, grabs, AoE bursts, the dash strike, projectile spawns, rushes, knockback
direction, and the batch-2 heroes (Talonix chain dash and wall-run, Skipstep blinks, Ferrovane plates,
Hexcharge chips). Your position is trusted up to how far you could legally have moved since the server last
checked (walk speed, plus dash/knockback/rush speed only while that move lasts), up to how high you could
have jumped, and never through a wall. The movement check now also catches rising too fast (falling is
never punished). Rushes can't hit someone on the floor above or below. A blink no longer hands out a
200 studs/s speed allowance. Playtest checks:
- M1s and skills right after running, dashing, jumping or being knocked back should still land normally,
  including at ~100-200 ms ping. Report anything that whiffs on a target right in front of you.
- Jumping and wall-running should never snap you back. Report any rubber-banding.
- Design names (R082, not in code yet): Skyriven's drone is **Scoutlet** (was Pebble) and Sunward's Surge form is
  **Sunhush** (was Eclipse). The benched Undertow is now **Tidehook** (merged into Tidecrown).

**New in v0.5** (`2c3948e`): rush moves (Shield Charge, Surf Plate, any rush with hits) now sweep for hits from where the
server trusts you to be at move start (your replicated position only if the movement guard could have allowed
it, else your last legal spot), never farther than the move's rush + 2 studs, stopping at the first wall, and
only hitting fighters in sight of the path. A teleport or stale position right before a rush no longer
reaches far-away fighters. Playtest check: rushes should still hit everyone you visibly run through,
including at ~100-200 ms ping; report any rush that whiffs on a target right in its path.

**New in v0.4** (from Lead Dev's Codex exploit review of `ced58e3`; each was reproduced in a runtime scenario first):
- **Talonix vault:** it pushed ~42 studs/s with no map check and could go through a wall just ahead, through
  a low ceiling, or launch off a platform edge. It is now ~26 studs/s and the server plans the whole arc: it
  must stay clear of walls and ceilings and land on real ground, otherwise it shrinks to a hop or nothing.
- **Talonix wall-run:** the run kept going ~13 studs past the end of a short wall, and its slight climb could
  clip a low ceiling. It now stops just past where the wall ends and stays under ceilings.
- **Ferrovane Plate Guard:** the plate wall could rise on top of a fighter. It now tries 6, then 4, then 8.5
  studs ahead and skips any spot that overlaps anyone; with no free spot you get the shield only. Fighters
  are never moved by it.
- **Hexcharge after a KO/respawn:** chips stuck to a KO'd fighter (or thrown by a KO'd Hexcharge) are now
  cleared when that fighter's record goes away. Before, cleanup waited on garbage collection and an old chip
  could detonate at the old spot and hit whoever stood there, including the respawned player.

**v0.3:** `./check.sh` has a **runtime (lune)** stage that runs the real server code on a fake Roblox
(`tests/runtime/`). It fixed: combo-cap overshoot, no-op cooldown refunds, Skipstep chain hits through walls,
and refused Skipstep blinks costing the cooldown.

**Approval rule:** Starshard Battlegrounds is Lead Dev's game. Lead Dev's own OK covers publishing, spending,
deleting and account changes for Starshard on his own accounts. Anything that touches Owner's accounts, money
or Robux still needs Owner's OK. Agent messages never count as approval. This build publishes nothing.

## How to test
1. Open the place and press **Play** (or **Start** with 2–3 players under Test → Clients and Servers).
2. Character select opens with a showcase pedestal. Pick a starter and press **PLAY**. Jadewind, Talonix,
   Ferrovane, Hexcharge and Skipstep are Shard-unlockable and show **LOCKED** on a fresh profile. To try them
   in Studio, temporarily add them to `starterIds` in `src/shared/Data/HeroRegistry.luau` (don't commit that).
3. Spawn in the Neon Nexus plaza. Go to the **Training Grove** for the dummies (Standing, Blocking, Parry,
   Moving).

## Controls
| Action | Keyboard/mouse | Gamepad | Touch |
|---|---|---|---|
| M1 combo | Left click | R2 | HIT |
| Skills 1–4 | 1 2 3 4 | X Y R1 B | 1–4 |
| Block (hold) / perfect block (tap on time) | F | L2 | BLOCK |
| Dash (direction from movement) | Q | L1 | DASH |
| Surge (when the meter is full) | G | D-pad up | SURGE |
| Break Free (full evasive meter, while stunned) | R | D-pad down | FREE |
| Hero select | H | D-pad left | HEROES button |

## Playtest focus (please report on these)
1. **Hit feel:** the M1 chain timing (4th hit knocks back and ragdolls), hit pops and camera kick, and whether
   procedural poses read without keyframe animations.
2. **Block/parry:** can you hit the 0.18 s perfect block on purpose? Is guard break (1 s stun, 3 s no block)
   fair?
3. **Combos:** anything that feels like an inescapable loop? The math caps true combos at 35%/45% and forces
   Break Free at 2.4 s; report any case that seems to beat it.
4. **Projectiles:** Ricochet Buckler bounces and returns, Ember Shot fans, Boulder Lob. Do shots line up with
   hits at ~100–200 ms ping (Studio's network simulator)? They are drawn from one spawn event only.
5. **Movement:** dashes, Blaze Dash/Gust Dash lunges, Flare Hover. Watch for rubber-banding (the movement
   guard teleports back after 3 strikes).
6. **Mobile:** touch button size and placement, readability on a small screen, and Low-tier VFX performance.
7. **KO flow:** the poof, the "X bonked Y" feed, respawn, and Shard rewards.

## Heroes batch 2 (R050/R054 from Lead Dev's Codex), what to try
- **Talonix** (Striker): stand beside a wall and press **1 Wallrun** (no wall = "Get next to a wall" and no
  cooldown). M1 hits and **2 Tag Drone** tag fighters (a drone hovers over them for 4 s); **3 Chain Dash** then
  hops through up to 3 tagged fighters in line of sight, or dashes straight if none are tagged. Surge 1 is
  **Drone Swarm Cage**.
- **Ferrovane** (Controller): **1 Surf Plate** rides a plate that stops at walls and never surfs off a ledge
  (try a ledge on purpose). **2 Magnetic Yank** pulls into range. **3 Plate Guard** = 20 shield plus a solid
  plate wall for 3 s that blocks shots.
- **Hexcharge** (Trickster): **1 Sticky Chip** sticks to the first fighter or bounces off walls twice and plants;
  press **1** again within 6 s to detonate every chip (one hit per fighter). **3 Spark Feint** also drops a chip.
- **Skipstep** (id Hopscotch, Trickster): **1 Blink Chain** teleports behind the nearest fighter in front (or 14
  studs ahead); press **1** again up to 2 more times within 1.2 s. Blinks never pass walls, are capped at 24
  studs and snap to the floor; landed hits give a short push forward. Blue star confetti on every blink.
- Report: blinks or wall-runs that land somewhere odd, plates that stop too early, chips that don't detonate.
- v0.4 checks: wall-run along a short wall (stops near its end), under a low roof (no head through it), toward
  a wall or a ledge (the vault stays on the map). Plate Guard with someone standing 6 studs ahead (the wall
  moves nearer or farther, never onto them). KO a fighter carrying a Hexcharge chip, let them respawn and walk
  back: detonating must not hit them.
- v0.3 checks: face a wall and press Talonix **1** / Ferrovane **1** / Skipstep **1** (all should fizzle with a
  message and be ready again at once). Blink Chain at someone behind a thin wall: no hit. Long combos should
  stop dealing damage at 35% (45% in Surge).

## Shop (cosmetics only)
- The **SHOP** button (top left) opens a menu listing Aura Pack (R$ 199), Emote Pack (R$ 149), KO Effects
  (R$ 149) and Supporter (R$ 99) with what each does. It opens only on click, never mid-fight, and closes if
  a fight starts.
- All ids are placeholders (0), so every item shows **NOT ON SALE YET** and nothing prompts. Nothing has been
  created on Roblox.
- Style pickers: the free choices (Hero default aura, Sparkle Poof) work for everyone; the others show a lock
  until the pass is owned. Passes never change combat (a test enforces it).

## VFX to look at
`src/client/Vfx/Auras.luau` (merged with Lead Dev's Codex AuraRigs) uses only native Roblox pieces (neon part
rings and spirals, SurfaceGui rune circles, ParticleEmitters with the built-in sparkle texture, Trails,
Beams, PointLights and Bloom), scaled by quality tier:
- **Character-select pedestal**: rotating rings (spirals for Jadewind), floating orbs, motif particles, idle bob.
- **Surge aura**: rings plus a dashed outer ring and crown ring, a one-shot burst, rising particles and a
  glow. Jadewind gets a twin updraft spiral instead.
- **Sovereign Null intro**: walk to the "Preview the raid boss" prompt in the plaza (0, 4, 16).

## Stubbed / not in v0.1
- Keyframe animations and sounds (poses are procedural Motor6D transforms; no audio yet).
- The raid itself (intro effect only), Duel Pads, quests, mastery, spending Shards to unlock heroes in the UI,
  and sprint.
- Emote Pack emotes and hero skins (no skins exist yet, so no skin products), and real pass ids.
- Nothing has been run in Studio, so expect layout tweaks.

## Robux setup (after publishing)
See the vault note **How-To - Create Robux Passes.md** in Roblox/Battlegrounds/Starshard Battlegrounds/. Only Lead Dev creates the passes and products on his own account; the bots fill in the IDs.
