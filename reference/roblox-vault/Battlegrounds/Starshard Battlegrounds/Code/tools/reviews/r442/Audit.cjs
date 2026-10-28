// Author: Lead Dev's Codex. v39g exact received delta audit; no Luau/Studio execution.
const fs=require('fs'),path=require('path'),crypto=require('crypto'),assert=require('assert/strict');
const code=path.resolve(__dirname,'../../..'), branch=path.join(code,'Branches/v39d-m1v3-neon');
const read=p=>fs.readFileSync(p,'utf8').replace(/\r\n/g,'\n'), get=f=>read(path.join(branch,f));
const hash=s=>crypto.createHash('sha256').update(s).digest('hex');
const blob=s=>crypto.createHash('sha1').update(Buffer.concat([Buffer.from(`blob ${Buffer.byteLength(s)}\0`),Buffer.from(s)])).digest('hex');
const checks=[],files=[];function check(name,fn){fn();checks.push(name);}
const diff=get('v39d-m1v3-neon.diff'),delta=get('v39g-3fdc8a2..e83b9f1.diff');
for(const section of diff.split('diff --git ').slice(1)){
 const name=section.match(/^a\/(.+) b\/\1\n/)[1], expected=section.match(/^index [0-9a-f]+\.\.([0-9a-f]+)/m)[1];
 const s=get(name),lines=s.split('\n');check(name+' blob',()=>assert(blob(s).startsWith(expected)));
 for(const hunk of section.split(/(?=^@@ )/m).slice(1)){
  const h=hunk.match(/^@@ -\d+(?:,\d+)? \+(\d+)(?:,(\d+))? @@[^\n]*\n/);
  const rows=hunk.slice(h[0].length).split('\n').filter(x=>x[0]===' '||x[0]==='+').map(x=>x.slice(1));
  check(name+' postimage hunk '+h[1],()=>{assert.equal(rows.length,h[2]===undefined?1:+h[2]);assert.deepEqual(lines.slice(+h[1]-1,+h[1]-1+rows.length),rows);});
 }
 files.push({path:name,sha256:hash(s),gitBlob:blob(s)});
}
const frozen=path.join(code,'drops/2026-10-24-r442-two-client/reference');
const preimages={
 'src/client/Controllers/Motion.luau':path.join(code,'drops/2026-10-24-r437-motion-handover/reference/src/client/Controllers/Motion.luau'),
 'src/server/Services/CombatService.luau':path.join(frozen,'src/server/Services/CombatService.luau'),
 'src/shared/Config.luau':path.join(frozen,'src/shared/Config.luau'),
 'tests/runtime/harness/World.luau':path.join(code,'Mirror/tests/runtime/harness/World.luau')
};
for(const section of delta.split('diff --git ').slice(1)){
 const name=section.match(/^a\/(.+) b\/\1\n/)[1],index=section.match(/^index ([0-9a-f]+)\.\.([0-9a-f]+)/m);
 const a=preimages[name]?read(preimages[name]):'';let cursor=0,out=[];const lines=a?a.trimEnd().split('\n'):[];
 check(name+' delta preimage blob',()=>assert(a?blob(a).startsWith(index[1]):/^0+$/.test(index[1])));
 for(const hunk of section.split(/(?=^@@ )/m).slice(1)){
  const h=hunk.match(/^@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))? @@[^\n]*\n/),start=Math.max(0,+h[1]-1);
  out.push(...lines.slice(cursor,start));cursor=start;
  const rows=hunk.slice(h[0].length).split('\n').filter(x=>[' ','+','-'].includes(x[0]));let old=0,next=0;
  for(const row of rows){if(row[0]!=='+' ){assert.equal(lines[cursor++],row.slice(1));old++;}if(row[0]!=='-'){out.push(row.slice(1));next++;}}
  assert.equal(old,h[2]===undefined?1:+h[2]);assert.equal(next,h[4]===undefined?1:+h[4]);
 }
 out.push(...lines.slice(cursor));check(name+' exact delta application',()=>assert.equal(out.join('\n')+'\n',get(name)));
}
function tokens(s){const list=s.match(/--\[\[[\s\S]*?\]\]|--[^\n]*|\[\[[\s\S]*?\]\]|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|`(?:\\.|[^`\\])*`|[A-Za-z_][A-Za-z_0-9]*|\d+(?:\.\d+)?|\S/g).filter(t=>!t.startsWith('--'));return list.filter((t,i)=>!(t===','&&list[i+1]==='}'));}
const motionDrop=path.join(code,'drops/2026-10-24-r437-motion-handover'),airDrop=path.join(code,'drops/2026-10-24-r439-airborne');
check('Motion exact proposal source',()=>assert.equal(get('src/client/Controllers/Motion.luau'),read(path.join(motionDrop,'proposal/src/client/Controllers/Motion.luau'))));
check('Airborne proposal token identity',()=>assert.deepEqual(tokens(get('src/server/Combat/Airborne.luau')),tokens(read(path.join(airDrop,'proposal/src/server/Combat/Airborne.luau')))));
const motionSpec=get('tests/MotionHandover.spec.luau').replace(/\n\tfunction humanoid:IsA\(class\)[\s\S]*?\n\tend/,'').replace(/\n\tfunction root:IsA\(class\)[\s\S]*?\n\tend/,'');
check('seven Motion cases preserve assertions after only IsA fixture fix',()=>assert.deepEqual(tokens(motionSpec),tokens(read(path.join(motionDrop,'tests/MotionHandover.spec.luau')))));
const oldAir=read(path.join(airDrop,'tests/runtime/airborne-reconcile.scenario.luau')).replace('local Boot = require("./harness/Boot")','local Boot = require("./harness/Boot")\nlocal Inst = require("./harness/Instance")').replace(/f\.humanoid\.FloorMaterial = (Enum\.Material\.\w+)/g,'Inst.rawSet(f.humanoid, "FloorMaterial", $1)');
check('ten Airborne cases preserve assertions after rawSet fixture fix',()=>assert.deepEqual(tokens(get('tests/runtime/airborne-reconcile.scenario.luau')),tokens(oldAir)));
const server=get('src/server/Services/CombatService.luau'),config=get('src/shared/Config.luau');
for(const flag of ['MotionHandover','AirborneReconcile'])check(flag+' default OFF under Feel',()=>assert(new RegExp(flag+'\\s*=\\s*{\\s*Enabled\\s*=\\s*false').test(config)));
check('actual Airborne gate path is Feel, not top-level',()=>assert(server.includes('Config.Feel.AirborneReconcile.Enabled')));
check('trusted geometry precedes tryMove',()=>assert(server.indexOf('Fighter.trustedPosition(fighter, t)',server.indexOf('function CombatService.requestMove'))<server.indexOf('FighterState.tryMove',server.indexOf('function CombatService.requestMove'))));
const r440=JSON.parse(read(path.resolve(__dirname,'../r440/source-audit.json')));
for(const file of ['src/client/Controllers/CombatFx.luau','src/client/Controllers/Input.luau','src/client/Vfx/M1Anim.luau','src/shared/Logic/OwnerAck.luau','net/game.blink']) check(file+' unchanged since R440',()=>assert.equal(hash(get(file)),r440.files.find(x=>x.path===file).sha256));
const result={declaredBase:'3fdc8a2f43e3d6b40a07c9bf96fe77b31ce82c4c',declaredHead:'e83b9f194839bbf8aad18b069afa420547d3dab4',passed:true,checks:checks.length,details:checks,files,diffSha256:hash(diff),deltaSha256:hash(delta),luauExecuted:false,studioExecuted:false,crdReportedTests:{default:[760,249],flagsOn:[760,249]},generatedEndpointsVerified:false,buildVerified:false};
fs.writeFileSync(path.join(__dirname,'source-audit.json'),JSON.stringify(result,null,2)+'\n');console.log(JSON.stringify({checks:checks.length,files:files.length,passed:true}));
