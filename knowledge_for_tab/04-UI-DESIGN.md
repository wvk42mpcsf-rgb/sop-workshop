# 04 - UI design

Concrete Roblox UI technique plus design-level rules. Sources: videos 8-9, docs 15, and UI-relevant parts of video 3 in the [README corpus](README.md#corpus-what-was-studied). SOP's own bar: the Shop GUI is the owner's favorite thing in the game and the shared `ReplicatedStorage.SopUI` kit is the house style (`INSTINCT/09-DESIGN-PHILOSOPHY.md`).

## Luau / Studio mechanics that make UI look professional

From (BJea3LJJWww) - building a clean shop menu in code:

- **ScreenGui lives in PlayerGui.** Parent your ScreenGui to `LocalPlayer.PlayerGui`. Set **`ResetOnSpawn = false`** or the whole menu is wiped and rebuilt on every respawn, losing state.
- **UDim2 = scale + offset.** Scale is a 0-1 fraction of the parent (adapts to any screen for free); offset is flat pixels. Use scale for layout that must survive phones.
- **AnchorPoint is the centering fix.** Position targets the frame's top-left by default, so `{0.5,0},{0.5,0}` shoves the panel down-right. Set `AnchorPoint = 0.5, 0.5` and the same position truly centers it on every screen.
- **UICorner modernizes instantly.** One `UICorner` per element (`CornerRadius = UDim.new(0, 12)`); drop the same corner into every button and the whole UI matches. Sharp 90-degree corners read as dated/cheap.
- **TextLabel hygiene:** `BackgroundTransparency = 1` (text floats on the panel), `TextScaled = true` (resizes to fit instead of clipping on small screens), and a clean font (the tutorial uses Gotham Bold, the platform's own menu font).
- **Buttons:** `TextButton` + `MouseButton1Click` - a phone tap fires the same event, so one handler covers PC and mobile.
- **Layout containers beat hand-positioning:** `UIListLayout` (padding ~8px, `HorizontalAlignment = Center`) reflows automatically when elements are added/removed; `UIPadding` keeps content off the panel edges. Hand-placed positions break the moment one element changes.

From (1B46XsUvi2E) - scaling existing UI across devices:

- Test with Studio's **device emulator** (phone presets) - "if it works on one it will mostly work on the others", but check at least one phone preset every time.
- The **UI Plus plugin (free, by Stux)** converts a whole UI tree in one click: select the parent, mode "with children", toggle aspect-ratio constraint, then offset-to-scale. Doing this per-element by hand (constraint + unit conversion on every frame/image/text/button) is the slow way it replaces.
- Aspect-ratio constraints keep panels from stretching weirdly on tall phone screens.

## Design-level rules

- **[creator]** (9GgAGcTZr_Q) The first-minute test applies to UI: if a new player ignores a button, the interface is not obvious enough; if they can't tell what changed after a purchase/upgrade, the feedback is missing. Every reward needs visible feedback (sound, animation, UI change).
- **[creator]** (9GgAGcTZr_Q) Don't push the shop before the player has completed the core loop and cares - early purchase prompts feel like pressure, not value.
- **[creator]** (9GgAGcTZr_Q) Purchases must be unambiguous: what you get, temporary vs permanent, no misleading names or icons. "A clean shop builds trust."
- **[docs]** (Roblox UI/UX doc) Design for the worst screen first (small phone), keep touch targets large, and keep the HUD out of the way of the core action; test on real device aspect ratios.
- **[instinct]** Consistency is the cheapest polish: one corner radius, one font family, one palette, one panel-open behavior. SOP already enforces this through `SopUI` + `PanelHud` - new panels should reuse both rather than restyle.

## SOP-specific standing rules (from the repo, not negotiable from this library)

- The **Shop GUI itself never changes**; new panels copy its look via `SopUI`.
- The owner judges UI from **pictures on a phone**, full and low graphics.
- Priority 5 on the roadmap is panel polish in the Shop's style; each change is pitched with a mock-up picture first.
