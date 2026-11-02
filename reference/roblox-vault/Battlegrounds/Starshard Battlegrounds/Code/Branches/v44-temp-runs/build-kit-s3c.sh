#!/bin/bash
# TEMP-only v44 R472 kit places from /tmp/v44base (d4d6b3c + blink + atomic postprocess). Never overwrites a build.
set -e
export PATH=$HOME/.rokit/bin:$PATH
H=/workspace/launch/v44/r472
OUTD=/workspace/launch/v44/r472/places; mkdir -p $OUTD
for MODE in off; do
  D=/tmp/v44kit-s3c-$MODE
  rm -rf $D && cp -a /tmp/v44base $D
  cd $D
  echo "atomic Net (pre-instrument): $(sha256sum src/server/Net.luau)"
  python3 $H/instrument_net.py src/server/Net.luau
  echo "instrumented Net (TEMP kit only): $(sha256sum src/server/Net.luau)"
  cp $H/V44Kit-s3c.server.luau src/server/V44Kit.server.luau
  cp $H/V44Kit.client.luau src/client/V44Kit.client.luau
  python3 - "$MODE" <<'PY'
import json,sys
mode=sys.argv[1]
p='default.project.json'; j=json.load(open(p))
a=j['tree']['ReplicatedStorage'].setdefault('$attributes',{})
a['V44Kit']={'Bool':True}; a['V44Build']={'String':'v44-d4d6b3c-s3c-'+mode}
a['V44Kind']={'String':'r472'}; a['V44Players']={'Float64':2}
json.dump(j,open(p,'w'),indent=2)
if mode=='on':
    c=open('src/shared/Config.luau').read()
    for k in ('NetAtomic','AjuRagdoll'):
        old='\t%s = { Enabled = false },'%k; assert c.count(old)==1,k; c=c.replace(old,'\t%s = { Enabled = true }, -- TEMP v44 kit ON place only'%k)
    open('src/shared/Config.luau','w').write(c)
PY
  grep -n "NetAtomic = \|AjuRagdoll = " src/shared/Config.luau
  OUT=$OUTD/starshard-v44-tmp-r472s3c-$MODE-d4d6b3c.rbxlx
  test ! -e $OUT
  rojo build default.project.json -o $OUT
  sha256sum $OUT; echo "R472_ATOMIC=$(grep -c R472_ATOMIC $OUT) counters=$(grep -c R472KIT_TMP_COUNTERS $OUT) kit=$(grep -c V44Kit $OUT)"
done
echo KIT-BUILT
