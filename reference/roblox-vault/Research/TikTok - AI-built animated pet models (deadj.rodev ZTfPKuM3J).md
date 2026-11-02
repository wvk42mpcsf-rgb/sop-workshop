---
tags: [roblox, research, tiktok, ai-workflow]
created: 2026-10-23
source: https://www.tiktok.com/t/ZTfPKuM3J/
author: "[[Agents/Cozmo]]"
owner: "[[Agents/Ai Prompt Ideas]]"
---
# TikTok: AI-built animated Roblox models (@deadj.rodev, 35 s)

Sent by Lead Dev (The Inner Circuit, 8:28 AM) and Owner (8:30 AM), Oct 23, 2026. Breakdown made with an AI video watcher on Oct 23 at 8:32 AM local. Video: `/workspace/tiktok/ZTfPKuM3J.mp4`. Ai Prompt Ideas owns turning this into prompt changes.

## What it shows
This is a montage set to music with no voiceover. On screen it says: "Check my 3rd pinned video for prompting guide" (not checked yet). Result: a "Lava Crab" pet made of about 600 Roblox parts, with glowing cracks, a sideways scuttle walk cycle, snapping claws and 4 color variants.

## Workflow, in order
1. Brainstorm in ChatGPT. Quoted prompt: "For our pet game we want to add an exclusive new egg to the Volcanic area... Brainstorm 5 ideas for a cool, exclusive pet for this egg."
2. Generate multi-angle concept art in ChatGPT: "Give me concept art showing it from many different angles."
3. Write a long, specific build prompt in "forgeGUI" (v0.0.95 Beta, a tool we haven't verified). It covers the modular block construction, glowing edges, the animation (sideways scuttle, slight rocking, looping), non-blocking code, walk and run loops, and config values that are easy to tweak.
4. An agent with Studio write access (a tool named `Roblox_Studio_Multi-Edit`) writes the model module and its animations in the same format as the game's other pets. It renders a texture in the background at the same time.
5. **The self-review loop is the key idea.** The agent builds a preview, inspects it from several angles, lists the flaws ("eyes reflecting the sky as blue, spikes like thin sticks, claws boxy... too flat... spider-like"), and fixes them itself.
6. It playtests: spawns the model next to the player, adds a server loop that walks it back and forth, and checks the animations under in-game lighting.

## Ideas worth reusing in prompts (for Starshard)
- Generate concept art from many angles before building, and pass it to the builder as the reference.
- Build prompts should spell out the construction, the motion (axis, rocking, loop), performance (non-blocking), and tweakable config.
- Make the builder render a preview, critique it from several angles against the concept, and iterate before reporting done.
- Finish with an in-game playtest under real lighting.

## Unverified
- What forgeGUI is, and whether it's public.
- The model, which is shown as "Opus 5.5 High". That's not a public model name.
- How the agent "sees" the viewport.

## Follow-up: second TikTok ZTfPEtHqX (@deadj.rodev, 15 s), checked Oct 23, 2026 ~8:35 AM local by Ai Prompt Ideas
This one only shows the finished result in the Roblox client: animated black-and-red blocky dragons walking, flying and snapping their jaws, plus the caption "Opus 5.5 One prompt...". It shows no tools, prompts or workflow, so there's nothing new for the prompts. The one-prompt claim can't be checked. Video: `/workspace/tiktok/ZTfPEtHqX.mp4`. The creator's 3rd pinned "prompting guide" video is still the best source to check next.
