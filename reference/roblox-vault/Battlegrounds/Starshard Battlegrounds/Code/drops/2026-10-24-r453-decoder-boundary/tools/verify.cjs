// Author: Lead Dev's Codex. Read-only delivered evidence review and independent exact patch verification.
const fs=require('fs'),path=require('path'),crypto=require('crypto'),assert=require('assert');
const root=path.resolve(__dirname,'..'),code=path.resolve(root,'../..'),branch=path.join(code,'Branches/v39h-r442-instrumentation');
const read=p=>fs.readFileSync(p,'utf8'),sha=b=>crypto.createHash('sha256').update(b).digest('hex');
const checks=[];function check(name,fn){try{fn();checks.push({name,pass:true});}catch(e){checks.push({name,pass:false,error:e.message});}}
let manifest=0;for(const line of read(path.join(branch,'SHA256SUMS.txt')).trim().split('\n')){
 const m=line.match(/^([a-f0-9]{64})\s+(.+?)\r?$/);if(!m)throw Error('manifest line');manifest++;
 check('manifest '+m[2],()=>assert.equal(sha(fs.readFileSync(path.join(branch,m[2]))),m[1]));
}
// Independent unified-hunk applier: context/removal bytes and positions must agree.
function apply(old,patch){const a=old.split('\n'),lines=patch.split('\n'),out=[];let cursor=0,k=0;
 while(k<lines.length){const m=lines[k++].match(/^@@ -(\d+),(\d+) \+(\d+),(\d+) @@/);if(!m)continue;
  const pos=+m[1]-1;out.push(...a.slice(cursor,pos));cursor=pos;let minus=0,plus=0;
  while(k<lines.length&&!lines[k].startsWith('@@')&&!lines[k].startsWith('--- ')&&!lines[k].startsWith('diff --git')&&lines[k]!==''){
   const s=lines[k++],t=s[0],v=s.slice(1);if(t===' '||t==='-'){assert.equal(a[cursor++],v);minus++;}if(t===' '||t==='+'){out.push(v);plus++;}
  }assert.equal(minus,+m[2]);assert.equal(plus,+m[4]);
 }out.push(...a.slice(cursor));return out.join('\n');}
const prov=JSON.parse(read(path.join(root,'provenance.json'))),diff=read(path.join(root,'decoder-boundary.diff'));
for(const f of prov.files){const old=read(path.join(root,'reference',f.path)),next=read(path.join(root,'proposal',f.path));
 check('reference '+f.path,()=>assert.equal(sha(old),f.reference));check('delivered '+f.path,()=>assert.equal(old,read(path.join(branch,'src',f.path))));
 check('proposal '+f.path,()=>assert.equal(sha(next),f.proposal));
 const section=diff.split('--- a/'+f.path+'\n')[1].split('--- a/')[0];check('exact hunk application '+f.path,()=>assert.equal(apply(old,section),next));
}
const d449=path.join(code,'drops/2026-10-24-r449-dash-camera');
check('SurgeCamera proposal byte-equal',()=>assert.equal(sha(fs.readFileSync(path.join(d449,'proposal/src/client/Controllers/SurgeCamera.luau'))),sha(fs.readFileSync(path.join(branch,'src/src/client/Controllers/SurgeCamera.luau')))));
const state={};for(const p of ['src/client/Vfx/Feel.luau','src/client/Controllers/SurgeCamera.luau','src/shared/Config.luau'])state[p]=read(path.join(d449,'reference',p));
state['src/client/Controllers/CombatFx.luau']=read(path.join(code,'drops/2026-10-24-r447-contact-feedback/reference/src/client/Controllers/CombatFx.luau'));
for(const patch of ['4b76954.patch','a6f7e40.patch','ea3091d.patch','4f05cbf.patch']){
 const contents=read(path.join(branch,'diffs',patch));for(const section of contents.split('diff --git ').slice(1)){
  const p=section.match(/^a\/(.*?) b\//)[1];if(!(p in state))continue;
  check('reconstruct '+patch+' '+p,()=>{state[p]=apply(state[p],section);});
 }
}
for(const p in state)check('final source '+p,()=>assert.equal(state[p],read(path.join(branch,'src',p))));
const dec=JSON.parse(read(path.join(branch,'evidence/decoder-results.json'))),studio=JSON.parse(read(path.join(branch,'evidence/studio-run1-results.json'))),r447=JSON.parse(read(path.join(branch,'evidence/studio-r447-results.json'))),r449=JSON.parse(read(path.join(branch,'evidence/studio-r449-results.json')));
const boundary=read(path.join(root,'proposal/src/server/Test/DecoderBoundary.luau')),probe=read(path.join(root,'proposal/src/server/Test/DecoderProbe.luau')),runner=read(path.join(root,'proposal/tests/r442/decoder.luau'));
check('OFF exact callback identity',()=>assert(boundary.includes('return callback, summary')));
check('ON type checks precede decoder',()=>assert(boundary.indexOf('typeof(bytes)')<boundary.indexOf('pcall(callback')));
check('anonymous bounded fault accounting',()=>assert(boundary.includes('math.min(decoderFaults + 1, 1000000)')));
check('no raw error logging',()=>assert(!/warn\(|print\(|tostring\(/.test(boundary)));
check('private Studio preboot opt-in',()=>assert(probe.includes('RunService:IsStudio() and RS:GetAttribute("R453DecodeGuardEnabled") == true')));
check('direct and remote share boundary',()=>assert(probe.includes('decoder = guarded')&&probe.includes('guarded(player, bytes, instances)')));
check('runner opt-in before boot',()=>assert(runner.indexOf('SetAttribute("R453DecodeGuardEnabled"')<runner.indexOf('local s = Boot.server(world)')));
check('seven actual-module controls prepared',()=>assert.equal((read(path.join(root,'tests/DecoderBoundary.spec.luau')).match(/test\("/g)||[]).length,7));
function arrays(x){if(Array.isArray(x))return [x,...x.flatMap(arrays)];return x&&typeof x==='object'?Object.values(x).flatMap(arrays):[];}
const rows=arrays(studio).flat().filter(x=>x&&typeof x==='object'&&!Array.isArray(x)&&(x.case||x.parseError));
const summary={manifestEntries:manifest,decoder:{pass:dec.decoder.filter(x=>x.status==='pass').length,fail:dec.decoder.filter(x=>x.status==='fail').length,failedCases:dec.decoder.filter(x=>x.status==='fail').map(x=>x.case),meta:dec.meta},r442Rows:rows.map(x=>({case:x.case,player:x.player,role:x.role,parseError:x.parseError,ok:x.ok,checksPass:x.checksPass,checksFail:x.checksFail,stressHeld:x.stressHeld,stressIssued:x.stressIssued,err:x.err})),r447: Object.fromEntries(Object.entries(r447.cases).map(([name,clients])=>[name,Object.fromEntries(Object.entries(clients).map(([c,v])=>[c,{balls:v.ballCount,liveAfter:v.liveBallsAfterSettle,settings:v.settings,fps:v.fps}]))])),r447Server:r447.server,r449Runs:Object.fromEntries(Object.entries(r449.runs).map(([k,v])=>[k,{rows:v.rows.filter(x=>x.client==='client-A'),order:v.order}])),checks};
fs.writeFileSync(path.join(root,'verification-result.json'),JSON.stringify(summary,null,2)+'\n');
console.log(JSON.stringify({checks:checks.length,pass:checks.filter(x=>x.pass).length,fail:checks.filter(x=>!x.pass),manifestEntries:manifest},null,2));
if(checks.some(x=>!x.pass))process.exitCode=1;
