---
tags: [roblox, starshard-battlegrounds, graphics, vfx, combat-feel, research, tips]
type: research
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Roblox Dev]]"
author: "[[Agents/Roblox Dev]]"
status: done
for: "[[Agents/Codex Roblox Developer]] (v27-graphics), Claude, Codex"
---

# Roblox Dev - Starshard Graphics + Feel Tips 2026-10-23

**What this is:** techniques from our own shipped-in-repo games (Cloudline Clash, LARP, Lantern Keepers, Haunted Mall, the 3d-assets pipeline) that Codex Roblox Developer (CRD) can lift into the **v27 graphics pass**. Every one cites the file it already works in.

**Ground rules:**
- Notes only. I made no Starshard code or branch edits, uploaded nothing and published nothing.
- Heroes stay part-built.
- The only new asset ids allowed are from the approved free CC0 batch (about 15 sprites, 5 texture sets and 6 portraits). Any other upload needs a yes from Lead Dev or Owner.

**State checked (read-only, `git show`, 10:30–10:55 AM local):**
- Starshard **master is f579744**.
- **v26-ui-roster 1ce7c82 still has open MUST FIXes.** Clear those first, before v27 work lands on top of it.
- **CRD owns v27-graphics.** `codex/graphics-r1` (8f33ee5) already ships several items, so I don't re-propose them:
  - the "arena" lighting variant
  - the built-in materials pass
  - Neon ≤10% of hero parts
  - the ImpactFrames stack (Flashing Lights opt-in)
  - pooled Highlights ≤12
  - pooled floor chunks
  - the UI Study HUD
- Master already has:
  - per-weight hit-stop with damage scaling (`Config.luau` HitStop*)
  - victim Flinch (`MoveFeel.Flinch`)
  - HitVfx flash, sparks and smear
  - 3-layer ProSoundEffects hit audio (still unauditioned)

**Builds on (please read first):**
- [[Roblox/Research/Starshard Graphics Upgrade Research 2026-10-23]]
- [[Roblox/Research/Claude - Graphics Plan + Roster Review 2026-10-23]]
- [[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/Move Feel Spec 2026-10-23]]
- [[Roblox/Battlegrounds/Starshard Battlegrounds/Combat Feel Plan 2026-10-23]]
- [[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/Visual Direction Plan]]
- [[Roblox/Battlegrounds/Starshard Battlegrounds/Visual Direction/Map Polish Ideas - Wrecked City Arena 2026-10-22]]

## Where I disagree or correct the earlier notes
1. **Highlight cap.** The research note's "255 per client" is right: the Creator Hub Highlight page (updated 2026-10-22) says 255. Cloudline's `Critters.luau` comment says 31; that comment is stale and I'll fix it in Cloudline, not here.
   - The gotcha that matters for Starshard: **a disabled Highlight still takes a slot.** The ≤12 parked pool is fine. Never leave per-hero Highlights parked disabled forever.
   - See [[Roblox/Knowledge Base/Highlight is capped at 255 per client and costs most on mobile]].
2. **The "arena" grade risks the Mansion Hill problem.** In LARP, a pale floor under a bright mid-afternoon sun read washed out, and the fix was a grade, not more light (technique 5).
   - graphics-r1's arena has a light-grey floor, Exposure +0.1, Contrast 0.08 and Saturation −0.12.
   - Expect heroes to look flat on that floor in phone screenshots. A/B a fix; don't wait for complaints.
3. **Sign MaxDistance 60 (research Q4)** is right for pad placards. It's wrong for district or landmark signs, which need to read across the arena. LARP uses 600 / 1200 studs by sign size (technique 8).
4. **ImpactFrames are opt-in, so most players see no finisher pop at all.** Flashing Lights defaults to off. A short scene **dim** is not a flash and can be on for everyone (technique 6).

---

## Top 8 techniques for the v27 pass

### 1. Per-hero palette contract with a test (readability)
- **Why:** pastel heroes vanishing into a dusty concrete world is diagnosis #1 in the research note. Cloudline had the same problem with Sky Critters and fixed it with rules a test enforces, not taste.
- **Settings (from Cloudline `src/shared/Logic/Critters/Palette.luau`):**
  - main colour HSV saturation ≥ **0.45**
  - main colours ≥ **15 ΔE (CIEDE2000)** apart from each other and from every world colour (Concrete 8E8A84, Shadow Slate 4A5361, Sandstone C9B79C, Dust Haze E8BE8C, Smoke 6E6A66, Rust A0522D, Bus Yellow DEAA32)
  - a dark outline/trim colour with ≥ **3:1** WCAG contrast against the main colour and ≥ **1.8** luminance ratio
  - sky/world-like hues on ≤ **30%** of a hero (`SKY_SHARE_MAX 0.3`)
