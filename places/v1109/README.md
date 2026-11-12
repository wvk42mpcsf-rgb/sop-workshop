# SOP Test v1109 place file (Nov 12 2026, 8:01 AM ET build)

The exact build Tab published as SOP Test version **1109** (PRIVATE), split into 14 parts of 3 MB (GitHub's API limit).
- Size: 42,459,661 bytes · SHA-256: `e093c7801327def72665a0b0f4fff443db8de53df4dcf8c3a3f1d260949d96d4`

## Put it back together
**Mac / Linux / Git Bash:**
```
cat surviveonpillars-v1109.rbxl.part* > surviveonpillars-v1109.rbxl
shasum -a 256 surviveonpillars-v1109.rbxl   # must match the SHA-256 above
```
**Windows PowerShell:**
```
Get-Content surviveonpillars-v1109.rbxl.part* -Encoding Byte -ReadCount 0 | Set-Content surviveonpillars-v1109.rbxl -Encoding Byte
Get-FileHash surviveonpillars-v1109.rbxl -Algorithm SHA256
```
(PowerShell 7: use `-AsByteStream` instead of `-Encoding Byte`.)
**Windows cmd:** `copy /b surviveonpillars-v1109.rbxl.part00+surviveonpillars-v1109.rbxl.part01+... surviveonpillars-v1109.rbxl` (all 14 in order).

Then open the .rbxl in Roblox Studio. It's the same as File → Open from the SOP Test place at version 1109.
Note: the copies in `live-v1109/` have the owner's name and IDs removed; the place file itself is the real, unedited build.
