// Author: Lead Dev's Codex, 2026-10-24. Builds review diffs; never changes the Mirror.
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const root = path.resolve(__dirname, '..');
const mirror = path.resolve(root, '../../Mirror');
const read = p => fs.readFileSync(p, 'utf8').replace(/\r\n/g, '\n');
const write = (p, s) => { fs.mkdirSync(path.dirname(p), {recursive:true}); fs.writeFileSync(p,s); };
const hash = s => crypto.createHash('sha256').update(s).digest('hex');
const manifest = read(path.join(mirror,'MANIFEST.txt'));
const receipt = {master:'5c8a07877468c53251211f2553d3f3a2988aa442',v39:'b07dbde',files:[],patches:[]};
function base(p) {
  const raw = fs.readFileSync(path.join(mirror,p));
  const expected = manifest.split('\n').find(l=>l.endsWith('  '+p));
  if(!expected || hash(raw)!==expected.slice(0,64)) throw Error('Manifest mismatch: '+p);
  receipt.files.push({path:p,sha256:hash(raw)});
  return read(path.join(mirror,p));
}
function replace(s,a,b) { if(s.split(a).length!==2) throw Error('Expected unique context: '+a.slice(0,80)); return s.replace(a,b); }
function hunks(before,after) {
 const n=before.length,m=after.length, dp=Array.from({length:n+1},()=>new Uint32Array(m+1));
 for(let i=n-1;i>=0;i--) for(let j=m-1;j>=0;j--) dp[i][j]=before[i]===after[j]?1+dp[i+1][j+1]:Math.max(dp[i+1][j],dp[i][j+1]);
 const ops=[]; let i=0,j=0;
 while(i<n||j<m) {
  if(i<n&&j<m&&before[i]===after[j]) {ops.push([' ',before[i],i+1,j+1]);i++;j++;}
  else if(i<n&&(j===m||dp[i+1][j]>=dp[i][j+1])) {ops.push(['-',before[i],i+1,j+1]);i++;}
  else {ops.push(['+',after[j],i+1,j+1]);j++;}
 }
 const groups=[];
 for(let k=0;k<ops.length;k++) if(ops[k][0]!==' ') {
  const start=Math.max(0,k-3),end=Math.min(ops.length,k+4),last=groups.at(-1);
  if(last&&start<=last[1]) last[1]=end; else groups.push([start,end]);
 }
 return groups.map(([s,e])=>{
  const slice=ops.slice(s,e),old=slice.filter(x=>x[0]!=='+').length,next=slice.filter(x=>x[0]!=='-').length;
  return `@@ -${slice[0][2]},${old} +${slice[0][3]},${next} @@\n`+slice.map(x=>x[0]+x[1]).join('\n')+'\n';
 }).join('');
}
function patch(name,files) {
 let out='';
 for(const [p,b,a] of files) {
  const before=b.trimEnd().split('\n'),after=a.trimEnd().split('\n');
  out+=`diff --git a/${p} b/${p}\n--- a/${p}\n+++ b/${p}\n`+hunks(before,after);
  write(path.join(root,name,p),a);
 }
 write(path.join(root,name+'.diff'),out);
 receipt.patches.push({name,sha256:hash(out),files:files.map(([p,b,a])=>({path:p,normalizedBase:hash(b),normalizedAfter:hash(a)}))});
}
let input=base('src/client/Controllers/Input.luau');
let fx=base('src/client/Controllers/CombatFx.luau');
let feel=base('src/client/Vfx/Feel.luau');
let a=input;
a=replace(a,'local Motion = require(script.Parent.Motion)','local CombatFx = require(script.Parent.CombatFx)\nlocal Motion = require(script.Parent.Motion)');
a=replace(a,'local function useSlot(slot: number)','local bufferGeneration = 0\nlocal function cancelBuffer()\n\tbufferGeneration += 1\nend\n\nlocal function sendSlot(slot: number)');
a=replace(a,'local function dashDirection(): number',`-- R423: one newest press, only the last 120 ms of a locally known attack recovery.
-- Server legality and cooldowns are still checked at dispatch. No held-button repeats.
local function useSlot(slot: number)
\tcancelBuffer()
\tlocal generation = bufferGeneration
\tlocal readyAt = CombatFx.attackReadyAt()
\tlocal delay = readyAt - os.clock()
\tif delay <= 0 or delay > 0.12 then
\t\tsendSlot(slot)
\t\treturn
\tend
\tlocal character = player.Character
\tlocal fighter = State.fighter:get()
\tlocal hero = if fighter then fighter.Hero else nil
\ttask.delay(delay, function()
\t\tif generation ~= bufferGeneration then
\t\t\treturn
\t\tend
\t\tcancelBuffer() -- consume once, including failed gates
\t\tlocal current = State.fighter:get()
\t\tif CombatFx.attackReadyAt() ~= readyAt or os.clock() < readyAt or os.clock() > readyAt + 0.12
\t\t\tor player.Character ~= character or not character or not character.Parent
\t\t\tor not current or current.Hero ~= hero or current.Hp <= 0
\t\t\tor (current.Phase ~= 0 and current.Phase ~= 2)
\t\t\tor PickerFlow.menuOpen(State.selectOpen:get(), State.shopOpen:get(), State.settingsOpen:get())
\t\tthen
\t\t\treturn
\t\tend
\t\tsendSlot(slot) -- aim and jump are sampled now; only this emits prediction + wire intent
\tend)
end

local function dashDirection(): number`);
a=replace(a,'\tlocal name: string = action\n\tlocal pickerOpen', '\tlocal name: string = action\n\tif down then\n\t\tcancelBuffer() -- a newer attack, guard, dash or other action supersedes the pending press\n\tend\n\tlocal pickerOpen');
a=replace(a,'\t\tfor _, action in PickerFlow.menuChanged(heldInput, open) do','\t\tif open then\n\t\t\tcancelBuffer()\n\t\tend\n\t\tfor _, action in PickerFlow.menuChanged(heldInput, open) do');
a=replace(a,'\t\tInput.press("Block", false)','\t\tcancelBuffer()\n\t\tInput.press("Block", false)');
a=replace(a,'\t-- Releasing block when the window loses focus avoids a stuck guard.',`\tplayer.CharacterRemoving:Connect(cancelBuffer)
\tState.fighter:observe(function(fighter)
\t\tif not fighter or fighter.Hp <= 0 or (fighter.Phase ~= 0 and fighter.Phase ~= 2) then
\t\t\tcancelBuffer()
\t\tend
\tend)
\t-- Releasing block when the window loses focus avoids a stuck guard.`);
let fxa=replace(fx,'local predictedSwing: Started? = nil',`-- R423: Input may delay one press to this locally predicted recovery edge.
function CombatFx.attackReadyAt(): number
\treturn predictState.busyUntil
end

local predictedSwing: Started? = nil`);
patch('01-recovery-buffer', [['src/client/Controllers/Input.luau',input,a],['src/client/Controllers/CombatFx.luau',fx,fxa]]);

