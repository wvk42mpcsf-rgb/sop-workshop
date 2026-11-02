// Author: Lead Dev's Codex. Exact-master proposal builder; never edits Mirror or places.
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto'),assert=require('node:assert/strict');
const root=path.resolve(__dirname,'..'),mirror=path.resolve(root,'../../Mirror');
const read=p=>fs.readFileSync(p,'utf8').replace(/\r\n/g,'\n');
const write=(p,s)=>{fs.mkdirSync(path.dirname(p),{recursive:true});fs.writeFileSync(p,s);};
const sha=s=>crypto.createHash('sha256').update(s).digest('hex');
const manifest=read(path.join(mirror,'MANIFEST.txt'));
const master='5c8a07877468c53251211f2553d3f3a2988aa442';
assert(manifest.includes('master '+master));
const entries=new Map([...manifest.matchAll(/^([a-f0-9]{64})  (.+)$/gm)].map(m=>[m[2],m[1]]));
const files=[];
function edit(p,fn){const raw=fs.readFileSync(path.join(mirror,p));assert.equal(sha(raw),entries.get(p),p);const before=read(path.join(mirror,p)),after=fn(before);assert.notEqual(before,after);write(path.join(root,'proposal',p),after);files.push({path:p,rawBase:sha(raw),base:sha(before),after:sha(after),before,text:after});}
function replace(s,a,b){assert.equal(s.split(a).length,2,'unique context: '+a.slice(0,70));return s.replace(a,b);}

