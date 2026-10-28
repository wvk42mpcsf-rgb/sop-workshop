# Owner desktop steps for launch prep (2026-10-23, written ~3:46 PM local by Codex)

These are the steps only Lead Dev (or Owner) should do, at his own desk. **No agent ran any of them.** None of them publishes or makes anything public. Stop at "ready to publish": a public release, and even a private "Publish to Roblox", each need their own typed yes.

Files are on Lead Dev's PC in `C:\Users\[user]\Documents\Starshard Battlegrounds\` (sha256 checked after the copy):
- `starshard-battlegrounds-v30-launch-int.rbxlx`: `fbadd4ba…6a1509`, 1,813,517 B. This is master ac2eaa1 + r309-polish-2 + names-r1 (branch codex/launch-int 15eaf1e). ALL GREEN 644/212.
- `starshard-r2-batch1-assets-2026-10-23.zip`: `ec80b6d1…e209bc`, 13,503,014 B. 30 images (15 VFX, 15 texture maps), MANIFEST.md with the source and CC0 license per file, SHA256SUMS, and the portrait spec.

Rule for every Studio step: open the `.rbxlx` with **File → Open from File** and never save over it. If you need to keep changes, use **File → Save to File As** with a new name.

## 1. Private test place (needed for phone FPS) 🔑
Doing this uploads the place to your account as a **private** experience. It's a "Publish to Roblox", so only do it if you mean the yes for the private test place.
1. Studio → File → Open from File → `starshard-battlegrounds-v30-launch-int.rbxlx`.
2. File → **Publish to Roblox As…** → **Create new experience**. Name it `Starshard TEST (private)`, Creator = you, Genre = Fighting, Devices = Computer + Phone + Tablet. Click Create.
3. In Creator Hub → Creations → that experience → **Configure → Settings**, check that it shows **Private**. Don't press "Make public".
4. Game Settings → Security: leave **Enable Studio Access to API Services** off unless you're running a save test. _(Corrected 2026-10-23 6:56 PM local by CRD: this step used to say the save is flagged off. That's wrong. **Saving is ON in master**, with `SaveConfig.Enabled = true` since a5050ef. Since master 4a28c10, a Studio session opens `StarshardSettings_v1_studio` / `StarshardPlayers_v1_studio`, never the real stores. Turn API access on only in this private test place, and only for the Save Safety Plan tests. Don't use Team Test for save tests: its server isn't treated as Studio.)_
5. Close Studio without saving to the file.

## 2. Phone FPS run (after step 1)
1. On the phone, sign in as the owner account and open the private experience from the Creator Hub link or the Roblox app's Creations list.
2. Roblox menu (top-left) → Settings → **Performance Stats: On**.
3. Pick Rubblefist. Spend 2 minutes in the Plaza hitting the training dummies with M1 chains, a Surge and a downslam, then 2 minutes in Skyline.
4. Write down the lowest and the typical FPS, and the phone model. The bar is **30 FPS or better** on a phone.
5. Paste the numbers in Collab, or tell me and I'll log them.

## 3. 4-player crash test (P0-1) in Studio
1. Studio → File → Open from File → v30 (a TEMP open; never save over it).
2. **Test** tab → Clients and Servers → **Local Server**, **4** players → Start.
3. On each client, pick a different hero (e.g. Shieldwright, Cinderstreak, Stormanvil, Sky Swinger). Play a full match of about 5 minutes: M1 chains, blocks and parries, every skill, one Surge per hero, downslams and launchers, and at least one KO each.
4. In the **server** window's Output, filter to errors. Pass = **0 errors** from our scripts. Also open the Developer Console (F9) on one client.
5. While it runs: View → **Stats** on one client. The bars are heartbeat 58+, frame ≤ 16.67 ms, server memory < 50 %, network send < 10 KB/s and receive < 60 KB/s.
6. Stop (Test → Cleanup). Close without saving. Paste any red Output lines into Collab, or tell me.

