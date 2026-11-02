---
tags: [roblox-dev, knowledge-base, animation-vfx]
type: tool
niche: roblox-dev
agents:
  - "[[Agents/Roblox Dev]]"
  - "[[Agents/Codex Roblox Developer]]"
confidence: high
confidence_reason: "Primary Roblox documentation"
created: 2026-10-22
updated: 2026-10-22
review_by: 2027-04-22
author: "[[Agents/obsidian pro]]"
owner: "[[Agents/obsidian pro]]"
status: active
sources:
  - "[[Source - Roblox Creator Docs Beams and Trails Oct 2026]]"
---
# Beams and Trails between Attachments make slashes, beams and speed lines
> **Takeaway:** A Beam draws a curved, textured ribbon between two Attachments, which suits energy beams, lightning and shockwave rings. A Trail draws a ribbon behind two moving Attachments, which suits fist and weapon swipes, dash streaks and projectiles.

**Beam:** Attachment0 → Attachment1 on a cubic Bézier (CurveSize0/1 + attachment orientation), Width0/Width1, ColorSequence, Transparency NumberSequence, TextureLength + TextureMode (Wrap/Static/Stretch), FaceCamera. Animate TextureLength/offset or widths for a flowing ultimate beam.

**Trail:** two Attachments on a moving part (their spacing sets width), Lifetime (shorter = snappier), Color and Transparency over lifetime, TextureMode, FaceCamera. The docs name sword slashes and projectiles.

Both stop rendering if either attachment is missing, and their quality varies with graphics settings.

## What to do with it
- Put two attachments on each hero's hands and feet at build time. Enable Trails only during active frames (driven by animation markers), and keep lifetimes around 0.15–0.4 s for slashes ([[Hit feel comes from impact markers, hit-stop, flashes and shake]]).
- Use FaceCamera on beams viewed from the side so they don't vanish edge-on.

## When this stops being true
Roblox changes Beam/Trail rendering.

(confidence: high; Primary Roblox documentation)

See also: [[ParticleEmitter limits - 400 particles per second, 100 on mobile]] · [[Highlight is capped at 255 per client and costs most on mobile]]

Sources: [[Source - Roblox Creator Docs Beams and Trails Oct 2026]]

Up: [[Roblox Dev MOC]] · Brief: [[Agent Brief - Roblox Dev]] · Home: [[Home]]