edit('src/shared/Config.luau',s=>replace(s,'local Config = {','local Config = {\n\t-- R430: deploy schema and both endpoints together; enable only after private tests.\n\tOwnerAck = { Enabled = false },'));
edit('net/game.blink',s=>{
 s=replace(s,'        Jump: boolean,','        Jump: boolean,\n        RequestId: u32, -- R430 correlation only (0 while flag is OFF)\n        Rig: Instance?, -- must equal the sender\'s current registered model');
 return replace(s,'-- Someone started a move: everyone plays the pose/VFX.',`-- R430: reliable owner-only decision/presentation. Observers keep lossy MoveFx.
-- Sequence orders server action starts per Rig; RequestId only correlates one client intent.
-- BusyAt/M1EndAt use workspace:GetServerTimeNow(), never either endpoint's os.clock().
event MoveResult {
    From: Server,
    Type: Reliable,
    Call: SingleAsync,
    Data: struct {
        Rig: Instance?,
        RequestId: u32,
        Sequence: u32,
        Ok: boolean,
        Move: string(..48),
        Aim: vector,
        Chain: u8,
        BusyAt: f64,
        M1EndAt: f64, -- 0 = no prior M1
    }
}

-- Someone started a move: everyone plays the pose/VFX.`);
});
edit('src/client/State.luau',s=>replace(s,'export type AttackIntent = { slot: number, aim: Vector3, jump: boolean }','export type AttackIntent = { slot: number, aim: Vector3, jump: boolean, requestId: number? }'));
edit('src/client/Controllers/Input.luau',s=>{
 s=replace(s,'local Motion = require(script.Parent.Motion)','local CombatFx = require(script.Parent.CombatFx)\nlocal Motion = require(script.Parent.Motion)');
 return replace(s,'State.attackIntent:fire({ slot = slot, aim = direction, jump = jump })\n\tNet.UseMove.Fire({ Slot = slot, Aim = direction, Jump = jump })',`local requestId = if Config.OwnerAck.Enabled then CombatFx.beginOwnerRequest() else 0
\tif requestId == nil then
\t\treturn -- no rig / exhausted counter: no uncorrelated attack
\tend
\tState.attackIntent:fire({ slot = slot, aim = direction, jump = jump, requestId = requestId })
\tNet.UseMove.Fire({ Slot = slot, Aim = direction, Jump = jump,
\t\tRequestId = requestId, Rig = if Config.OwnerAck.Enabled then player.Character else nil })`);
});
edit('src/shared/Logic/PredictLogic.luau',s=>replace(s,'-- Respawn, death or a hero swap: forget everything (nothing predicted survives a new rig).',`-- R430: explicit refusal can cancel only the exact prediction it answers.
function PredictLogic.reject(s: State, gen: number): Prediction?
\tlocal p = s.pending
\tif p == nil or p.gen ~= gen then
\t\treturn nil
\tend
\ts.pending = nil
\ts.chainIndex = p.prevChain
\ts.lastM1End = p.prevLastM1End
\ts.busyUntil = p.prevBusyUntil
\treturn p
end

-- Respawn, death or a hero swap: forget everything (nothing predicted survives a new rig).`));
edit('tests/HitAudio.spec.luau',s=>replace(s,'string.find(code, "Net.MoveFx.On(function(data)", 1, true)','string.find(code, "local function presentMove(", 1, true)'));
edit('src/server/Services/CombatService.luau',s=>{
 s=replace(s,'local function moveFx(fighter: Fighter, move: string, aim: Vector3)',`-- R430: lifetime bounded by register/unregister; client ids cannot select sequence or moves.
local ownerSequence: { [Fighter]: number } = {}
local ownerRequest: { [Fighter]: number } = {}
local function ownerResult(fighter: Fighter, requestId: number, ok: boolean, move: string, aim: Vector3)
\tlocal owner = fighter.player
\tif not Config.OwnerAck.Enabled or not owner then
\t\treturn
\tend
\tlocal t, shared = now(), workspace:GetServerTimeNow()
\tNet.MoveResult.Fire(owner, {
\t\tRig = fighter.model, RequestId = requestId, Sequence = ownerSequence[fighter] or 0,
\t\tOk = ok, Move = move, Aim = aim, Chain = fighter.state.chainIndex,
\t\tBusyAt = shared + math.max(0, fighter.state.busyUntil - t),
\t\tM1EndAt = if fighter.state.lastM1End == -math.huge then 0 else shared + fighter.state.lastM1End - t,
\t})
end

local function moveFx(fighter: Fighter, move: string, aim: Vector3, requestId: number?)
\tif Config.OwnerAck.Enabled and fighter.player then
\t\townerSequence[fighter] = (ownerSequence[fighter] or 0) + 1
\t\townerResult(fighter, requestId or 0, true, move, aim)
\tend`);
 s=replace(s,'local function startMove(fighter: Fighter, move: Types.Move, aim: Vector3)','local function startMove(fighter: Fighter, move: Types.Move, aim: Vector3, requestId: number?)');
 s=replace(s,'moveFx(fighter, move.id, flatAim)','moveFx(fighter, move.id, flatAim, requestId)');
 s=replace(s,'function CombatService.requestMove(fighter: Fighter, slot: number, aim: Vector3, jumpHeld: boolean): boolean','function CombatService.requestMove(fighter: Fighter, slot: number, aim: Vector3, jumpHeld: boolean, requestId: number?): boolean');
 s=replace(s,'\tif step > 0 then','\tif Config.OwnerAck.Enabled and not Validate.move(move) then\n\t\treturn false\n\tend\n\tif step > 0 then');
 // Only follow-up request site; ctx.moveFx remains unsolicited request 0.
 s=replace(s,'\t\tfighter.dirty = true\n\t\tmoveFx(fighter, move.id, fighter.aim)','\t\tfighter.dirty = true\n\t\tmoveFx(fighter, move.id, fighter.aim, requestId)');
 s=replace(s,'\tstartMove(fighter, move, aim)','\tstartMove(fighter, move, aim, requestId)');
 s=replace(s,'\tRegistry.remove(fighter)','\townerSequence[fighter] = nil\n\townerRequest[fighter] = nil\n\tRegistry.remove(fighter)');
 return replace(s,`\t\tif fighter and validAim(data.Aim) then
\t\t\tCombatService.requestMove(fighter, data.Slot, data.Aim.Unit, data.Jump == true)
\t\tend
\tend)
\tNet.SetBlock`, `\t\tif Config.OwnerAck.Enabled then
\t\t\t-- intentFighter already consumed the action limiter. Floods get no reply.
\t\t\tif not fighter or data.Rig ~= fighter.model or data.RequestId == 0
\t\t\t\tor data.RequestId <= (ownerRequest[fighter] or 0) then
\t\t\t\treturn
\t\t\tend
\t\t\townerRequest[fighter] = data.RequestId
\t\t\tlocal ok = validAim(data.Aim) and CombatService.requestMove(
\t\t\t\tfighter, data.Slot, data.Aim.Unit, data.Jump == true, data.RequestId)
\t\t\tif not ok then
\t\t\t\townerResult(fighter, data.RequestId, false, "", fighter.aim)
\t\t\tend
\t\telseif fighter and validAim(data.Aim) then
\t\t\tCombatService.requestMove(fighter, data.Slot, data.Aim.Unit, data.Jump == true)
\t\tend
\tend)
\tNet.SetBlock`);
});
edit('src/client/Controllers/CombatFx.luau',s=>{
 s=replace(s,'local PredictLogic = require(ReplicatedStorage.Shared.Logic.PredictLogic)','local OwnerAck = require(ReplicatedStorage.Shared.Logic.OwnerAck)\nlocal PredictLogic = require(ReplicatedStorage.Shared.Logic.PredictLogic)');
 s=replace(s,'local predictState = PredictLogic.new()','local predictState = PredictLogic.new()\nlocal ownerLedger = OwnerAck.new()');
 s=replace(s,'local function expirePrediction(t: number)\n\tlocal refused = PredictLogic.expire(predictState, t)\n\tif not refused then\n\t\treturn\n\tend',`local function fadePrediction(refused: PredictLogic.Prediction, t: number)`);
 s=replace(s,'local function poseFade(active: Active, t: number): number',`-- Timeout only expires visuals/speculation, never proves server refusal. Keep a bounded tombstone.
local function expirePrediction(t: number)
\tlocal expired = PredictLogic.expire(predictState, t)
\tif expired then
\t\tif Config.OwnerAck.Enabled then
\t\t\tOwnerAck.expire(ownerLedger, expired.gen)
\t\tend
\t\tfadePrediction(expired, t)
\tend
end

local function poseFade(active: Active, t: number): number`);
 s=replace(s,'local prediction = PredictLogic.press(predictState, hero, move, now, networkPing(), predictConfig)',`local prediction = PredictLogic.press(predictState, hero, move, now, networkPing(), predictConfig)
\tif Config.OwnerAck.Enabled and intent.requestId then
\t\tOwnerAck.predicted(ownerLedger, intent.requestId, prediction.gen)
\tend`);
 s=replace(s,'function CombatFx.start()',`-- Called for EVERY dispatched attack, even those not eligible for pose prediction.
function CombatFx.beginOwnerRequest(): number?
\treturn OwnerAck.issue(ownerLedger, player.Character, os.clock())
end

function CombatFx.start()`);
 s=replace(s,'\t\tpredictedSwing = nil\n\tend)\n\n\tNet.MoveFx.On(function(data)',`\t\tpredictedSwing = nil
\t\tOwnerAck.bind(ownerLedger, player.Character)
\tend)
\tOwnerAck.bind(ownerLedger, player.Character)
\tplayer.CharacterRemoving:Connect(function()
\t\tOwnerAck.bind(ownerLedger, nil)
\t\tPredictLogic.cancel(predictState)
\t\tpredictedSwing = nil
\tend)

\tlocal function presentMove(data: { Fighter: Instance?, Move: string, Aim: Vector3 }, ownerVerdict: PredictLogic.Verdict?)`);
 s=replace(s,`\t\t\tverdict =
\t\t\t\tPredictLogic.serverMove(predictState, hero, move, data.Move, os.clock(), networkPing(), predictConfig)`,`\t\t\tverdict = if Config.OwnerAck.Enabled then (ownerVerdict or "none") else
\t\t\t\tPredictLogic.serverMove(predictState, hero, move, data.Move, os.clock(), networkPing(), predictConfig)`);
 s=replace(s,'\tend)\n\n\tNet.HitFx.On(function(data)',`\tend

\tNet.MoveFx.On(function(data)
\t\tif Config.OwnerAck.Enabled and data.Fighter == player.Character then
\t\t\treturn -- owner presentation exclusively uses reliable MoveResult, in either arrival order
\t\tend
\t\tpresentMove(data, nil)
\tend)
\tNet.MoveResult.On(function(data)
\t\tif not Config.OwnerAck.Enabled then return end
\t\tOwnerAck.bind(ownerLedger, player.Character)
\t\tlocal decision = OwnerAck.receive(ownerLedger, data)
\t\tif decision.kind == "ignore" then return end
\t\tlocal model = player.Character
\t\tif not model then return end
\t\tlocal t, shared = os.clock(), workspace:GetServerTimeNow()
\t\tlocal busy = t + data.BusyAt - shared
\t\tlocal m1End = if data.M1EndAt == 0 then -math.huge else t + data.M1EndAt - shared
\t\tlocal ticket = decision.ticket
\t\tlocal pending = predictState.pending
\t\tlocal matches = ticket ~= nil and pending ~= nil and ticket.gen == pending.gen
\t\tif decision.kind == "refuse" then
\t\t\tif matches and ticket and ticket.gen then
\t\t\t\tlocal refused = PredictLogic.reject(predictState, ticket.gen)
\t\t\t\tif refused then fadePrediction(refused, t) end
\t\t\tend
\t\telseif (decision.kind == "server" or (decision.kind == "present" and not matches)
\t\t\tor (decision.kind == "reconcile" and matches)) and pending then
\t\t\tOwnerAck.expire(ownerLedger, pending.gen)
\t\t\tPredictLogic.reject(predictState, pending.gen)
\t\t\tfadePrediction(pending, t)
\t\tend
\t\tlocal verdict: PredictLogic.Verdict = "none"
\t\tif decision.kind == "present" and matches then
\t\t\tlocal hero = heroOf(model)
\t\t\tlocal move = if hero then moveById(hero, data.Move) else nil
\t\t\tverdict = PredictLogic.serverMove(predictState, hero, move, data.Move, t, networkPing(), predictConfig)
\t\tend
\t\t-- A's late decision updates B's rollback baseline, never consumes B or restarts A over it.
\t\tlocal newerPending = predictState.pending
\t\tif newerPending and not matches then
\t\t\tnewerPending.prevChain = data.Chain
\t\t\tnewerPending.prevBusyUntil = busy
\t\t\tnewerPending.prevLastM1End = m1End
\t\telse
\t\t\tpredictState.chainIndex = data.Chain
\t\t\tpredictState.busyUntil = busy
\t\t\tpredictState.lastM1End = m1End
\t\tend
\t\tif decision.kind == "present" or decision.kind == "server" then
\t\t\tpresentMove({ Fighter = model, Move = data.Move, Aim = data.Aim }, verdict)
\t\tend
\tend)

\tNet.HitFx.On(function(data)`);
 return s;
});

