// Author: Lead Dev's Codex. Freeze received source; never modify Branches or the live tree.
const fs=require('fs'), path=require('path'), crypto=require('crypto'), assert=require('assert/strict');
const root=path.resolve(__dirname,'..'), branch=path.resolve(root,'../../Branches/v39d-m1v3-neon');
const base='3fdc8a2f43e3d6b40a07c9bf96fe77b31ce82c4c';
const sha=x=>crypto.createHash('sha256').update(x).digest('hex');
const blob=x=>crypto.createHash('sha1').update(Buffer.concat([Buffer.from(`blob ${Buffer.byteLength(x)}\0`),Buffer.from(x)])).digest('hex');
const read=p=>fs.readFileSync(p,'utf8').replace(/\r\n/g,'\n');
const frozen=path.resolve(root,'../../tools/reviews/r440/source-audit.json');
const audit=JSON.parse(read(frozen));
const rows=audit.files; assert(Array.isArray(rows),'R440 audit files required');
const receipt={base,author:"Lead Dev's Codex",files:{},support:{}}; let diff='';
function save(folder,file,s){const p=path.join(root,folder,file);fs.mkdirSync(path.dirname(p),{recursive:true});fs.writeFileSync(p,s);}
function replace(s,a,b){assert.equal(s.split(a).length,2,'unique anchor '+a);return s.replace(a,b);}
function section(file,a,b){const aa=a.trimEnd().split('\n'),bb=b.trimEnd().split('\n');return `diff --git a/${file} b/${file}\n${a?'':'new file mode 100644\n'}--- ${a?'a/'+file:'/dev/null'}\n+++ b/${file}\n@@ -${a?'1,'+aa.length:'0,0'} +1,${bb.length} @@\n`+(a?aa.map(x=>'-'+x+'\n').join(''):'')+bb.map(x=>'+'+x+'\n').join('');}
function original(file){const s=read(path.join(branch,file)),row=rows.find(x=>x.path===file);assert(row,'frozen R440 path');assert.equal(sha(s),row.sha256,'source changed since R440 '+file);assert.equal(blob(s),row.gitBlob);return s;}
function edit(file,fn){const a=original(file),b=fn(a);save('reference',file,a);save('proposal',file,b);receipt.files[file]={preimageSha256:sha(a),preimageBlob:blob(a),postimageSha256:sha(b)};diff+=section(file,a,b);}
edit('src/client/Controllers/CombatFx.luau',s=>{
 s=replace(s,'local CombatFx = {}','local Probe = require(script.Parent.Parent.Test.OwnerAckProbe)\n\nlocal CombatFx = {}');
 s=replace(s,'local function fadePrediction(refused: PredictLogic.Prediction, t: number)','local function fadePrediction(refused: PredictLogic.Prediction, t: number)\n\tProbe.record("fade", { gen = refused.gen, move = refused.moveId })');
 s=replace(s,'\tif expired then\n','\tif expired then\n\t\tProbe.record("expire", { gen = expired.gen, deadline = expired.deadline })\n');
 s=replace(s,'local function startPose(model: Model, hero: Types.Hero?, move: Types.Move?, id: string)','local function startPose(model: Model, hero: Types.Hero?, move: Types.Move?, id: string)\n\tProbe.record("pose-attempt", { rig = Probe.rig(model), move = id })');
 s=replace(s,'\t\t\t\tHitAudio.whoosh(root.Position, weight)','\t\t\t\tProbe.record("whoosh-attempt", { rig = Probe.rig(model), move = move.id })\n\t\t\t\tHitAudio.whoosh(root.Position, weight)');
 s=replace(s,'\tlocal prediction = PredictLogic.press(predictState, hero, move, now, networkPing(), predictConfig)','\tlocal prediction = PredictLogic.press(predictState, hero, move, now, networkPing(), predictConfig)\n\tProbe.record("predicted", { request = intent.requestId, gen = prediction.gen, move = move.id, deadline = prediction.deadline })');
 s=replace(s,'\treturn OwnerAck.issue(ownerLedger, player.Character, os.clock())','\tlocal id = OwnerAck.issue(ownerLedger, player.Character, os.clock())\n\tProbe.record("issue", { request = id, rig = Probe.rig(player.Character) })\n\treturn id');
 s=replace(s,'function CombatFx.start()','function CombatFx.start()\n\tProbe.bind(function()\n\t\tlocal count = 0\n\t\tfor _ in ownerLedger.tickets do count += 1 end\n\t\tlocal p = predictState.pending\n\t\treturn { rig = Probe.rig(ownerLedger.rig), nextId = ownerLedger.nextId, latest = ownerLedger.latest,\n\t\t\tsequence = ownerLedger.sequence, tickets = count, order = #ownerLedger.order,\n\t\t\tgen = if p then p.gen else 0, deadline = if p then p.deadline else 0,\n\t\t\tchain = predictState.chainIndex, busy = predictState.busyUntil, m1End = predictState.lastM1End,\n\t\t\tprevChain = if p then p.prevChain else 0, prevBusy = if p then p.prevBusyUntil else 0 }\n\tend)');
 s=replace(s,'\t\townerVerdict: PredictLogic.Verdict?\n\t)\n\t\tlocal model = data.Fighter\n','\t\townerVerdict: PredictLogic.Verdict?\n\t)\n\t\tProbe.record("presenter", { rig = Probe.rig(data.Fighter), move = data.Move, verdict = ownerVerdict })\n\t\tlocal model = data.Fighter\n');
 s=replace(s,'\tNet.MoveFx.On(function(data)','\tNet.MoveFx.On(Probe.wrap("MoveFx", function(data)');
 s=replace(s,'\t\tpresentMove(data, nil)\n\tend)','\t\tpresentMove(data, nil)\n\tend))');
 s=replace(s,'\tNet.MoveResult.On(function(data)','\tNet.MoveResult.On(Probe.wrap("MoveResult", function(data)');
 s=replace(s,'\t\tlocal decision = OwnerAck.receive(ownerLedger, data)','\t\tlocal decision = OwnerAck.receive(ownerLedger, data)\n\t\tProbe.record("decision", { request = data.RequestId, sequence = data.Sequence, decision = decision.kind, rig = Probe.rig(data.Rig), ok = data.Ok })');
 s=replace(s,'\t\tlocal plan = OwnerAck.plan(decision.kind, matches, pending ~= nil)','\t\tlocal plan = OwnerAck.plan(decision.kind, matches, pending ~= nil)\n\t\tProbe.record("plan", { request = data.RequestId, matches = matches, present = plan.present, settle = plan.settle, fade = plan.fadePending })');
 s=replace(s,'\t\tif plan.present then\n\t\t\tpresentMove({ Fighter = model, Move = data.Move, Aim = data.Aim }, verdict)\n\t\tend\n\tend)','\t\tif plan.present then\n\t\t\tpresentMove({ Fighter = model, Move = data.Move, Aim = data.Aim }, verdict)\n\t\tend\n\t\tProbe.record("baseline", { request = data.RequestId, chain = data.Chain, busy = busy, m1End = m1End })\n\tend))');
 return s;
});
edit('src/server/Services/CombatService.luau',s=>{
 s=replace(s,'local CombatService = {}','local DecoderProbe = require(script.Parent.Parent.Test.DecoderProbe)\n\nlocal CombatService = {}');
 s=replace(s,'local function moveFx(fighter: Fighter, move: string, aim: Vector3, requestId: number?)','local function moveFx(fighter: Fighter, move: string, aim: Vector3, requestId: number?)\n\tDecoderProbe.started()');
 return replace(s,'\tNet.UseMove.On(function(player, data)','\tNet.UseMove.On(function(player, data)\n\t\tDecoderProbe.handler()');
});
for(const file of ['src/client/Test/CallbackTransport.luau','src/client/Test/OwnerAckProbe.luau','src/server/Test/DecoderProbe.luau']){
 const b=read(path.join(root,'proposal',file));receipt.files[file]={newFile:true,postimageSha256:sha(b)};diff+=section(file,'',b);
}
for(const file of ['src/shared/Logic/OwnerAck.luau','src/shared/Logic/PredictLogic.luau','src/shared/Config.luau','net/game.blink']){const s=original(file);save('reference',file,s);receipt.support[file]=sha(s);}
fs.writeFileSync(path.join(root,'two-client-kit.diff'),diff);fs.writeFileSync(path.join(root,'provenance.json'),JSON.stringify(receipt,null,2)+'\n');
console.log('Prepared R442 five-file disposable test kit; config/schema unchanged; decoder seam still requires actual generated source');
