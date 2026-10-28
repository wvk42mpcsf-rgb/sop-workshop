# v44 clean captures (TEMP place, overlays OFF, tutorial OFF)

- Run `cap`, 2026-10-25 12:00–12:04 AM local, Dev-PC Studio, TEMP place `starshard-v44-tmp-cap-d4d6b3c.rbxlx` (sha256 30597eae0196081ffc84f7de221a82dc89a6a6e32ff8eeeb42d4f8279abdd24c), RUN-VERDICT VALID. clientErrors 0 and serverErrors 0 on every device.
- Tutorial OFF: there is a TEMP-only `V44NoTutorial` seam in Onboarding.start. Every device logged `TUTORIAL-OFF` and `tutorialOff=true onboardingGui=false`. Dev overlays are OFF.
- Devices (Studio device emulation):
  - **PC** game view 2972x935.
  - **iPhone SE** 568x320.
  - **Galaxy A06**: screen 706x339. Crops are the screen inside the bezel, including the left camera-cutout safe area. The game's own `ViewportSize` reported **612x318**; this mismatch is unexplained.
- Coverage:
  - PC: 5 heroes in the picker and in a fight (Shield, Ember, Stone, Prism, Tenfold).
  - SE and A06: 3 heroes (Shield, Ember, Stone).
  - 18-frame motion series: PC Shield/Ember/Stone, SE and A06 Shield/Ember.
- Cropping: `crop.py`, with boxes in `crop-boxes.json`.
  - PC: inside the blue viewport border. `desktop_fight_Prism` and `desktop_fight_Tenfold` had no border detected, so they reuse the previous PC box.
  - Phone picker shots: re-cropped with the device's common box, because auto-detect latched onto picker UI.
- **Not provable here:** touch input (all input was scripted) and real-phone FPS (Studio emulation on a PC). These are emulator frames, not phone screenshots.
- Raw shots (3456x1408): `/workspace/launch/v44/runs/cap/shots/`. Rows: `/workspace/launch/v44/rows/cap.rows.txt`.
