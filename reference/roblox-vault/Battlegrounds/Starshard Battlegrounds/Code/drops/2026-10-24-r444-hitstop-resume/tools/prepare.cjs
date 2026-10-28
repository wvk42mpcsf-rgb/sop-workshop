// Author: Lead Dev's Codex. Exact received-e83b9f1 proposal, never edits branch/Mirror.
const fs=require('fs'),path=require('path'),crypto=require('crypto'),assert=require('assert/strict');
const root=path.resolve(__dirname,'..'),code=path.resolve(root,'../..');
const branch=path.join(code,'Branches/v39d-m1v3-neon');
const audit=JSON.parse(fs.readFileSync(path.join(code,'tools/reviews/r442/source-audit.json'),'utf8'));
assert.equal(audit.declaredHead,'e83b9f194839bbf8aad18b069afa420547d3dab4');
const sha=s=>crypto.createHash('sha256').update(s).digest('hex');
const read=p=>fs.readFileSync(p,'utf8').replace(/\r\n/g,'\n');
function once(s,a,b){assert.equal(s.split(a).length,2,'unique source anchor');return s.replace(a,b);}
const receipt={base:audit.declaredHead,author:"Lead Dev's Codex",files:{}};let diff='';
const changes={
 'src/shared/Config.luau':s=>once(s,'\tFeel = {','\tFeel = {\n\t\t-- R444: preserve the resume speed on zero-speed replay during our own hit-stop.\n\t\tHitStopResume = { Enabled = false },'),
};
changes['src/client/Vfx/Feel.luau']=s=>{
 s=once(s,'\t\tlocal saved: { [AnimationTrack]: number } = {}','\t\t-- R444: one policy for the lifetime of this hold.\n\t\tlocal preserveResume = Config.Feel.HitStopResume.Enabled\n\t\tlocal saved: { [AnimationTrack]: number } = {}');
 return once(s,'\t\t\t\tsaved[track] = nil\n\t\t\t\tpause(track)', '\t\t\t\t-- Preserve our owned resume speed when replay is observed at zero.\n\t\t\t\t-- A nonzero replay replaces it; an initially paused track remains paused.\n\t\t\t\tif not preserveResume or saved[track] == nil or track.Speed ~= 0 then\n\t\t\t\t\tsaved[track] = nil\n\t\t\t\tend\n\t\t\t\tpause(track)');
};
for(const [file,change] of Object.entries(changes)){
 const before=read(path.join(branch,file));
 assert.equal(sha(before),audit.files.find(x=>x.path===file).sha256,'received source drift: '+file);
 const after=change(before);
 for(const [dir,text] of [['reference',before],['proposal',after]]){const p=path.join(root,dir,file);fs.mkdirSync(path.dirname(p),{recursive:true});fs.writeFileSync(p,text);}
 receipt.files[file]={preimageSha256:sha(before),postimageSha256:sha(after)};
 const a=before.trimEnd().split('\n'),b=after.trimEnd().split('\n');
 diff+=`diff --git a/${file} b/${file}\n--- a/${file}\n+++ b/${file}\n@@ -1,${a.length} +1,${b.length} @@\n`+a.map(x=>'-'+x+'\n').join('')+b.map(x=>'+'+x+'\n').join('');
}
fs.writeFileSync(path.join(root,'hitstop-resume.diff'),diff);
fs.writeFileSync(path.join(root,'provenance.json'),JSON.stringify(receipt,null,2)+'\n');
console.log('Prepared exact-e83b9f1 two-file default-OFF proposal');
