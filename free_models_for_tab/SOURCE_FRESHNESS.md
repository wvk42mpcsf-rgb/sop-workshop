# FOR TAB: dated source comparison

> Checked 2026-11-09. Optional evidence for the existing package reviews, not another step in the five-minute route. No upstream code or tests ran. No package is import-ready.

## What this answers

The [curve/hitbox review](CURVES_AND_HITBOX_REVIEW.md) asks for an up-to-date upstream comparison before a trial. The 17 files below still match their recorded pins on the upstream default branches. These particular source findings have not been superseded by changed text. That does not reproduce their runtime consequences or prove the original interpretations correct.

| Repository and history source | Recorded pin | Observed head | Files compared, all identical |
| --- | --- | --- | --- |
| [ShapecastHitbox](https://github.com/teamswordphin/ShapecastHitbox/commits/master) | `ac5c0e0` | `ac5c0e0`, 2025-08-12 | `src/Hitbox.luau`; `src/Solvers/Blockcast.luau`, `Bone.luau`; `src/Visualizers/init.luau`, `Raycast.luau`, `Blockcast.luau`, `Spherecast.luau` |
| [BezierPath](https://github.com/omrezkeypie/BezierPath/commits/main) | `74ad736` | `74ad736`, 2025-07-05 | `src/init.luau` |
| [ZonePlus](https://github.com/1ForeverHD/ZonePlus/commits/main) | `3bb4bdb` | `3bb4bdb`, 2024-02-02 | `src/Zone/init.lua`, `src/Zone/Janitor.lua`, `src/Zone/Signal.lua` |
| [ObjectCache](https://github.com/Pyseph/ObjectCache/commits/main) | `5775fc7` | `5775fc7`, 2025-03-19 | `src/init.luau` |
| [PartCache](https://github.com/cg955gtr/PartCache/commits/master) | `c0e2332` | `c0e2332`, 2026-06-13 | `src/init.luau` |
| [ragdoll-system](https://github.com/LeoStormer/ragdoll-system/commits/master) | `2c58553` | `2c58553`, 2026-07-19 | `wally.toml`, `wally.lock` |
| [RbxUtil](https://github.com/Sleitnick/RbxUtil/commits/main) | Signal `c6bf817`; Trove `d796d91` | `31f9120`, 2026-07-27 | `modules/signal/init.luau`, `modules/trove/init.luau` |

Full pins and existing findings remain in [the curve/hitbox review](CURVES_AND_HITBOX_REVIEW.md) and [dependency/zone review](DEPENDENCIES_AND_ZONES.md). RbxUtil's current README still lists Signal 2.0.3 and Trove 1.8.0. Repository movement around those modules does not mean their contents changed. Conversely, a repository's metadata update time is not a file-change date.

## ZonePlus Janitor: narrower history, not completed ancestry

The [file history](https://github.com/1ForeverHD/ZonePlus/commits/main/src/Zone/Janitor.lua) shows an introduction commit `ea40c89`, 2021-08-26, titled "Converted to new Spatial Query API and replaced Maid with Janitor". Its file content matches the pinned and current copies. This establishes a dated copy in ZonePlus, not the exact upstream revision from which it came.

The bundled header credits Validark, pobammer, OverHash and Elttob. The copy differs from the inspected upstream tags `v1.13.8`, `v1.13.9`, `v1.13.11` through `v1.13.16`, `v1.14.0`, current Janitor source, and the inspected OverHash, Knit and TopbarPlus copies. These are sampled comparisons, not an exhaustive tag or history search. Similar headers and convenience methods do not establish exact authorship of each change.

[Janitor's current MIT license](https://github.com/howmanysmall/Janitor) names Validark / howmanysmall; ZonePlus's top-level MIT license names Ben Horton. Current license labels do not alone settle the terms and required notices of an unidentified historical modified copy. Exact pre-import lineage and applicable historical notices remain open. ZonePlus stays a review-only pointer, outside the shipped ZIP. This pass grants no redistribution clearance and supplies no replacement dependency.

## Recheck and limits

Fetch each named file at its full recorded pin and the upstream default branch; compare the returned content, then inspect file history if it differs. This pass hashed the decoded text returned by the same file-reading route for each side. It checks content equality through that route, not raw archive identity, package-release equivalence, whole-repository equivalence, safety, compatibility or current SOP behavior. Upstream may change after this date.

No current game file was selected or tested. Existing package-specific setup, rights, lifetime and runtime questions remain. Return to the relevant existing review rather than adopting a package because its text is unchanged.
