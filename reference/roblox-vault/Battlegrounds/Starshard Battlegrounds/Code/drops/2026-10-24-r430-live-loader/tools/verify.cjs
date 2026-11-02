// Author: Lead Dev's Codex. Integrity and source contracts only, no Animator execution.
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto'),assert=require('node:assert/strict');
const root=path.resolve(__dirname,'..'),read=p=>fs.readFileSync(path.join(root,p),'utf8').replace(/\r\n/g,'\n'),sha=s=>crypto.createHash('sha256').update(s).digest('hex');
const receipt=JSON.parse(read('manifest.json')),diff=read('loader-cleanup.diff');let checks=0;const check=fn=>{fn();checks++;};
check(()=>assert.equal(sha(diff),receipt.patchSha256));
for(const f of receipt.inputs)check(()=>assert.equal(sha(read('base/'+f.path)),f.sha256));
function apply(before,section){const h=section.slice(section.indexOf('@@ ')),body=h.slice(h.indexOf('\n')+1).replace(/\n$/,'').split('\n');const old=body.filter(s=>s[0]==='-').map(s=>s.slice(1)).join('\n')+'\n',next=body.filter(s=>s[0]==='+').map(s=>s.slice(1)).join('\n')+'\n';assert.equal(before,old);return next;}
for(const f of receipt.files){const before=read('base/'+f.path),after=read('proposal/'+f.path),section=diff.split('diff --git ').find(s=>s.startsWith(`a/${f.path} b/${f.path}\n`));check(()=>assert.equal(sha(before),f.base));check(()=>assert.equal(sha(after),f.after));check(()=>assert.equal(apply(before,section),after));check(()=>assert.throws(()=>apply(before+'-- stale\n',section)));}
const player=read('proposal/src/client/Vfx/M1Anim.luau'),fx=read('proposal/src/client/Controllers/CombatFx.luau');
const play=player.slice(player.indexOf('function M1Anim.play('),player.indexOf('function M1Anim.isPlaying('));
check(()=>assert(!/PreloadAsync|LoadAnimation|task\.wait|\.Wait\(/.test(play)));
check(()=>assert(player.includes('local tracks: { [Animator]: Cache }')));
check(()=>assert(player.includes('cache.dead = true')&&player.includes('tracks[cache.animator] == cache')));
check(()=>assert(player.includes('current.ready[name] = loaded -- readiness only: never Play')));
check(()=>assert(player.includes('loaded.Length > 0')&&player.includes('Enum.AssetFetchStatus.Success')));
check(()=>assert(player.includes('Players.LocalPlayer.CharacterRemoving:Connect')));
check(()=>assert(player.includes('model:GetAttribute("Stunned") == true')&&player.includes('model:GetAttribute("Ragdolled") == true')));
check(()=>assert(fx.includes('if mine then M1Anim.stop(mine) end')));
check(()=>assert(fx.includes('M1Anim.start()')));
check(()=>assert(!player.includes('RegisterKeyframeSequence')&&!player.includes('IsStudio')&&!player.includes('StudioAnims')));
check(()=>assert(receipt.files.every(f=>!f.path.includes('Config')&&!f.path.includes('M1AnimLogic'))));
const result={checks,passed:true,sourceBlobsVerified:receipt.inputs.length,exactHeadVerified:false,luauExecuted:false,studioExecuted:false,scope:'Delivered diff/preimage/git-blob binding, patch application, unchanged IDs/config, readiness/lifecycle source controls only'};
fs.writeFileSync(path.join(root,'verification-result.json'),JSON.stringify(result,null,2)+'\n');console.log(JSON.stringify(result));