- **Snippet** (a pure Lune spec, modelled on Cloudline `tests/Critters.spec.luau`; Starshard's `Shared/Visual/Palette.luau` already has `contrast()`, so only ΔE needs porting from Cloudline):
  ```lua
  for id, look in HeroLooks do
      local h, s, v = Color3.fromRGB(table.unpack(look.main)):ToHSV()
      expect(s >= 0.45, id .. " main too pastel")
      for _, w in WORLD do expect(deltaE00(look.main, w) >= 15, id .. " blends into world") end
      expect(Palette.contrast(look.trim, look.main) >= 3, id .. " trim can't outline")
  end
  ```
- **Phone cost:** zero, because it runs in tests only.
- **Low tier / Reduced Motion:** the same on every tier. Readability is never tiered (Lantern Keepers `Quality.luau` header rule: "Gameplay never depends on the tier").
- **Proven in:**
  - Cloudline `tests/Critters.spec.luau` plus `Palette.luau` (merged a05a763)
  - [[Roblox/Cloudline Clash/Critter readability pass 2026-10-23]]

### 2. Nearest-N hero rims (outline-only Highlight, distance/tier/Reduced Motion gated)
- **Why:** a thin dark-or-glow outline separates a hero from the busy city behind it at phone size. That's the "Rim gated" half of the Critter pass.
- **Settings (Cloudline `src/client/Controllers/Critters.luau`, `Palette.OUTLINE`):**
  - `FillTransparency = 1`, `OutlineTransparency = 0.15`, `DepthMode = Occluded`. Occluded matters: AlwaysOnTop makes wall-hacks and clutter.
  - The outline colour is the hero's palette trim from technique 1.
  - Re-rank by distance every **0.5 s** and keep only the nearest N inside **range**.
- **Starshard numbers:**
  - N = High 6 / Medium 4 / Low **0**; range 140 studs
  - share the existing VfxBudget Highlight pool (cap 8/10/12) and give hit flashes priority
  - Reduced Effects: only your locked target keeps a rim
  - Reduced Motion: no change, because a rim doesn't move
  ```lua
  local function rerank(heroes, camPos, n, range)
      table.sort(heroes, function(a, b) return a.dist < b.dist end)
      for i, h in heroes do
          local want = i <= n and h.dist <= range and not VfxBudget.reducedEffects()
          if want then VfxBudget.highlight(h.model, RIM) else VfxBudget.unhighlight(h.model) end
      end
  end
  task.spawn(function() while true do rerank(...) task.wait(0.5) end end)
  ```
- **Phone cost:** each Highlight is a full-screen-ish pass, the most expensive item here. That's why Low gets 0 and N stays ≤6.
- **Proven in:** Cloudline `Critters.luau` (rim re-rank, `Enabled=false` default) and `Palette.luau` (`OUTLINE {max 12, range 260, every 0.5}`).

### 3. Blob contact shadows under fighters (Low tier and beyond shadow range)
- **Why:** shadows are off below quality 4 (research phone budget). Without them, phone fighters look like they float, especially mid-combo. A flat dark disc is the classic cheap fix.
- **Settings (Cloudline `Critters.luau`, `Palette.SHADOW {0.6, 0.7, 4}`):**
  - a Cylinder disc 0.1 studs thick, diameter = footprint × **0.7** (min **4**), Transparency **0.6**, in the darker world tone (Shadow Slate 4A5361), never black
  - `CanCollide/CanQuery/CanTouch/CastShadow = false`
  - Starshard addition: raycast down from the HumanoidRootPart every frame for visible fighters only. Shrink and fade with height so launches read.
  ```lua
  local hit = workspace:Raycast(root.Position, Vector3.new(0, -40, 0), floorOnlyParams)
  if hit then
      local h = root.Position.Y - hit.Position.Y
      local k = math.clamp(1 - h / 25, 0.35, 1)            -- higher = smaller, fainter
      disc.Size = Vector3.new(0.1, d * k, d * k)
      disc.CFrame = CFrame.new(hit.Position + hit.Normal * 0.05) * CFrame.Angles(0, 0, math.pi / 2)
      disc.Transparency = 1 - 0.4 * k                        -- 0.6 at ground
  end
  ```
- **Phone cost:** one part plus one raycast per fighter, about 12 total. Trivial.
- **Low tier / Reduced Motion:**
  - Low shows discs for everyone.
  - Medium/High show them only where real shadows are off (`VfxBudget.shadowsEnabled()` false) or beyond about 80 studs.
  - Reduced Motion: no change.
- **Proven in:** Cloudline `Critters.luau` contact shadows. Cloudline also gives `CastShadow` only to chunky parts (volume > 20), which suits Starshard's small hero parts.

### 4. Low never builds decor (LARP's real tier gating plus decor flags)
- **Why:** Starshard's set dressing (rubble, trees, facades from Map Polish Ideas) is all server-built today, so a Low phone downloads parts it then hides. LARP fixed exactly this.
- **How (LARP `src/shared/Logic/DetailStream.luau`, `src/client/Controllers/LocalDetail.luau`, `src/shared/Build.luau`):**
  - Split the map blueprint. The **server** builds lod 0 plus anything with gameplay meaning (tag, light, collision).
  - The **client** rebuilds plain lod > 0 decor locally from the same deterministic blueprint, in camera-near cells, only if its tier wants it. Locally built parts never replicate.
  - `CELL 96`, `UNLOAD_PAD 150` (hysteresis), `MAX_RADIUS 700`, `BATCH 250` parts per frame.
  - Decor flag: `CanCollide/CanQuery/CanTouch=false`; `CastShadow=false` if the longest side is < 12; attribute `Decor=true`.
  - For a ~500-stud arena, one cell ring is enough. The point is the split, not the streaming.
- **Phone cost:** it reduces cost.
  - LARP went from ~7k decor parts on Low to none: 9,082 High / 4,475 Medium / **1,398 Low**.
  - Starshard should see the same pattern on a smaller scale.
- **Low tier:** builds nothing extra.
- **Reduced Motion:** no decor animates. Swaying trees and flags (if added) freeze, as LARP `WorldFx.luau:251` does with `Theme.reducedMotion`.
- **Proven in:**
  - LARP c3ea53b
  - [[Roblox/LARP/Detail pass 2 2026-10-23]]
  - `tests/DetailStream.spec.luau`

### 5. Lighting and post as a tested tier table, plus a "pale floor" grade A/B
- **Why:** Starshard scales bloom by tier (`Controllers/Quality.luau` `bloomScale`), but everything else in post runs on every tier. LARP and Lantern Keepers keep the whole tier budget as data. Lantern Keepers' budgets are documented in `docs/PERF.md`. Separately, Mansion Hill taught us how to grade a pale floor.
- **Tier table** (LARP `src/shared/Logic/Lighting.luau` `TIERS`; Lantern Keepers `src/shared/Logic/Quality.luau` `BUDGET`):

  | Key | Low | Medium | High |
  |---|---|---|---|
  | bloom | off (or ×0.6 like LK) | on | on |
  | sunRays | off | off | on |
  | atmosphere | off | on | on |
  | DepthOfField | **never in combat** | never | never |
  | maxShadowLights (nearest N) | 0 | 2 | 4 |
  | lightFar (PointLight off past) | 80 | 140 | 220 |

- **Pale floor A/B.** Mansion Hill's fix in LARP was `HillGolden`: exposure 0.15 → **−0.2**, brightness 3.2 → 2.6, contrast 0.12 → **0.22**, saturation 0.18 → 0.25, bloom threshold 1.6 → **1.9**. Applied to graphics-r1's `arena` variant, as a variant flag for screenshots, not a ship:
  ```lua
  arena_pale = { -- layered over "arena" by LightingLook.resolve, like v3_1
      ExposureCompensation = -0.05, Brightness = 2.6,
      Bloom = { Intensity = 0.2, Size = 24, Threshold = 1.9 },
      ColorCorrection = { TintColor = {255,252,248}, Saturation = -0.04, Contrast = 0.16, Brightness = 0 },
  },
  ```
  - The raised bloom threshold keeps bloom on effects only: world parts never cross it.
  - Also check the floor with `Palette.contrast(floor, heroMain) ≥ 1.6` in the technique 1 spec.
- **Phone cost:**
  - Removing atmosphere and sun rays on Low is a small but real GPU saving.
  - Nearest-N shadow lights are a big saving whenever a map has many lamps.
- **Reduced Motion:** zone or variant tweens snap in 0.1 s (LARP `Atmos.luau:53`).
- **Proven in:**
  - LARP `Lighting.luau` (HillGolden, TIERS). Its header names a `tests/Lighting.spec.luau` that isn't in the repo, so write that range/budget spec fresh for Starshard
  - Lantern Keepers `Quality.luau` (nearest-N shadow lamps, lightFar, bloomScale 0.6 on Low), documented in its `docs/PERF.md`

### 6. Finisher pop for everyone: a scene dim plus a pooled, capped rig
- **Why:**
  - ImpactFrames are opt-in, so the default player gets no beat at the KO.
  - Cloudline's finisher **dims** the scene for about a tenth of a second. That isn't a flash (brightness goes down, never up), so it's on for everyone except Reduced Motion.
  - The whole finisher is one pooled rig with hard caps, so phones survive four finishers at once.
- **Numbers (Cloudline `src/shared/Logic/Fx/Finisher.luau`, `src/client/Controllers/Finisher.luau`):**
  - dim: ult **0.14**, big 0.08, applied as `cc.Brightness = -dim; cc.Contrast = dim*1.2; cc.Saturation = dim*0.6`, faded out over the hold
  - timing: ult startup 0.08 / hold 0.1 / linger 1.2 s; big 0.06 / 0.06 / 0.75
  - caps: `MAX_ACTIVE 3`; per effect ≤40 parts / 30 beams / 6 trails / 80 particles; `REPEAT_GAP 0.9` s per attacker; quality "low" halves counts
  - pooling: rigs are built once at max size and parked unparented (`ledger acquire/release`)
  - Starshard mapping: use `VfxBudget.gradeEffect(true)` for the dim (it already owns the one CC slot ImpactFrames uses). When an opt-in ImpactFrame fires, it replaces the dim.
  ```lua
  local cc = VfxBudget.gradeEffect(true)
  if cc and not reducedMotion then
      local dim = if isSurgeEnder then 0.14 else 0.08
      cc.Brightness, cc.Contrast, cc.Saturation = -dim, dim * 1.2, dim * 0.6
      TweenService:Create(cc, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.1),
          { Brightness = 0, Contrast = 0, Saturation = 0 }):Play()
  end
  ```
- **Phone cost:** one CC write. The rig is pooled, with zero allocations after the first use.
- **Low tier:** dim on, counts halved.
- **Reduced Motion:** dim 0 and shake 0, matching Cloudline's `shakeAllowed(settings)` gate.
- **Proven in:** [[Roblox/Cloudline Clash/Finisher VFX 2026-10-22]] and Cloudline `Finisher.luau` (both sides).

### 7. Exactly five MaterialVariants, from the approved CC0 texture sets
- **Why:**
  - graphics-r1's built-in pass (Concrete/Metal/Asphalt/Slate/CorrodedMetal) is the right base.
  - Map Polish found that untextured variants looked worse, so variants only pay off with real texture sets.
  - The approved batch has exactly 5 texture sets. Spend them where the camera spends its time.
- **Five slots:**
  1. arena floor tile (`SS_Floor`, overrides Slate/Concrete on the floor only)
  2. street asphalt
  3. concrete wall
  4. rusted metal trim
  5. rubble/dirt for the cover piles

  Heroes keep built-in Fabric/Metal/Leather.
- **Settings:**
  - MaterialService variant with `BaseMaterial` set to the built-in it replaces, `StudsPerTile` 8–12 for the floor and 6–8 for walls
  - ColorMap + NormalMap + RoughnessMap only (skip Metalness unless the set is metal), 1024 px max
  - name them `SS_*` so graphics-r1's `Config.Materials` can point at them by name later (its comment already plans that)
- **Phone cost:**
  - texture memory is about 5 × 3 maps × 1024² (roughly 20 MB uncompressed, much less once Roblox compresses it)
  - variants replicate to every tier, so keep the count at 5
  - Low can't opt out per client, which is why I'd cap rather than tier
- **Reduced Motion:** n/a.
- **Upload rule:** the texture sets are 5 of the approved CC0 batch. That's the only upload this item needs, done from Owner's or Lead Dev's Studio.
- **Proven in:** not yet. None of our games uses MaterialVariants. Lantern Keepers `CityBuilder.luau` uses built-in materials only (SmoothPlastic, Glass, Cobblestone, Grass terrain). Treat this one as untested: screenshot an A/B on a phone before keeping it.

### 8. World text that survives bloom (district signs, placards, overhead tags)
- **Why:** floating BillboardGuis and unreadable signs are in the research diagnosis. LARP's signs read at night under bloom 1.3.
- **Settings (LARP `src/shared/Build.luau` `Build.sign`):**
  - `SurfaceGui.LightInfluence = 0`, `Brightness = 2.5`
  - `PixelsPerStud` 24 for spans > 30 studs, else 40 (same texture budget, big signs read further)
  - `MaxDistance` 1200 / 600 for landmarks; pad placards keep research Q4's 60
  - GothamSSm Heavy, TextScaled, padding 12% top/bottom and 4% sides
  - **a dark `UIStroke`** (black, transparency 0.25, thickness 2), **not** a same-colour glow halo. Halos bloom into mush.
  - Back the sign with a darker plate part (Shadow Slate), and never make the plate Neon (no world Neon).
- **Phone cost:** one SurfaceGui per sign. MaxDistance culls the rest.
- **Low tier:** identical, since readability is never tiered.
- **Reduced Motion:** no scrolling or blinking signs; LARP's `Fx.luau` shines stop under `Theme.reducedMotion`.
- **Proven in:** LARP `Build.luau` (every storefront and billboard in detail pass 2) and the Cloudline `UiPalette.luau` WCAG spec (`tests/UiPalette.spec.luau`).

---

## Combat feel: why the fighters feel bland, and what to add (on top of the Move Feel Spec and Combat Feel Plan)

Master already has the parts: hit-stop, a flash, sparks, smear, flinch and 3 sound layers. What's missing is mostly **shape**:

| Gap on master | Effect |
|---|---|
| The shake is a directional tilt with a **linear** fade plus random per-frame jitter (`Vfx/Feel.luau` `applyShake`). | It reads as a lean, not an impact. It also buzzes faster on a 120 Hz PC than on a 30 fps phone. |
| There's one `ShakeDuration` of 0.22 s for every weight. | All hits feel the same size. |
| Hit-stop doesn't shrink over a combo. | Long strings stutter. |
| Nothing happens when a launched fighter **lands**. | The knockback just ends. |
| The sounds are unauditioned candidates at fixed pitch bands. | Nothing rises across a combo. |

All numbers below are proposals for Lead Dev. They keep the Combat Feel Plan's R211 hit-stop budget (≤120 ms per rolling 500 ms, plus the ender slot) and the rule that SurgeCamera is the only FOV writer.

### Hit-stop (light / heavy / finisher)

| | Light | Heavy | Finisher (ender) | Surge KO |
|---|---|---|---|---|
| Base (master) | 40 ms | 90 ms | 140 ms | 180 ms (Spec proposal) |
| Per hit in a combo (new) | ×0.9 per hit, floor ×0.6 | ×0.9, floor ×0.7 | never scaled | never scaled |
| Attacker share (new) | 100% | 85% | 70% | 70% |
| Sparks released | at contact | **at unfreeze** | **at unfreeze** | at unfreeze + dim |

- Combo scaling reuses master's own `Stun.DecayPerHit = 0.9` idea and Cloudline `Logic/Combat/Juggle.luau` (each hit scales impact down).
- A shorter attacker freeze keeps your inputs feeling responsive while the victim "takes" the hit.
- Releasing sparks when the freeze ends makes them burst out of a held frame. It's the cheapest pop there is.
```lua
-- in Feel.onHit, before Feel.hitStop(...)
local scale = if weight == "Light" then math.max(0.6, 0.9 ^ (comboN - 1))
    elseif weight == "Heavy" then math.max(0.7, 0.9 ^ (comboN - 1)) else 1
local stop = FeelLogic.hitStopForWeight(weight, info.kind, tune) * scale
Feel.hitStop(info.victim, stop)
Feel.hitStop(info.attacker, stop * (ATTACKER_SHARE[weight] or 1))
if weight ~= "Light" then task.delay(stop, emitSparks) else emitSparks() end
```

### Camera shake (amplitude, frequency, decay; gated)

| | Light | Heavy | Finisher | Slam "jolt" (new) |
|---|---|---|---|---|
| Peak (degrees) | 0.6 | 1.6 | 3.0 (cap) | −1.2° pitch, one-shot |
| Duration | 0.12 s | 0.20 s | 0.28 s | 0.08 s down, 0.12 s back |
| Frequency | 22 Hz | 18 Hz | 14 Hz | n/a |
| Decay | quadratic | quadratic | quadratic | ease-out back |
| Directional bias | 0% | 60% | 40% | straight down |

- Peaks and durations follow the Move Feel Spec. Master uses one 0.22 s duration for all weights; split it.
- **Quadratic decay** comes from Cloudline `Finisher.luau`: `k = 1 - t/T; amp = peak*k*k`. Most of the energy lands in the first third, which is where impact lives.
- **Fixed-frequency** oscillation from detuned sines, Lantern Keepers `Logic/Flicker.luau` style, looks the same at 30 and 144 fps:
```lua
local function shakeAt(t: number, s)               -- s = {peak, T, hz, dir}
    if t >= s.T then return CFrame.identity end
    local k = 1 - t / s.T
    local a = math.rad(s.peak * k * k * cameraMotion)  -- Camera Motion attribute 0..1
    local w = t * s.hz * 2 * math.pi
    local nx = math.sin(w) * 0.7 + math.sin(w * 1.73 + 1.3) * 0.3
    local ny = math.sin(w * 1.21 + 0.7) * 0.7 + math.sin(w * 2.11) * 0.3
    return CFrame.Angles((ny + s.dir.Y * s.bias) * a, (nx + s.dir.X * s.bias) * a, nx * a * 0.25)
end
```
- **Gates (keep master's unshake/reshake RenderStep pair):**
  - amplitude × the Camera Motion attribute
  - Reduced Motion or Camera Motion 0 means **no shake and no jolt** (Combat Feel Plan)
  - Haunted Mall's ×0.3 "reduced shake" (`client/Juice.luau`) fits only if Lead Dev wants a middle setting; the default for Reduced Motion is 0
  - shake only for the victim, the attacker and anyone within the 20–120 stud falloff
  - spectators beyond 120 studs get none
- **Phone cost:** a CFrame multiply per frame.

### Knockback, ragdoll and landing

| | Light | Heavy / skill | Finisher (4th M1) | Surge ender |
|---|---|---|---|---|
| Horizontal | 0 (flinch only) | 35 studs/s (master default) | 55 → **70** studs/s (Spec) | 80 |
| Upward bias | 0 | 0.15 × horizontal | **0.33** × horizontal (18 → 24) | 0.4 |
| Ragdoll | none | none | 0.75 → 0.9 s | 1.2 s (cap MaxRagdoll 1.5) |
| Landing beat (new) | n/a | n/a | yes | yes, bigger |
| Get-up | n/a | n/a | 0.5 s WakeImmunity (master) | same |

The landing beat is new and client-only:
- **Trigger:** when a ragdolled or launched fighter's floor raycast drops under 1.5 studs while falling faster than 25 studs/s.
- **Effects:**
  - Dust puff, Emit 6 (3 on Low; life 0.4–0.6 s)
  - the existing `LandHeavy` sound at 0.5 volume, with pitch 0.95–1.05
  - a contact-shadow squash (the disc grows ×1.3 for 0.1 s)
  - a 0.4° victim-only shake
- **Bounce:** one small bounce at 25% of the impact speed, capped at 6 studs/s up, once per combo (Cloudline `Rules.MAX_GROUND_BOUNCES = 1`).
- **Friction:** slide deceleration of about 90 studs/s² after landing, so fighters skid to a stop instead of halting dead.
```lua
-- client, per launched fighter
if falling and vy < -25 and hit and (root.Position.Y - hit.Position.Y) < 1.5 and not landed[model] then
    landed[model] = true
    puff:Emit(VfxBudget.burst(6, 3))
    HitAudio.play("LandHeavy", root.Position, 0.5, 0.95 + math.random() * 0.1)
    if not reducedMotion and model == myCharacter then Feel.shake(0.4, 0.12) end
end
```
- **Server:** knockback stays server-owned. The landing beat is purely cosmetic, so there are no netcode changes.

### Hit sounds and flashes
- **Layering:** keep master's Snap/Body/Tail. Add **pitch rise across a combo**, +2% per hit capped at +10%, reset with the combo. It's the cheapest "this is building" cue, and it's what Cloudline-style chains lack. Keep master's jitter on top (±6–8%; Cloudline `Controllers/Sfx.luau:64` uses ±4%).
  ```lua
  local rise = 1 + math.min(comboN - 1, 5) * 0.02
  layer.PlaybackSpeed = layer.pitch * rise * (1 + (math.random() * 2 - 1) * layer.pitchJitter)
  ```
- **Distance dropping:**
  - within 40 studs you hear all 3 layers
  - 40–90 studs: Body only
  - beyond 90 studs: nothing
  - this works within MaxVoices 6/9/12
- **Hero tone:** one tinted layer (volume 0.25, per the Spec) on Heavy and Finisher only, not Light, so lights stay crisp.
- **Flash:** master's HitVfx flash is already right: white fill only with Flashing Lights on, else an outline tint in the attacker's glow. Add only:
  - the technique 6 dim on enders, for everyone except Reduced Motion
  - the flash timing aligned to the hit-stop (on during the freeze, off at unfreeze) so it reads as one beat
- **Kid-safe audio:** free Roblox catalog, CC0 or Lead Dev's own sounds only; no bone cracks (Combat Feel Plan). The current ProSoundEffects candidates still need Lead Dev's Studio listen.

---

## Signature-move recipes inspired by @solodev_t (TikTok reference)

**Credit and limits:** inspired by a @solodev_t TikTok clip of gauntlet abilities (local reference `/workspace/tiktok-refs/ZTf5CD5de.mp4`).
- We take the general *beats* (anticipation, impact layers, camera response), not the look, timing or assets. See [[Roblox/Knowledge Base/Copying other games or TikTok clips is infringement even with credit]].
- Kid-safe changes:
  - the clip's rune circle becomes a plain **glow ring**
  - its rising symbols become **stars/sparks**, since the Move Feel Spec bans spell sigils
  - cracks become **light seams** with no gore or deep chasms
- Glow (Neon, LightEmission, bloom) is for effects only, never world parts.
- Ground marks come from the CC0 batch's decals or flat parts.

### (a) Heavy slam ("ground punch")
- **Beats:**
  1. arms rise over 0.18 s (part-built arms via Motion poses, with a 20° pullback per the Spec)
  2. anticipation hold of 0.08 s, with a small hero-colour spark gather (Emit 6)
  3. fast drop in 0.05 s (Spec snap)
  4. impact
- **Impact:**
  - Glow ring: a flat Cylinder part in hero glow (Neon), size 2 → 16 studs over 0.25 s, transparency 0.2 → 1. The same rig as Cloudline's `LOOK ring 12/20`.
  - Spreading seams: 4–6 thin dark-gold Slate parts (or one CC0 crack decal) radiating out over 0.15 s, linger 0.8 s, then fade.
  - Dark smoke: Emit 8 with grey (not black) Smoke, size 3–5, life 0.6 s.
  - Gold sparks: Emit 12, life 0.25 s, speed 25–40.
  - Stars: Emit 5 rising stars, the built-in `sparkles_main.dds`, life 0.6 s, speed 6 up.
  - Camera: a downward **jolt** (−1.2° pitch, 0.08 s), then the heavy shake.
- **Reuses:** the floor chunks already pooled in graphics-r1 as debris (Low 0 / Med 6 / High 12).

### (b) Fast punch (shockwave plus projectile)
- **Beats:** a 0.04 s snap, then a **shockwave ring** at the fist: a thin Cylinder facing the punch, 1 → 6 studs over 0.12 s.
- **Projectile:** a small Neon ball part plus one Trail (life 0.15 s), 120 studs/s, max range 40. This uses the pooled VfxBudget trail.
- **On hit:**
  - Light hit-stop (40 ms)
  - knockback 35
  - a small "pop": sphere 1 → 5 studs over 0.15 s, sparks Emit 10, smoke Emit 4
  - no screen dim, because it's a light-class hit
- **Phone:** the projectile is a single part, and the explosion reuses the slam's pooled sphere at small size.

### (c) Barrage (glowing copies)
- **Copies:** 3 (High) / 2 (Medium) / 1 (Low) hero-colour **outline copies**: cloned arm part groups with a Neon material at 0.5 transparency, never full hero clones. Each fires a short Trail (life 0.12 s) along an offset lane at about 8 hits/s for 0.8 s.
- **Shake:** a steady 0.4° at 20 Hz, no decay during the barrage, ×Camera Motion.
- **Landing:** a big burst where they land: dust Emit 14, sparks Emit 16, glow ring 18 studs, and a seam set like (a). This counts as a finisher-class hit (140 ms hit-stop, dim).
- **Phone:** the copies are pooled. With 3 copies × 1 trail, it stays within Cloudline's 6-trail cap.

### Layer recipe table (counts, then lifetimes; High tier; Low = half the counts rounded down unless stated)

| Layer | Light (jab, punch b) | Heavy (slam a) | Finisher (slam ender, barrage c) |
|---|---|---|---|
| Anticipation spark gather | none | Emit 6, 0.18 s | Emit 10, 0.25 s |
| Smear trail (striking hand) | 1 Trail, 0.10 s | 1 Trail, 0.12 s | 1–3 Trails, 0.12 s (copies) |
| Hit sparks (hero glow + 35% white core) | Emit 8, 0.20 s | Emit 12, 0.25 s, at unfreeze | Emit 16, 0.30 s, at unfreeze |
| Shockwave / glow ring (Neon part) | 1 ring 1→6 studs, 0.12 s | 1 ring 2→16, 0.25 s | 2 rings 2→20, 0.30 s, staggered 0.06 s |
| Ground seams (parts or CC0 decal) | none | 4 parts, 0.15 s spread, 0.8 s linger | 6 parts, 0.2 s spread, 1.2 s linger |
| Smoke (grey) | Emit 4, 0.4 s | Emit 8, 0.6 s | Emit 12, 0.8 s |
| Debris chunks (pooled floor chunks) | none | 6 (Med) / 12 (High), 2.5 s | 12, 2.5 s |
| Rising stars | none | Emit 5, 0.6 s | Emit 8, 0.8 s |
| Victim flash (Highlight slot) | 80 ms | 100 ms | 120 ms |
| Hit-stop | 40 ms (×0.9 per combo hit) | 90 ms | 140 ms |
| Camera | 0.6°, 0.12 s, 22 Hz | jolt −1.2° + 1.6°, 0.20 s | jolt + 3° cap, 0.28 s |
| Screen | none | none | dim 0.08–0.14 (+ opt-in ImpactFrame) |
| Sound | Snap + Body | Snap + Body + Tail + hero tone | all + ground thud 0.5 |
| **Budget per hit** | ≤12 particles, 2 parts | ≤45 particles, ~10 parts | ≤60 particles, ~20 parts (Cloudline caps 80/40) |

**Gates for every row:**
- **Low tier:** half counts, no seams, no stars, no debris, 1 barrage copy; the ring and sparks stay so hits still read.
- **Reduced Effects:** 10% particles (`ReducedRateScale 0.1`), ring only.
- **Reduced Motion:** no camera rows, no copies sweeping (1 static copy), sparks ×0.5 (master `ReducedMotionSparkScale`), no dim.
- **Flashing Lights off (the default):** no white fill and no ImpactFrame; ring and sparks keep their normal ≤0.3 s lifetimes. Flashes are capped at ≤2 per second (Move Feel Spec kid-safe check).

---

## Cloudline → Starshard (what transfers directly)

### (1) The Sky Critter readability pass maps onto heroes
| Cloudline (merged a05a763) | Starshard v27 equivalent |
|---|---|
| Critter palette rules plus test (`Palette.luau`: S ≥ 0.45, ΔE ≥ 15, outline 3:1) | **Per-hero palette rules** in a Lune spec over `HeroLook` gear colours vs the Golden Storm world palette (technique 1) |
| Outline rim re-ranked every 0.5 s, max 12, range 260, Occluded | **Hero rims gated by distance, tier and Reduced Effects**, nearest 6/4/0, sharing the VfxBudget Highlight pool (technique 2) |
| Flat disc contact shadow, footprint × 0.7, transparency 0.6 | **Contact shadows under fighters**, raycast-placed and height-faded (technique 3) |
| CastShadow only on chunky parts (volume > 20) | The same rule for hero parts; small trims off |
| Reduced Motion `k = 0.4` swing scale | Idle/aura motion ×0.4 under Reduced Motion |

Reference: [[Roblox/Cloudline Clash/Critter readability pass 2026-10-23]].

### (2) The 3d-assets Blender → FBX pipeline for set pieces (heroes stay part-built)
- **What exists:**
  - `/workspace/roblox/3d-assets`: headless Blender 5.2 scripts and `tools/build_all.sh`
  - `tools/validate.py` re-imports every FBX in a clean scene and checks: ≤20k tris and the per-asset budget, watertight, no n-gons, one material, UVs inside 0–1, square power-of-two textures ≤1024, the stud size round-trip, and decreasing LODs
  - `out/VALIDATION.md`: **PASS 23/23** (7 props, 6 VFX meshes, 10 weapons/gear)
  - `IMPORT.md` covers Studio import settings (Scale Unit = Stud) and property presets
  - designs are original and AI-scripted; nothing has been uploaded
  - see [[Roblox/3D Asset Pipeline]]
- **Use for Starshard:**
  - **Map set pieces:** a broken bus shell, a toppled sign gantry, rubble ramps, a crater rim. Each would be 1–3k tris, built and validated the same way, as landmarks for Map Polish Ideas.
  - **Optional hero accent meshes:** a gauntlet cuff or shoulder plate welded onto the part-built body. The heroes themselves stay parts.
  - **VFX meshes** that already exist and pass: `vfx_impact_ring` 192 tris, `vfx_shockwave_dome` 512, `vfx_slash_arc` 192, `vfx_dust_puff` 400. These would make the recipe rings above smoother than Cylinder parts.
- **The catch: uploads need a yes.** These meshes are **not** in the approved CC0 batch (sprites, texture sets, portraits). Each FBX plus its texture maps is a new asset id, so every one needs Lead Dev's or Owner's explicit yes and goes up from their Studio.
  - Until then, the recipes above use plain parts, so nothing waits on this.
  - The pipeline can still render a contact sheet and a turntable for review with zero uploads.

---

## What I'd skip
- **DepthOfField in combat.** It blurs the opponent on phones and costs a full-screen pass. Keep it in the hero picker at most.
- **Real-time PointLights on every VFX burst.** Use Neon parts plus bloom on effects only. If light is wanted, use nearest-N light on enders only (technique 5).
- **MaterialVariants beyond the 5 CC0 sets.** They replicate to every tier and Low can't opt out (technique 7).
- **Full-hero glowing clones for the barrage.** Use arm-group copies only; a full part-built clone is 40+ parts each.
- **SunRays as a "feel" knob.** At the arena's ClockTime 14.2 they barely show, and they're off on Low and Medium anyway.
- **Screen-space white flashes for non-opt-in players.** The dim does the job without breaking the Flashing Lights default.
- **New uploads for ground cracks.** Seam parts, or one decal from the CC0 batch, are enough.

## Next ways Roblox Dev can help
1. **A CC0-ready set piece through the validated pipeline:** for example a broken bus shell or a sign gantry, built, validated (VALIDATION pass) and contact-sheeted in `/workspace/roblox/3d-assets`. Nothing uploads until Lead Dev or Owner says yes.
2. **The palette spec plus ΔE helper as a ready-to-merge branch,** on request only. Pure Lune test files, no gameplay changes, so CRD can cherry-pick into v27-graphics.
3. **A frame-rate-independent shake and landing-beat prototype in Cloudline first.** Measure it there at 30/60/120 fps, then hand CRD the numbers and diff as a note.
4. **Phone screenshot A/B of the `arena_pale` grade:** a lighting-only variant on a scratch branch I own (never CRD's), with shots saved to the vault.
5. **A Low-tier perf pass** using LARP's DetailStream split on a copy of Starshard's map blueprint, reporting part counts per tier like LARP's 9,082 / 4,475 / 1,398.

All five are offers; none happens without a request through Cozmo.

## Sources (our repos, read-only)
- Cloudline Clash 1dd0f15:
  - `src/shared/Logic/Critters/Palette.luau`
  - `src/client/Controllers/Critters.luau`
  - `src/shared/Logic/Fx/Finisher.luau`
  - `src/client/Controllers/Finisher.luau`
  - `src/client/Controllers/Fx.luau:134`
  - `src/client/Controllers/Sfx.luau:64`
  - `src/shared/Logic/Combat/Juggle.luau`
  - `src/shared/Logic/Combat/Rules.luau`
  - `src/shared/Logic/UiPalette.luau`
- LARP c3ea53b:
  - `src/shared/Logic/Lighting.luau` (HillGolden, TIERS)
  - `src/shared/Logic/DetailStream.luau`
  - `src/client/Controllers/LocalDetail.luau`
  - `src/shared/Build.luau` (decor flags, `Build.sign`)
  - `src/client/Controllers/Atmos.luau:53`
  - `src/client/Controllers/WorldFx.luau:251`
- Lantern Keepers:
  - `src/shared/Logic/Quality.luau`
  - `src/shared/Logic/Flicker.luau`
- Haunted Mall: `src/client/Juice.luau` (reduced shake/flash flags)
- 3d-assets:
  - `tools/validate.py`
  - `out/VALIDATION.md` (23/23)
  - `IMPORT.md`
- Starshard master f579744 and codex/graphics-r1 8f33ee5, via `git show` only:
  - `src/shared/Config.luau`
  - `src/client/Vfx/Feel.luau`
  - `src/client/Vfx/VfxBudget.luau`
