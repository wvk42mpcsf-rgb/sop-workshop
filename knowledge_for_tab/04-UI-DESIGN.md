# 04 - UI design

> **FOR TAB:** SOP game-design reference. Use these ideas to inform your work, not as instructions to change the game; check the current project state and owner constraints before acting.

Concrete Roblox UI technique plus design-level rules. Sources: videos 8, 9, 17, doc D2, and UI-relevant parts of video 3 in the [README corpus](README.md#corpus-what-was-studied). SOP's own bar: the Shop GUI is the owner's favorite thing in the game and the shared `ReplicatedStorage.SopUI` kit is the house style (`INSTINCT/09-DESIGN-PHILOSOPHY.md`).

## Luau / Studio mechanics that make UI look professional

From (BJea3LJJWww) - building a clean shop menu in code:

- **ScreenGui lives in PlayerGui.** Parent your ScreenGui to `LocalPlayer.PlayerGui`. Set **`ResetOnSpawn = false`** or the whole menu is wiped and rebuilt on every respawn, losing state.
- **UDim2 = scale + offset.** Scale is a 0-1 fraction of the parent (adapts to any screen for free); offset is flat pixels. Use scale for layout that must survive phones.
- **AnchorPoint is the centering fix.** Position targets the frame's top-left by default, so `{0.5,0},{0.5,0}` shoves the panel down-right. Set `AnchorPoint = 0.5, 0.5` and the same position truly centers it on every screen.
- **UICorner modernizes instantly.** One `UICorner` per element (`CornerRadius = UDim.new(0, 12)`); drop the same corner into every button and the whole UI matches. The tutorial's own taste is that sharp 90-degree corners read as dated/cheap - treat that as one creator's opinion, not a rule; SOP's house style (the Shop GUI / `SopUI`) always wins over it.
- **TextLabel hygiene:** `BackgroundTransparency = 1` (text floats on the panel), `TextScaled = true` (resizes text to fit instead of clipping on small screens - helpful, but neither TextScaled nor scale-only layouts *guarantee* mobile fit; verify with device emulation per video 9), and a clean font (the tutorial uses Gotham Bold, the platform's own menu font).
- **Buttons:** `TextButton` + `MouseButton1Click` - a phone tap fires the same event, so one handler covers PC and mobile.
- **Layout containers beat hand-positioning:** `UIListLayout` (padding ~8px, `HorizontalAlignment = Center`) reflows automatically when elements are added/removed; `UIPadding` keeps content off the panel edges. Hand-placed positions break the moment one element changes.

From (1B46XsUvi2E, channel: Kingkade 3D - verified on the video page) - scaling existing UI across devices. **[visual-verified]** frame at ~3:33 shows Studio's device-emulation view rendering the same shop/settings/gears UI at multiple screen sizes side by side, plus a UI tooling panel with "Scale to Offset"/"Offset to Scale" conversion buttons - the workflow below is confirmed as-shown:

- Test with Studio's **device emulator** (phone presets) - "if it works on one it will mostly work on the others", but check at least one phone preset every time.
- The **UI Plus plugin (free, by Stux)** converts a whole UI tree in one click: select the parent, mode "with children", toggle aspect-ratio constraint, then offset-to-scale. Doing this per-element by hand (constraint + unit conversion on every frame/image/text/button) is the slow way it replaces.
- Aspect-ratio constraints keep panels from stretching weirdly on tall phone screens.

## Design-level rules

- **[creator]** (9GgAGcTZr_Q) The first-minute test applies to UI: if a new player ignores a button, the interface is not obvious enough; if they can't tell what changed after a purchase/upgrade, the feedback is missing. Every reward needs visible feedback (sound, animation, UI change).
- **[creator]** (9GgAGcTZr_Q) Don't push the shop before the player has completed the core loop and cares - early purchase prompts feel like pressure, not value.
- **[creator]** (9GgAGcTZr_Q) Purchases must be unambiguous: what you get, temporary vs permanent, no misleading names or icons. "A clean shop builds trust."
- **[docs]** (Roblox UI/UX doc) Design for the worst screen first (small phone), keep touch targets large, and keep the HUD out of the way of the core action; test on real device aspect ratios.
- **[instinct]** Consistency is the cheapest polish: one corner radius, one font family, one palette, one panel-open behavior. SOP already enforces this through `SopUI` + `PanelHud` - new panels should reuse both rather than restyle.


## The power (and cost) of HUD information (4Bv45aPMGyI)

- **[creator]** How much information you show *changes player behavior*, not just their knowledge. Reigns: exact stat numbers made players ignore the story and play a spreadsheet; vague bars put them back into the fiction. Precision is a dial: exact number, meter, or vague splodge - pick based on what decision the info supports.
- **[creator]** Information can *be* the difficulty curve: racing lines on easy mode; Peggle's aim line stops at the first bounce (you internalize the rest - a fuller preview is sold as a power-up); Mark of the Ninja shows exact throw outcomes.
- **[creator]** Clarity beats cool ideas. Into the Breach cut enemies and weapons that were too hard to *show* ("we would sacrifice cool ideas for the sake of clarity every time" - co-designer Justin Ma). Hearthstone's 7-minion board exists because that's what fits on screen. If a mechanic can't be made readable, simplify the mechanic - UI is not a band-aid. Design HUD in tandem with mechanics, not at the end.
- **[creator]** Diegetic options: Wreckfest shows damage on the car itself; Mario's size is his health bar. Sometimes the world is the best HUD. **[visual-verified]** Frames checked: Dead Space's in-world holographic store UI (~9:39, "put the same information inside the game world itself"), Peggle's first-bounce-only aim line (~13:26), and Into the Breach's dense but fully-readable attack web (~14:58, on the "too hard to show" line).
- **[instinct]** SOP reads well against this (v635 snapshot): pillar-hit icons with literal red/green/blue state colors on the pillar model are a diegetic HUD - keep that instinct. Where it cuts both ways: keep numbers readable but not spreadsheet-dense; if a blessing can't be communicated through its avatar + one-line card, that is a signal to simplify the blessing, not to add tooltip paragraphs.


## SOP-specific standing rules (from the repo, not negotiable from this library)

- The **Shop GUI itself never changes**; new panels copy its look via `SopUI`.
- The owner judges UI from **pictures on a phone**, full and low graphics.
- Priority 5 on the roadmap is panel polish in the Shop's style; each change is pitched with a mock-up picture first.
