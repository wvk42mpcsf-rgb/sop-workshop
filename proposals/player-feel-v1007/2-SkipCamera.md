# Optional elimination-camera Skip control (proposal, not installed)

Small whole-experience improvement: a player can leave the 1.5-3 second elimination camera early rather than wait. It does not change who hit them, rewards, camera paths, replay data, physics or round timing. It does not open Spectate automatically. This is player-control polish, not a larger gameplay feature or a retention claim.

## Review and prepare
Base: pinned published SOP build 1011, pulled Nov 10 ~9:44 PM ET, md5 4eb8b1f26578a0b2e0db146914597c46. KillCam Source is also identical to build 1007.

Package includes complete candidate Source for `StarterPlayer/StarterPlayerScripts/KillCam.lua`, readable `change.patch`, SHA256 manifest, guarded `prepare.py`, and mocked tests. No new module is required. Existing ShopStyle and DeviceProfile are read only, not edited.

Run `python prepare.py CURRENT_EXTRACTED_TREE NEW_OUTPUT_FOLDER` to validate the base and candidate hashes, then copy the candidate Source into a new folder for review. It refuses a mismatched Source and an existing output folder. It does not open, change, install or publish a place.

Opt-in after owner review in a private Studio test copy: the candidate KillCam LocalScript's boolean attribute `KillCamSkippable=true`. Absent/false means no visible control or working skip shortcut. Missing ShopStyle leaves the old camera behavior. Existing elimination banner/attribution/Reduced Motion/Show Kill Cam behavior is unchanged. Restore original Source to roll back; toggle the attribute off to hide the control immediately.

## Exact interaction
- Only while the existing camera is active AND its banner is visible: click/tap the 176x44 screen-pixel gold Skip button, press E, or press gamepad B.
- Skip calls the existing `stopCam(true)` and `hideBanner()` paths. It adds no RenderStep binding or camera writer.
- Processed keyboard/gamepad input and focused text fields are ignored. No focus is stolen from a menu or gamepad selection. A banner-only mode (Reduced Motion / Show Kill Cam off) gains no skip control.
- The button sits above the existing bottom-center banner with a 10px gap. It does not move with the banner's opening scale animation. DeviceProfile changes update its position/hint. Touch target does not shrink with the banner's HUD scale.
- Actual shared ShopStyle.cardFace gold gradient, shared FONT/WHITE/INK, 3px border, gloss and outlined text. No Shop changes, image/audio uploads, saved settings, server calls or player-data writes.

## Evidence and limits
14 mocked cases execute the candidate's actual skip-control block (not a rewritten test-only copy): opt-in/off, active/hidden gating, E/B/touch, processed input, typing, unrelated keys, hint changes, ShopStyle call and missing-style fallback. The complete candidate Source compiles. Positive preparation and negative drift/existing-output checks pass.

Run `lune run tests/test_skip.luau` from this folder. These checks do NOT run the original camera, Roblox input dispatch, gamepad focus, real GUI layout or multi-script handoff. The included layout image is an illustrative mock with a fallback font, not a Roblox screenshot or visual approval.

Required before adoption: owner visual/behavior review; real-client desktop/touch/gamepad tests during player and bot knockoffs/self-fall; typing/menu input; Reduced Motion and Show Kill Cam off; long name and blessing text; small landscape screen, UI Size changes, Spectate handoff, camera target leaving and next-round interruption. Check original camera subject restoration after skip. Do not publish from mock-test results.
