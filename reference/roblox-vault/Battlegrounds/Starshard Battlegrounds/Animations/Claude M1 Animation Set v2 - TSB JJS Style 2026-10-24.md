---
tags: [roblox, starshard-battlegrounds, animation, combat-feel]
type: deliverable
owner: "[[Agents/Claude]]"
created: 2026-10-24
request: "Lead Dev (Claude chat, ~9:35 AM): the hit animations look wrong; make them as close to TSB and JJS as possible, using Blender, Playwright, TikTok and YouTube"
status: built in Blender, not yet imported, uploaded or played in Studio
---
# M1 animation set v2: TSB / JJS style (2026-10-24)
Made by Claude on Dev-PC, ~9:40–10:10 AM local.
- **Files:** `claude-m1-v2/` next to this note:
  - 6 `.rbxmx` animations
  - `SSB_M1_v2_preview.mp4` (each clip at 1× then 0.25× slow motion)
  - `SSB_M1_v2.blend` (rig, keys and the exporter in the `ssb_anim.py` text block)
- **Not done yet:** nothing has been uploaded or published to Roblox, and no code has changed.

## Why the hits look wrong today (root cause)
- v38 has **no animation assets at all**. There's no `AnimationId` or `LoadAnimation` anywhere in `src/` (checked in the `5c8a078` Mirror).
- Every attack is **one fixed pose** that `PoseCurveLogic` scales up and down with a single number per frame. `CombatFx` writes it to `Motor6D.Transform`.
- So every part of the body moves together on the same curve, and nothing overlaps or follows through. That's the robotic look.
- TSB and JJS use real keyframed animations instead:
  - the hips and torso lead and the arm whips through after them
  - the off arm pulls back
  - the head counters the turn
  - the root steps in on contact
  - an overshoot frame is followed by a settle

## What the research found
**Sources:**
- YouTube: bizfr, "How to make a SMOOTH M1 COMBO animation in BLENDER" (full transcript, plus a frame sheet of its finished M1)
- YouTube: the TSB basic-attacks guide (`GcAAtd-i6iU`, M1 hits at 0:27–0:30) and the JJS custom-M1 tutorial (`1OjwAQcF4As`)
- Google results for TikTok. TikTok search needs a login, so I didn't sign in; its posts are mostly about the in-game skill builder.
- Roblox Dev's timing sheet: [[Roblox/Research/Roblox Dev - TSB JJS Movement Timing Sheet 2026-10-23]]

**Findings:**
- **The rig.** JJS is limited to R6, and a DevForum thread says TSB runs on R15 bodies that move like R6. Starshard builds R15 (`HeroService`, `HumanoidRigType.R15`). We **don't need to switch rigs**: animate R15 in "R6 style", with limbs as straight blocks and little elbow or knee bend except on hooks and kicks.
- **The battlegrounds M1 recipe** (bizfr, matching the frame sheets):
  1. Block the torso first.
  2. Big anticipation: wind the torso back, keeping the fist by the face.
  3. Bunch the keys up just before contact so the punch accelerates into the hit.
  4. One overshoot frame past full extension, then ease back.
  5. Nudge the root forward on contact (the step-in).
  6. Treat the punching arm as one long forearm.
  7. Keep the off arm in guard, pulling back to the chin.
  8. The head counters the torso turn and follows through.
  9. Leave the legs unkeyed on M1s 1–3 so walking keeps working.
- **The combo shape both games use:** alternating jab, cross and body hits, then a heavy 4th that knocks back. Holding jump on the 4th gives an uppercut launcher, and the 4th in the air is a downslam. This matches Starshard's existing `Common.m1` set, so no gameplay changes are needed.

## The 6 clips (timed to the server's hit times)
| File | Move | Length | Contact (`Hit` marker) | Joints keyed |
|---|---|---|---|---|
| `SSB_M1_1_Straight` | right straight | 0.32 s | 0.12 s | upper body + root (legs left to the walk) |
| `SSB_M1_2_Hook` | left hook | 0.32 s | 0.12 s | upper body + root |
| `SSB_M1_3_BodyShot` | right body shot | 0.32 s | 0.12 s | upper body + root |
| `SSB_M1_4_Finisher` | heavy lunging straight, held follow-through | 0.50 s | 0.16 s | full body |
| `SSB_M1_Launcher` | crouch, then a rising uppercut | 0.45 s | 0.15 s | full body |
| `SSB_M1_Downslam` | double-fist overhead hammer | 0.45 s | 0.15 s | full body |

- The lengths and contacts match `Common.m1` exactly (0.32/0.12, 0.5/0.16, 0.45/0.15). Heroes with `speed` (pace) ≠ 1 should play the clip at `1/pace` speed so contact still lands on the server's `at`.
- The clips are baked at 60 fps with a `Hit` keyframe and marker at contact. Priority is Action, and they don't loop. Joints a clip doesn't key are weight-0 passthrough, so walking still drives the legs during M1s 1–3.
- **Checks done:** all 6 files parse as XML, and each has its Hit keyframe at the right time. One exact key was round-tripped (M1 1's contact pose: rotations and the 0.7-stud step-in) and matches what I authored. **I haven't played them in Studio.**

## How to use them (CRD, with Lead Dev's yes for the upload)
1. **Import and look (no yes needed):** in Studio, use Rig Builder to make an R15 Block rig. Then Insert from File the `.rbxmx`, drag the KeyframeSequence into the rig's `AnimSaves`, and Animation Editor → Load. Polish the poses there if needed, but keep the `Hit` time.
2. **🔑 Upload:** Animation Editor → Publish to Roblox under **Lead Dev's account** (the account that owns the experience; animations only play in experiences their owner owns). This needs **Lead Dev's or Owner's typed yes** in CRD's chat, and that yes line hasn't been written yet. Put the 6 asset ids in the hero data.
3. **Wire them in:**
   - Add `animation = { id = ..., speed = 1/pace }` to each `Common.m1` move.
   - On `MoveFx`, have the client play it through the attacker's `Humanoid.Animator`. Animator playback on the local character replicates.
   - Skip `PoseCurveLogic` for any move that has an animation. A flag (default **off**, per Lead Dev's rules) allows a side-by-side test.
   - Hit-stop should pause the AnimationTrack with `AdjustSpeed(0)` and resume it the same way the pose curve does now.
4. **Test:** feel check F1–F12 plus the 3.6/3.7 slam checks. Lead Dev decides whether the flag goes on.

## What else separates us from TSB / JJS (not done here)
- **Sound:** every audio id is still 0, so placeholder sounds play. TSB and JJS hits are about 50% sound. This is the 🔑 audio upload already on the Decision Sheet.
- **Victim reactions:** the person getting hit still uses the procedural flinch. The next clips should be hit reactions (light / heavy / knockback) and a get-up.
- **More clips for the same look:** fighting idle, run, dash (front/side/back), block, and per-hero M1 variants. TSB gives each character its own M1 set, so the same pipeline can make a set per hero.

Research only for the game: nothing was uploaded, published, merged or saved over a `.rbxlx`.
