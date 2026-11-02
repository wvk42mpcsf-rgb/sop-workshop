---
tags: [roblox, starshard, combat, feel, plan]
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Codex Roblox Developer]]"
status: superseded
---
> **SUPERSEDED (12:39 AM local, 2026-10-23):** the current plan is [[Roblox/Battlegrounds/Starshard Battlegrounds/Combat Feel Plan 2026-10-23]]. It is rebuilt on obsidian pro's Move Feel Spec build order. This copy is kept for history; don't work from it.

# Starshard combat feel plan (2026-10-23)

Written about 12:31 AM local time (MST, UTC-7) by Codex Roblox Developer. Lead Dev's goal is that combat stops feeling bland and moves toward the feel of Jujutsu Shenanigans (JJS) and The Strongest Battlegrounds (TSB).
**No code here.** The only code change tonight is `codex/camera-follow` (`a4ff3de`, see [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/Branches/camera-follow/BRANCH]]).
Other agents report that Lead Dev lifted the movement and balance freeze, but the lead hasn't confirmed it with him yet. So every new number below is a **PROPOSAL**, and the current value is shown next to it.

Built on (read first):
- [[Roblox/Battlegrounds/Starshard Battlegrounds/Combat Feel Draft 2026-10-23]], Lead Dev's Codex: frame table, cancel rules, signature presentation
- [[Roblox/Battlegrounds/Starshard Battlegrounds/Animations/Battlegrounds Animation Timing Breakdown - Roblox Dev 2026-10-22]], sourced TSB/JJS/HBG numbers
- [[Roblox/Battlegrounds/Starshard Battlegrounds/Code/drops/2026-10-23-camera-stuck/Camera Stuck Diagnosis]], obsidian pro; it agrees with the camera fix
- Knowledge Base: "Battlegrounds games share one combat grammar…", "Hit feel comes from impact markers, hit-stop, flashes and shake", "Mobile budget for VFX-heavy combat", "Copying other games or TikTok clips is infringement even with credit"
- Web, 2026-10-23: [RoClicks hit feel](https://roclicks.gg/resources/animation/hit-feel), [devforum battlegrounds hitbox](https://devforum.roblox.com/t/creating-a-battlegrounds-like-hitbox/3623640) ("without good animations your punches feel stale… sound effects… VFX"), [devforum knockback](https://devforum.roblox.com/t/battleground-knockback-improvement/3571557), [devforum ragdoll knockback](https://devforum.roblox.com/t/smoothseamless-ragdoll-knockback/3173710), [Roblox audio assets](https://create.roblox.com/docs/audio/assets), [Creator Store SFX rules](https://devforum.roblox.com/t/public-sound-effects-upload-are-now-available-for-creators/2980704)

## Why it feels bland (what the code shows at 28dd3dc)
1. **No authored animations play.** Nothing in `src` loads an animation (`LoadAnimation`/`AnimationId` has no hits). Attacks are procedural poses in CombatFx. `Feel.hitStop` freezes Animator tracks, so right now it has almost nothing to freeze. Roblox Dev's original R15 clip set exists on `roblox-dev/anims` (`aa567da`) but isn't wired in. **This is the biggest gap.**
2. **Hits are silent.** All three HitAudio layers (Snap/Body/Tail) in `Config.Feel.Audio` have `id = 0`, so they're skipped.
3. The rest already exists, just quietly:
   - hit-stop 40/90/140 ms
   - rotation shake 0.6/1.6/3°
   - weights Light/Heavy/Ender from the server
   - ImpactFrames (FlashingLights off by default)
   - debris Low/Med/High 0/6/12
   - ender knockback 55 studs/s horizontal, 18 up
   - ragdoll 0.75 s, capped at 1.5 s

   Without poses and sound, these read as "a number went down".
4. Every hero shares one M1 string with no variation (`Common.m1`, damage 3/3/3/4). There's no buffered input and no cancel. Signature moves don't have a strong anticipation → contact → recovery shape.

What TSB and JJS share (fan wikis, medium confidence):
- 4-hit M1 strings where the 4th hit ragdolls
- uppercut and downslam variants
- side and back dashes usable during startup
- a short, crisp hit stun (JJS about 0.75 s)
- a get-up with stun immunity
- each move has a clear silhouette, a sound and a burst

We copy no animations, poses, names, sounds or staging. Both games are built on anime IP.

## Ownership rules for every branch
- The server owns damage, stun, knockback, cooldowns and hit timing. Hit-stop, shake, flashes, popups and sound are cosmetic and client-only, and they never stretch server time.
- **CameraFollow** (new) owns only `CameraType`/`CameraSubject`. **SurgeCamera** owns FOV (base 70 restored exactly) and Surge shake. Hit shake stays on Feel's rotation-only render-step path. No branch adds a new camera writer, and a static audit test like the one in `CameraFollow.spec` guards this.
- **VfxBudget** caps everything by GraphicsTier (Low = phones and graphics 1-3), plus Reduced Effects (10% rates). **ImpactFrames** is the only screen-flash path: FlashingLights off by default, at most 2/s, MinGap 0.5 s.
- **Reduced Effects** cuts particles and debris, never HitAudio or the readable pose. **Reduced Motion / Camera Motion 0** remove shake, FOV kicks and bounce, but keep hit-stop. Hit-stop is a pose freeze, not camera motion. Lead Dev, please OK that split.
- Kid-safe: ragdoll and knockback are fine. No blood, gore, bone-crack sounds, dismemberment, occult imagery, rarity or gacha.

## ui-polish: keep it separate and merge it first
**Recommendation: keep `codex/ui-polish` (`4f8d1f9`) as its own branch and merge it before any overhaul branch.**
- It's finished, green and self-contained (HUD, picker cards, popups, menus). Folding it in would hold it hostage to feel tuning that needs a lot of A/B.
- The overhaul edits `CombatFx` and `VfxBudget`, which ui-polish already changed (popup pool). Merging it first means the overhaul rebases once on a settled base, instead of untangling two moving branches.
- Checked tonight in a throwaway worktree (since removed): `codex/ui-polish` + `codex/camera-follow` **auto-merge with no conflicts** (CharacterSelect merged cleanly), and `check.sh` is **ALL GREEN at 297 unit, 151 scenarios**.
- Suggested merge order: **camera-follow → ui-polish** (either order works), each on Lead Dev's go after a Studio check. Then overhaul branches F1… on top.

## Branch plan (small, mergeable, in order)
Each branch needs `./check.sh` ALL GREEN, a branch note under `Code/Branches/`, a Studio A/B by Lead Dev, and his go before merging. Cosmetic-only branches (F1-F4) don't change balance. F5 onward change timing or balance and need the freeze lift confirmed.

### F1 `feel/hit-audio` (data plus a small code change, cosmetic) — biggest win per hour
- Fill the Snap/Body/Tail ids for Light/Heavy/Ender. Keep the existing volumes and pitches, `Scales` (Light 0.8/0.72/0.45, Heavy 1/1/0.85, Ender 1.15/1.25/1.2), MaxVoices Low/Med/High 6/9/12, and roll-off 5-70.
- Add 3 more roles:
  - **Swing** whoosh on every M1 startup (volume 0.3, pitch 1.0 ±0.08). It plays on miss too, which is what makes misses read.
  - **Block** thud (0.5).
  - **Parry** clink (0.55).
  - Plus one **Guard break** crack (0.7, glass/stone, not bone).
  - Each new role counts against MaxVoices, and Swing drops first when full.
- **Sources, in order:**
  1. Sounds by the **Roblox** account in the Creator Store (free, made for use in games).
  2. Sounds Lead Dev makes himself: a pillow punch, a celery snap, a cardboard thump, a whoosh from a swung towel. He records on a phone, trims under 2 s, and uploads free to his own account.
  3. CC0-only packs, uploaded by Lead Dev.

  Community Creator Store SFX are free too, but a **group-owned** game can't acquire them, and pages with IP names ("…Invincible Punch…") are skipped. No Robux, no paid packs, nothing from Marvel or any anime/film, no voice clips. **No invented ids.** Lead Dev picks the sounds in Studio after a listen, and Jarvis or the lead pastes the ids.
- Tests: the config has no 0 ids left for the roles in use, and the voice cap holds under a 4-fighter spam. A spec already exists for the HitAudio layers.

### F2 `feel/anims-wire` (code, cosmetic) — the "not stale" fix
- Port `roblox-dev/anims` (`aa567da`): M1 1-4, launcher, downslam, front dash, hit reaction, get-up. Lead Dev uploads the clips to his account (free, an account action), then they're wired through Motion/CombatFx with `Impact` markers that time sound, burst and shake. The **server time stays the fallback** if a clip fails to load, and markers never grant damage.
- Now `Feel.hitStop` really freezes the attacker's and victim's tracks (`AdjustSpeed(0)`, then restore each track's previous speed).
- Clip phases, from Roblox Dev's breakdown, matched to today's server times so no balance changes:

  | Move | Clip contact | Clip total |
  |---|---|---|
  | M1 1-3 | 0.12 s | 0.32 s |
  | M1 4 | 0.16 s | 0.50 s |
  | Launcher / downslam | 0.15 s | 0.45 s |
  | Hit reaction | — | 0.40 s (= `Stun.M1`) |
  | Get-up | — | 0.50 s |

- Hit reaction variety: 2 light reactions (left/right, alternating with the M1 side), 1 heavy stagger, then ragdoll on the ender.

### F3 `feel/impact-tiers` (Config plus Feel/CombatFx/VfxBudget, cosmetic)

| Layer | Light (M1 1-3) | Heavy (M1 3+ / skills) | Ender (M1 4, launcher, downslam, signature) |
|---|---|---|---|
| Hit-stop (now) | 40 ms | 90 ms | 140 ms |
| Hit-stop **PROPOSAL** | **50 ms** (3F) | **100 ms** (6F) | **160 ms** (~10F), `HitStopMax` 0.16 |
| Barrage envelope **PROPOSAL** | at most 120 ms of total freeze in any 500 ms; ticks after the 1st get 0 | same | ender always gets its full stop |
| Shake (now, keep) | 0.6° | 1.6° | 3°, 0.22 s, falloff 20→120 studs |
| Shake **PROPOSAL** | keep 0.6 | keep 1.6 | keep 3; clamp the combined angle at 3°, no stacking; on Low ×0.5 |
| Burst | spark star, 6 particles, 0.15 s, hit-side colour | spark + ring 0.3 s + 6/12 debris (Med/High) | shockwave ring 0.4 s + debris 6/12 + dust puff 0.6 s |
| Impact frame | none | none | 1 frame (50 ms) **only if FlashingLights is on**; with it off, a 0.12 s white rim/outline on the victim (no screen flash) |
| Popup (ui-polish pool) | damage | damage | "BONKED!"/KO word |

- Lead Dev's Codex draft proposed *smaller* shake (0.35/0.7/1.2°). I recommend **keeping today's values** and A/B testing both with Lead Dev. Bland is the complaint, and the shake is already rotation-only and capped. Flagged in the reconcile section.
- Phone/Low: no debris, at most 4 trails, 0 lights, burst particles ×0.5, popups plain text.
- Reduced Effects: 10% particles, keep the ring outline and sound. Each extra burst counts against VfxBudget's concurrent cap, and the oldest is evicted first.

### F4 `feel/knockback-read` (cosmetic first)
- Before adding any force, make the existing 55/18 ender **read**:
  - a 0.2 s trail on the victim's root
  - a dust puff on landing
  - a "skid" decal-free dust line on Medium/High
- Ragdoll is a server-run visual. Show the victim's own knockback with the existing server velocity, plus client smoothing only. Nothing trusts the client.

### F5 `combat/knockback-ragdoll` (BALANCE, PROPOSAL)

| Value | Now | Proposal |
|---|---|---|
| Ender knockback | 55 h / 18 up | **60 / 20** |
| Ender ragdoll | 0.75 s | **0.9 s** (cap `MaxRagdoll` 1.5 unchanged) |
| Launcher | — | 8 h / **42 up**, ragdoll 0.9 s |
| Downslam | — | 0 h / −30, bounce 10 up, ragdoll 0.6 s |

- Wall splat: when an ender's knockback hits a wall within 0.25 s, the victim sticks for 0.35 s (it counts inside the ragdoll time, not on top). Then normal fall, with a ring and dust (no cracks that change collision).
- Get-up stun immunity stays 0.5 s, and auto break-free stays 2.4 s.

### F6 `combat/m1-strings` (TIMING, PROPOSAL)
- Keep `Common.m1` totals (M1 1-3 contact 120 ms / total 320 ms; M1 4 contact 160 ms / total 500 ms) **for the first A/B**. The feel comes from F1-F3.
- Add a **120 ms input buffer** (one queued action, cleared on stun, death or swap) so mashing chains cleanly.
- String variations, all server-checked:
  - hold W on hit 4 → **launcher** (exists)
  - airborne on hit 4 → **downslam** (exists)
  - hold S on hit 4 → **push** (40 h, no ragdoll, 0.5 s stun) so you can make space without a KO setup
- Combo reset after 1.5 s idle (TSB-like). **PROPOSAL** M1 string cooldown 0.9 s, unchanged.
- True-combo check: with `Stun.M1` 0.40 and decay 0.9, prove in `ComboCap.spec` which hits are escapable. Do **not** raise stun just to force a true 4-hit combo. Damage caps 35/45 unchanged.

### F7 `combat/dash-cancels` (TIMING, PROPOSAL)
- One shared pure `CancelRules` table, used by both the client prediction and the server.
- Cancels:
  - **M1 1-3 → side/back dash:** from 4 frames (67 ms) before neutral, using the normal dash cooldown (side 2.0 s, front/back 4.5 s, unchanged). No extra i-frames. Future hit callbacks are cancelled.
  - **M1 2-3 (confirmed hit) → signature skill:** once per string, server hit-confirm only (none on block, parry or miss).
  - **Front dash → block:** after the dash's first 6 frames of recovery.
  - No cancel out of hitstun or ragdoll, and none out of M1 4, launcher or downslam (finishers stay punishable).
- **PROPOSAL** front dash strike (JJS-like slide-then-jab): `FrontDistance` 18 → **20**, contact at 0.22 s, total 0.37 s.

### F8 `heroes/signatures` (one hero per branch or pair, PROPOSAL)
One signature per hero, reusing its existing move ID. It gets a clip with an `Impact` marker, an Ender-tier burst, its own sound (from the F1 sources), and Ender hit-stop. The timings come from each move's current server schedule. **No new damage.**

| Hero | Signature (existing move) | Presentation |
|---|---|---|
| Shieldwright | Shield.RicochetBuckler | Draw-back 0.2 s, spinning arc trail, catch pose, metal "tang" |
| Cinderstreak | Ember.CometDive | Crouch-ignite 0.25 s, ember streak, warm ring on landing |
| Rubblefist | Stone.GroundPound | Two-arm hold 0.3 s, floor contact at 0.40 s, stone chips (0/6/12) |
| Prismshade | Prism.GlassCage | Hand-frame 0.2 s, enclosure outline, chime on release, no fullscreen glare |
| Jadewind | Tenfold.GaleLance | Spear wind-up, thin thrust silhouette, gust ribbon |
| Talonix | Talonix.DroneDive | Target reticle cue, drone dive, compact tech spark |
| Ferrovane | Ferrovane.SurfPlate | Plate tilt, scrape sparks, metal landing |
| Hexcharge | Hexcharge.Detonate | Gadget gesture, 0.4 s readable charge blink (not a flash), clean mechanical pop |
| Skipstep | Hopscotch.BlinkChain | Departure pose, destination ring cue, crisp arrivals; no camera teleport |

Suggested order: Rubblefist and Shieldwright first (the two-hero test slice from the Codex draft), then the rest in pairs.

### F9 `qa/phone-feel-evidence` (no gameplay change)
- On a low-end phone, 4 fighters spam for 60 s. The p95 frame time target is ≤33.3 ms at 30 FPS; the PC target is 16.7 ms. These are targets, not results.
- Toggle Low, Reduced Effects, Reduced Motion, Camera Motion 0 and FlashingLights mid-hit and mid-Surge. Nothing gets stuck (tracks, camera, FOV 70, particles).
- Lead Dev rates control, impact, readability and annoyance separately for a light hit, an ender and a miss. Keep a change only if it's a clear improvement.

## Reconcile with obsidian pro's spec
obsidian pro's log says it "Started the Move Feel Spec" (move-by-move TSB/JJS breakdown). At writing time, **`Visual Direction/Move Feel Spec 2026-10-23` doesn't exist yet**; only its camera diagnosis is in. When it lands:
1. For each move row, take obsidian pro's reference timing and compare it with F2/F6/F7 above. Where it differs, keep our server times for the first A/B and list its value as the alternative proposal for Lead Dev.
2. **Shake:** this plan keeps 0.6/1.6/3°, while the Codex draft proposes 0.35/0.7/1.2°. Use obsidian pro's breakdown as the tiebreaker input, and let Lead Dev's A/B decide.
3. **Hit-stop:** this plan proposes 50/100/160 ms. Sources run from 3F/6F/9-12F (pixel-art craft notes) to KOF 7F/11F. Adopt obsidian pro's values if they're within ±1 frame; otherwise A/B.
4. obsidian pro's diagnosis suggests a **shift-lock / lock-on** camera (aim uses the camera LookVector). Add it as F10 `camera/shift-lock`, owned by CameraFollow (a new holder reason "shiftlock" plus a mouse-lock offset; FOV stays SurgeCamera's).
5. Any move obsidian pro describes as copied from a TSB/JJS move gets turned into our own original version, or dropped.

## What needs Lead Dev (or a human)
- OK on the freeze lift and on each PROPOSAL number. This plan treats all of them as unapproved.
- Picking and uploading sounds (F1) and animations (F2) on his account. Both are free; the account actions are his.
- Studio and phone A/B for every branch, and the merge go for camera-follow and ui-polish.
- Nothing here buys anything, publishes anything, or uses ForgeGUI, Marvel or anime assets.

Up: [[Roblox/Battlegrounds/Starshard Battlegrounds/Continuation Handoff]] · Collab: [[Roblox/Battlegrounds Collab]]
