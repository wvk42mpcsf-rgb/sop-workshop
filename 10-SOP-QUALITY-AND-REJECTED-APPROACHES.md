# Game quality requirements

Dated context: November 14 recovery handoff, curated November 15. Not a current defect census or permission to act. Current v1157 source/state and the latest owner decisions take precedence. Historical completion statements remain dated; no new native gameplay or all-angle avatar clearance was obtained by collecting this material. See the current handoff for v1154-v1157 changes and the 52-item roster for the current saved pool.

# 3. Quality target and working method

## What 'feels good' needs to mean here

For an item to pass, its intention should be clear before the user clicks, its motion should explain what it is doing, the server's actual action should match the visible hit/miss, and the opponent should understand the counterplay. The player should be able to recover into movement and another decision without stuck poses or lingering effects. A beautiful standalone render is not enough.

Use this sequence for every action:

1. **Equip and aim:** correct grip, recognizable silhouette, readable target/range, no accidental obstruction of the character or touch controls.
2. **Anticipation:** a short intentional windup with a pose, shape, and sound that agree. No fake hit confirmation before authority confirms the hit.
3. **Release and travel:** correct origin, direction, speed, arc, rotation, and attachment. A projectile should not look unrelated to the held object.
4. **Contact or miss:** directionally meaningful impact, clear block/protection response, responsive but proportionate audio/camera feedback. Misses should not look like hits.
5. **Recovery and cleanup:** return to locomotion; stop loops, disconnect update callbacks, remove temporary instances, and respect death, unequip, round end, interruption, and time effects.

## Art production standard

Blender-first means authored modeling, rigging, UV/material, animation, and suitable effect assets where those improve quality. It does not mean every Blender simulation or shader will import directly into Roblox. Plan the supported runtime representation: mesh, texture, rig/animation, particles, beams, trails, and sound. Preserve the source asset and compare the imported result under gameplay lighting.

Use the blessing-avatar production method as a style reference: chunky readable forms, deliberate proportions, coherent colors/materials, and no placeholder geometry claimed as final. Do not replace original art merely because a simpler reconstruction is easier to script. Preserve rig names, pivots, attachment contracts, grips, textures, silhouette, and identity unless an explicitly approved repair requires a change.

## Working expectations

- Inspect the actual rendered result and motion, not just code or a single flattering angle.
- Fix causes and ownership conflicts rather than stacking universal centering scripts or global overrides.
- Keep review batches small and reversible. Preserve untouched originals and state which candidate is being compared.
- Do not make the owner discover each clipping issue, mismatch, or missing test one at a time.
- Be direct about limits. 'Compiled', 'source-tested', 'rendered in a mock', 'played in Roblox', and 'owner-approved' must remain distinct.
- Do not re-pitch explicitly rejected layouts, weaker animations, or frozen proposals without a new request.
- Quality over quantity applies to item count, visual effects, menus, and new features.

