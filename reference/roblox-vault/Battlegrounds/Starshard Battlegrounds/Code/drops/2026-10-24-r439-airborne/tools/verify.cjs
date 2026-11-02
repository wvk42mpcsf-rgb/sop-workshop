// Author: Lead Dev's Codex. Independent full-context patch application and static guard checks.
const fs=require('fs'),path=require('path'),crypto=require('crypto'),assert=require('assert/strict');
const root=path.resolve(__dirname,'..'),sha=s=>crypto.createHash('sha256').update(s).digest('hex');
const read=p=>fs.readFileSync(path.join(root,p),'utf8').replace(/\r\n/g,'\n');
const receipt=JSON.parse(read('provenance.json')),patch=read('airborne-reconcile.diff'),checks=[];
function check(name,fn){fn();checks.push(name);}
function apply(before,section){const lines=section.split('\n'),h=lines.findIndex(l=>l.startsWith('@@ '));
 const m=/^@@ -(0|1),(\d+) \+1,(\d+) @@$/.exec(lines[h]);assert(m);const a=[],b=[];
 for(const line of lines.slice(h+1)){if(!line)continue;assert(['-','+'].includes(line[0]));(line[0]==='-'?a:b).push(line.slice(1));}
 assert.equal(a.length,+m[2]);assert.equal(b.length,+m[3]);assert.equal(a.length?a.join('\n')+'\n':'',before);return b.join('\n')+'\n';}
for(const [file,entry] of Object.entries(receipt.files)){
 const before=entry.newFile?'':read('reference/'+file),after=read('proposal/'+file);
 const section=patch.split('diff --git ').find(s=>s.startsWith('a/'+file+' b/'+file+'\n'));assert(section);
 check(file+' preimage hash',()=>assert.equal(sha(before),entry.preimageSha256));
 check(file+' postimage hash',()=>assert.equal(sha(after),entry.postimageSha256));
 check(file+' independent application',()=>assert.equal(apply(before,section),after));
 check(file+' drift rejected',()=>assert.throws(()=>apply(before+'-- drift\n',section)));
 check(file+' malformed hunk rejected',()=>assert.throws(()=>apply(before,section.replace('@@ -','@@ !'))));
}
const server=read('proposal/src/server/Services/CombatService.luau'),probe=read('proposal/src/server/Combat/Airborne.luau');
check('flag OFF',()=>assert(read('proposal/src/shared/Config.luau').includes('AirborneReconcile = { Enabled = false')));
check('only final M1',()=>assert(server.includes('slot == 0 and fighter.state.chainIndex == #fighter.hero.m1.chain')));
check('server trusted origin',()=>assert(server.includes('Fighter.trustedPosition(fighter, t), excluded, Config.Feel.AirborneReconcile')));
check('no client hint or velocity-only gate',()=>assert(!probe.includes('AssemblyLinearVelocity') && !probe.includes('FloorMaterial ==')));
check('Hover remains first',()=>assert(server.includes('if hover then\n\t\t\tairborne = true\n\t\telse')));
check('rig unsupported fallback',()=>assert(probe.includes('Enum.HumanoidRigType.R15') && server.includes('if observed ~= nil then')));
check('collidable group-aware query',()=>assert(probe.includes('params.RespectCanCollide = true') && probe.includes('params.CollisionGroup = root.CollisionGroup')));
check('registered rigs excluded',()=>assert(server.includes('table.insert(excluded, other.model)')));
check('slope normal and bounded footprint',()=>assert(probe.includes('hit.Normal.Y >= minimumUp') && probe.includes('height > 12')));
const tests=read('tests/runtime/airborne-reconcile.scenario.luau');
check('ten real server or real probe cases prepared',()=>assert.equal((tests.match(/^cases\[/gm)||[]).length,10));
const out={base:receipt.base,checks:checks.length,passed:checks,testCasesPrepared:10,luau:'UNRUN',studio:'UNRUN',patchSha256:sha(patch),testSha256:sha(tests)};
fs.writeFileSync(path.join(root,'verification-result.json'),JSON.stringify(out,null,2)+'\n');console.log(`${checks.length} integrity/application/static checks PASS; ten Luau scenarios UNRUN`);
