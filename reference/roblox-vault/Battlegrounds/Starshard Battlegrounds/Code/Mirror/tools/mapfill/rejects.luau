-- Dev tool (not in check.sh): prints the fill counts and any hand-placed piece the rules refused.
-- Run from the repo root: lune run tools/mapfill/rejects.luau
local MapFill = require("../../src/shared/Data/MapFill")
print(#MapFill.layout.placements, #MapFill.layout.parts)
for _, r in MapFill.handRejects(MapFill.layout) do print(r) end
