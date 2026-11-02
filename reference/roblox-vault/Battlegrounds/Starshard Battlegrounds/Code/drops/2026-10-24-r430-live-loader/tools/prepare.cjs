// Author: Lead Dev's Codex. Hash-bound refreshed-source port; does not assign a commit from stale BRANCH.md.
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto'),assert=require('node:assert/strict');
const root=path.resolve(__dirname,'..'),mirror=path.resolve(root,'../../Mirror'),branch=path.resolve(root,'../../Branches/v39-m1-anim');
const read=p=>fs.readFileSync(p,'utf8').replace(/\r\n/g,'\n');
const write=(p,s)=>{fs.mkdirSync(path.dirname(p),{recursive:true});fs.writeFileSync(p,s);};
const sha=s=>crypto.createHash('sha256').update(s).digest('hex');
const blob=s=>crypto.createHash('sha1').update(`blob ${Buffer.byteLength(s)}\0`).update(s).digest('hex');
const manifest=read(path.join(mirror,'MANIFEST.txt')),delivery=read(path.join(branch,'v39-m1-anim.diff'));
const hashes=new Map([...manifest.matchAll(/^([a-f0-9]{64})  (.+)$/gm)].map(m=>[m[2],m[1]]));
const master='5c8a07877468c53251211f2553d3f3a2988aa442';assert(manifest.includes('master '+master));
function apply(p){const section=delivery.split('diff --git ').find(s=>s.startsWith(`a/${p} b/${p}\n`));assert(section,p);let source='';if(fs.existsSync(path.join(mirror,p))){const raw=fs.readFileSync(path.join(mirror,p));assert.equal(sha(raw),hashes.get(p));source=read(path.join(mirror,p));}let lines=source?source.trimEnd().split('\n'):[],delta=0;for(const h of section.split(/(?=^@@ )/m).slice(1)){const header=h.slice(0,h.indexOf('\n')).match(/^@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))? @@/);assert(header);const body=h.slice(h.indexOf('\n')+1).replace(/\n$/,'').split('\n').filter(s=>s[0]!=='\\');const old=body.filter(s=>s[0]!=='+'&&s[0]!=='\\').map(s=>s.slice(1)),next=body.filter(s=>s[0]!=='-'&&s[0]!=='\\').map(s=>s.slice(1));const pos=Math.max(0,+header[1]-1)+delta;assert.equal(lines.slice(pos,pos+old.length).join('\n'),old.join('\n'),p);lines.splice(pos,old.length,...next);delta+=next.length-old.length;}const after=lines.join('\n')+'\n';const expected=section.match(/^index [a-f0-9]+\.\.([a-f0-9]+)/m);if(expected)assert(blob(after).startsWith(expected[1]),p+' git blob');return {source,after};}
const inputs=[];
for(const p of ['src/client/Controllers/CombatFx.luau','src/client/Vfx/M1Anim.luau','src/shared/Logic/M1AnimLogic.luau']){const reconstructed=apply(p).after,observed=read(path.join(branch,p));assert.equal(reconstructed,observed,p+' delivered snapshot');write(path.join(root,'base',p),observed);inputs.push({path:p,sha256:sha(observed),gitBlob:blob(observed)});}
const config=apply('src/shared/Config.luau').after;
const ids=['128551904943775','138807584495608','96054027037554','113852754664169','81422880721381','74069071934831'];for(const id of ids)assert(config.includes('rbxassetid://'+id));
write(path.join(root,'base/src/shared/Config.luau'),config);
inputs.push({path:'src/shared/Config.luau',sha256:sha(config),gitBlob:blob(config),source:'reconstructed exact diff; snapshot absent in delivery'});
let fx=read(path.join(root,'base/src/client/Controllers/CombatFx.luau'));
function replace(s,a,b){assert.equal(s.split(a).length,2,'unique context '+a.slice(0,50));return s.replace(a,b);}
fx=replace(fx,'\tlocal active = if mine then posing[mine] else nil\n\tif mine and active and active.predicted == refused.gen then','\tlocal active = if mine then posing[mine] else nil\n\tif mine then M1Anim.stop(mine) end -- authored clips have no posing entry\n\tif mine and active and active.predicted == refused.gen then');
fx=replace(fx,'function CombatFx.start()','function CombatFx.start()\n\tM1Anim.start() -- asynchronous warm-up and independent clip lifecycle');
write(path.join(root,'proposal/src/client/Controllers/CombatFx.luau'),fx);
const files=[];let patch='';
for(const p of ['src/client/Controllers/CombatFx.luau','src/client/Vfx/M1Anim.luau']){const before=read(path.join(root,'base',p)),after=read(path.join(root,'proposal',p));const old=before.trimEnd().split('\n'),next=after.trimEnd().split('\n');patch+=`diff --git a/${p} b/${p}\n--- a/${p}\n+++ b/${p}\n@@ -1,${old.length} +1,${next.length} @@\n`+old.map(s=>'-'+s).join('\n')+'\n'+next.map(s=>'+'+s).join('\n')+'\n';files.push({path:p,base:sha(before),after:sha(after)});}
write(path.join(root,'loader-cleanup.diff'),patch);
const receipt={master,author:"Lead Dev's Codex",delivery:{diffSha256:sha(delivery),branchNoteSha256:sha(fs.readFileSync(path.join(branch,'BRANCH.md'))),metadataHead:'b07dbde (stale)',exactHeadVerified:false,observedImplementation:'v39c published IDs, no Studio gate; exact delivered diff/git blobs verified'},inputs,files,patchSha256:sha(patch),publishedIdsUntouched:ids};
write(path.join(root,'manifest.json'),JSON.stringify(receipt,null,2)+'\n');console.log(JSON.stringify({sourceBlobsVerified:inputs.length,patchedFiles:files.length,exactHeadVerified:false}));
