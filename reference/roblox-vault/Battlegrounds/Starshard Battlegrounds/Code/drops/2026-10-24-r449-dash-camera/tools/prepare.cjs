// Author: Lead Dev's Codex. Isolated proposal; Branches/Mirror are read-only.
const fs=require('fs'),path=require('path'),crypto=require('crypto'),assert=require('assert/strict');
const root=path.resolve(__dirname,'..'),code=path.resolve(root,'../..');
const read=p=>fs.readFileSync(p,'utf8').replace(/\r\n/g,'\n');
const sha=s=>crypto.createHash('sha256').update(s).digest('hex');
const base='e83b9f194839bbf8aad18b069afa420547d3dab4';
const audit=JSON.parse(read(path.join(code,'tools/reviews/r442/source-audit.json')));
assert.equal(audit.declaredHead,base);assert(audit.passed);
const edits={
 'src/shared/Config.luau':[['\tFeel = {','\tFeel = {\n\t\t-- R449: private camera/dash acceptance required before enabling.\n\t\tDashCamera = { Enabled = false },']],
 'src/client/Vfx/Feel.luau':[
  ['local written: CFrame? = nil','local written: CFrame? = nil\nlocal writtenCamera: Camera? = nil -- R449: never unshake a replacement camera'],
  ['\tif camera and written and camera.CFrame == written then','\tif\n\t\tcamera\n\t\tand written\n\t\tand camera.CFrame == written\n\t\tand (not Config.Feel.DashCamera.Enabled or camera == writtenCamera)\n\tthen'],
  ['\twritten = nil\nend','\twritten = nil\n\twrittenCamera = nil\nend'],
  ['\tlocal now = os.clock()\n\tif not camera or reducedShake or now >= shakeUntil or VfxBudget.reducedMotion() then',
   '\tlocal now = os.clock()\n\t-- R449: only decorate the normal follow camera, never a Scriptable/other holder.\n\tif Config.Feel.DashCamera.Enabled and camera and camera.CameraType ~= Enum.CameraType.Custom then\n\t\tshakeUntil = 0 -- discard the old beat; it must not resume after a holder releases\n\t\treturn\n\tend\n\tif not camera or reducedShake or now >= shakeUntil or VfxBudget.reducedMotion() then'],
  ['\twritten = camera.CFrame\nend','\twritten = camera.CFrame\n\twrittenCamera = camera\nend'],
 ],
 'src/client/Controllers/SurgeCamera.luau':[
  ['\tif Logic.addPunch(punches, os.clock(), kind, amp, punchConfig) then',
   '\tlocal now = os.clock()\n\t-- R449: dash beats obey Reduced Shake and cannot stack/restart an active dash beat.\n\t-- Existing amplitude/live settings and FOV ownership remain in charge.\n\tif Config.Feel.DashCamera.Enabled and kind == "Dash" then\n\t\tif Feel.reducedShake() then\n\t\t\treturn\n\t\tend\n\t\tfor _, punch in punches.punches do\n\t\t\tif punch.kind == "Dash" and now - punch.at < Logic.punchLength(punch) then\n\t\t\t\treturn\n\t\t\tend\n\t\tend\n\tend\n\tif Logic.addPunch(punches, now, kind, amp, punchConfig) then'],
  // punchPrefs is sampled on admission AND every render step. Clear an admitted dash on live Reduced Shake.
  ['\treturn {\n\t\ttier = VfxBudget.tier(),',
   '\t-- R449: remove only dash envelopes when Reduced Shake is enabled mid-beat.\n\tif Config.Feel.DashCamera.Enabled and Feel.reducedShake() then\n\t\tfor index = #punches.punches, 1, -1 do\n\t\t\tif punches.punches[index].kind == "Dash" then\n\t\t\t\ttable.remove(punches.punches, index)\n\t\t\tend\n\t\tend\n\tend\n\treturn {\n\t\ttier = VfxBudget.tier(),'],
 ],
};
const cumulative=read(path.join(code,'Branches/v39d-m1v3-neon/v39d-m1v3-neon.diff'));
const manifest=read(path.join(code,'Mirror/MANIFEST.txt'));
const receipt={base,author:"Lead Dev's Codex",files:{}};let diff='';
for(const [file,replacements] of Object.entries(edits)){
 const received=audit.files.find(x=>x.path===file);
 let before;
 if(received){before=read(path.join(code,'Branches/v39d-m1v3-neon',file));assert.equal(sha(before),received.sha256);}
 else{
  assert(!cumulative.includes('diff --git a/'+file+' '),'unchanged branch dependency');
  const bytes=fs.readFileSync(path.join(code,'Mirror',file));
  const row=manifest.split('\n').find(x=>x.endsWith('  '+file));assert(row);assert.equal(sha(bytes),row.slice(0,64));
  before=read(path.join(code,'Mirror',file));
 }
 const lines=before.trimEnd().split('\n');
 const changes=replacements.map(([a,b])=>{
  // The return-table prefix occurs in both preference helpers: change ONLY punchPrefs.
  const search=file.endsWith('SurgeCamera.luau')&&a.startsWith('\treturn {')?before.slice(0,before.indexOf('local function settings()')):before;
  assert.equal(search.split(a).length,2,'unique anchor');
  const offset=search.indexOf(a);assert(offset===0||before[offset-1]==='\n');
  return {index:before.slice(0,offset).split('\n').length-1,old:a.split('\n'),next:b.split('\n')};
 }).sort((a,b)=>a.index-b.index);
 let after=before;for(const [a,b] of replacements)after=after.replace(a,b);
 diff+=`diff --git a/${file} b/${file}\n--- a/${file}\n+++ b/${file}\n`;
 // Merge nearby changes into context hunks without replacing unchanged lines.
 const groups=[];
 for(const change of changes){
  const start=Math.max(0,change.index-3),end=Math.min(lines.length,change.index+change.old.length+3);
  const last=groups.at(-1);
  if(last&&start<=last.end){last.end=Math.max(last.end,end);last.changes.push(change);}
  else groups.push({start,end,changes:[change]});
 }
 let shift=0;
 for(const group of groups){
  let cursor=group.start,body='',delta=0;
  for(const change of group.changes){
   body+=lines.slice(cursor,change.index).map(x=>' '+x+'\n').join('');
   body+=change.old.map(x=>'-'+x+'\n').join('')+change.next.map(x=>'+'+x+'\n').join('');
   cursor=change.index+change.old.length;delta+=change.next.length-change.old.length;
  }
  body+=lines.slice(cursor,group.end).map(x=>' '+x+'\n').join('');
  diff+=`@@ -${group.start+1},${group.end-group.start} +${group.start+shift+1},${group.end-group.start+delta} @@\n`+body;
  shift+=delta;
 }
 for(const [dir,value] of [['reference',before],['proposal',after]]){const p=path.join(root,dir,file);fs.mkdirSync(path.dirname(p),{recursive:true});fs.writeFileSync(p,value);}
 receipt.files[file]={preimageSha256:sha(before),postimageSha256:sha(after),binding:received?'R442 exact-branch audit':'master raw MANIFEST plus cumulative-diff exclusion'};
}
fs.writeFileSync(path.join(root,'dash-camera.diff'),diff);
fs.writeFileSync(path.join(root,'provenance.json'),JSON.stringify(receipt,null,2)+'\n');
console.log('Prepared default-OFF three-file camera/dash proposal');
