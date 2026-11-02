# v44 TEMP runs: rows, hashes, verdicts (Codex Roblox Developer, 2026-10-25 local)

Every run uses its own TEMP place on Dev-PC Studio, opened as my own new instance. The driver writes the LNCH P/S/C load markers and gives RUN-VERDICT INVALID if any marker is missing. It shuts down only the Studio process tree it started and then removes the plugin. Raw rows are `<run>.rows.txt` in this folder; INDEX.txt has the lnch sha256 prefix, row count, verdict and END line. Full logs and screenshots are in `/workspace/launch/v44/runs/<run>/`. Places are built from d4d6b3c (v42-combined) plus the generated blink Net. Flags are OFF in saved source; TEMP probes flip them only at runtime.

| Run | TEMP place | sha256 | Verdict | END |
|---|---|---|---|---|
| r472-off-1 | starshard-v44-tmp-r472-off-d4d6b3c.rbxlx | 1f386652954c3eeca6e34dd480c50ec1da448b4a1df4d5e44901c1f9f83f72a7 | VALID | END ok serverErrors=20 (expected, no atomic) |
| r472-on-1 | starshard-v44-tmp-r472-on-d4d6b3c.rbxlx | db0a9ba0ecb80ee77d0c993b3961fd1ad489f1d4e6e5b710ce8d1c3f9995a214 | VALID | END ok serverErrors=0 |
| r472s3 | starshard-v44-tmp-r472s3-on-d4d6b3c.rbxlx | 01b5244d131d14945a4e51886307fd20395012e51658801d11646210fa40f3b5 | VALID | END ok serverErrors=0 |
| r472s3b | starshard-v44-tmp-r472s3b-on-d4d6b3c.rbxlx | f02bf872225691adf8ff70bdd43767b4c73073675cc6e77d1e6de16dea7486a3 | VALID | END ok serverErrors=0 |
| r472s3c | starshard-v44-tmp-r472s3c-off-d4d6b3c.rbxlx (flags OFF) | 116ed8334667f1bce23186664b63b836bf342856a1a72f40c72d6e209dd98ecb | VALID | END ok serverErrors=0 |
| r473-T1 | …r473-T1-off-noinject-d4d6b3c | 31f84c9612632b456cdaaa64d353eea04d43ac7ae4a023956190b0be61c40fdb | VALID | PROBE-END |
| r473-T2 | …r473-T2-on-studio0-d4d6b3c | 7a8196f98df45de67c4bb57ccd14e9b5c043bb86255226b6580a531862565686 | VALID | PROBE-END |
| r473-T3 | …r473-T3-on-allowed-d4d6b3c | 7f9cb2e9be9227d1682489f8d7d2012f3af1ea8d49cf268eb17f2b4b2a1469e6 | VALID | PROBE-END |
| r473-T4 | …r473-T4-on-wrongplace-d4d6b3c | 9ce4b97fda2a0672f8806e1b1f5ef9ae0a3f289d034b852ec66eb3d3de7505c4 | VALID | PROBE-END |
| r473-T5 | …r473-T5-on-wronggame-d4d6b3c | 306523258774c4ffb4dead4d1225f5ab0b0ab3d9bce0f978e74f634e78ea2db0 | VALID | PROBE-END |
| sndb | starshard-v44-tmp-sndb-8ee0e70.rbxlx | 69fbbafc64a6368d1cc87c1968d402756c385489a3a38af963d2a88fe35641f9 | VALID | SND-END complete primaryPass=7 |
| r444d | starshard-v44-tmp-r444d-5a2e317.rbxlx | 0150a2eec913b79c49372bb7c7128aed57957bda38533df464fe51f406cc2a00 | VALID | R444-END fails2 (H9 probe bug) |
| cap | starshard-v44-tmp-cap-d4d6b3c.rbxlx | 30597eae0196081ffc84f7de221a82dc89a6a6e32ff8eeeb42d4f8279abdd24c | VALID | CAP-END client 0 / server 0 errors |

## R472 atomic + AJU
- **OFF:** malformed SetBlock and UseMove tails reach the handler, causing 20 "buffer access out of bounds" server errors. That is expected without atomic. AJU released 0.
- **ON:** atomicLoaded. Cut and unknown-tag packets are dropped (handlerCalls 0), and serverErrors are 0.
  - AJU: maxReleased 12/14, restoreMismatches 0/15, releasedAfter 0, socketsUnchanged.
  - Fall and recovery on the client: tilt 74–109°, 8–12 physics frames, recovered=true, final state Running.
  - Overlap and FlagFlip rows OK. FPS 15 per client (2 clients plus a server on one PC).
- **KO by damage:** 12/14 released. restoreMismatches is 15/15, which is expected because the character dies and is not restored.
- **KO into the void: 0 released.** The rig falls below FallenPartsDestroyHeight -60 (the KillHeight), so Roblox destroys the parts (partsAtRagdoll 0, rootMinY -59.7) before any ragdoll joint could be released. There is nothing left to release. This is engine behavior, not an AJU failure.
- Client errors in both runs are CoreGui/ChatScript only (Studio local-test noise), with 0 game errors.

## Skill3 (Shield Rally Stance)
- **12:59 AM 2026-10-25 update: PROVEN in a real hit (r472s3c, below).** The bullets right after this one are the earlier (r472s3/s3b) history.
- (earlier) **The counter is not proven in a hit.**
- r472s3 and r472s3b trace both fighters every Heartbeat. Rally Stance applies `Counter` for 1.50 s with value 9 on the server, every time.
- But B's M1 fired directly from the trace rows dealt **0 damage at 3.5 and at 4.5 studs, including the control rows with no stance**.
- The same M1 hits for 13 when it is driven by the normal `row()` harness (M1x4 rows). Skill4-pre also hits for 13 and releases 12/14.
- So the 0 hits are a harness problem in the direct-fire trace rows, most likely aim or camera, or order (unconfirmed). Neither the counter nor the distance is the cause.
- Next step if wanted: drive the counter row through `row()`/`move()` with the attacker facing set, one more TEMP run of about 2 min.