// Small unified context hunks, with deterministic LCS matching.
function hunks(a,b){const n=a.length,m=b.length,dp=Array.from({length:n+1},()=>new Uint32Array(m+1));for(let i=n-1;i>=0;i--)for(let j=m-1;j>=0;j--)dp[i][j]=a[i]===b[j]?1+dp[i+1][j+1]:Math.max(dp[i+1][j],dp[i][j+1]);const ops=[];let i=0,j=0;while(i<n||j<m){if(i<n&&j<m&&a[i]===b[j]){ops.push([' ',a[i],i+1,j+1]);i++;j++;}else if(i<n&&(j===m||dp[i+1][j]>=dp[i][j+1])){ops.push(['-',a[i],i+1,j+1]);i++;}else{ops.push(['+',b[j],i+1,j+1]);j++;}}const groups=[];for(let k=0;k<ops.length;k++)if(ops[k][0]!==' '){const x=Math.max(0,k-3),y=Math.min(ops.length,k+4),last=groups.at(-1);if(last&&x<=last[1])last[1]=y;else groups.push([x,y]);}return groups.map(([x,y])=>{const p=ops.slice(x,y);return `@@ -${p[0][2]},${p.filter(v=>v[0]!=='+').length} +${p[0][3]},${p.filter(v=>v[0]!=='-').length} @@\n`+p.map(v=>v[0]+v[1]).join('\n')+'\n';}).join('');}
for(const p of ['src/shared/Logic/OwnerAck.luau','tests/OwnerAck.spec.luau','tests/runtime/owner-ack.scenario.luau']){const text=read(path.join(root,'proposal',p));files.push({path:p,rawBase:null,base:sha(''),after:sha(text),before:'',text});}
let diff='';for(const f of files){diff+=`diff --git a/${f.path} b/${f.path}\n`;if(!f.before)diff+='new file mode 100644\n';diff+=`--- ${f.before?'a/'+f.path:'/dev/null'}\n+++ b/${f.path}\n`;diff+=f.before?hunks(f.before.trimEnd().split('\n'),f.text.trimEnd().split('\n')):`@@ -0,0 +1,${f.text.trimEnd().split('\n').length} @@\n`+f.text.trimEnd().split('\n').map(s=>'+'+s).join('\n')+'\n';}
write(path.join(root,'owner-ack.diff'),diff);
write(path.join(root,'manifest.json'),JSON.stringify({master,author:"Lead Dev's Codex",flagEnabled:false,generatedNetIncluded:false,patchSha256:sha(diff),files:files.map(({before,text,...f})=>f)},null,2)+'\n');
console.log(JSON.stringify({master,files:files.length,flagEnabled:false}));
