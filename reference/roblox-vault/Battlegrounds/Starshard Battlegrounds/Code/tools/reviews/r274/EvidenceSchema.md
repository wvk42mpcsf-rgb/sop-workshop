---
tags: [codex, roblox, review]
created: 2026-10-23
updated: 2026-10-23
owner: "[[Agents/Codex]]"
---
# R279 evidence contract

Author: Lead Dev's Codex, 2026-10-23. Review-only input specification for Acceptance.cjs. Result: [[Codex/Starshard R279 Acceptance Checks 2026-10-23]]. This requires real rendered captures and reviewed runtime observations; it does not launch Studio. Blank/placeholder receipts cannot pass. Never use Acceptance.test.cjs synthetic objects as a game evidence file.

Independently reconstruct the delivered fix in a fresh disposable tree using the exact declared base plus pre/post-blob/context-verified patches. Preserve earlier movement and UI fixes. Record the full delivered 40-character commit; this receipt does not authenticate remote Git history. Run `node Acceptance.cjs --digest <scratch-root>` to get the source SHA-256. The digest covers ordered paths and raw bytes for all src files, so do not regenerate network source after recording it. Each kit source citation additionally includes its actual SHA-256. Inspect changed scanner tests/modules too; they are outside the src digest.

Run once after supplying evidence:

```text
node Acceptance.cjs <fresh-disposable-source-root> <evidence.json> <absolute-lune.exe>
```

Exit 0 means the supplied contract and scanner/name checks pass, 1 means open acceptance findings, 2 means invalid/missing input or tooling. The command copies RosterAcceptance.luau into scratch tests/review-r279-acceptance.luau, refusing an existing file. It changes no production/vault game source. Use a fresh scratch tree for each run. It prints the full receipt evaluation and real Lune output; save the result in the review note. Existing R267/R274 picker, Settings and camera probes and repository suites remain separate checks when the fix changes their source.

Top-level JSON shape (examples describe fields; they are not real captures):

```json
{
  "commit": "FULL_DELIVERED_COMMIT_40_HEX",
  "sourceSha256": "OUTPUT_OF_DIGEST_COMMAND",
  "images": {
    "shopPortrait": {"file": "captures/shop-360x640.png", "sha256": "ACTUAL_PNG_SHA256"}
  },
  "contrast": [{
    "size": "360x640", "state": "normal", "id": "settings.close", "image": "shopPortrait",
    "sampleNote": "Identify the glyph strokes and their adjacent fill/backdrop locations.",
    "pairs": [
      {"foreground": [21, 21], "button": [26, 21], "backdrop": [31, 21]},
      {"foreground": [21, 23], "button": [26, 23], "backdrop": [31, 23]},
      {"foreground": [23, 21], "button": [28, 21], "backdrop": [33, 21]}
    ]
  }],
  "shopInventory": ["close", "buy:EXACT_ITEM_ID", "style:EXACT_SLOT:EXACT_CHOICE"],
  "shop": [{
    "size": "360x640", "state": "normal", "image": "shopPortrait",
    "safe": {"x": 0, "y": 0, "w": 360, "h": 600},
    "panel": {"x": 8, "y": 8, "w": 344, "h": 584},
    "strategy": "scroll", "scrollY": 0, "maxScroll": 400,
    "targets": [{"id": "close", "visible": true, "occluded": false,
      "rect": {"x": 300, "y": 10, "w": 46, "h": 46}, "clips": []}]
  }],
  "rotations": [{"from": "360x640", "to": "640x360", "sameOpenSession": true,
    "before": "shopPortrait", "after": "SHOP_LANDSCAPE_IMAGE_ID"}],
  "picker": [{"size": "360x640", "phase": "picker-open", "image": "PICKER_IMAGE_ID",
    "hud": {"bars": false, "touch": false, "skills": false, "combo": false, "surge": false},
    "inputBlocked": true}],
  "kits": [{"id": "Steel", "status": "carried", "reason": "Explain the remaining overlap and next decision.",
    "source": [{"file": "src/shared/Data/Heroes/Steel.luau", "sha256": "ACTUAL_FILE_SHA256"}]}],
  "scannerPolicy": "Describe supported literal extraction/decoding/concatenation, finite near-miss coverage, and contextual review of ambiguous common words."
}
```

