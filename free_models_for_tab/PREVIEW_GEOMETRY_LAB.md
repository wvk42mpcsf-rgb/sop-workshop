# FOR TAB: a preview that agrees with the shot

**Original synthetic learning lab, November 8-9, 2026. Not an SOP fix, imported projectile framework, selected art style, or engine test.**

A smooth drop-aware line can still be wrong. First match the item's actual motion and collision contract. Then choose how to draw it. More segments cannot repair a wrong model, wrong launch origin, wrong clock, or wrong blocker rule.

This continues [Aiming contract](AIMING_CONTRACT.md) and the [one-item truth sheet](ONE_ITEM_TRUTH_SHEET.md). It supports the requested continuous world-space line, freely aimed in 3D, with drop where the item has drop. It does not add aim assist or force aim to screen center.

## The useful surprise: curved does not have to mean approximate

For **constant acceleration only**, a cubic Bezier can describe the analytic path exactly before rendering tessellation. Its control points are derived, not adjusted until the arc looks attractive.

Let origin be `o`, initial velocity `v`, constant acceleration `a`, and preview horizon `T > 0`. Use one consistent coordinate frame and time unit:

```text
p(t) = o + v*t + 0.5*a*t*t
P0 = o
P1 = o + v*T/3
P2 = p(T) - (v + a*T)*T/3
P3 = p(T)
```

Substituting these points into the cubic Bezier polynomial gives `B(u) = p(T*u)` for `0 <= u <= 1`. This is an original algebraic derivation, checked by the lab below. Finite sampled agreement is a check of the implementation, not a proof for every input or a Roblox validation.

Roblox's official [Beam API](https://create.roblox.com/docs/reference/engine/classes/Beam.md) and [Beams guide](https://create.roblox.com/docs/effects/beams) specify four cubic control points: the first attachment position, its positive-X handle, the second attachment's negative-X handle, and the second attachment position. That makes the representation relevant, but it does not establish that the current item uses constant acceleration.

### Mapping the math to a possible Beam study

| Derived quantity | Documented Beam meaning | Check before a production proposal |
| --- | --- | --- |
| `P0`, `P3` | Attachment endpoint positions | World positions must match the actual launch and horizon. |
| `P1-P0`, `P3-P2` | Endpoint positive-X directions and curve lengths | Use world-space directions consistently; a parent's rotation must not silently rotate a supposedly world-space vector again. |
| Control handle lengths | `CurveSize0`, `CurveSize1` | The derivation uses magnitudes and corresponding positive-X directions. The second control point is subtracted from the end attachment. |
| Zero-length handle | Direction is mathematically undefined | Do not normalize zero. A zero curve length makes that handle orientation irrelevant to its control-point position. |
| Smooth cubic | Beam is rendered as straight segments | Inspect the final ribbon and segmentation, not only the mathematical centerline. |

A Beam is described by Roblox as a 2D projection **in 3D space**. This is a ribbon-rendering property, not a reason to replace a world-space preview with a 2D screen crosshair. `FaceCamera` changes its facing/visibility, not the trajectory equation. Width, depth, occlusion and readability still require real pixels in the game.

## Run the original offline lab after reviewing it

- [Python source](preview_geometry_lab.py): standard library, deterministic synthetic fixtures, no network, no game imports, no file writes.
- [Recorded output](PREVIEW_GEOMETRY_RESULT.json): generated from that source with Python, updated November 9, 2026.
- Command: `python3 preview_geometry_lab.py`

No upstream game code was executed. These are arbitrary, unitless teaching values, not recommended SOP values. The fixture is y-up; do not transfer its signs to another game's coordinate convention.

| Synthetic observation | Recorded result | Lesson, not a diagnosis |
| --- | --- | --- |
| 24 random 3D constant-acceleration fixtures, 41 sample times each | 984 comparisons; maximum sampled error below `1.5e-14` | Derived cubic controls agree with the analytic polynomial within floating-point error for these fixtures. |
| Same origin, velocity, acceleration and duration, analytic endpoint | `(16, 4, 6)` | This is the selected mathematical contract for this fixture only. |
| Explicit Euler, 4 steps | `(16, 9, 6)` | Matching gravity alone does not match the integration rule. |
| Semi-implicit Euler, 4 steps | `(16, -1, 6)` | Updating velocity before position changes the result. Neither method is asserted to be SOP's method. |
| Explicit Euler, 16 steps | `(16, 5.25, 6)` | Smaller steps reduce this example's integration error; they do not establish engine equivalence. |
| Equal-time chords, 4 / 8 / 16 segments | Max midpoint deviations `0.3125 / 0.078125 / 0.01953125` | Doubling equal-time segments quarters this parabola's midpoint deviation. This is not a claim about the engine's internal sampling. |
| Evaluate at `2.1` instead of `2` | Point differs by about `1.2052` units | A correct curve with a wrong clock can still promise the wrong point. |

The chord result follows from this constant-acceleration polynomial: midpoint deviation magnitude is `|a|*dt^2/8`. That bounds the interpolation error over each equal-time interval for this model. It does not bound collision error in arbitrary scene geometry.

## A small chord error can change the yes/no collision answer

