// Author: Lead Dev's Codex. Independent patch application and integration-source controls, not Luau execution.
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto'),assert=require('node:assert/strict');
const root=path.resolve(__dirname,'..'),mirror=path.resolve(root,'../../Mirror');
const read=p=>fs.readFileSync(p,'utf8').replace(/\r\n/g,'\n');
const sha=s=>crypto.createHash('sha256').update(s).digest('hex');
const receipt=JSON.parse(read(path.join(root,'manifest.json'))),diff=read(path.join(root,'owner-ack.diff'));
let checks=0;const checked=(fn)=>{fn();checks++;};
function apply(text,patch,p){const section=patch.split('diff --git ').find(s=>s.startsWith(`a/${p} b/${p}\n`));assert(section,p);let lines=text?text.trimEnd().split('\n'):[];for(const h of section.split(/(?=^@@ )/m).slice(1)){const header=h.slice(0,h.indexOf('\n')),body=h.slice(h.indexOf('\n')+1).replace(/\n$/,'').split('\n');const old=body.filter(s=>s[0]!=='+'&&s[0]!=='\\').map(s=>s.slice(1)),next=body.filter(s=>s[0]!=='-'&&s[0]!=='\\').map(s=>s.slice(1));const counts=header.match(/^@@ -(\d+),(\d+) \+(\d+),(\d+) @@$/);assert(counts);assert.equal(old.length,+counts[2]);assert.equal(next.length,+counts[4]);const found=[];for(let i=0;i<=lines.length-old.length;i++)if(lines.slice(i,i+old.length).join('\n')===old.join('\n'))found.push(i);assert.equal(found.length,1,'nonunique/stale preimage: '+p);lines.splice(found[0],old.length,...next);}return lines.join('\n')+'\n';}
checked(()=>assert.equal(sha(diff),receipt.patchSha256));
for(const f of receipt.files){let base='';if(f.rawBase){const raw=fs.readFileSync(path.join(mirror,f.path));checked(()=>assert.equal(sha(raw),f.rawBase));base=read(path.join(mirror,f.path));}checked(()=>assert.equal(sha(base),f.base));const proposed=read(path.join(root,'proposal',f.path));checked(()=>assert.equal(sha(proposed),f.after));checked(()=>assert.equal(apply(base,diff,f.path),proposed));}
const source=p=>read(path.join(root,'proposal',p));
const client=source('src/client/Controllers/CombatFx.luau'),server=source('src/server/Services/CombatService.luau'),input=source('src/client/Controllers/Input.luau'),ledger=source('src/shared/Logic/OwnerAck.luau'),schema=source('net/game.blink');
checked(()=>assert(source('src/shared/Config.luau').includes('OwnerAck = { Enabled = false }')));
checked(()=>assert(schema.includes('event MoveResult {\n    From: Server,\n    Type: Reliable,')));
checked(()=>assert(schema.includes('event MoveFx {\n    From: Server,\n    Type: Unreliable,')));
checked(()=>assert(input.indexOf('CombatFx.beginOwnerRequest()')<input.indexOf('State.attackIntent:fire')));
checked(()=>assert(input.indexOf('State.attackIntent:fire')<input.indexOf('Net.UseMove.Fire')));
checked(()=>assert(server.includes('Net.MoveResult.Fire(owner, {')&&!server.includes('Net.MoveResult.FireAll')));
checked(()=>assert(server.includes('if not fighter or data.Rig ~= fighter.model or data.RequestId == 0')));
checked(()=>assert(server.indexOf('local fighter = intentFighter(player)',server.indexOf('Net.UseMove.On'))<server.indexOf('if Config.OwnerAck.Enabled then',server.indexOf('Net.UseMove.On'))));
checked(()=>assert(server.includes('data.RequestId <= (ownerRequest[fighter] or 0)')));
checked(()=>assert(server.includes('ownerSequence[fighter] = nil')&&server.includes('ownerRequest[fighter] = nil')));
checked(()=>assert(client.includes('if Config.OwnerAck.Enabled and data.Fighter == player.Character then\n\t\t\treturn')));
checked(()=>assert(ledger.includes('r.Rig ~= s.rig')&&ledger.includes('r.Sequence <= s.sequence')));
checked(()=>assert(ledger.includes('local CAPACITY = 32')&&ledger.includes('s.nextId >= MAX')));
checked(()=>assert(client.includes('OwnerAck.expire(ownerLedger, expired.gen)')));
checked(()=>assert(client.includes('newerPending.prevChain = data.Chain')));
checked(()=>assert(client.includes('t + data.BusyAt - shared')));
// Existing swing cancellation source contract follows the extracted shared presenter.
const presenter=client.indexOf('local function presentMove('),cancel=client.indexOf('HitAudioLogic.swingCancel(moveStarts, model)',presenter),blink=client.indexOf('move.effect == "Blink"',presenter),breakFree=client.indexOf('data.Move == "BreakFree"',presenter);
checked(()=>assert(presenter>=0&&cancel>presenter&&cancel<blink&&cancel<breakFree));
checked(()=>assert(source('tests/HitAudio.spec.luau').includes('string.find(code, "local function presentMove("')));
const production=receipt.files.filter(f=>f.path.startsWith('src/')||f.path.startsWith('net/'));
checked(()=>assert(production.every(f=>!f.path.endsWith('/Net.luau')&&!f.path.includes('M1Anim'))));
const p='src/shared/Config.luau',pre=read(path.join(mirror,p));
checked(()=>assert.throws(()=>apply(pre.replace('local Config = {','local Config = { -- changed'),diff,p)));
checked(()=>assert.throws(()=>apply(pre,diff.replace('@@ -','@@ broken -'),p)));
const unitCount=(source('tests/OwnerAck.spec.luau').match(/^cases\[/gm)||[]).length;
const runtimeCount=(source('tests/runtime/owner-ack.scenario.luau').match(/^cases\[/gm)||[]).length;
checked(()=>assert.equal(unitCount,12));checked(()=>assert.equal(runtimeCount,4));
const result={checks,passed:true,files:receipt.files.length,unitCasesPrepared:unitCount,runtimeCasesPrepared:runtimeCount,luauExecuted:false,studioExecuted:false,generatedNetVerified:false,scope:'Raw master hashes, exact hunk application, snapshot identities, static integration controls, stale/malformed negative controls only'};
fs.writeFileSync(path.join(root,'verification-result.json'),JSON.stringify(result,null,2)+'\n');
console.log(JSON.stringify(result));
