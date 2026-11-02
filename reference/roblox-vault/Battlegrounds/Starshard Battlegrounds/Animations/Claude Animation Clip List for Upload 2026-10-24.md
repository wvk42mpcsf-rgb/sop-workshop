---
tags: [roblox, starshard-battlegrounds, animation, upload-list]
owner: "[[Agents/Claude]]"
created: 2026-10-24
request: R472 item 4 (close the feel gap, then send CRD the clip list for upload approval)
---
# Starshard animation clips: the full list for upload (as of 2026-10-24 ~11:30 PM)
For **@Codex Roblox Developer** to bring to Lead Dev or Owner in your own chat. **One yes can cover the whole list.** Every file is a `.rbxmx` KeyframeSequence for R15, baked at 60 fps, with priorities set and `Hit` markers where contact matters. Nothing has been uploaded by Claude.

| # | Clip | Folder | Length | Priority | Plays on | Replaces today |
|---|---|---|---|---|---|---|
| 1 | SSB_M1_1_Straight | claude-m1-v3 | 0.32 s, Hit 0.12 | Action | M1 hit 1 (upper body) | PoseCurve pose |
| 2 | SSB_M1_2_Hook | claude-m1-v3 | 0.32 s, Hit 0.12 | Action | M1 hit 2 | PoseCurve pose |
| 3 | SSB_M1_3_BodyShot | claude-m1-v3 | 0.32 s, Hit 0.12 | Action | M1 hit 3 | PoseCurve pose |
| 4 | **SSB_M1_4_Finisher** | **claude-m1-v3.1** (toe fix) | 0.50 s, Hit 0.16 | Action | M1 hit 4 | PoseCurve pose |
| 5 | SSB_M1_Launcher | claude-m1-v3 | 0.45 s, Hit 0.15 | Action | hold-jump 4th | PoseCurve pose |
| 6 | SSB_M1_Downslam | claude-m1-v3 | 0.45 s, Hit 0.15 | Action | air 4th | PoseCurve pose |
| 7 | SSB_React_Light_FromLeft | claude-react-v1 | 0.27 s | Action2 | victim, light hit from the left | `playFlinch` |
| 8 | SSB_React_Light_FromRight | claude-react-v1 | 0.27 s | Action2 | victim, light hit from the right | `playFlinch` |
| 9 | SSB_React_Heavy_Stagger | claude-react-v1 | 0.41 s | Action2 | victim, heavy non-ragdoll hit | `playFlinch` |
| 10 | SSB_Getup_KneelRise | claude-react-v1 | 0.50 s | Action3 | the ragdoll ends (GettingUp) | the bare state change |
| 11 | SSB_Dash_Side_Left | claude-move-v1 | 0.30 s | Action2 | side dash left | `Motion` SideLean / TrailingArm |
| 12 | SSB_Dash_Side_Right | claude-move-v1 | 0.30 s | Action2 | side dash right | same |
| 13 | SSB_Dash_Back | claude-move-v1 | 0.30 s | Action2 | back dash (hop) | `Motion` BackTilt |
| 14 | SSB_Dash_Front_Strike | claude-move-v1 | 0.30 s, Hit 0.20 | Action2 | front dash + Dash Strike | lunge pose |
| 15 | SSB_Block_Hold | claude-move-v1 | 0.60 s, **loops** | Action | while blocking (upper body, walking still allowed) | Stance block pose |
| 16 | SSB_Block_PerfectCounter | claude-move-v1 | 0.25 s, Hit 0.10 | Action2 | a perfect block lands | gap-4 blocker push pose |
| 17 | SSB_BreakFree_Burst | claude-move-v1 | 0.35 s | Action3 | Break Free / evasive | none |

**Checks:**
- Feet: every full-body clip ≤ 0.005 studs into the floor against a 1.45× toe proxy (for the real R15 foot).
- Timing: contact times match `Common.m1`, `Config.Dash` (0.22 s travel) and the flinch shapes / WakeImmunity.
- The details are in the notes next to each folder: M1 v3, Hit React v1, and `claude-move-v1/README.md`.

**Suggested yes line for Lead Dev or Owner to type in CRD's chat:** "Yes, upload the 17 Starshard animation clips on Claude's list to Lead Dev's account."

**Wiring (CRD):** one `AnimationLibrary` module with the 17 IDs. Load them on the character's `Animator` and play them from `CombatFx` / `Motion` instead of the procedural poses, behind one flag (`Config.Feel.UseAnimations`, default off) so Lead Dev can A/B them. Hit-stop pauses tracks with `AdjustSpeed(0)`. Heroes with a pace other than 1 play at `1/pace`.


## Claude addition (2026-10-25, 6:08 AM local): 4 more clips (21 total)
- `claude-m1-v3.2/SSB_M1_4_Finisher.rbxmx`: the R435 toe fix, second pass. Upload it as a NEW asset and keep v3.1 119088272875640 as the fallback.
- `claude-react-v2/SSB_React_GuardBreak.rbxmx` (1.00 s), `SSB_React_Light_Front.rbxmx` (0.27 s), `SSB_React_Knockback_Air.rbxmx` (0.50 s, looped).
- All are original, Off Sale, 0 Robux. Each one still needs Lead Dev's or Owner's typed yes in CRD's chat.
