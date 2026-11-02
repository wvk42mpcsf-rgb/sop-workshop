// Author: Lead Dev's Codex. Independent patch application and actual-source static contracts.
const fs=require('fs'),path=require('path'),crypto=require('crypto'),assert=require('assert/strict');
const root=path.resolve(__dirname,'..'),read=p=>fs.readFileSync(path.join(root,p),'utf8');
const sha=s=>crypto.createHash('sha256').update(s).digest('hex');
const receipt=JSON.parse(read('provenance.json')),details=[];
function check(n,f){f();details.push(n);}
function apply(before,section){
 const h=section.match(/^@@ -1,(\d+) \+1,(\d+) @@\n/m);assert(h);
 const rows=section.slice(section.indexOf(h[0])+h[0].length).trimEnd().split('\n');
 assert(rows.every(x=>x[0]==='-'||x[0]==='+'));
 const old=rows.filter(x=>x[0]==='-').map(x=>x.slice(1)),next=rows.filter(x=>x[0]==='+').map(x=>x.slice(1));
 assert.equal(old.length,+h[1]);assert.equal(next.length,+h[2]);assert.equal(old.join('\n')+'\n',before);
 return next.join('\n')+'\n';
}
const diff=read('hitstop-resume.diff');
for(const section of diff.split('diff --git ').slice(1)){
 const file=section.match(/^a\/(.+) b\/\1\n/)[1],before=read('reference/'+file),after=read('proposal/'+file);
 check(file+' preimage digest',()=>assert.equal(sha(before),receipt.files[file].preimageSha256));
 check(file+' postimage digest',()=>assert.equal(sha(after),receipt.files[file].postimageSha256));
 check(file+' exact patch application',()=>assert.equal(apply(before,section),after));
 check(file+' drift rejected',()=>assert.throws(()=>apply('--drift\n'+before,section)));
 check(file+' malformed hunk rejected',()=>assert.throws(()=>apply(before,section.replace(/@@ -1,\d+ /,'@@ -1,999999 '))));
}
const feel=read('proposal/src/client/Vfx/Feel.luau'),config=read('proposal/src/shared/Config.luau');
check('flag defaults OFF',()=>assert(config.includes('HitStopResume = { Enabled = false }')));
check('hold policy captured once',()=>assert.equal(feel.split('local preserveResume = Config.Feel.HitStopResume.Enabled').length,2));
check('zero ownership guard',()=>assert(feel.includes('if not preserveResume or saved[track] == nil or track.Speed ~= 0 then')));
check('restore still respects other speed writer',()=>assert(feel.includes('if track.IsPlaying and track.Speed == 0 then')));
check('disconnect retained',()=>assert(feel.includes('played:Disconnect()')));
check('only replay callback and captured flag change',()=>{
 const back=feel.replace('\t\t-- R444: one policy for the lifetime of this hold.\n\t\tlocal preserveResume = Config.Feel.HitStopResume.Enabled\n','').replace('\t\t\t\t-- Preserve our owned resume speed when replay is observed at zero.\n\t\t\t\t-- A nonzero replay replaces it; an initially paused track remains paused.\n\t\t\t\tif not preserveResume or saved[track] == nil or track.Speed ~= 0 then\n\t\t\t\t\tsaved[track] = nil\n\t\t\t\tend','\t\t\t\tsaved[track] = nil');
 assert.equal(back,read('reference/src/client/Vfx/Feel.luau'));
});
const result={base:receipt.base,checks:details.length,passed:true,details,luauExecuted:false,studioExecuted:false,behavioralCasesPrepared:9,diffSha256:sha(diff)};
fs.writeFileSync(path.join(root,'verification-result.json'),JSON.stringify(result,null,2)+'\n');
console.log(JSON.stringify(result));
