# Phoenix

| | |
|---|---|
| Rarity | **LEGENDARY** (1 % per roll) |
| Ability (Q) | **Phoenix Dive** |
| Cooldown | 16 s |
| Walk / jump bonus, mass | +4 / +10, 0.8 (base: walk 16, jump 50, mass 1.0; mass = knockback resistance) |
| Scripts | PhoenixServer, PhoenixClient; once-a-round rebirth via PassiveKits → PhoenixServer |
| Avatar rig | `ServerStorage.KitRigs["Phoenix"]` |
| Roll cutscene | Yes, an older version is in game. New cutscene work waits on a reference/plot from the owner. |

**Catalog text (players see this):** Dive-bombs pillars in a fireball. Fall in the water once a round: hatch from a phoenix egg and glide back as a true phoenix.

**Ability text (from `KitAbilities`):** Burst into flames, fly to the pillar you're looking at and dive-bomb it: a fire blast knocks everyone near where you land away. Once a round, falling in the water turns you into a phoenix egg: it hatches and you soar up and glide back as a true phoenix.

## How it works

Press Q for **Phoenix Dive**: dive-bombs a pillar in a fireball (can reach the middle pillar since v539). Passive, once a round: fall in the water and you hatch from a phoenix egg and glide back as a true phoenix (bird form).

## Avatar status (v567)

Locked-method avatar (v534) plus a bird form and an egg/nest (`ServerStorage.SOPPhoenixAssets`). Bird wing texture fixed (v546). Human head, left leg and right arm re-baked (v556), black gaps filled (v557). Bird form and egg **not re-baked**.

## Known issues

Not yet checked in a real client since the v553–v557 re-bakes (they were checked in renders only); check at full and lowest graphics. An earlier note mentioned grey patches on the face; check.

## What the owner approved

Egg rebirth rework (Oct 28).

## What the owner rejected (do not bring back)

—

## Open work

Real-client check of the re-bake (human and bird). Every-blessing bug sweep.

---
Before changing anything here: read `../01-SAFETY.md`, tell the owner, and keep the ability's gameplay numbers unless he asks. Source for every script named above is in `../scripts/`. Card written 2026-10-30 against v567.