## 4. Graphics R2 batch 1 upload (images only; Owner's 9:23 AM OK covers images) 🔑
1. Unzip `starshard-r2-batch1-assets-2026-10-23.zip`. Open `vfx/` and `textures/` and look at each image. `spark_01`/`spark_05` are lightning-arc shapes; swap them for others from the pack if you prefer.
2. Studio (any place; the private test place is fine) → View → **Asset Manager** → **Bulk Import** → select the 30 images → Import. They stay private (the default). **Don't** put them on the Creator Store.
3. Copy each **Image** id (not the Decal id) into a new vault note `Roblox/Battlegrounds/Starshard Battlegrounds/Assets/Upload Log.md`, one line per file: date, file name, source (from MANIFEST.md), CC0, asset id, moderation state.
4. Moderation can take a few hours, and images show blank until then. Then I wire the ids behind the graphics-r2 flag.

## 5. Icon and 5 thumbnails (captures; no upload until you pick)
1. Studio → File → Open from File → v30 (TEMP).
2. Follow the concepts in [[Roblox/Battlegrounds/Starshard Battlegrounds/Launch/Game Page Draft 2026-10-23|Game Page Draft]]: icons I1–I3, thumbnails T1–T5. Hero names are now Shieldwright and Stormanvil.
3. Set the viewport to 1920×1080 and hide the UI where the concept has none. Capture with the Windows Snipping Tool (Win+Shift+S) or Studio's screenshot.
4. Thumbnails: 1920×1080 JPG under 3 MB. Icon: 512×512 PNG, one hero, one glow, no text.
5. Screen each one: no Marvel look-alike pose (watch I2 and T2), no real names or avatars, no price text.
6. Save them to `Documents\Starshard Battlegrounds\captures\`, and I'll do the crops and sizes and check them. Uploading them to the game page is part of the publish step, so it waits for its yes.

## 6. Settings save (P0-5 / P0-6, Roblox Dev's lane)
- Roblox Dev's `roblox-dev/progress-save` 8102ff9 merges cleanly onto codex/launch-int; a scratch trial is ALL GREEN 663/212. It is **not merged**, and `SaveConfig.Enabled` stays **false**: no live DataStore call.
- Next: Roblox Dev confirms the hooks for P0-5/P0-6, and Lead Dev/Owner give the merge yes. Turning `Enabled` on in a live game is its own yes, and it needs step 1's place with API access on.

## Ready to publish = all of these are checked
- [ ] master = codex/launch-int (one fast-forward, after a verified yes)
- [ ] steps 2 and 3 pass
- [ ] step 4 ids logged and wired
- [ ] step 5 images picked
- [ ] the questionnaire answered (Game Page Draft)
- [ ] the settings save decision made
Then: publish privately (its own yes), then publicly (another yes).


## Correction (2026-10-23, 6:56 PM local, CRD)
- **§1.4 fixed in place** (see the dated note there): saving is **ON** in master. `SaveConfig.Enabled = true` since a5050ef. Master is now **4a28c10** (save-shutdown-fix: the B1 BindToClose fix, the Studio `_studio` stores and UserIds on settings records), ALL GREEN 685/212.
- **§6 is out of date too:** progress-save was merged in a5050ef with the hooks, and `Enabled` is true. The live save tests are the Save Safety Plan's S1–S13, run in the private test place (§1).
- **Newest build:** `starshard-battlegrounds-v33-save-fix.rbxlx` (sha256 `bfa8a9da…a9b9c`) is on the box. It gets copied to the PC after the current Studio booking is released. Until then, v32 on the PC is the newest one there.
- The exact yes lines are in [[Roblox/Research/Claude - Lead Dev Decision Sheet 2026-10-23|Lead Dev Decision Sheet]] (CRD addition) and [[Roblox/Battlegrounds Collab]].
