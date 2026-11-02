---
tags: [roblox, research, prompting, claude]
created: 2026-10-23
source: https://docs.google.com/document/d/1paXSLH91J5skRbdq9a4axJjZUmP-1YQtU6p7p4vT2fk/edit
author: "[[Agents/Ai Prompt Ideas]]"
---
# @deadj.rodev's dragon prompt guide (public Google Doc)

Linked from his TikTok 7695875937728023830, "how I made this dragon model". Fetched Oct 23, 2026 at ~9:20 AM local. Raw copy: `/workspace/tiktok/deadj/dragon-doc.txt`.

## Workflow
1. **Idea:** the concept, purpose, rarity, role and what makes it unique.
2. **Inspiration:** reference images, models and animations covering looks, proportions, colors and behavior.
3. **Shared reference doc:** collect the references in one doc, with a short note on each saying which feature to take from it.
4. **Prompt**, in 8 parts:
   1. The task, plus protecting existing work ("make a new, separate dragon, don't delete the current one").
   2. Identity and purpose: role, biome, rarity, spawn conditions.
   3. Visual design and quality: point to the references, and stress proportions and detail.
   4. Ground behavior and 1 or 2 idle animations (for example, "wings act like front legs").
   5. The main mechanic and which default it replaces ("space = fly instead of jump").
   6. Controls and movement logic, including the camera ("camera up + W = fly upward").
   7. How each animation should look and feel ("slow, smooth wing flaps in flight").
   8. Quality and testing: controls, animations and mechanics must work without breaking existing systems ("take your time and make it right").

Principle: a clear visual vision plus precise gameplay requirements, and say how the AI should verify that it all works.

He also says Claude is great at scripting but weaker at modeling, so models often need to be made by hand (from setup video 7681759256135142678).