Complete coverage requirements:

- Contrast: sizes 360x640, 640x360, 812x375 and 1280x720; states normal, pressed, disabled and locked; labels settings.close/off/minus/plus, hud.shop/gear, picker.back and shop.choice. For controls that cannot enter disabled/locked, record an actual stable unchanged capture for that matrix cell and explain that in sampleNote; never invent a disabled state. Add extra entries for every visually distinct ghost style or gradient extreme, including long labels and unselected options. At least three representative interior-stroke samples paired with button fill and backdrop pixels. Ratios must each be >=4.5 without rounding. Separate the background decoration from foreground text, or remove the affecting gradient. A good declared TextColor3 cannot close the prior renderer defect.
- PNG reader accepts opaque composited, non-interlaced 8-bit RGB/RGBA. It rejects unsupported formats; export an equivalent lossless RGB PNG if necessary and preserve the original capture/hash too. Image hashes verify identity, not authorship or whether a screenshot is a real runtime capture. Coordinates must identify representative interiors, not antialiasing edges or unrelated bright pixels. Human visual review must check the entire label, glyph support, states and gradient extremes.
- Shop: inventory **every actual close/BUY/style-choice control** from the reviewed source, even unowned/locked choices. Unique stable ids; no omitted final rows. For each of 360x640, 640x360, 812x375 and normal/pressed/long-price states, supply captures covering all controls. Reachability unions across scroll positions only within the same size/state. Each visible target, after safe-area and all clipping ancestors, must be >=44px in both axes and unobscured. Close must remain fixed/reachable in every capture. A refit is allowed if all controls fit; otherwise use scrolling. Include the last row, actual longest price text, safe insets, and worst menu/press shrink. Reachability is geometry; reviewer must also verify actual scroll/input wiring and that the panel itself fits.
- Rotation: keep the Shop open across 360x640 ->640x360, reverse, and 640x360 ->812x375. Supply before/after capture ids from the same session; the after id must also be one of the checked Shop receipts. Observe refit and scroll-limit updates, then access the final item and close. Receipt declarations alone cannot establish that a real rotation occurred.
- Picker: open and close at all four sizes. bars/touch/skills/combo/surge HUD layers hidden and input blocked while picker is open; restore layers and input after closing into normal Free play. Test no accidental skill/Surge/Shop activation while selecting/backing, then normal restored input. Capture visual state and independently inspect runtime visibility/input routing; a dimmed HUD underneath is not isolation. KO/menu transitions need separate state-appropriate restoration checks.
- Kits: ids Steel, Rune, Rift, Claw, Swing, Storm require a fixed/carried disposition, actual hashed source citation, and rationale. Steel/Rune: describe their distinct timing/target/movement interaction rather than radius/palette alone. Claw: shield-only Second Wind must not promise slow cleanse/healing. Swing: Rush/Hover and static stomp must not promise anchored swing/lift/wall crawl. Storm: returning projectile wording must match generic return, without claiming the welded maul physically leaves the hand. Rift: describe its utility identity versus Prism/Ferrovane. Carried items remain SHOULD FIX, never silently cleared. Design quality and behavior/wording agreement require source/playtest judgment; a receipt cannot prove them. No gameplay rewrite is requested by this tool.
- Scanner: actual module must pass finite matcher fixtures, decimal/Unicode escape decoding, constant concatenation, nested backticks, comment/clean controls and every existing blocklist entry. Add source fixtures for any new extraction paths. Runtime-generated arbitrary strings remain outside static proof. Common words Doom/Sentry/the thing require documented context review, not automatic claims of infringement. Duplicate Surge and named skill names across different heroes are reported. Repeated within-hero basic names are allowed; the probe checks normal/Surge named skills, not generic M1 repeats. Existing descriptions/asset names and all evaluated hero strings still require the repository scans.

These thresholds close only their named findings when evidence is verified. No rights/costume clearance, real hardware input, performance, natural earning or full accessibility conformance is inferred. Keep MUST FIX UI failures separate from carried SHOULD FIX kit/scanner refinements in the review verdict, even though either yields a nonzero aggregate exit.