## R473 boot gate
| Case | Result |
|---|---|
| T1 (OFF) | Boots |
| T2 (ON, Studio IDs 0/0) | Denied |
| T3 (ON, injected real place and game IDs) | Boots with ownerCredit |
| T4 (wrong place) | Denied |
| T5 (wrong game) | Denied |

- Sole game server entrypoint: `ServerScriptService.Server.Main`.
- In Studio the real PlaceId and GameId read 0. That is why T3 injects them. The live GameId path can't be observed without publishing, which was not done.

## Sounds (Feel v40, sndb)
- Recorded only load, play, length and ownership. I make no claim about how anything sounds.
- All 7 load and play; none failed and none is moderated.

| Role | id | Length (s) |
|---|---|---|
| Parry | 9119747138 | 1.323 |
| BlockThud | 9113516030 | 0.423 |
| Uppercut | 9113530386 | 1.536 |
| GuardBreak | 9119913393 | 2.656 |
| Ragdoll | 9113524242 | 1.995 |
| BreakFree | 9114314399 | 3.829 |
| Surge | 9125973433 | 1.760 |

- All are ProSoundEffects (creator 7462895450), publicDomain=true, forSale=false, so they're free.

## R444 (r444d)
- 76 PASS and 2 FAIL. Both FAILs are H9, OFF and ON. That probe uses an exact float compare (newSpeed 0.900), and the behavior is correct.
- The discriminating rows are H2c (zero-speed replay), H2d (replay at the observed speed 0) and H6 (real overlap):
  - OFF leaves expirySpeed stuck at 0.
  - ON restores 1.25, releasing after about 0.133 s, or about 0.235 s for H6.
- H2a, the M1Anim-style product replay path, is identical OFF and ON. So R444 is a defensive candidate and stays OFF.
- FPS 58, game errors 0.
- r444c was an earlier build with a wrong `Config.M1Anim` path. It was fixed to `Config.Feel.M1Anim` and rebuilt as r444d. r444c's one SERVER-LOADED miss was a one-off flake.

### Skill3 counter through the normal row path: r472s3c (2026-10-25, 12:56–12:59 AM local)
- **Place:** TEMP `starshard-v44-tmp-r472s3c-off-d4d6b3c.rbxlx`, sha256 `116ed8334667f1bce23186664b63b836bf342856a1a72f40c72d6e209dd98ecb`. Built from d4d6b3c with **NetAtomic and AjuRagdoll OFF** (BOOT row confirms both false). Kit `V44Kit-s3c.server.luau` and `build-kit-s3c.sh` are in this folder.
- **Method:** the same path as the passing M1 rows. `place(att, vic)` puts the attacker at ORIGIN facing the victim, 4.5 studs apart, and the swing goes through `move(att,"M1x4")` (client `dev:Fire("M1")` x4, 0.42 s apart). In counter rows, the victim fires Skill3 first, then `move()` starts 0.2 s later. A Heartbeat watcher logs each fighter's hp, move, Counter and stun on every change.
- **Driver:** Studio pid 22548 (my own instance). All load markers were present: P EDIT-LOADED, P SERVER-LOADED, S KIT-LOADED, C KIT-LOADED x2, P CLIENT-LOADED x2, S BOOT, S END, P ALLDONE. RUN-VERDICT VALID. `END reason=ok serverErrors=0`, CLIENT-ENDS A=true B=true. The driver closed only its own Studio (no save) and removed the plugin. Pre-existing 20932, 26828, 27860, 35924 and player 8800 were untouched.
- **Rows (raw: `r472s3c.rows.txt`, 63 rows, sha256 001535c3…c7d423; lnch.txt sha256 22a8ad68c765aed1…61c6; zip sha256 0d782b9d…a0de6):**

| Row | Hits on victim | Victim dmg | Attacker hp delta | Read |
|---|---|---|---|---|
| M1x4/B>A-control | 4 | 13 | 0 | same as r472-on-1 / off-1 (13) |
| Skill3counter-1/B>A (A stance) | 2 | 6 | **-9** | M1 #1 countered |
| M1x4/A>B-control | 4 | 13 | 0 | control |
| Skill3counter-2/A>B (B stance) | 2 | 6 | **-9** | M1 #1 countered (other role) |
| Skill3counter-3/B>A repeat | 2 | 6 | **-9** | repeatable after cooldown |

- **Trace (counter-1):** at +0.04 s A is in RallyStance with Counter ON/v9. B's M1.1 starts at +0.27 s. At **+0.40 s A's Counter is consumed, A stays at hp 100, B drops 100→91 (-9) and B is stunned** (stun ends at +1.00 s, about 0.6 s). B's queued M1.2 and M1.3 then land on A (97, 94) because the counter is single-use and the stance window is spent. M1.4 does not connect. Counter-2 and counter-3 show the same numbers.
- **Verdict:** Rally Stance counters a real M1. The first hit inside the window is negated, and the attacker takes counterDamage 9 and a stun. Earlier 0-hit rows were a harness issue: in those rows the attacker was the second fighter placed and fired directly, not through `row()`/`move()`.
- **Client errors:** 1 per client. It is the Roblox `ChatScript:116 SetCore CoreGuiChatConnections` local-test noise, the same as in r472-off-1/on-1. There are 0 game errors.
- **Not tested:** counter vs Skill/Heavy moves, counter at the window's tail (>1.3 s), the stance holder's own animation/VFX look, real network latency, touch input.