let b=feel;
b=replace(b,'\t\tfor _, track in animator:GetPlayingAnimationTracks() do\n\t\t\tsaved[track] = track.Speed\n\t\t\ttrack:AdjustSpeed(0)\n\t\tend',`\t\tlocal function pause(track: AnimationTrack)
\t\t\tif saved[track] == nil then
\t\t\t\tsaved[track] = track.Speed
\t\t\t\ttrack:AdjustSpeed(0)
\t\t\tend
\t\tend
\t\t-- Subscribe before enumeration so a new track cannot slip between the two.
\t\tlocal played = animator.AnimationPlayed:Connect(function(track: AnimationTrack)
\t\t\tif Feel.frozen(model) then
\t\t\t\t-- A cached track may have been stopped then replayed at a new move speed.
\t\t\t\tsaved[track] = nil
\t\t\t\tpause(track)
\t\t\tend
\t\tend)
\t\tfor _, track in animator:GetPlayingAnimationTracks() do
\t\t\tpause(track)
\t\tend`);
b=replace(b,'\t\t\tfor track, speed in saved do\n\t\t\t\tif track.IsPlaying then','\t\t\tplayed:Disconnect()\n\t\t\tfor track, speed in saved do\n\t\t\t\tif track.IsPlaying and track.Speed == 0 then');
patch('02-hitstop-tracks',[['src/client/Vfx/Feel.luau',feel,b]]);

// Reconstruct only the delivered v39 hunks. Fail on any preimage disagreement.
const diff=read(path.resolve(root,'../../Branches/v39-m1-anim/v39-m1-anim.diff'));
function applyFile(p,original) {
 const part=diff.split('diff --git ').find(x=>x.startsWith('a/'+p+' b/'+p+'\n'));
 if(!part) throw Error('No v39 file '+p);
 let lines=original?original.trimEnd().split('\n'):[];
 let delta=0;
 for(const h of part.split(/(?=^@@ )/m).slice(1)) {
  const header=h.match(/^@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))? @@[^\n]*\n/);
  if(!header) throw Error('Bad hunk');
  const body=h.slice(header[0].length).split('\n').filter(x=>/^[ +\-]/.test(x));
  const old=body.filter(x=>x[0]!=='+').map(x=>x.slice(1));
  const next=body.filter(x=>x[0]!=='-').map(x=>x.slice(1));
  const at=Math.max(0,Number(header[1])-1)+delta;
  if(lines.slice(at,at+old.length).join('\n')!==old.join('\n')) throw Error('v39 preimage '+p);
  lines.splice(at,old.length,...next); delta+=next.length-old.length;
 }
 return lines.join('\n')+'\n';
}
const vfx=applyFile('src/client/Controllers/CombatFx.luau',fx);
const anim=applyFile('src/client/Vfx/M1Anim.luau','');
let c=replace(vfx,'\tif mine and active and active.predicted == refused.gen then','\tif mine then\n\t\tM1Anim.stop(mine) -- Animator clips have no entry in posing\n\tend\n\tif mine and active and active.predicted == refused.gen then');
c=replace(c,'\tplayer.CharacterAdded:Connect(function()','\tplayer.CharacterRemoving:Connect(function(model)\n\t\tM1Anim.stop(model)\n\tend)\n\tplayer.CharacterAdded:Connect(function()');
let d=replace(anim,'local playing: { [Model]: AnimationTrack } = setmetatable({} :: any, { __mode = "k" })',`local playing: { [Model]: AnimationTrack } = setmetatable({} :: any, { __mode = "k" })

-- A clip has no procedural pose entry. Check interruption separately, before simulation.
RunService.Stepped:Connect(function()
\tfor model in playing do
\t\tlocal humanoid = model:FindFirstChildOfClass("Humanoid")
\t\tif not model.Parent or not humanoid or humanoid.Health <= 0
\t\t\tor model:GetAttribute("Ragdolled") == true or model:GetAttribute("Stunned") == true then
\t\t\tM1Anim.stop(model)
\t\tend
\tend
end)`);
patch('03-m1-interruption',[['src/client/Controllers/CombatFx.luau',vfx,c],['src/client/Vfx/M1Anim.luau',anim,d]]);
write(path.join(root,'verification.json'),JSON.stringify(receipt,null,2)+'\n');
console.log(JSON.stringify({verifiedMasterFiles:receipt.files.length,patches:receipt.patches.map(x=>x.name)}));
