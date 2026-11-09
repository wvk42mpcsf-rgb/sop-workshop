# FOR TAB: make the important part beautiful

> Visual-fit study, November 8-9, 2026. Original design studies below are proposals, not current SOP screenshots, assets or implemented changes. No current gameplay was observed. [Workbench](OVERNIGHT_FOR_TAB.md) · [World-space aiming](AIMING_CONTRACT.md) · [One-item truth sheet](ONE_ITEM_TRUTH_SHEET.md).

## The useful answer is not "more particles"

The owner wants the game's elements to look like the same game. His aiming direction is BedWars/BrawlStars-style **in-world** lines, arcs and landing/area previews, not per-item center-screen shapes. Existing shop/potion styling is a confirmed quality reference for GUI work, not permission to put shop panels over combat or replace the HUD. Current materials, lighting, cameras and item art have not been inspected here.

For combat, separate **the primary gameplay read** from **the item-specific character around it**. The primary read explains where, which direction, what is active and when it ends. The secondary treatment makes that event belong to the item. They should reinforce each other instead of competing. This is an application of the source studies below, not a claim that League's painted art is the right art direction for SOP.

## What the sources actually show

### 1. Big consequence earns attention, not every effect

Riot's [Clarity in League](https://www.leagueoflegends.com/en-us/news/dev/clarity-in-league/) defines clarity as understanding events well enough to respond. It ties visual/audio importance to gameplay importance and warns against turning every discipline up at once.

The article's [Morgana comparison image](https://cmsassets.rgpub.io/sanity/images/dsfx7636/news_live/3f247b9da598cf3893dfd4281e7d7aade4a8a587-1280x982.jpg), inspected for this study, contrasts a thin purple attack with a broader, brighter blue-purple projectile for the more consequential ability. The image's "2 hour root" caption is a joke, not an ability statistic. The useful observation is the difference in focal strength, not its numerical labels or a prescription to make SOP projectiles wider than their hitboxes.

**Transfer:** decide what the player must notice before choosing how much brightness, motion, sound or screen space it receives. On SOP's collapsing-pillar premise, a visually large decorative flourish must not hide an actionable threat or the space needed to understand a fall. That does not authorize pillar or round changes.

**Limit:** higher importance does not always mean a bigger opaque effect. Greater contrast, a distinct leading shape or a cleaner boundary can earn attention without covering the scene.

### 2. Correct the promise before upgrading the theme

Riot's [2022 VFX update process](https://www.leagueoflegends.com/en-us/news/dev/dev-behind-the-scenes-of-vfx-updates/) ranks inaccurate/missing hitbox communication first, general readability/noise second and thematic improvement third. It describes a deliberately narrow effects update, not a gameplay rebalance.