The earlier bound is a position error, not a collision guarantee. Two original inert counterexamples make that distinction inspectable. They use a **point** moving on `p(t)=(t,t*t)` for `0 <= t <= 1`, in an arbitrary unitless 2D plane. This is a teaching slice, not a proposed item, projectile radius, obstacle layout or engine query. The same reasoning matters in 3D, but no 3D scene was tested here.

The single endpoint chord is `(t,t)`. At `t=0.5`, the curve is `(0.5,0.25)` while the chord is `(0.5,0.5)`. Put one small closed box near each point:

| Fictional closed box | Exact point-curve intersection | One endpoint chord | Two equal-time chords | Four equal-time chords |
| --- | --- | --- | --- | --- |
| Lower `(0.47,0.22)`, upper `(0.53,0.28)` | Hit | Miss | Hit | Hit |
| Lower `(0.47,0.47)`, upper `(0.53,0.53)` | Miss | Hit | Miss | Miss |

For this special monotone parabola, exact contact can be checked without time stepping: intersect `[0,1]`, the box's x interval and the square-root image of its nonnegative y interval. The original helper uses a separate closed line/box interval check for each chord. The recorded output contains both boxes and every result. Parallel-axis and closed-boundary checks support that small authored line helper; they are not a general collision-library audit.

**What this disproves:** coarse chords can both miss a true curved-path contact and invent a contact the curve never makes. A prettier cubic does not fix a collision path that still tests a different line. The two/four-chord agreement here is specific to these boxes; it does not establish a safe segment count for arbitrary geometry or a current Roblox implementation.

For the constant-acceleration model above, the maximum deviation over an equal-time chord interval is `|a|*dt*dt/8`. Turning that into an engineering tolerance requires the selected item's actual shape, query semantics, obstacle scale, speed, stepping rule and acceptable error. Without clearance from the boundary, a small positional bound alone does not determine hit versus miss. Do not pick a segment count from this example, grow a hitbox to hide the gap or change gameplay-critical cover.

**Later bounded use:** if a chosen item's preview and analytic path agree but a near-edge result differs, compare the actual tested path/volume with that same motion model before changing gravity, range or appearance. The right output can be 'collision representation still unknown'. No engine queries, runtime performance, finite-radius sweeps, moving targets, moving cover, contact normals or earliest time of impact were verified in this lab.

## Read a real source without copying its model into SOP

Pinned Teeworlds [gamecore.h](https://github.com/teeworlds/teeworlds/blob/5d682733e482950f686663c129adc4b751c8d790/src/game/gamecore.h), commit `5d682733e482950f686663c129adc4b751c8d790`, defines `CalcPos` using time multiplied by speed and a vertical curvature term proportional to that scaled time squared. The [server projectile](https://github.com/teeworlds/teeworlds/blob/5d682733e482950f686663c129adc4b751c8d790/src/game/server/entities/projectile.cpp) chooses weapon-dependent tuning, computes positions, and checks motion against the world and characters.

The source lesson is to trace **both the position function and its callers**. A function named `Velocity` or `Curvature` is not automatically a Roblox velocity or gravity value. A shared-looking equation does not imply shared units, coordinate signs, time origin, collision sweep, target policy, or network representation. This lab does not reproduce Teeworlds' projectile simulation.

See [Displacement and decisions](LESSON_DISPLACEMENT_AND_DECISIONS.md) for the separate force/health/feedback trace. Teeworlds is a source study, not a replacement framework. No source/media copies are included here; retain upstream [license and data exceptions](https://github.com/teeworlds/teeworlds/blob/5d682733e482950f686663c129adc4b751c8d790/license.txt) for any later reuse review.

## When this derived curve is the wrong preview

- **Hitscan or intentionally straight item:** represent its real line/range, not a decorative drop arc.
- **Drag, homing, bounces, changing acceleration or custom stepping:** this single constant-acceleration cubic is not that simulation. Match the actual rule or use a clearly limited forecast.
- **Collision truncates the flight:** a full unblocked parabola can overpromise reach. Trace the item's actual filtering and blocker policy before selecting a displayed endpoint. A thin chord and a finite-size projectile can disagree near obstacles.
- **Muzzle and aim ray differ:** an unobstructed camera line does not prove an unobstructed launch path. Check both under the existing aiming contract, without changing the intended free-aim controls.
- **Latency or moving targets:** this is a path forecast, not a guaranteed future hit. Do not draw a confirmed-hit cue from a prediction.
- **Weak visibility:** more segments or `FaceCamera` do not solve an unreadable width, obstructed endpoint, misleading fade or overloaded scene.

## One bounded comparison for Tab, once an item is chosen

No current item was selected or tested for this lab. Fill one truth sheet before proposing any game change:

1. Identify the actual position/collision rule and its launch frame, time origin, units and horizon. Mark every unresolved term as unknown.
2. Capture the current preview and authoritative shot for the same attempt. Compare the launch point, intermediate path, first blocker and final consequence separately.
3. Find the first difference. If the centerlines agree but the rendered line looks wrong, test representation/readability rather than changing shot physics. If the equations disagree, do not polish the wrong curve.
4. Propose one small experiment, including the observation that would disprove it. Preserve current data, odds, round/pillar logic and HUD boundaries. No-change is a valid outcome.

**Acceptance is agreement with the selected item's actual contract plus readable world-space presentation.** It is not 'the curve looks smooth', a passing offline assertion, or copying this fixture's numbers.
