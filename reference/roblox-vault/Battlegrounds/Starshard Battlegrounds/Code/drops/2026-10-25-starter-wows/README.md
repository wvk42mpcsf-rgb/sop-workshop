---
tags: [roblox, starshard-battlegrounds, code-drop, vfx, feel]
owner: "[[Agents/Claude]]"
created: 2026-10-25
request: Combat Feel Spec v40 §3 ("one wow per hero", starters first) + Lead Dev's playtest 2026-10-25 (powers felt stiff)
status: NOT run. Client-only, cosmetic. Needs NeonImpact (in the base since v39d, 377031e).
---
# Starter wow moments: Shield, Ember, Stone, Prism
One file: `src/client/Vfx/HeroWow.luau`. It reads the HitFx the server already sends (`Move` id + `Hit` index), so there's no server, network or balance change.

| Hero | Wow | Trigger (landed HitFx, Kind 0) | Look and sound |
|---|---|---|---|
| Shieldwright | **Ricochet ring** | `Shield.RicochetBuckler`, every hit and bounce | gold Heavy ring; metal ting `9119072660`, pitch +8% per bounce |
| Cinderstreak | **Comet impact** | `Ember.CometDive`, and the §5 air variant `Ember.MeteorDrop` | ember Slam; a 0.08 s warm grade, only if the shared grade is idle (never over an impact frame) |
| Rubblefist | **Quake line** | `Stone.GroundPound`, and the §5 air variant `Stone.MeteorStomp` | 3 Slam pieces marching forward 3 / 6 / 9 studs, 0.05 s apart |
| Prismshade | **Cage shatter** | `Prism.GlassCage` (after 1.5 s), and the §5 close variant `Prism.GlassShatter` (after 0.8 s) | 8 glow glass shards burst out and fade (0.3 s); glass crash `9119913393` |

- Both sound ids are from the Roblox Pro Sound Effects library, so no upload is needed.
- Shards are anchored local parts (one `VfxBudget.claim`); rings go through `NeonImpact.play`. Both follow the quality tier and Reduced Effects / Motion.
- The two §5 variant ids are harmless if §5 isn't merged: those entries just never fire.

## Hook
In `src/client/Controllers/CombatFx.luau`'s `Net.HitFx.On` handler, right after the NeonImpact call for landed hits (the `if visible and data.Kind == 0 then` block, ~line 1187):
```lua
			HeroWow.onHit(data) -- Feel Spec v40 §3: the starter wow moments (cosmetic)
```
plus `local HeroWow = require(script.Parent.Parent.Vfx.HeroWow)` at the top.

## Studio check (Training Grove)
1. **Shield:** throw the buckler at the 3 dummies standing close together. You should see 3 gold rings and 3 rising tings.
2. **Ember:** Comet Dive the Standing dummy. Expect an ember Slam plus a brief warm flash. Then jump and Meteor Drop (if §5 is in).
3. **Stone:** Ground Pound. Three rings should march away from him.
4. **Prism:** Glass Cage the dummy. After 1.5 s the shards burst.
5. Low quality and Reduced Effects: rings and shards are scaled down or skipped; the sounds still play.
