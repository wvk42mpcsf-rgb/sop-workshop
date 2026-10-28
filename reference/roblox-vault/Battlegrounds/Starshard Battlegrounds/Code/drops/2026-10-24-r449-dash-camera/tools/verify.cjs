// Author: Lead Dev's Codex. Independent standard-hunk application and narrow static contracts.
const fs=require('fs'),path=require('path'),crypto=require('crypto'),assert=require('assert/strict');
const root=path.resolve(__dirname,'..'),read=p=>fs.readFileSync(path.join(root,p),'utf8');
const sha=s=>crypto.createHash('sha256').update(s).digest('hex');
const receipt=JSON.parse(read('provenance.json')),details=[];
function check(name,fn){fn();details.push(name);}
function apply(before,section){
 const input=before.trimEnd().split('\n'),output=[];let cursor=0;
 const hunks=[...section.matchAll(/^@@ -(\d+),(\d+) \+(\d+),(\d+) @@\n/gm)];assert(hunks.length);
 for(let i=0;i<hunks.length;i++){
  const h=hunks[i],start=+h[1]-1;assert(start>=cursor);output.push(...input.slice(cursor,start));assert.equal(output.length,+h[3]-1);
  const body=section.slice(h.index+h[0].length,i+1<hunks.length?hunks[i+1].index:section.length);
  let consumed=0,produced=0;
  for(const row of body.replace(/\n$/,'').split('\n')){
   assert([' ','-','+'].includes(row[0]));
   if(row[0]!=='+'){assert.equal(input[start+consumed],row.slice(1));consumed++;}
   if(row[0]!=='-'){output.push(row.slice(1));produced++;}
  }
  assert.equal(consumed,+h[2]);assert.equal(produced,+h[4]);cursor=start+consumed;
 }
 return output.concat(input.slice(cursor)).join('\n')+'\n';
}
const diff=read('dash-camera.diff'),sections=diff.split('diff --git ').slice(1);
check('exact base',()=>assert.equal(receipt.base,'e83b9f194839bbf8aad18b069afa420547d3dab4'));
check('only three product files with bounded context hunks',()=>{assert.equal(sections.length,3);assert(diff.split('\n').length<160);assert(!/src\/server|net\/|Controllers\/Motion/.test(diff));});
for(const section of sections){
 const file=section.match(/^a\/(.+) b\/\1\n/)[1],before=read('reference/'+file),after=read('proposal/'+file);
 check(file+' preimage digest',()=>assert.equal(sha(before),receipt.files[file].preimageSha256));
 check(file+' postimage digest',()=>assert.equal(sha(after),receipt.files[file].postimageSha256));
 check(file+' exact standard-hunk application',()=>assert.equal(apply(before,section),after));
 check(file+' changed preimage rejection',()=>assert.throws(()=>apply('--drift\n'+before,section)));
 check(file+' malformed hunk rejection',()=>assert.throws(()=>apply(before,section.replace(/@@ -(\d+),\d+ /,'@@ -$1,999999 '))));
}
const feel=read('proposal/src/client/Vfx/Feel.luau'),surge=read('proposal/src/client/Controllers/SurgeCamera.luau');
check('default OFF and Config-only addition',()=>assert.equal(read('proposal/src/shared/Config.luau').replace('\t\t-- R449: private camera/dash acceptance required before enabling.\n\t\tDashCamera = { Enabled = false },\n',''),read('reference/src/shared/Config.luau')));
check('rotation cleanup requires recorded camera when ON',()=>assert(feel.includes('and (not Config.Feel.DashCamera.Enabled or camera == writtenCamera)')));
check('recorded camera set and cleared',()=>{assert(feel.includes('writtenCamera = camera'));assert(feel.includes('writtenCamera = nil\nend'));});
check('only Custom camera receives optional rotation; held beat discarded',()=>assert(feel.includes('camera.CameraType ~= Enum.CameraType.Custom then\n\t\tshakeUntil = 0')));
check('existing live motion and reduced-shake gates retained',()=>{assert(feel.includes('if not camera or reducedShake or now >= shakeUntil or VfxBudget.reducedMotion() then'));assert(feel.includes('VfxBudget.cameraMotion())'));});
check('no new camera or physics writer',()=>{assert.equal((feel.match(/camera.CFrame =/g)||[]).length,(read('reference/src/client/Vfx/Feel.luau').match(/camera.CFrame =/g)||[]).length);assert.equal((surge.match(/camera.FieldOfView =/g)||[]).length,(read('reference/src/client/Controllers/SurgeCamera.luau').match(/camera.FieldOfView =/g)||[]).length);});
check('dash admission scoped to optional kind',()=>assert(surge.includes('if Config.Feel.DashCamera.Enabled and kind == "Dash" then\n\t\tif Feel.reducedShake() then')));
check('overlap uses original envelope deadline without restart',()=>assert(surge.includes('punch.kind == "Dash" and now - punch.at < Logic.punchLength(punch)')));
check('live Reduced Shake removes only dash entries in reverse order',()=>assert(surge.includes('for index = #punches.punches, 1, -1 do\n\t\t\tif punches.punches[index].kind == "Dash" then\n\t\t\t\ttable.remove(punches.punches, index)')));
check('existing FOV renderer and lifecycle unchanged',()=>{
 const a=surge.indexOf('local function settings()'),b=surge.indexOf('function SurgeCamera.punch(');
 const old=read('reference/src/client/Controllers/SurgeCamera.luau');
 assert.equal(surge.slice(a,b),old.slice(old.indexOf('local function settings()'),old.indexOf('function SurgeCamera.punch(')));
 assert.equal(surge.slice(surge.indexOf('function SurgeCamera.play()')),old.slice(old.indexOf('function SurgeCamera.play()')));
});
check('thirteen actual-source cases prepared',()=>assert.equal([...read('tests/DashCamera.spec.luau').matchAll(/^cases\[/gm)].length,13));
const result={base:receipt.base,passed:true,checks:details.length,details,diffSha256:sha(diff),behavioralCasesPrepared:13,luauExecuted:false,strictExecuted:false,studioExecuted:false};
fs.writeFileSync(path.join(root,'verification-result.json'),JSON.stringify(result,null,2)+'\n');console.log(JSON.stringify(result));
