# Playbook: safe publish

A publish replaces the whole game. This is the only safe way. Do every step, every time.

## Before you start

- [ ] **Tell the owner** in one line what you are about to change. If it is not something he already approved, wait for his OK.
- [ ] Make sure **nobody else is publishing or testing.** If he says someone is testing, stop and wait.

## 1. Find the live version

- [ ] Probe the asset delivery API: version N, N+1, N+2 … until it answers "not found". The highest that exists is live. (As of 2026-10-30 that is **v567**.)
- [ ] Do **not** use the version-less "latest" link to decide; it has served a stale copy.

## 2. Download that exact version and keep it

- [ ] Download version N **by number**. Save it as `pre-vN.rbxl` and never modify that file. It is your rollback.

## 3. Prove the download is the real game

- [ ] Run `tools/verify-place.luau pre-vN.rbxl`. Expect about **31 MB, 1,263 scripts, 17 rigs, ~374 textured MeshParts (110 in KitRigs), 9 textured Decals, 20 textured Beams**.
- [ ] If anything is low, **stop** and tell the owner. Someone may already have broken it; the fix is a rollback, not your change.

## 4. Make the change inside the download

- [ ] Open `pre-vN.rbxl` (Studio or a script), make **only** the change you were asked for, save as `candidate.rbxl`.
- [ ] Never start from an empty place, a template, the repo's `place/` folder or an older download.
- [ ] Do not touch locked systems (list in `01-SAFETY.md`). Do not delete `SOPv…_Removed` folders. Move anything you replace into a new `ServerStorage.SOPv<N+1>_Removed` folder so it can be put back.

## 5. Prove the candidate

- [ ] `tools/verify-place.luau candidate.rbxl pre-vN.rbxl`. Every count equal (or higher only by what you added). Size within a few hundred KB.
- [ ] Hash every locked script's `Source` in both files: all byte-identical.
- [ ] List exactly which scripts and objects changed. That list goes in your message to the owner.
- [ ] Secret scan the changed scripts: no keys, cookies, tokens, passwords, webhooks.
- [ ] Player-facing text says "blessing", never "power" or "kit".

## 6. Re-check, then publish

- [ ] **Probe the version number again.** If it moved since step 1, someone else published: throw your candidate away and restart from step 1.
- [ ] Publish `candidate.rbxl`. Note the new version number.

## 7. Verify after

- [ ] Download the new version **by number** and run `verify-place.luau` on it against `candidate.rbxl`.
- [ ] Confirm the game is still **PRIVATE** (read only; never send a change to the universe).
- [ ] Look at it in the real client (`real-client-test.md`) when the change is visible.

## 8. Tell the owner

One short message: what changed, the new version number, what you checked, what you did **not** check, and "roll back = publish vN again". Add a picture if the change is visible.
