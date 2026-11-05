# SOP cumulative candidate v3
Prepared offline only. UNTESTED in Roblox. UNPUBLISHED. No asset uploads. This is melee reach tint plus a small item-confirmed +knockback pop, not the full item revamp.

Baseline: freshly downloaded at about 12:06 ET, 5 Nov 2026, place 124238640493920, v721. 40,310,185 bytes. Full baseline and candidate SHA256 in place_hashes.txt. The place itself is not bundled.

Exactly five replacement scripts: ItemHandler (s3.lua), AimCore (a1.lua), ItemClient (c_all.lua), ItemsV2Server (v2.lua), LabItemsServer (lab.lua). Patches use the exact dump-segment files in base/ as inputs. All 384 dump sources match the live place after trailing whitespace normalization.

Item scope: generic ItemHandler.push is quiet; pushItem confirms. Core-item direct local push calls confirm. ItemsV2Server and Lab.hit prefer pushItem with old push fallback. CombatItemsServer and LabItemsR4Server capture Lab.hit; MovementItemsServer calls Lab.hit twice. They therefore use the scoped path without changing those scripts. The all-place .push audit finds eight external blessing servers calling the generic export, not nine (the earlier count was wrong).

Conservative suppression, not origin propagation: all seven pcall(push,...) re-entry sites pass quiet=true. Cuckoo, Stopwatch and Gramophone delayed knocks produce NO pop for either item or blessing origin. Parry, hex, spin and call-forward re-entry produce NO pop, preserving original attribution and original first five arguments. No timing or original physics parameters changed. This deliberately under-covers these item effects rather than widening UI to blessings. The wider alternative is excluded from this bundle.

Offline checks: melee 12/0; pop/scoping 84/0; re-entry call extraction and baseline-argument comparison 40/0. Tests use stubs and extracted expressions, not a live Roblox server. Named delayed-item/blessing cases exercise the quiet confirmation gate; they do not simulate the whole clock lifecycle.

Place checks: 18,244 instances (17,031 distinct named paths), exactly five Source differences. Reflection comparison reads 646,052 property pairs; table values deep-compared, instance references normalized to paths, attributes and tag sets equal. 552,720 unavailable/default property reads are excluded, as is UniqueId (regenerated during deserialization). This is NOT a claim that every inaccessible/unknown serialized field was inspected. The construction script performs only five designated Source assignments on the deserialized baseline; no other property setter or reparenting exists. Binary serializer output is not stable across roundtrips, so byte equality is not claimed.

ServerStorage.KitRigs has 17 children in baseline and candidate. Locked sources unchanged. luau.compile across all 1,563 scripts: 51 errors in baseline, 51 candidate, identical sets. The earlier 12 was the same checker over the smaller 384-script dump subset.

Pop: fixed gold, +knockback only, no magnitude. LowDetailMode or DisableVisualEffects suppresses it; ReducedMotion removes rise. Runtime-only gaps: actual hits/protection/dodges, visual placement/readability, live pooling/high rates and actual deferred behavior have not been tested in Roblox. Existing portrait prototype is illustrative only and not part of this code review bundle.

Reproduce: lune 0.10.4. Put this bundle beside v721-fresh.rbxl, run t2.luau, t10.luau, t11.luau, inst2.luau, comp2.luau and pc.luau. Review files and patches before any future application.
