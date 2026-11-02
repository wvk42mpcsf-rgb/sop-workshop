// Author: Lead Dev's Codex. Exact-master verification and deterministic proposal generation.
const fs=require('fs'),path=require('path'),crypto=require('crypto'),assert=require('assert/strict');
const root=path.resolve(__dirname,'..'),mirror=path.resolve(root,'../../Mirror');
const sha=x=>crypto.createHash('sha256').update(x).digest('hex');
const manifest=fs.readFileSync(path.join(mirror,'MANIFEST.txt'),'utf8');
const base='5c8a07877468c53251211f2553d3f3a2988aa442';assert(manifest.includes(base));
const receipt={base,author:"Lead Dev's Codex",files:{},support:{}};let diff='';
function save(file,folder,value){const p=path.join(root,folder,file);fs.mkdirSync(path.dirname(p),{recursive:true});fs.writeFileSync(p,value);}
function section(file,before,after){const a=before.trimEnd().split('\n'),b=after.trimEnd().split('\n');
 if(!before)return `diff --git a/${file} b/${file}\nnew file mode 100644\n--- /dev/null\n+++ b/${file}\n@@ -0,0 +1,${b.length} @@\n`+b.map(s=>'+'+s+'\n').join('');
 return `diff --git a/${file} b/${file}\n--- a/${file}\n+++ b/${file}\n@@ -1,${a.length} +1,${b.length} @@\n`+a.map(s=>'-'+s+'\n').join('')+b.map(s=>'+'+s+'\n').join('');}
function original(file){const raw=fs.readFileSync(path.join(mirror,file));const row=manifest.split(/\r?\n/).find(l=>l.slice(66)===file);assert(row);assert.equal(sha(raw),row.slice(0,64));return {raw,source:raw.toString('utf8').replace(/\r\n/g,'\n')};}
function edit(file,fn){const {raw,source}=original(file),after=fn(source);save(file,'reference',source);save(file,'proposal',after);receipt.files[file]={rawMasterSha256:sha(raw),preimageSha256:sha(source),postimageSha256:sha(after)};diff+=section(file,source,after);}
function replace(s,a,b){assert.equal(s.split(a).length,2,'unique transform '+a);return s.replace(a,b);}
edit('src/shared/Config.luau',s=>replace(s,'\tFeel = {','\tFeel = {\n\t\t-- R439: server geometry for final-M1 selection; requires private airborne acceptance.\n\t\tAirborneReconcile = { Enabled = false, SupportSlack = 0.15, FootprintScale = 0.4 },'));
edit('src/server/Services/CombatService.luau',s=>{
 s=replace(s,'local MoveLookup = require(ReplicatedStorage.Shared.Logic.MoveLookup)','local MoveLookup = require(ReplicatedStorage.Shared.Logic.MoveLookup)\nlocal Airborne = require(script.Parent.Parent.Combat.Airborne)');
 const anchor='\tlocal move, _, step = FighterState.tryMove(fighter.state, fighter.hero, slot, t, jumpHeld, airborne)';
 return replace(s,anchor,`\t-- R439: only the final-M1 branch consumes this ground classification.
\t-- Hover is authoritative and keeps precedence; no client air/move hint is read.
\tif Config.Feel.AirborneReconcile.Enabled and slot == 0 and fighter.state.chainIndex == #fighter.hero.m1.chain then
\t\tlocal hover = FighterState.statusValue(fighter.state, "Hover", t) ~= nil
\t\tif hover then
\t\t\tairborne = true
\t\telse
\t\t\tlocal excluded: { Instance } = { fighter.model }
\t\t\tfor _, other in Registry.all() do
\t\t\t\ttable.insert(excluded, other.model)
\t\t\tend
\t\t\tlocal observed = Airborne.sample(workspace, fighter.model, fighter.humanoid, fighter.root,
\t\t\t\tFighter.trustedPosition(fighter, t), excluded, Config.Feel.AirborneReconcile)
\t\t\tif observed ~= nil then
\t\t\t\tairborne = observed
\t\t\tend
\t\tend
\tend
${anchor}`);
});
const added='src/server/Combat/Airborne.luau',source=fs.readFileSync(path.join(root,'proposal',added),'utf8').replace(/\r\n/g,'\n');
assert(!fs.existsSync(path.join(mirror,added)));receipt.files[added]={newFile:true,preimageSha256:sha(''),postimageSha256:sha(source)};diff+=section(added,'',source);
for(const file of ['src/server/Combat/Fighter.luau','src/shared/Logic/MoveLookup.luau','tests/runtime/harness/World.luau','tests/runtime/harness/Boot.luau']){const {raw}=original(file);receipt.support[file]=sha(raw);}
fs.writeFileSync(path.join(root,'airborne-reconcile.diff'),diff);fs.writeFileSync(path.join(root,'provenance.json'),JSON.stringify(receipt,null,2)+'\n');
console.log('Prepared exact-master three-file flag-OFF server proposal');
