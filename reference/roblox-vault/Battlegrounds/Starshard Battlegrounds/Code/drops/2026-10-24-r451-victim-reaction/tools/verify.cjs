// Author: Lead Dev's Codex. Independent hunk application and narrow static contracts.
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
const diff=read('victim-reaction.diff'),sections=diff.split('diff --git ').slice(1);
check('exact requested base',()=>assert.equal(receipt.base,'e83b9f194839bbf8aad18b069afa420547d3dab4'));
check('only Config and CombatFx small context hunks',()=>{assert.deepEqual(Object.keys(receipt.files).sort(),['src/client/Controllers/CombatFx.luau','src/shared/Config.luau']);assert.equal(sections.length,2);assert(diff.split('\n').length<110);});
for(const section of sections){
 const file=section.match(/^a\/(.+) b\/\1\n/)[1],before=read('reference/'+file),after=read('proposal/'+file);
 check(file+' preimage digest',()=>assert.equal(sha(before),receipt.files[file].preimageSha256));
 check(file+' postimage digest',()=>assert.equal(sha(after),receipt.files[file].postimageSha256));
 check(file+' exact standard-hunk application',()=>assert.equal(apply(before,section),after));
 check(file+' changed preimage rejection',()=>assert.throws(()=>apply('--drift\n'+before,section)));
 check(file+' malformed hunk rejection',()=>assert.throws(()=>apply(before,section.replace(/@@ -(\d+),\d+ /,'@@ -$1,999999 '))));
}
const source=read('proposal/src/client/Controllers/CombatFx.luau'),old=read('reference/src/client/Controllers/CombatFx.luau');
check('default OFF and Config-only addition',()=>assert.equal(read('proposal/src/shared/Config.luau').replace('\t\t-- R451: private victim-reaction acceptance required before enabling.\n\t\tVictimReaction = { Enabled = false },\n',''),read('reference/src/shared/Config.luau')));
check('known hero required when ON; legacy curve rollout when OFF',()=>assert(source.includes('return heroId ~= nil and not reducedFlinch()\n\tend\n\treturn PoseCurveLogic.enabled(heroId, curveConfig)')));
check('live reduced-motion admission sampled by real flinch owner',()=>assert(source.includes('if isLimp(model) or reducedFlinch() then')));
check('authored M1 priority applies only when ON',()=>assert(source.includes('if Config.Feel.VictimReaction.Enabled and M1Anim.isPlaying(model) then')));
check('live reduced-motion retirement uses existing stance return',()=>assert(source.includes('if age > active.duration or fade <= 0 or (active.flinch ~= nil and reducedFlinch()) then\n\t\t\thandBack(active, t)')));
check('limp cleanup precedes optional return',()=>assert(source.indexOf('if model.Parent == nil or isLimp(model) then')<source.indexOf('(active.flinch ~= nil and reducedFlinch())')));
check('single call-site changed, contact identity and shape retained',()=>{
 const a=source.indexOf('\t\t-- R213: the victim flinches'),b=source.indexOf('\t\t-- codex/hit-vfx: victim flash',a);
 const x=old.indexOf('\t\t-- R213: the victim flinches'),y=old.indexOf('\t\t-- codex/hit-vfx: victim flash',x);
 assert.equal(source.slice(a,b).replace('victimFlinchEnabled(if attackerHero then attackerHero.id else nil)','PoseCurveLogic.enabled(if attackerHero then attackerHero.id else nil, curveConfig)'),old.slice(x,y));
});
check('no new camera, velocity, network or timing writer',()=>{
 const added=diff.split('\n').filter(x=>x.startsWith('+')&&!x.startsWith('+++')).join('\n');
 assert(!/CFrame =|AssemblyLinearVelocity|Net\.|task\.|\.Connect\(|duration =|IFrames|WakeImmunity/.test(added));
});
check('full edit allowlist reconstructs original controller',()=>{
 let back=source;
 const start=back.indexOf('-- R451: reuse the existing victim pose owner'),end=back.indexOf('local function playFlinch(',start);
 back=back.slice(0,start)+back.slice(end);
 back=back.replace('if isLimp(model) or reducedFlinch() then','if isLimp(model) then')
  .replace('\tif Config.Feel.VictimReaction.Enabled and M1Anim.isPlaying(model) then\n\t\treturn -- preserve the existing own-attack priority for authored M1 clips too\n\tend\n','')
  .replace(' or (active.flinch ~= nil and reducedFlinch())','')
  .replace('victimFlinchEnabled(if attackerHero then attackerHero.id else nil)','PoseCurveLogic.enabled(if attackerHero then attackerHero.id else nil, curveConfig)');
 assert.equal(back,old);
});
check('twelve actual-source controls prepared',()=>assert.equal([...read('tests/VictimReaction.spec.luau').matchAll(/^cases\[/gm)].length,12));
const result={base:receipt.base,passed:true,checks:details.length,details,diffSha256:sha(diff),behavioralCasesPrepared:12,luauExecuted:false,strictExecuted:false,studioExecuted:false};
fs.writeFileSync(path.join(root,'verification-result.json'),JSON.stringify(result,null,2)+'\n');console.log(JSON.stringify(result));
