# tools/mapfill (dev only, not in check.sh)

Regenerate the numbers and the top-down image for the Neon Nexus fill (`src/shared/Data/MapFill.luau`):

```
rojo sourcemap default.project.json -o sourcemap.json
lune run tools/mapfill/dump.luau /tmp/after.json      # every BasePart of the real built map
python3 tools/mapfill/coverage.py /tmp/after.json     # cover % at chest height per district / streets
python3 tools/mapfill/overlap.py /tmp/after.json      # fill vs existing collidables
lune run tools/mapfill/layout.luau /tmp/layout.json   # fight circles, spawns, clusters for the render
python3 tools/mapfill/render.py /tmp/after.json out.png "title" /tmp/layout.json
lune run tools/mapfill/rejects.luau                   # hand-placed pieces the rules refused
```

The "before" dump is the same dump.luau run on master (28dd3dc).
