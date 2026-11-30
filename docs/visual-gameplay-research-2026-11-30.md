# Visual and gameplay research notes — 2026-11-30

## Sources

- Roblox Creator Hub, UI/UX design: https://create.roblox.com/docs/production/game-design/ui-ux-design
- Core loops in gameplay: https://gamedesignskills.com/game-design/core-loops-in-gameplay/
- Reference repository supplied earlier: https://github.com/JuliusBrussee/caveman

## Findings applied to Survive On Pillars

Roblox’s official guidance emphasizes prioritization, attention, visual language, conventions, and consistency. Important moment-to-moment information should be contextual and easy to locate; color, size, spacing, proximity, and restrained movement can guide attention. Buttons should look interactive through containers, highlights, and shadows; close controls and disabled states should follow familiar conventions. Mobile layouts should avoid clutter and expose only what matters in the current context.

The core-loop reference frames a strong loop as challenge → action → reward, supported by clarity, motivation, response, satisfaction/viscerality, strategy, and fantasy. It recommends examining moment-to-moment, minute-to-minute, hour-to-hour, and day-to-day loops.

The supplied `caveman` repository is an AI coding-agent/tooling project, not a Roblox visual-asset or game-reference project. Its README contains branding and product screenshots for its own developer tool, but no directly relevant Roblox GUI or gameplay assets. It should not be copied as a game visual reference. The repository’s own `docs/SOP-ART-STYLE.md`, `INSTINCT/09-DESIGN-PHILOSOPHY.md`, and the live Shop GUI remain the authoritative visual references.

## Local game-specific findings

The Shop GUI establishes the strongest visual language: FredokaOne, white rounded panel, thick ink outline, hard drop shadow, saturated three-stop gradients, gloss, bottom shade, shadowed icon art, lime/gold CTA pills, hover lift, press squish, tap ripple, sparkle burst, and open/card-cascade motion. `ReplicatedStorage.SopUI` already exposes these primitives for other panels. The art-style guide says the faint tiled pattern is Shop-only; other panels should use plain white fills with the shared outline/drop treatment.

The weakest opportunity is not a new system: it is consistency. The active Quests view still uses a parchment/scroll treatment while the rest of the white menu family uses SopUI. A visual-cue pass should prioritize Quests, Spectate, and round-state feedback while leaving Shop unchanged.

The core round loop is: intermission → teleport → freeze/countdown → fight with blessing ability and items → water rise/collapse → elimination → winner → lobby. Current live sources already have a next-item timer, item icon/hotbar, ability cooldown ring, failure toast, kill feed, water percentage, and round callouts. The most promising safe gameplay-loop improvements are feedback and decision quality rather than economy or new modes: make item arrival/use and ability readiness visually unmistakable, show actionable danger through color/arrow/ring cues, and make the collapse phase visually communicate safe/unsafe space without changing protected systems or round rules.

## Guardrails

Do not change Shop, Battle Pass, RollView, RoundSystem, PillarCollapse, economy, odds/pity, rewards, prices, purchases, saves, or add blessings/items/modes. Shop remains the visual benchmark and untouched. Any core-loop mechanic change must be small, reversible, and separately verified from visual polish. The owner must still run real phone/low-graphics client checks; static code inspection is not playtesting.