Its [Veigar before/after image](https://cmsassets.rgpub.io/sanity/images/dsfx7636/news_live/3f03c51115201b90a9b89f1c012780c0e6f6bf15-777x359.jpg), inspected here, shows a scattered bright dotted perimeter on the left and a more continuous dark purple boundary with prominent posts on the right. A static image demonstrates shape treatment, not timing, collision accuracy or player response. The article supplies the process rationale; the image alone does not prove better play.

**Transfer:** a landing/area preview can have a clear primary boundary and item-specific secondary treatment without filling its whole interior with noisy detail. It must still describe the real space and uncertainty. A visually attractive but false circle is a regression.

### 3. Removing a misleading shape can remove useful planning information

A [June 2020 Nani indicator proposal and discussion](https://www.reddit.com/r/Brawlstars/comments/hbzih2/suggested_changes_to_nanis_attack_indicator_just/) is an especially useful counterexample. The proposed image, inspected here, shrinks the circle at the converging paths and removes the far-side marker behind a wall. Some commenters prefer a more precise-looking endpoint; others say retaining an intended distance reference behind cover helps prepare a shot before moving out.

This is historical player discussion, not proof of current Brawl Stars behavior, a representative user study or developer approval. The proposal image even has differing character stats across panels, so it is not a controlled before/after test.

**Transfer hypothesis:** distinguish **where I intend to aim** from **where this attack can currently reach**. Hiding every blocked endpoint may erase useful intent; showing it as fully reachable may lie. Test a semantic distinction before committing to any visual solution. Do not resolve this by adding aim assist or returning to a center-screen crosshair.

## A semantic sketch, not game art

![Original study: distinguish intended aim, predicted reach and accepted result. Diagram only.](PREVIEW_SEMANTICS_STUDY.svg)

The sketch compares one possibility with its failure conditions. Its arbitrary geometry and diagram colors are not trajectory values or a proposed production palette. The beyond-cover marker is a symbolic intent label, not a new Longbow endpoint reticle or a substitute for the requested continuous 3D line.

## Three original studies for a later design review

These are design directions to compare, not selected implementation plans. Each preserves the owner's world-space language and existing gameplay rules. Use the real item's existing origin, trajectory and accepted effects; do not invent a drop curve, range, impact radius or timing to make a nicer picture.

### A. A line that explains the shot

**Primary read:** a continuous world-space aim line or drop-aware path, as appropriate to the item, with a clearly understandable direction and the relevant obstruction/reach information. Keep the line anchored to the actual aim/release contract rather than a decorative screen-center mark.

**Item character:** a restrained leading shape, release accent or trail treatment that belongs to the item's existing theme. Don't make a long bright lingering trail appear to remain dangerous after its relevant state ends.

**Decision to compare:** should intended aim beyond an obstruction remain visible in a visibly different semantic state, or should the display stop at the first reachable obstruction? Neither is universally right. Ask whether the player can explain both intent and reach without coaching. Any uncertain prediction needs an honest treatment.

**Wrong direction:** brighter line through every wall, decorative curve unrelated to actual drop, or an "enemy hit" flash triggered by input alone.

### B. A landing area with room to see

**Primary read:** the meaningful landing/affected boundary, plus the necessary path/landing connection. The player should not have to infer the gameplay area from a cloud of sparks. Where the result is estimated, do not imply exact certainty.

**Item character:** concentrate the theme around a readable boundary or release/impact focal point, leaving useful negative space inside. A frost, energy or thrown-object theme is an illustrative category, not an approved new item or asset.

**Decision to compare:** can players judge depth and boundary on a real pillar top and near its edge from the actual camera? A ring that reads clearly on a flat studio floor may not read on elevated geometry. Do not project a valid-looking flat landing disk onto empty space.

**Wrong direction:** copy a top-down Brawl Stars circle literally into a free-aim 3D camera and assume the same information survives perspective, height and occlusion.

### C. An impact that ends cleanly

**Primary read:** the accepted consequence and its source/direction, with the victim remaining visible enough to understand movement and recovery. Local anticipation can acknowledge input, but should not impersonate a confirmed hit.

**Item character:** reserve a strong focal moment for the actual important event, then let decoration step back. Dissipation should not mask a new threat or imply a lingering active area if no such area exists.

**Decision to compare:** can attacker and victim separately say what hit, where it came from and whether control has returned under existing rules? A hit can look powerful while the victim is unreadable; those are different judgments.

**Wrong direction:** increase launch strength, add involuntary camera motion or extend loss of control merely to make a cosmetic comparison feel stronger.

## Keep the meaning when decorative motion is removed

This is a positive design constraint, not a request to make every effect louder: **the event should still read when optional shake, sound or color emphasis is unavailable**. Then item character can be added around a stable gameplay signal. No current SOP effect, setting or accessibility behavior was inspected.

### Reference boundaries

Roblox's current [accessibility guidance](https://create.roblox.com/docs/production/publishing/accessibility) recommends symbols alongside color, visual information for sound-only events, readable contrast and support for player preferences. Its [GuiService reference](https://create.roblox.com/docs/reference/engine/classes/GuiService.md) documents `ReducedMotionEnabled` as the player's Reduce Motion preference and `PreferredTransparency` as the background-transparency preference. The guidance's reduced-motion examples address **UI tweens**, including instant transitions or fades instead of large positional movement. That is not a claim that Roblox automatically removes custom world effects or camera shake.

The API page labels those two properties as hidden while the public accessibility guide explicitly recommends them. Preserve that source distinction and verify actual member access/current behavior in a later authorized runtime review before a code proposal. This study made no API call and did not change any setting. The UI-background transparency rule is not a blanket instruction to make world-space aim ribbons opaque.

A useful historical game example: Maddy Makes Games' [Celeste 1.4.0.0 changelog](https://maddymakesgamesinc.itch.io/celeste/devlog/237097/v1400-changelog) records an added 50% screenshake setting as the new default. An earlier [January 2018 Steam discussion](https://steamcommunity.com/app/504230/discussions/0/1692659769951781925/) contains player requests about motion sickness and later replies about an off option. The changelog establishes a dated design choice; participant experiences do not establish prevalence or medical safety. Neither source implies Celeste's shake amount belongs in SOP, nor that a global gameplay freeze from a single-player game is appropriate in a multiplayer arena.

The existing [camera-shaker review](MORE_FOR_TAB.md) already identifies one render-binding owner and stacked-request/lifetime concerns. A helper that can shake a camera does not decide **who needs the information**, **what the cue means**, or **which optional treatment the player wants**. Do not install it just to compare a low-motion design.

### Make the low-motion version the semantic baseline

These are original directions for a later paper/visual comparison, not selected assets, palette values, timing, sound files or gameplay changes. Apply only the row that matches the actual existing item:

| Event meaning | Low-motion primary read | Optional item character | Failure to reject |
| --- | --- | --- | --- |
| I intend to release along this line/path | Continuous stable world-space line, with existing drop/reach semantics preserved | Restrained edge texture or release accent belonging to the existing theme | Wobbling the line so its motion obscures aim, or using only color to distinguish blocked/reachable |
| An accepted impact occurred in this direction | A localized directional shape/contact accent and visible target response, without hiding the target | A short themed dissipation or sound layer, subordinate to the accepted event | Treating input as confirmed impact, or making whole-screen shake the only confirmation |
| This existing effect has ended | The relevant boundary/pose changes or clears so the next state is understandable | A restrained fade or residue that does not look active | Removing every state cue in reduced motion, or leaving bright residue that still appears dangerous |

The baseline does not mean adding a new icon, screen overlay, always-on marker or sound to every item. Start from what the current item already communicates. Shape, placement, contrast, target response and state changes can carry meaning with less extra content than a new HUD element.

### Attacker, victim and bystander need different answers

For the **attacker**, distinguish intent/release from confirmed consequence. For the **victim**, preserve source/direction, actual response and recovery readability. For a **bystander**, communicate only the event's relevant space and consequence; a spectator's optional nearby accent must not impersonate 'my hit was confirmed'. These are information questions, not instructions to add separate effects to all three views.

A deliberately fictional comparison: Version A shakes the whole camera and fills the contact with sparks. Version B keeps the world line stable, leaves the victim silhouette visible, and puts a small directional accent at the accepted contact. B might be clearer yet feel less forceful; A might feel forceful yet hide whether the target recovered. The useful follow-up is to adjust item character around B's preserved meaning, not automatically strengthen the impulse or restore the full-screen motion. No version was rendered in SOP or judged by its owner here.

### What a later comparison must keep equal

Use the same accepted consequence, camera/aim contract and existing gameplay timing. Compare the actual current treatment, a low-motion/quiet treatment and a themed treatment only after separate approval. Ask whether the same event and end state remain understandable without relying on shake, audio or color alone. Include a person who uses the relevant preferences when possible; a simulated grayscale frame or one investigator's comfort is not accessibility certification.

Record **what information survived**, **what appeal was lost or gained**, and **whether any optional layer altered the apparent active area or timing**. No new timing number, forced camera movement, global hit-stop, involuntary control loss, preference override or protected HUD change is approved by this exercise. This adds a design comparison, not an accessibility compliance or medical-safety claim.

## Compare taste and truth separately

For a later authorized comparison, hold gameplay and camera conditions constant. Use the existing version as the baseline. Review each candidate in these distinct ways:

1. **Truth:** what does this display promise, and is the promise supported by the actual action?
2. **Read:** what is noticed first, and can the viewer describe direction, reachable space, consequence and end state?
3. **Fit:** does the treatment belong to this game's established art, without copying a source game's assets or visual identity?
4. **Appeal:** which version feels better and why? An honest personal preference is useful even when it is not a bug report.

Include quiet and busy scenes, actual camera distance, background variation, small displays and overlapping existing effects when separately approved. A grayscale/silhouette review can help isolate value and shape from color. It does not by itself establish accessibility or replace color/contrast checks. No such tests were run here.

Keep a specific tradeoff in the result: for example, "clearer reach but harder to retain intended distance behind cover." Don't turn all observations into an ungrounded numerical score or claim consensus from one person.

## What not to copy from the references

- League's champion/skin economy, art assets, exact brightness budgets or control durations.
- Brawl Stars' top-down camera, auto-aim, mobile control scheme or current balance assumptions.
- The Pratt critique's absolute statements that indicators/feedback **always** communicate range/outcomes. Its [2025 critique](https://ixd.prattsi.org/2025/02/design-critique-brawl-stars/) is an independent interface reading, not runtime verification. Its annotated gameplay screenshot was inspected, but one frame cannot prove an always-on rule.
- A historical VFX PDF mirror or forum resource link as if it were a license to copy assets. This study uses public article explanations and links, not a redistributed asset pack.

## A useful Brawl Stars lesson beyond its look

The [GDC session overview](https://www.gdcvault.com/play/1025751/Designing-Two-Tasty-Cores-Three) describes Brawl Stars trying multiple controls and progression designs during its long beta. It says the speaker would argue the iterations could have worked; the overview does not provide the measurements and this study did not watch the full talk. It supports a narrower lesson: the familiar final presentation came from substantial design iteration, not simply selecting a good-looking indicator.

Supercell's [December 2018 update](https://supercell.com/en/games/brawlstars/blog/game-updates/december-update/) separately records respawn indicators, teammate aiming direction in Brawl Ball and haptics for aim cancellation. These are historical examples of communicating different action states, not a current feature inventory or a proposal for SOP teams/haptics.

Riot's [visual-effects education page](https://www.riotgames.com/en/artedu/visual-effects) similarly frames effects as a balance between satisfaction, accurate action/state communication and a coherent style across the whole game. The explanatory page was read; its full embedded video was not reviewed.

## Tab's output

For one existing item, return a **primary-read statement**, an **item-character statement**, a three-moment preview/release/result sketch labeled as conceptual, and the one tradeoff the owner should judge. Keep truth, readability, fit and appeal separate. Link it to the [truth sheet](ONE_ITEM_TRUTH_SHEET.md) so a visual proposal does not accidentally become a gameplay rewrite.

Source coverage: the linked official articles/education page, GDC overview, historical patch note, historical player discussion and independent critique were read November 8, 2026. Four source images were inspected privately; no source imagery or game assets are redistributed here. No original owner reference images were recovered in this phase. No SOP screenshot, gameplay test, accessibility test or performance result is claimed.
