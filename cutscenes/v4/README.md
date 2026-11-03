# Cutscenes v4 (stylized, TOS-safe)

Repo copies of the v4 cutscene modules as published to SOP Test v648 (private). Numeric asset IDs are redacted to 0 here; the place
holds the real ones. Nothing new was uploaded for v4: every scene is built from Roblox UI primitives (Frames, UICorner, UIStroke,
UIGradient, TextLabels) plus sprites that were already approved, tinted at runtime.

- `scripts/Neo.lua`: the shared 2D engine + the reveal screen (v4: ring/dot/gradient primitives, camera-scaled w/h, audio cues that
  re-cut an approved track to new beats, an opaque night-blue reveal backdrop).
- `scripts/<Blessing>.lua`: one scene each. `build(N)` makes the elements once, `frame(N, t)` sets them as a pure function of time.
- `tools/harness.luau` + `tools/render4.py`: run a scene offline (lune) and render its frames in Python for storyboards and reviews.
- `tools/apply4.luau`: replaces only the listed SOPBlessingCutscenes modules in a place file (parks the old copies in ServerStorage).
- `LEARNING.md`: what each review pass found and fixed.
