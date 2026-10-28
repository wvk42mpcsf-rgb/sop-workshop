# roblox-dev/onboarding-r4

- 2026-10-24 6:10 PM local, Roblox Dev. Commit **056369c** = master 5c8a078 + onboarding-r3 4258b1f cherry-picked clean (TRAINING DUMMY label flips to the dummy's feet while the tutorial card would hide it on phones, with hysteresis; +1 spec).
- Why: onboarding-r3 was cut from master 0315007 (17 commits behind). The flip test reads the live card's AbsolutePosition/Size, so it follows master's tighter SE tutorial card with no code change.
- ./check.sh ALL GREEN: 713 tests, 231 scenarios. ff-ready on master. merge-tree clean vs readonly-notice-r2.
- Not merged. Needs a CRD phone-emulator look (SE 568x300 landscape, dummy step of the tutorial) and Lead Dev's or Owner's go. Supersedes roblox-dev/onboarding-r3 4258b1f (kept). No Studio, upload or publish.
