// Author: Lead Dev's Codex. Independent standard-unified-hunk applier and narrow source contracts.
const fs=require('fs'),path=require('path'),crypto=require('crypto'),assert=require('assert/strict');
const root=path.resolve(__dirname,'..'),read=p=>fs.readFileSync(path.join(root,p),'utf8');
const sha=s=>crypto.createHash('sha256').update(s).digest('hex');
const receipt=JSON.parse(read('provenance.json')),details=[];
function check(name,fn){fn();details.push(name);}
function apply(before,section){
 const input=before.trimEnd().split('\n'),output=[];let cursor=0;
 const hunks=[...section.matchAll(/^@@ -(\d+),(\d+) \+(\d+),(\d+) @@\n/gm)]; assert(hunks.length);
 for(let i=0;i<hunks.length;i++){
  const h=hunks[i],start=+h[1]-1;assert(start>=cursor);output.push(...input.slice(cursor,start));
  assert.equal(output.length,+h[3]-1,'new hunk position');
  const body=section.slice(h.index+h[0].length,i+1<hunks.length?hunks[i+1].index:section.length);
  const rows=body.replace(/\n$/,'').split('\n');let consumed=0,produced=0;
  for(const row of rows){
   assert([' ','-','+'].includes(row[0]),'hunk prefix');
   if(row[0]!=='+' ){assert.equal(input[start+consumed],row.slice(1),'exact context');consumed++;}
   if(row[0]!=='-'){output.push(row.slice(1));produced++;}
  }
  assert.equal(consumed,+h[2]);assert.equal(produced,+h[4]);cursor=start+consumed;
 }
 return output.concat(input.slice(cursor)).join('\n')+'\n';
}
const diff=read('contact-feedback.diff');
check('exact base',()=>assert.equal(receipt.base,'e83b9f194839bbf8aad18b069afa420547d3dab4'));
const sections=diff.split('diff --git ').slice(1);
check('two files and three small hunks',()=>{assert.equal(sections.length,2);assert.equal([...diff.matchAll(/^@@ /gm)].length,3);assert(diff.split('\n').length<85);});
for(const section of sections){
 const file=section.match(/^a\/(.+) b\/\1\n/)[1],before=read('reference/'+file),after=read('proposal/'+file);
 check(file+' preimage digest',()=>assert.equal(sha(before),receipt.files[file].preimageSha256));
 check(file+' postimage digest',()=>assert.equal(sha(after),receipt.files[file].postimageSha256));
 check(file+' exact standard hunk application',()=>assert.equal(apply(before,section),after));
 check(file+' drift rejection',()=>assert.throws(()=>apply('--drift\n'+before,section)));
 check(file+' malformed count rejection',()=>assert.throws(()=>apply(before,section.replace(/@@ -(\d+),\d+ /,'@@ -$1,999999 '))));
}
const current=read('proposal/src/client/Controllers/CombatFx.luau'),before=read('reference/src/client/Controllers/CombatFx.luau');
const marker='-- R447: optional contact feedback',start=current.indexOf(marker),end=current.indexOf('local function shockRing',start);
const helper=current.slice(start,end);
check('OFF default',()=>assert(read('proposal/src/shared/Config.luau').includes('ContactFeedback = { Enabled = false }')));
check('only one helper and visible handler call',()=>assert.equal(current.split('contactFlash(').length,3));
check('existing feedback and game behavior untouched',()=>{
 const restored=current.slice(0,start)+current.slice(end);
 assert.equal(restored.replace('\t\tif visible then\n\t\t\tcontactFlash(data.Position, color, big)\n\t\tend','\t\tif visible and VfxBudget.claim(0.22) then\n\t\t\tflash(data.Position, color, if big then 6 else 3.5, 0.22)\n\t\tend'),before);
});
check('OFF branch keeps old claim and renderer',()=>assert(helper.includes('if not Config.Feel.ContactFeedback.Enabled then\n\t\tif VfxBudget.claim(duration) then\n\t\t\tflash(position, color, size, duration)')));
check('none is checked before optional budget allocation',()=>assert(helper.indexOf('if mode == "none"')<helper.indexOf('VfxBudget.claim(duration + 0.05)')));
check('live mode and reduced motion sampled per contact',()=>{assert(helper.includes('local mode = VfxBudget.worldFlashMode()'));assert(helper.includes('if mode == "flash" and VfxBudget.reducedMotion() then'));});
check('dim pooled fallback and single admitted ON ball',()=>{assert(helper.includes('steadyGlow(position, color, size * 0.5, duration)'));assert.equal(helper.split('VfxBudget.claim(duration + 0.05)').length,2);});
check('no effect allocation or remote in helper',()=>assert(!/Instance\.new|Net\.|HitAudio\.|HitVfx\.|SurgeCamera\./.test(helper)));
check('only Config addition',()=>assert.equal(read('proposal/src/shared/Config.luau').replace('\t\t-- R447: settings-aware contact ball; private acceptance required before enabling.\n\t\tContactFeedback = { Enabled = false },\n',''),read('reference/src/shared/Config.luau')));
check('prepared controls discoverable',()=>assert.equal([...read('tests/ContactFeedback.spec.luau').matchAll(/^cases\[/gm)].length,10));
const result={base:receipt.base,passed:true,checks:details.length,details,diffSha256:sha(diff),behavioralCasesPrepared:10,luauExecuted:false,strictExecuted:false,studioExecuted:false};
fs.writeFileSync(path.join(root,'verification-result.json'),JSON.stringify(result,null,2)+'\n');
console.log(JSON.stringify(result));
