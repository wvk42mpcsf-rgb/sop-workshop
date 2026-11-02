// Author: Lead Dev's Codex. Frozen-source proposal; never writes Branches or Mirror.
const fs=require('fs'),path=require('path'),crypto=require('crypto'),assert=require('assert/strict');
const root=path.resolve(__dirname,'..'),code=path.resolve(root,'../..');
const read=p=>fs.readFileSync(p,'utf8').replace(/\r\n/g,'\n');
const sha=s=>crypto.createHash('sha256').update(s).digest('hex');
const audit=JSON.parse(read(path.join(code,'tools/reviews/r442/source-audit.json')));
const base='e83b9f194839bbf8aad18b069afa420547d3dab4';
assert.equal(audit.declaredHead,base); assert(audit.passed);
const helper=`-- R447: optional contact feedback uses the existing world-flash/accessibility policy.
-- One admitted ball only; sounds, sparks and the victim Highlight have their own owners.
local function contactFlash(position: Vector3, color: Color3, big: boolean)
\tlocal duration, size = 0.22, if big then 6 else 3.5
\tif not Config.Feel.ContactFeedback.Enabled then
\t\tif VfxBudget.claim(duration) then
\t\t\tflash(position, color, size, duration)
\t\tend
\t\treturn
\tend
\tlocal mode = VfxBudget.worldFlashMode()
\tif mode == "none" then
\t\treturn
\tend
\tif mode == "flash" and VfxBudget.reducedMotion() then
\t\tmode = "steady"
\tend
\t-- Both renderers retain their part for duration + 0.05; hold the slot for that life.
\tif not VfxBudget.claim(duration + 0.05) then
\t\treturn
\tend
\tif mode == "flash" then
\t\tflash(position, color, size, duration)
\telseif mode == "steady" then
\t\tsteadyGlow(position, color, size * 0.5, duration)
\tend
end

`;
const edits={
 'src/shared/Config.luau':[['\tFeel = {','\tFeel = {\n\t\t-- R447: settings-aware contact ball; private acceptance required before enabling.\n\t\tContactFeedback = { Enabled = false },']],
 'src/client/Controllers/CombatFx.luau':[
  ['local function shockRing(position: Vector3, color: Color3, radius: number)',helper+'local function shockRing(position: Vector3, color: Color3, radius: number)'],
  ['\t\tif visible and VfxBudget.claim(0.22) then\n\t\t\tflash(data.Position, color, if big then 6 else 3.5, 0.22)\n\t\tend','\t\tif visible then\n\t\t\tcontactFlash(data.Position, color, big)\n\t\tend'],
 ],
};
const receipt={base,author:"Lead Dev's Codex",files:{},unchangedDependencies:{}};
// These dependencies are unchanged in the delivered cumulative branch diff; bind to master MANIFEST.
const cumulative=read(path.join(code,'Branches/v39d-m1v3-neon/v39d-m1v3-neon.diff'));
const manifest=read(path.join(code,'Mirror/MANIFEST.txt'));
for(const file of ['src/client/Vfx/VfxBudget.luau','src/shared/Logic/VfxBudgetLogic.luau']){
 assert(!cumulative.includes('diff --git a/'+file+' '),'dependency changed on branch');
 const bytes=fs.readFileSync(path.join(code,'Mirror',file));
 const row=manifest.split('\n').find(x=>x.endsWith('  '+file)); assert(row,file);
 assert.equal(sha(bytes),row.slice(0,64),'master raw hash: '+file);
 receipt.unchangedDependencies[file]={masterRawSha256:sha(bytes),normalizedSha256:sha(read(path.join(code,'Mirror',file)))};
}
let diff='';
for(const [file,replacements] of Object.entries(edits)){
 const before=read(path.join(code,'Branches/v39d-m1v3-neon',file));
 assert.equal(sha(before),audit.files.find(x=>x.path===file).sha256,'received preimage: '+file);
 const lines=before.trimEnd().split('\n');
 const changes=replacements.map(([oldText,newText])=>{
  assert.equal(before.split(oldText).length,2,'unique anchor');
  const offset=before.indexOf(oldText);
  assert(offset===0||before[offset-1]==='\n','whole-line start');
  return {index:before.slice(0,offset).split('\n').length-1,old:oldText.split('\n'),next:newText.split('\n')};
 }).sort((a,b)=>a.index-b.index);
 let after=before; for(const [oldText,newText] of replacements) after=after.replace(oldText,newText);
 diff+=`diff --git a/${file} b/${file}\n--- a/${file}\n+++ b/${file}\n`;
 let shift=0,lastEnd=-1;
 for(const change of changes){
  const start=Math.max(0,change.index-3),end=Math.min(lines.length,change.index+change.old.length+3);
  assert(start>lastEnd,'non-overlapping hunks'); lastEnd=end-1;
  const prefix=lines.slice(start,change.index),suffix=lines.slice(change.index+change.old.length,end);
  const oldCount=prefix.length+change.old.length+suffix.length,newCount=prefix.length+change.next.length+suffix.length;
  diff+=`@@ -${start+1},${oldCount} +${start+shift+1},${newCount} @@\n`;
  diff+=prefix.map(x=>' '+x+'\n').join('')+change.old.map(x=>'-'+x+'\n').join('')+change.next.map(x=>'+'+x+'\n').join('')+suffix.map(x=>' '+x+'\n').join('');
  shift+=change.next.length-change.old.length;
 }
 for(const [dir,value] of [['reference',before],['proposal',after]]){
  const output=path.join(root,dir,file);fs.mkdirSync(path.dirname(output),{recursive:true});fs.writeFileSync(output,value);
 }
 receipt.files[file]={preimageSha256:sha(before),postimageSha256:sha(after)};
}
fs.writeFileSync(path.join(root,'contact-feedback.diff'),diff);
fs.writeFileSync(path.join(root,'provenance.json'),JSON.stringify(receipt,null,2)+'\n');
console.log('Prepared exact-e83b9f1 two-file, three-hunk default-OFF proposal');
