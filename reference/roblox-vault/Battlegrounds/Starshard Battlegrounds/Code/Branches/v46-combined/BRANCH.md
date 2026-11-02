# codex/v46-combined: TEMP integration branch (local only)

- **Head** `5578926bb2b977ae0ef5f19171e3a458ecfe01e2`, based on `8325517` (v44-feel-v40, ShakeEnder 3). Worktree `/workspace/roblox/starshard-v46comb`.
- **Merges (no-ff, in order, no conflicts):**
  1. 6dab8d0 surge-reworks (4004e6a)
  2. 6c7373b surge-cinematics (1edf5f9)
  3. 4eb3b37 dummy-snapback (80c4bed)
  4. 3ef78d3 animation-library (40a2061)
  5. 64a3489 anim-ids (8c7b6cb)
  6. 5578926 hero-looks-v3b (e0fb3bf)
- **check.sh: ALL GREEN**, 812 unit / 252 scenarios ([[check-5578926.log]]).
- **Build** (new file): `/workspace/builds/starshard-battlegrounds-v46-combined-5578926.rbxlx`, 2,044,131 bytes, sha256 `10ece6f29ade6cd08e0988ada383c0e1ce971fd8f434f47472df5d6a4e288e3e`. Flags OFF as shipped: SurgeCinematics.Enabled false, AnimationLibrary.Enabled false. M1Anim is unchanged.
- **No bisect was needed.** No branch broke the build, check.sh or the playtest console.
- **Size note (expected, not a bug):** the hero-looks-v3b solo build is about 3.98 MB because it still maps `StudioAnims/M1v3`: 6 KeyframeSequences and 2,068 Poses from `assets/animations/m1-v3`. The base dropped that mapping in e203020 ("v39h … drop Studio review set"), and the merge correctly kept the drop. Nothing in src references StudioAnims; only a comment does (Config.luau:820).
- Not merged into master. Not pushed. No publish, no place update, no Robux.

## TEMP playtest (Dev-PC, my own new Studio instance each run, no save, plugin removed after)
TEMP places live in `/workspace/launch/v46/`. Each is the combined code plus a Studio-only harness (gated on RunService:IsStudio() and a preboot attribute). Cinematics and AnimationLibrary are ON **only inside the TEMP place**.

| Run (local) | TEMP place sha256 | Devices | Console | Result |
|---|---|---|---|---|
| comb1 07:18–07:31 (pid 28380) | r1 `1e4e5cee…2d15f93` | desktop, iPhone SE 568×320, A06 800×360; normal + Low/RM | client 0 / server 0 on all 3 | picker, fights, surge, R15 rigs OK. Snap test and R15 close-up shots invalid (harness) |
| comb2 07:31–07:38 (pid 33308) | r2 `08ac1e00…552370212` | desktop, A06; normal + Low/RM | 0 / 0 | rework fights with hits measured. Natural snap-back seen |
| comb3 07:40–07:42 (pid 41672) | r3 `ec8db1f4…5c89e3b` | desktop, A06 | 0 / 0 | snap invalid (Skill1 missed) |
| comb4 07:43–07:45 (pid 37612) | r4 `7921ec6d…051dc11` | desktop, A06 | 0 / 0 | **snap PASS** on A06 attempt 2. The other 3 attempts were invalid (dummy not hurt) |
| comb5 07:49–07:51 (pid 39604) | r5 `9faa8169…c8396ff` | desktop, A06 | 0 / 0 | R15 looks: own-fighter close-ups and the lineup |

### What was tested
- **Picker:**
  - Opened in 268 ms (desktop), 311 ms (SE) and 0 ms (A06). All 15 previews were cycled on desktop; 3 on the phones.
  - Worst preview: 238 ms on the first desktop cycle, then 54 ms; 37 ms under Low/RM. CLEANUP OK on every device (21/21 gear, 1 stage model).
  - 60 fps everywhere. p95 ≤ 18.1 ms, max ≤ 20.4 ms.
- **Low + Reduced Motion:** tier=Low, rm=true on all 3 devices. Surge camera amp: 1 on desktop High, 0.5 on phone Low, **0 under Reduced Motion**. The NEONFX pieces still fire.
- **Reworked heroes, damage measured on the Standing Dummy (run 2, desktop + A06):**

| Hero | Landed | Did not land |
|---|---|---|
| Shieldwright | M1×4 (3/3/3/4), Skill1 −7, Skill2 −10 | Skill3 Rally Stance (a buff, no damage); surge finisher (dummy already knocked away) |
| Wild Claw | Skill1 −9, Skill2 −3/−3/−5, surge finisher −4/−4/−4/−7 | M1s |
| Stormanvil | Skill3 −10, surge −4/−4/−9 (A06: 3×−3.8) | M1s, Skill1, Skill2 |

  The misses are from scripted positioning and aim (the harness fires StarshardDevInput from a fixed spot). They are not proven game bugs, and they were not judged by feel.
- **Surge cinematics** played per hero (`CINE play perHero=true`) for all 3, normal and Low/RM, on desktop, SE and A06.
- **Dummy snap-back:**
  - **comb4 A06 attempt 2:** hurt to 87 by 4 M1s, knocked 49.6 studs off its pad by real knockback, then healed to 100 and back within 0.01 studs after 3.9 s. **PASS.**
  - Natural snap-backs during the fights:
    - run 2 desktop: Shield 70 hp, 49.2 off pad → 100 hp, 0.0
    - run 2 Low/RM: 90 / 47.8 → 100 / 0.0
    - run 2: Claw 81 / 9.6 → Storm-start 100 / 0.0
    - run 1 showed the same pattern
  - The other scripted snap attempts (comb1, comb2, comb3, comb4 desktop, and A06 attempt 1) were **invalid tests**: the scripted hits missed and the dummy stayed at 100 hp. A full-health dummy never heals, so it never snaps back. That is by design: the heal runs only when hp < max and 4 s have passed with no hit.
- **Hero looks on R15:**
  - Server rig check, all 15 heroes, R15 and R6: every gear piece made and welded, neon within cap, LINEUP bad=0.
  - Fighters spawned as R15 with full gear (run 1: all 15; run 5: Shield 29/1, Claw 22/2, Storm 26/2).
  - Run 5 close-ups: own fighter front + 3/4 on desktop and A06; lineup and 3 lineup close-ups on desktop.
  - The run 1 close-ups and lineup shots were invalid. The game camera overrode the scripted camera, and StreamingEnabled hid the far lineup. Run 5 fixed both: the camera is held by a render-step binding, and the player stands at the lineup.
- **Settings** panel opened and closed on desktop (run 1).

### Not tested
- Real phones (emulation only).
- Multiplayer or real latency.
- R6 in-play fights (rig check only).
- Settings on the phones.
- How the moves and Surge *feel*, and the 7 feel sounds.
- The M1Anim Finisher v3.2 swap (not made).
- AnimationLibrary hooks 3/4/5 and KnockbackAir (not wired).
- The reveal shake is still clamped to 0.6.
- iPhone SE was covered in run 1 only.

Shots: [[Screenshots/v46-combined/index]] (197 shots; 0 account names, so no redactions). Raw evidence (logs, JPEGs): box `/workspace/launch/v46/raw/comb1..comb5`.
